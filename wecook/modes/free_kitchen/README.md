# 自由厨房 · Free Kitchen

独立模块，初版基于 WeCook main `ce5e336964e3547bb9d020f36bbeac096a4df5f9`。本模块只接入本地玩法入口，不修改房间分发、现有关卡、食谱、插件、协议、网络和版本号。

已按 main `c52034a` 的独立模式目录接入，主页由本地模式登记器实例化，房间自动发现保持不变。

## 入口与合并边界

主项目仅需合并本目录（以及可选测试目录 `wecook/tests/free_kitchen/`）。Godot 根为 `wecook/`。独立运行：

```sh
godot --path wecook res://modes/free_kitchen/free_kitchen.tscn
godot --headless --path wecook --script res://tests/free_kitchen/flow.gd
```

外层模式入口可实例化此场景，并连接信号：

```gdscript
var free_kitchen = preload("res://modes/free_kitchen/free_kitchen.tscn").instantiate()
free_kitchen.back_requested.connect(_return_to_mode_menu)
free_kitchen.finished.connect(_read_local_session_summary)
free_kitchen.layout_saved.connect(_accept_local_layout_record)
free_kitchen.start({"preset": "fresh", "local_co_op": false, "editor": true})
add_child(free_kitchen)
```

- `start(config: Dictionary) -> bool` 可在 add_child 前后调用。配置 preset: fresh / bistro / seafood；可传入 `layout` 数组替代模板；editor 默认 true；local_co_op 可使用原生同屏双键位；touch 可模拟触屏。非法布局返回 false，不破坏当前模式。
- `back_requested`：外层负责退出、更换场景；`finished(result: Dictionary)` 仅在玩家主动离开时发出本地制作次数摘要。不是得分、关卡解锁或成就。
- `layout_saved(record: Dictionary)`：本机成功保存并读回才发出；没有实际网络调用，也没有任何云端成功状态。未来外层负责根据 private_sync 和 API 接入。监听者在退出时使用 queue_free，避免当场 free 信号源。
- 编辑器和游玩公用同一地面基础场景；编辑时暂停厨房、隐藏玩家。点击工作站选择，再点击空格移动；添加菜单选设备或食材、点击空格放置；支持旋转90°、删除、最多32步撤销/重做；进入试玩再返回编辑布局保留本次操作历史。设备/原料分组选择，进入摆放时以网格高亮标记可用位置。三个固定模板、自定义混合食材/设备均可。实际游玩重新实例化厨房，清除编辑/上局状态。
- 11×8 网格、1.18m 单格，预留入口；每一格最多一个工作站，非法类型、物料、坐标、重复ID、重叠或堵塞拒绝进入游玩。要求餐具架、出餐台、至少一道由现有设备和食材支持的完整食谱、各工作站有可达相邻格。
- 试玩菜谱列表复用既有原生菜品图标，每道显示当前制作计数。复用 21 道原生食谱（寿司/沙拉、西餐、海鲜），允许自定义组合引入可做的交集；复用原有角色、动作、厨房组件、加工规则和识别图标。无时间限制、无销售总分、无限餐具/基础供给、每道菜可重复交付。食物的烹饪/烧焦仍遵循原规则。菜谱面板暂停本地厨房。

## 本机保存与未来私有同步

`user://free_kitchen_layouts/<name>.json`，与战役存档分离。命名允许1–32个数字、英文、中文、短横线和下划线，拒绝路径分隔符及上级路径。可保存、加载、删除指定名字；临时文件写入完成后重命名；无后台网络。`version=2`，每份数据包含 random 128-bit layout_id、revision、content_hash (SHA-256 of canonical sorted JSON preset/stations/private_sync) 和 private_sync。首次保存 revision=1；相同内容重复保存不改变 ID/版本；修改后递增。最近草稿另存于 `user://free_kitchen_drafts/recent.json`，编辑成功即覆盖写入，进入模式自动恢复最近草稿（无效文件忽略），仅本地，不触发 layout_saved 或未来云同步。private_sync 默认 true，玩家可以关闭。当前仅记录未来授权偏好，不发送数据、不登录。后续云客户端需按 (layout_id,revision,content_hash) 实现私有数据幂等同步、冲突检测和明确删除/退出同步策略，不把本地路径或内部节点暴露给远程。服务器API由外部决定。

## 资源与QA

新增 3 个独立 TSCN + 6 个短职责脚本；没有新增GLB/纹理/音乐，所有厨房、角色、食材、家具、窗、植栽复用当前资源。字体补丁仅少量现有字体缺失中文字，来源 Noto Sans CJK SC Bold，遵循既有 `res://cookbook/cookbook_cjk_OFL.txt` 许可证及声明；其余字体复用项目原字体。未修改原始字体文件。

验证包含三个模板启动、真实工作站交互（包含取、切、煮/蒸/炸、装盘、出餐）、重复交付与30分钟模拟无超时、站点可达、同屏第二玩家、布局移动/旋转/新增/删除、占用/入口拒绝、命名安全、JSON保存读回、幂等修订、关闭私有同步和加载后的实机规则流程。头less测试直接将玩家定位到清晰的交互站点，不声称进行了完整人手流程或真实手机/联机测验。另行实际 Godot WebGL 渲染用于画面验收，不在源码包中放截图、Web构建或日志。
