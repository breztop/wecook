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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reports", nargs="+", type=Path)
    parser.add_argument("--all", action="store_true", help="include quiet windows")
    args = parser.parse_args()
    matches = {}
    for path in args.reports:
        report = json.loads(path.read_text())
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
            print(f"{role} {perf['Route']} FPS上限 {perf['FpsCap'] or '不限'}")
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
