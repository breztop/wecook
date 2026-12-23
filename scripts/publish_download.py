"""Run on the download host via SSH after both packages have arrived."""
import fcntl
import hashlib
import os
from pathlib import Path
import re
import sys
from urllib.request import build_opener, ProxyHandler


def checksum(stream):
    digest = hashlib.sha256()
    for data in iter(lambda: stream.read(1024 * 1024), b""):
        digest.update(data)
    return digest.digest()


def download(stage, name, digest, label, hint):
    package = stage / name
    with package.open("rb") as source:
        actual = checksum(source).hex()
    expected = (stage / (name + ".sha256")).read_text().strip()
    if actual != digest or expected != f"{digest}  {name}":
        sys.exit(f"Remote checksum mismatch: {name}")
    size = package.stat().st_size / 1048576
    return f"""<a class="download" href="/wecook/{name}" download>下载 {label}</a>
<small>{size:.1f} MiB · {hint}</small>
<details><summary>查看 SHA-256 校验值</summary><code>{digest}</code>
<a download href="/wecook/{name}.sha256">下载校验文件</a></details>"""


def publish(stage, version, android, windows):
    if not re.fullmatch(r"upload\.[a-zA-Z0-9]+", stage) or not re.fullmatch(r"\d+\.\d+\.\d+", version):
        sys.exit("Invalid staging directory or version")
    site = Path("site")
    site.mkdir(exist_ok=True)
    stage = Path(stage)
    apk = f"wecook-{version}.apk"
    archive = f"wecook-{version}-windows-x64.zip"
    cards = [
        download(stage, apk, android, "Android ARM64", "APK 安装包，请在系统浏览器中下载。"),
        download(stage, archive, windows, "Windows x64", "解压整个 ZIP 后运行 WeCook.exe。"),
    ]
    with Path(".publish.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        template = (stage / "download.html").read_text()
        content = "".join(f"<div>{card}</div>" for card in cards)
        page = template.replace("@VERSION@", version).replace("@CARDS@", content)
        (stage / "index.html").write_text(page)
        files = [apk, apk + ".sha256", archive, archive + ".sha256", "index.html"]
        backup = stage / "previous"
        backup.mkdir()
        for name in files:
            (stage / name).chmod(0o644)
            if (site / name).exists():
                os.link(site / name, backup / name)
        installed = []
        try:
            for name in files:
                (stage / name).replace(site / name)
                installed.append(name)
            # Keep the lock and previous files until HTTPS serves this release.
            client = build_opener(ProxyHandler({}))
            for name in files:
                url = "https://8.163.2.89/wecook/" + ("" if name == "index.html" else name)
                with client.open(url, timeout=180) as remote, (site / name).open("rb") as local:
                    if checksum(remote) != checksum(local):
                        raise ValueError("HTTPS verification failed for " + name)
        except BaseException:
            for name in reversed(installed):
                (site / name).replace(stage / name)
                if (backup / name).exists():
                    os.link(backup / name, site / name)
            raise
        for old in site.iterdir():
            if old.name not in files and re.fullmatch(r"wecook-\d+\.\d+\.\d+(?:\.apk|-windows-x64\.zip)(?:\.sha256)?", old.name):
                old.unlink()
        for old in backup.iterdir():
            old.unlink()
        backup.rmdir()
        (stage / "download.html").unlink()
        stage.rmdir()


if __name__ == "__main__":
    publish(*sys.argv[1:])
