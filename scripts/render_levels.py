#!/usr/bin/env python3
"""Render WeCook's opening views with the project's own Godot cameras."""

import argparse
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
    parser.add_argument("--level", type=int, metavar="N", help="仅导出第 N 关，从 1 开始")
    parser.add_argument("--resolution", default="1920x1080", metavar="WxH", help="输出分辨率，默认 1920x1080")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--hud", action="store_true", help="保留双人开局 HUD")
    mode.add_argument("--map", action="store_true", help="导出餐车停在各关旗帜时的选关页面")
    parser.add_argument("--overview", action="store_true", help="将本次导出的图片拼成带关卡名称的总览图")
    args = parser.parse_args()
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
    sheet.save(folder / "overview.png")


def render(args):
    godot = shutil.which(os.environ.get("GODOT", "godot"))
    if not godot:
        raise RuntimeError("找不到 Godot，请将 GODOT 设为 Godot 4.8 的可执行文件路径。")
    if args.overview:
        try:
            import PIL.Image
        except ImportError as exc:
            raise RuntimeError("--overview 需要 Pillow，请安装 python3-pil。") from exc
    mode = "map" if args.map else "hud" if args.hud else "kitchen"
    output = BUILD / "levels"
    if mode != "kitchen":
        output /= mode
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
        print(f"渲染 {mode}  {args.resolution}", flush=True)
        subprocess.run(prefix + command + [
            "--resolution", args.resolution, "--fixed-fps", "60", "--quit-after", "3600",
            "--script", "res://tests/render_levels.gd", "--", tmp, mode, str(args.level or 0),
        ], cwd=ROOT, env=env, check=True)
        manifest = folder / "levels.json"
        if not manifest.exists():
            raise RuntimeError("渲染未完成，请检查 Godot 日志。")
        levels = json.loads(manifest.read_text(encoding="utf-8"))
        if not levels:
            raise RuntimeError("关卡目录为空。")
        files = [folder / entry[2] for entry in levels]
        for path in files:
            with path.open("rb") as png:
                header = png.read(24)
            if len(header) < 24 or struct.unpack(">II", header[16:]) != size:
                raise RuntimeError(f"{path.name} 未达到指定分辨率 {args.resolution}，请检查显示器尺寸。")
        if args.overview:
            overview(folder, levels, size)
            files.append(folder / "overview.png")
        for path in files:
            path.replace(output / path.name)
    print(f"已导出 {len(levels)} 关到 {output}")


if __name__ == "__main__":
    try:
        render(options())
    except (OSError, RuntimeError, subprocess.CalledProcessError) as exc:
        sys.exit(f"渲染失败：{exc}")
