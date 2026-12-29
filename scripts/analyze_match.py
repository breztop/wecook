"""Compare WeCook host and guest reports saved by bregame_relay."""
import argparse
import json
from pathlib import Path


def ratio(value, count):
    return f"{value / count:.1f}" if count else "-"


def row(role, w):
    fps = ratio(w["Frames"] * 1000, w["FrameMs"])
    rtt = ratio(w["RttSum"], w["RttSamples"])
    jitter = w["MaxJitter"] if w["RttSamples"] else "-"
    missing = w["Skipped"]
    skip = ratio(100 * missing, missing + w["Snapshots"]) if role == "guest" else "-"
    action = ratio(w["ActionMs"], w["Actions"])
    return (f"{role:5} {fps:>5} {w['MaxFrame']:4}@{w['MaxFrameAt']:<7} "
            f"{w['Over100']:4} {w['MaxGap']:4}@{w['MaxGapAt']:<7} {w['Over450']:4} "
            f"{skip:>5} {rtt:>5} {jitter:>6} {action:>6} {w['SlowActions']:4}")


def network_summary(report):
    for event in report.get("Events") or []:
        if event.get("Kind") != "snapshot":
            continue
        result = event.get("Result", "")
        if result == "input_stats":
            yield (f"开局等待 {event['Frame']} ms，开局前拒收 {event['Before']} 包，"
                   f"局内拒收 {event['Seq']} 包，拒收最大帧差（开局前/局内）"
                   f"{event['Hand']:+d}/{event['Revision']:+d}")
        elif result == "correction_stats":
            yield (f"位置校正采样 {event['Seq']} 次，≥100 mm 共 {event['Frame']} 次，"
                   f"最大 {event['Revision']} mm")


def route_label(report):
    mode = report["Performance"]["Route"]
    if mode not in ("webrtc_unknown", "turn_only"):
        return mode
    selected = next((e["Result"][6:] for e in report.get("Events") or []
                     if e.get("Kind") == "snapshot" and e.get("Result", "").startswith("route_")), "unknown")
    label = {"direct": "直连", "turn": "TURN 中继", "mixed": "直连和中继均出现"}
    return "WebRTC " + label.get(selected, "路径未知") + ("（强制中继测试）" if mode == "turn_only" else "")



def monitor_rows(report):
    events = report.get("Events") or report.get("events") or []
    def get(event, key, default=0):
        return event.get(key, event.get(key[0].lower() + key[1:], default))
    if not any(get(e, "Result", "") == "monitor_v1" for e in events):
        return False
    print("性能测试窗口（非比赛结算）")
    samples = {}
    for event in events:
        result = get(event, "Result", "")
        if result in ("monitor_frame", "monitor_memory", "monitor_render"):
            samples.setdefault(get(event, "Ms", 0), {})[result] = event
    for ms, sample in sorted(samples.items()):
        frame = sample.get("monitor_frame", {})
        memory = sample.get("monitor_memory", {})
        render = sample.get("monitor_render", {})
        print(f"  {ms / 1000:5.1f}s  FPS {get(frame, 'Frame') / 100:.1f}  "
              f"帧 {get(frame, 'Revision') / 1000:.2f}ms  "
              f"RSS {get(memory, 'Frame')}MiB  ENG {get(memory, 'Revision')}MiB  "
              f"VRAM {get(memory, 'Hand')}MiB  DC {get(render, 'Frame')}  "
              f"图元 {get(render, 'Revision')}")
    return True

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reports", nargs="+", type=Path)
    parser.add_argument("--all", action="store_true", help="include quiet windows")
    args = parser.parse_args()
    matches = {}
    for path in args.reports:
        report = json.loads(path.read_text())
        if monitor_rows(report):
            continue
        if not report.get("Performance"):
            print(f"{path.name} 缺少性能统计")
            continue
        matches.setdefault(report["Match"], {})[report["Role"]] = report

    for match, reports in matches.items():
        first = next(iter(reports.values()))
        print(f"\n{match}  第 {first['Level']} 关  {first['Version']}  {first['Mode']}")
        windows = {}
        for role, report in reports.items():
            perf = report["Performance"]
            print(f"{role} {route_label(report)} FPS上限 {perf['FpsCap'] or '不限'}")
            for line in network_summary(report):
                print("  ", line)
            for window in perf["Windows"]:
                windows.setdefault(window["StartMs"], {})[role] = window
        print("时间    角色    FPS 最大帧间隔@时刻 >100 最大快照间隔@时刻 >450 跳号% 均RTT 峰值抖动 均交互 慢交互")
        for role, report in reports.items():
            print("  整局", row(role, report["Performance"]["Total"]))
        for start, group in sorted(windows.items()):
            if args.all or any(w["Over100"] or w["Over150"] or w["Skipped"]
                               or w["SlowActions"] or w["MaxRtt"] > 220 for w in group.values()):
                for role, window in group.items():
                    print(f"{start // 1000:5}s", row(role, window))


if __name__ == "__main__":
    main()
