# wecook

一张世界地图，44关厨房。支持同屏双人和[公网、局域网双人](docs/network/README.md)，组队后驾驶餐车探索海岛。

目前处于测试模式，重启游戏后战役进度、星级和成绩清零，设置保留。切到发布模式后才开始兼容旧存档。详见[进度策略](docs/level_integration.md#世界地图与进度)。

## 版本更新

[0.3.2 海鲜章节更新与实测说明](docs/releases/0.3.2.md)（联机协议23，旧版协议22不能混联）。

## 启动

首次克隆后，在仓库根目录运行以下命令。

```sh
git lfs install --local
git lfs pull
git submodule update --init -- deps/netlink wecook/addons/bre_boot_splash
python3 scripts/sync_netlink.py
```

用 Godot 4.8 打开 [wecook/project.godot](wecook/project.godot)，等待导入完成后按 **F5**。

- **Multiplayer** 进入公网大厅，输入五位房间号或点击公开房间加入。右上角 **LAN co-op** 可切换到局域网。组队成功后双方自动进入房主地图。
- **Local duo** 进入同屏双人地图。同屏由 P1 驾驶，联机由房主驾驶。用 WASD、方向键或左侧摇杆靠近旗帜，查看厨房和星级目标，按 E、Enter 或点进入按钮开局。44 关分布在同一张地图的 22 个区域，第 10 关起也可以点上一关或下一关。M 切换全图，餐车复位按钮返回最近的厨房。
- 通过每区第二关并攒够星星后，开上彩色机关连通下一区域。第 10 关通过后开放 11–14 关。之后组内可自由选关，每关至少一星即可整组解锁下一片地形。结算时选择世界地图继续选关，联机双方留在原房间。
- 调试版的 **Solo test** 可跳到任意厨房，Enter 开始单人测试，T 练习。测试成绩不计入战役。
- **Settings** 切换简体中文和英文、调节音量、静音，进入 **高级设置** 可测试并保存服务器 IP。在 **测试功能** 中开启 **开放所有关卡** 并保存后，同屏双人或联机房主可从地图顶部直接选关。测试成绩与战役隔离，关闭后恢复原进度。**About** 提供作者主页和 B 站入口。

[玩法与键位](docs/level_integration.md#操作与第一关流程示例) · [工程目录](docs/README.md#工作区目录) · [文档索引](docs/README.md) · [协作约定](AGENTS.md)

## Android

使用 Godot 4.8、rsync 和对应的 Android 模板，配置 Android SDK、JDK 和调试签名。
将 Godot WebRTC native 的完整 webrtc_native 目录放在 wecook/addons 下，或设置 WEBRTC_NATIVE 指向该目录。
本机默认从 ../netlink/addons/webrtc_native 同步。保留扩展描述文件、Linux 调试库、Android arm64 库及第三方许可。
执行 `bash scripts/export_android.sh`，生成 dist/wecook-0.3.2.apk 和同名 .sha256 文件。升级版本需同步工程设置与导出预设。

### 同时打包和发布 Android 与 Windows

额外安装同版本 Godot Windows x86_64 调试导出模板、`zip` 和 `unzip`。WebRTC 插件须包含 Windows x86_64 调试 DLL。两个平台共用工程版本号。Windows 版为免安装 ZIP，完整解压后运行 `WeCook/WeCook.exe`，请保留旁边的 PCK 和 DLL。

在仓库根目录执行以下任一命令。

| 命令 | 用途 |
| --- | --- |
| `./dist/upload.sh --build-only` | 只生成 APK、Windows x64 ZIP 及各自的 SHA-256 校验文件，存入 `dist/` |
| `./dist/upload.sh` | 重新打包两个平台并一起发布到 SSH 主机 `zsc_gz` |
| `./dist/upload.sh --skip-build` | 直接发布现有同版本双端包，缺少文件或校验不符时停止 |

服务器校验两份包后，使用 `scripts/download.html` 更新[测试版下载页](https://8.163.2.89/wecook/)。通过 HTTPS 核对网页、安装包和校验文件，验证失败回滚，成功后清理公开目录中的旧版本包。

### 移动端操作

手机和桌面端默认在每局正常结算时向设置中的服务器发送一次[对局摘要、性能统计和联机交互日志](docs/network/README.md#客机交互排查)。上传失败不补传。

单人、练习、同屏双人始终显示整间厨房。联机时各端跟随本机厨师，手机打开右上角设置后点「视野」循环切换近、中、远和全景，桌面端用滚轮缩放。
横屏游玩时，在左下区域按住并拖动，摇杆会跟随手指移动，右侧 Use 交互或长按工作，Dash 冲刺，按住 Throw 瞄准后松开投掷，拖出投掷键约一个按钮直径可取消。绿色落点环提示队友位于投掷路径上。
全屏默认开启，画面随屏幕比例延展，关闭后保留 16:9。设置中可调整初始跟随距离和摇杆灵敏度，切换振动或 30 FPS 模式。默认中档视野、中档摇杆、开启振动，安卓帧率上限为 60 FPS。
单人或房主切入后台会暂停，客机切入后台会释放操作。客机退出对局前需确认。公网大厅可复制、粘贴房间号，公开列表每 10 秒刷新。

当前源码使用联机协议 v18，双方请一起升级。联机时双方各操作一位厨师。Local duo 为同屏键盘模式，第二位玩家需要键盘。

## 渲染关卡

运行 `python3 scripts/render_levels.py --world` 单独导出世界地图全景，可从 `scripts/map_overview.png` 直接打开。运行 `python3 scripts/render_levels.py --both -j 3` 还会并发导出 44 关厨房和选关图，分别拼成总览。图片保存在 `build/levels/`。单关、HUD、选关地图和分辨率选项见[批量渲染](docs/level_integration.md#批量渲染)。

## 验证

[测试命令与预览生成](docs/level_integration.md#验证) · [NetLink 联调](docs/network/README.md#netlink-联调)

### Release resource closure
The export scripts derive a release root set from the current runtime scripts and
scene dependencies, retaining every level and common asset. The source catalog
remains complete, including unused food variants. Dynamic inventory paths fall
back to full export. Run `python3 scripts/export_resources.py` to inspect the
generated build-only list, or pass `--full-assets` to opt out of filtering.
The checked-in editor presets are restored after export.
