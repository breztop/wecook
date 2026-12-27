# WeCook 素材入口

工程原始资产保存在 `wecook/assets/`，GLB 用 Git LFS，TSCN 组合与Shader可独立编辑。2026-12-27 1f9e4ea的仓库共有762个GLB；它们包含未使用的备用资产，不能按资产数量推断游戏菜谱。

## 素材查询

| 类别 | GLB数 | 目录 |
|---|---:|---|
| 食材状态 | 283 | ingredients/ |
| 菜品及部件 | 235 | dishes/ |
| 厨具 | 48 | equipment/ |
| 半成品/锅内 | 9 | food/ |
| 家具 | 16 | furniture/ |
| 关卡场景 | 21 | scenes/ |
| 拼装模块 | 18 | modules/ |
| 选关模型 | 88 | map/ |
| 原创通用 | 8 | original/ |
| 饮料库 | 36 | cafe/ |

按旧ID可查 [models.json](../../wecook/assets/models.json)；实际运行显示以 [KitchenItemView](../../wecook/kitchen/world/kitchen_item_view.gd) 为准。 [食材、菜品、厨具CSV](../data/README.md)、[历史技术元数据](food_model_metadata.json)、[旧素材示例归档（Git历史）](https://github.com/breztop/wecook/tree/cf023f6a40567fbbcd0a87ed5f4d024c08e96b38/docs/assets/food)、[选关地图资料](map/docs/README.md) 作为查询入口。旧上游数量、尺寸和面数不是当前所有模型的真实值。

旧素材包中的完整组件记录（558个ID、挂点、尺寸、模型参数、材质、坐标约定）已无损合并为上述紧凑JSON，每个模型一行。模型检查脚本由同一文件获取ID。重复的catalog、旧食谱索引、独立演示工程及299个TRES不再纳入当前主仓。需要原始来源时从Git历史读取；正式工程始终以 `wecook/` 为准。

## 海鲜与饮料

海鲜V3（3a44128）统一活/净龙虾、切/熟螃蟹几何，装盘加明确盘沿及装饰，保留切块。纯美术引用，不改食谱。

饮料V4（1f9e4ea）在 `assets/cafe/` 提供21款成品、6台设备、加工状态和4套门店组件，114运行资源合计6.33MB（36GLB、71TSCN、Shader等）。复用杯型、液体、配料；尚未注册正式玩法、食谱、工位或关卡。设备优化保持零件与锚点，部分纯色模型删除未用UV并精确去重。原始编辑源与旧版本保留于独立美术备份，不加入运行工程。

## 第一关海港鱼市

第1关 `levels/level_01/art/` 的市场和港口分层独立，通用工位、食材和盘子复用现有GLB与TSCN。任何关卡小船、浮标等装饰应封装可复用场景，避免把装饰与游戏规则硬编码在一起。

## 模型维护

- 复杂模型使用GLB，重复部件、装饰和菜品组合优先TSCN；材质与液体/蒸汽Shader共用。修改模型必须保留动作枢轴、独立碰撞和物品挂点。
- 先检查现有资源，避免重复LFS；只提交最终运行文件和必要UID，不上传截图、Blender历史及缓存。
- [关卡模型和联机接入](../level_integration.md#模型和联机接入)；[模型验收记录](model_updates.md)；[HUD](hud/README.md)。
