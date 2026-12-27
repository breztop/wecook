# WebRTC 路径统计与移除方法

0.4.10 发布时使用了本机编译的 WebRTC 原生插件。它通过 `get_selected_route()` 返回当前 ICE 候选对的路径类型，供日志区分直连和 TURN 中继。该接口只读取连接状态，不改变选路、协议或服务器配置。

官方插件可以直接使用。客户端会检查接口是否存在，缺少接口时记录 `unknown`，开局同步、输入拒收和位置校正统计照常工作。分析脚本仍能解读已发布版本的报告。无需重新编译 Godot 或导出模板。

## 本机文件

- `scripts/webrtc_route.patch` 和 `scripts/build_webrtc_route.sh` 仅保存在原构建机，由该仓库的 `.git/info/exclude` 忽略。新克隆的仓库不需要这两个文件。
- `build/webrtc-route/` 保存定制动态库，`build/webrtc-native-9cf2e59c800f39a8327851592630c312b342f5fb/` 是可选的编译工作目录。编辑器实际加载 `wecook/addons/webrtc_native/lib/` 下的库。
- 标准打包脚本从 `WEBRTC_NATIVE` 或默认的 `../netlink/addons/webrtc_native` 同步完整插件。若来源目录不存在，脚本会沿用项目中的插件。保留定制库时，可将其覆盖到一份单独的完整插件副本，再将 `WEBRTC_NATIVE` 指向该副本。

## 恢复官方插件

1. 关闭编辑器和游戏。确认下列来源目录包含官方插件及所需平台的动态库，在项目根目录执行。

   ```sh
   unset WEBRTC_NATIVE
   rsync -ac ../netlink/addons/webrtc_native/ wecook/addons/webrtc_native/
   ```

2. 重新运行 `python3 scripts/test_lan.py --online --touch`，确认双方通过测试。官方插件的公网日志中 `route` 为 `unknown`。需要新安装包时运行 `./dist/upload.sh --build-only`。本地替换不会改变已经发布的包。
3. 确认不再需要定制库后，可删除上面列出的本机补丁、构建脚本、定制库备份和专用编译目录，再移除 `.git/info/exclude` 中对应的两行。保留项目使用的完整官方插件。
