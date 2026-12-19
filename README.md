# wecook

两座海岛厨房，支持单人挑战、不限时练习、同屏双人和[公网、局域网双人](docs/network/README.md)。

## 启动

首次克隆后，在仓库根目录运行以下命令。

```sh
git lfs install --local
git lfs pull
git submodule update --init -- deps/netlink wecook/addons/bre_boot_splash
python3 scripts/sync_netlink.py
```

用 Godot 4.8 打开 [wecook/project.godot](wecook/project.godot)，等待导入完成后按 **F5**。

- **Play** 进入地图，点击岛屿或用左右键选关，再选 **Practice**、**Local duo** 或 **Play solo**。
- **Multiplayer** 进入公网大厅，输入五位房间号或点击公开房间加入。右上角 **LAN co-op** 可切换到局域网。
- **Settings** 切换简体中文和英文、调节音量、静音，展开 **Advanced** 可测试并保存服务器 IP。**About** 提供作者主页和 B 站入口。
- 在主页或地图按 **Enter** 开始单人挑战，按 **T** 进入练习。

[玩法与键位](docs/level_integration.md#操作与第一关流程示例) · [工程目录](docs/README.md#工作区目录) · [文档索引](docs/README.md) · [协作约定](AGENTS.md)

## Android

使用 Godot 4.8、rsync 和对应的 Android 模板，配置 Android SDK、JDK 和调试签名。
将 Godot WebRTC native 的完整 webrtc_native 目录放在 wecook/addons 下，或设置 WEBRTC_NATIVE 指向该目录。
本机默认从 ../netlink/addons/webrtc_native 同步。保留扩展描述文件、Linux 调试库、Android arm64 库及第三方许可。
执行 `bash scripts/export_android.sh`，生成 dist/wecook-0.1.3.apk 和同名 .sha256 文件。升级版本需同步工程设置与导出预设。

安卓每局结算时向设置中的服务器发送一次[对局摘要和联机交互日志](docs/network/README.md#客机交互排查)。上传失败不补传。

安卓单人、练习和联机使用放大的跟随镜头，同屏双人和桌面版保留全景。
横屏游玩时，在左下区域按住并拖动，摇杆会跟随手指移动，右侧 Use 交互或长按工作，Dash 冲刺，按住 Throw 瞄准后松开投掷。
联机时双方各操作一位厨师。Local duo 为同屏键盘模式，第二位玩家需要键盘。

## 验证

[测试命令与预览生成](docs/level_integration.md#验证) · [NetLink 联调](docs/network/README.md#netlink-联调)
