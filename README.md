# wecook

五个区域、十关厨房。支持同屏双人和[公网、局域网双人](docs/network/README.md)，组队后驾驶餐车探索海岛。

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
- **Local duo** 进入同屏双人地图。同屏由 P1 驾驶，联机由房主驾驶。用 WASD、方向键或左侧摇杆靠近旗帜，查看厨房和星级目标，按 E、Enter 或点进入按钮开局。M 切换全图，餐车复位按钮返回最近的厨房。
- 通过每区第二关并攒够星星后，开上彩色机关连通下一区域。结算时选择世界地图继续选关，联机双方留在原房间。
- 调试版的 **Solo test** 可跳到任意厨房，Enter 开始单人测试，T 练习。测试成绩不计入战役。
- **Settings** 切换简体中文和英文、调节音量、静音，展开 **Advanced** 可测试并保存服务器 IP。**About** 提供作者主页和 B 站入口。

[玩法与键位](docs/level_integration.md#操作与第一关流程示例) · [工程目录](docs/README.md#工作区目录) · [文档索引](docs/README.md) · [协作约定](AGENTS.md)

## Android

使用 Godot 4.8、rsync 和对应的 Android 模板，配置 Android SDK、JDK 和调试签名。
将 Godot WebRTC native 的完整 webrtc_native 目录放在 wecook/addons 下，或设置 WEBRTC_NATIVE 指向该目录。
本机默认从 ../netlink/addons/webrtc_native 同步。保留扩展描述文件、Linux 调试库、Android arm64 库及第三方许可。
执行 `bash scripts/export_android.sh`，生成 dist/wecook-0.1.6.apk 和同名 .sha256 文件。升级版本需同步工程设置与导出预设。

通过测试后，在仓库根目录运行 `./dist/upload.sh`，自动打包、签名并上传到 SSH 主机 `zsc_gz`。已有当前版本的 APK 和校验文件时，可运行 `./dist/upload.sh --skip-build` 直接上传。
脚本先在服务器校验文件，再更新[安卓测试版下载页](https://8.163.2.89/wecook/)，最后从公网下载 APK 核对 SHA-256。旧版安装包保留，原页面和同版本被替换的文件备份到服务器的 `~/wecook-download/before-upload.*`。

安卓每局结算时向设置中的服务器发送一次[对局摘要和联机交互日志](docs/network/README.md#客机交互排查)。上传失败不补传。

安卓单人、练习和联机使用放大的跟随镜头，同屏双人和桌面版保留全景。
横屏游玩时，在左下区域按住并拖动，摇杆会跟随手指移动，右侧 Use 交互或长按工作，Dash 冲刺，按住 Throw 瞄准后松开投掷，拖出投掷键约一个按钮直径可取消。绿色落点环提示队友位于投掷路径上。
设置中可调整三档视野和摇杆灵敏度，切换振动或 30 FPS 模式。默认中档视野、中档摇杆、开启振动，安卓帧率上限为 60 FPS。
单人或房主切入后台会暂停，客机切入后台会释放操作。客机退出对局前需确认。公网大厅可复制、粘贴房间号，公开列表每 10 秒刷新。

当前源码使用联机协议 v7，双方请一起升级。联机时双方各操作一位厨师。Local duo 为同屏键盘模式，第二位玩家需要键盘。

## 验证

[测试命令与预览生成](docs/level_integration.md#验证) · [NetLink 联调](docs/network/README.md#netlink-联调)
