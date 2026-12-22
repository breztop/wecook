"""List headings, read a section, or find exact table cells in project Markdown."""
import argparse
from pathlib import Path
import re


def prose(lines):
    fence = None
    for number, line in enumerate(lines):
        if fence:
            if line.strip().startswith(fence) and set(line.strip()) == {fence[0]}:
                fence = None
        elif marker := re.match(r" {0,3}(`{3,}|~{3,})", line):
            fence = marker[1]
        else:
            yield number, line


def headings(lines):
    for number, line in prose(lines):
        if match := re.match(r" {0,3}(#{1,6})\s+(.+)", line):
            yield number, len(match[1]), match[2].strip()


def matching_tables(lines, key):
    title = ""
    header = None
    for i, line in prose(lines):
        if re.match(r"^#{1,6}\s", line):
            title = line
        if not line.startswith("|"):
            header = None
        elif header is None:
            header = i
            printed = False
        elif i > header + 1:
            cells = (cell.strip(" `*") for cell in line.strip("|").split("|"))
            if key in cells:
                if not printed:
                    yield from (title, "", lines[header], lines[header + 1])
                    printed = True
                yield line


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", type=Path, help="Markdown file, e.g. docs/level_integration.md")
    parser.add_argument("section", nargs="?", help="Heading text or line number")
    parser.add_argument("--row", help="Exact table cell, e.g. sushi_fish or K_PAN")
    args = parser.parse_args()
    try:
        lines = args.file.read_text(encoding="utf-8").splitlines()
    except (OSError, UnicodeError) as error:
        parser.error(str(error))
    entries = list(headings(lines))
    if not args.section and not args.row:
        for number, depth, title in entries:
            print(f"{number + 1:4} {'  ' * (depth - 1)}{title}")
        return
    if args.section:
        matches = [(n, d) for n, d, title in entries if args.section in (title, str(n + 1))]
        if len(matches) != 1:
            parser.error("标题未找到或重名。省略章节参数查看目录，再用标题行号选择。")
        start, depth = matches[0]
        end = next((n for n, d, _ in entries if n > start and d <= depth), len(lines))
        lines = lines[start:end]
    if args.row:
        lines = list(matching_tables(lines, args.row))
        if not lines:
            parser.error("没有匹配的单元格。模糊查找可用 rg -F。")
    print("\n".join(lines).rstrip())


if __name__ == "__main__":
    main()
