#!/usr/bin/env python3
"""Render WeCook's opening views with the project's own Godot cameras."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import time
import json
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "wecook"
BUILD = ROOT / "build"


def options():
    parser = argparse.ArgumentParser(description="渲染 WeCook 关卡开局全景，默认导出所有关卡。")
    parser.add_argument("--level", type=int, metavar="N", help="仅导出地图显示编号第 N 关，从 1 开始")
    parser.add_argument("--resolution", default="1920x1080", metavar="WxH", help="输出分辨率，默认 1920x1080")
    parser.add_argument("-j", "--jobs", type=int, default=4, help="并行 Godot 进程数，默认 4，设为 1 可串行运行")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--world", action="store_true", help="整张世界地图，--level 指定餐车停靠的关卡")
    mode.add_argument("--both", action="store_true", help="导出世界地图全景、厨房和选关图及两份拼图")
    mode.add_argument("--hud", action="store_true", help="保留双人开局 HUD")
    mode.add_argument("--map", action="store_true", help="导出餐车停在各关旗帜时的选关页面")
    parser.add_argument("--overview", action="store_true", help="将本次导出的图片拼成带关卡名称的总览图")
    args = parser.parse_args()
    if args.jobs < 1:
        parser.error("--jobs 至少为 1")
    if args.world:
        args.overview = False
    if args.both:
        args.overview = True
    if args.level is not None and args.level < 1:
        parser.error("关卡编号从 1 开始")
    if not re.fullmatch(r"[1-9][0-9]*[xX][1-9][0-9]*", args.resolution):
        parser.error("分辨率格式应为 1920x1080")
    args.resolution = args.resolution.lower()
    return args


def display(env, resolution):
    if not sys.platform.startswith("linux") or env.get("DISPLAY") or env.get("WAYLAND_DISPLAY"):
        return []
    # Also support an unpacked copy of the distribution's xvfb package.
    local = BUILD / "tools/xvfb/usr/bin"
    env["PATH"] = os.pathsep.join([env["PATH"], str(local)])
    for name in ("xvfb-run", "Xvfb", "xauth"):
        if not shutil.which(name, path=env["PATH"]):
            raise RuntimeError(f"没有桌面且找不到 {name}，请安装 xvfb 和 xauth。")
    return ["xvfb-run", "-a", "-s", f"-screen 0 {resolution}x24 -nolisten tcp"]


def overview(folder, levels, size):
    from PIL import Image, ImageDraw, ImageFont

    fonts = PROJECT / "assets/ui/fonts"
    title = ImageFont.truetype(str(fonts / "Chinese.otf"), 24)
    digits = ImageFont.truetype(str(fonts / "Lato-Black.ttf"), 22)
    columns = min(2, len(levels))
    rows = (len(levels) + columns - 1) // columns
    width = min(size[0], 800)
    height = round(width * size[1] / size[0])
    gap, bar = 24, 54
    sheet = Image.new("RGB", (columns * (width + gap) + gap, rows * (height + bar + gap) + gap), "#142939")
    draw = ImageDraw.Draw(sheet)
    for pos, (number, label, filename) in enumerate(levels):
        x = gap + pos % columns * (width + gap)
        y = gap + pos // columns * (height + bar + gap)
        with Image.open(folder / filename) as image:
            image.thumbnail((width, height), Image.Resampling.LANCZOS)
            sheet.paste(image, (x, y))
        y += height
        draw.rectangle((x, y, x + width - 1, y + bar - 1), fill="#214355")
        draw.text((x + 16, y + bar // 2), f"{number:02d}", font=digits, fill="#ffcb62", anchor="lm")
        draw.text((x + 64, y + bar // 2), label, font=title, fill="#fff9e9", anchor="lm")
    sheet.save(folder / "overview.png", compress_level=2)


def render(args):
    godot = shutil.which(os.environ.get("GODOT", "godot"))
    if not godot:
        raise RuntimeError("找不到 Godot，请将 GODOT 设为 Godot 4.8 的可执行文件路径。")
    if args.overview:
        try:
            import PIL.Image
        except ImportError as exc:
            raise RuntimeError("--overview 需要 Pillow，请安装 python3-pil。") from exc
    started = time.monotonic()
    if args.both:
        modes = ["kitchen", "map", "world"]
    elif args.world:
        modes = ["world"]
    else:
        modes = ["map" if args.map else "hud" if args.hud else "kitchen"]
    output = BUILD / "levels"
    env = os.environ.copy()
    prefix = display(env, args.resolution)
    output.mkdir(parents=True, exist_ok=True)
    size = tuple(map(int, args.resolution.split("x")))
    with TemporaryDirectory(dir=output) as tmp:
        folder = Path(tmp)
        # Keep progress, settings and logs separate from the player's profile.
        env["XDG_DATA_HOME"] = str(folder / "data")
        command = [godot, "--path", str(PROJECT), "--audio-driver", "Dummy"]
        print("导入素材…", flush=True)
        subprocess.run(command + ["--quiet", "--headless", "--import"], cwd=ROOT, env=env, check=True)
        # Split the catalog across persistent processes so each imports scenes only once.
        count = len(list((PROJECT / "levels").glob("level_[0-9][0-9]/kitchen.tscn")))
        workers = 1 if args.level else min(args.jobs, count)
        if not workers:
            raise RuntimeError("关卡目录为空。")
        env.setdefault("LP_NUM_THREADS", str(max(1, (os.cpu_count() or 4) // args.jobs)))

        def batch(task):
            mode, index = task
            part = folder / f"{mode}-{index}"
            part.mkdir()
            local = dict(env, XDG_DATA_HOME=str(part / "data"))
            subprocess.run(prefix + command + [
                "--resolution", args.resolution, "--fixed-fps", "60", "--quit-after", "3600",
                "--script", "res://tests/render_levels.gd", "--", str(part), mode,
                str(args.level or (1 if mode == "world" else 0)), str(index), str(1 if mode == "world" else workers),
            ], cwd=ROOT, env=local, check=True)
            entries = json.loads((part / "levels.json").read_text(encoding="utf-8"))
            for _, _, filename in entries:
                path = part / filename
                with path.open("rb") as png:
                    header = png.read(24)
                if len(header) < 24 or struct.unpack(">II", header[16:]) != size:
                    raise RuntimeError(f"{filename} 未达到指定分辨率 {args.resolution}。")
                path.replace(folder / mode / filename)
            return mode, entries

        results = {mode: [] for mode in modes}
        for mode in modes:
            (folder / mode).mkdir()
        tasks = [(mode, index) for index in range(workers) for mode in modes
                 if mode != "world" or index == 0]
        print(f"渲染 {', '.join(modes)}  {args.resolution}，并发 {min(args.jobs, len(tasks))}", flush=True)
        with ThreadPoolExecutor(max_workers=min(args.jobs, len(tasks))) as pool:
            for mode, entries in pool.map(batch, tasks):
                results[mode].extend(entries)
        for mode, levels in results.items():
            levels.sort()
            expected = [args.level] if args.level else list(range(1, count + 1))
            if mode == "world":
                expected = [args.level or 1]
            if [entry[0] for entry in levels] != expected:
                raise RuntimeError(f"{mode} 的关卡编号不完整，请检查关卡目录和 Godot 日志。")
            source = folder / mode
            target = output if mode == "kitchen" else output / mode
            target.mkdir(exist_ok=True)
            if args.overview and mode != "world":
                overview(source, levels, size)
            for path in source.glob("*.png"):
                path.replace(target / path.name)
            if mode == "world":
                print(f"世界地图全景 {target / 'overview.png'}")
            else:
                print(f"已导出 {len(levels)} 关到 {target}")
    print(f"耗时 {time.monotonic() - started:.1f} 秒")


if __name__ == "__main__":
    try:
        render(options())
    except (OSError, RuntimeError, subprocess.CalledProcessError) as exc:
        sys.exit(f"渲染失败：{exc}")
