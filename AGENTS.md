# WeCook 工作区协作约定

## 工程边界

- 从根 [README](README.md) 确认目录和运行命令。Godot 项目根目录为 `wecook/`，所有 `res://` 路径都从这里解析。
- 项目说明、参考表格和模型验收资料放在 `docs/`，原始交付包放在 `backup/`，构建输出放在 `build/`。
- 规则、菜谱和计分在 `wecook/kitchen/rules/`，3D 交互在 `wecook/kitchen/world/`，关卡配置在 `wecook/levels/`。页面切换由 `wecook/game/` 管理，UI 使用 `wecook/ui/` 中整理好的显示数据。

## 资源维护

- 移动场景、资源或脚本时，同时检查 `project.godot`、场景与资源外部引用、脚本预加载和测试引用。资源已有 `.uid` 时随文件一起移动。
- `wecook/assets/` 中的 GLB 沿用素材 ID 作为文件名。关卡与素材的参考映射放在 `wecook/assets/scenes/themes/reference.json`。入库前确认 `git check-attr filter -- <GLB 路径>` 显示 `lfs`。Godot 缓存和自动生成的 `*.glb.import` 由 Git 忽略。
- 更新模型时在 [素材资料](docs/README.md#素材资料) 记录来源和替换项。源文件、元数据及预览图放在工程外层。角色和工位接入时参考[关卡接入指南](docs/level_integration.md#模型和联机接入)的锚点与碰撞约定。

## NetLink 联调

- 插件源码位于 `deps/netlink/addons/netlink/`。运行 `python3 scripts/sync_netlink.py` 将当前源码同步到 `wecook/addons/netlink/`，生成目录由 Git 忽略。
- 用 NetLink 自带的测试验证插件改动，同时运行相关的 WeCook 流程测试。交付依赖更新时，先将插件提交推送到可供团队拉取的远端，再更新 WeCook 的子模块指针。

## 验证与交付

- 调整目录、场景或规则后，按 README 运行规则与关卡流程测试。资源路径或 GLB 有变动时，额外验证 Godot 导入和主页启动。
- 对外层目录的调整，同步更新文档索引和受影响的相对链接。交付时说明验证结果及环境限制。
