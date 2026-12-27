# 选关模型参考

88 件早期选关资产已进入 `wecook/assets/map/`。该包只含非地形资产，地形、道路、水域和桥梁规则由当前游戏的六角网格和关卡代码负责。

- [地图模型CSV](../../../data/wecook_map_models.csv)：实际GLB字节、存储三角面、Godot导入尺寸和材质，旧设计占格/贴地/接点另列。旧样例散布和schema不再作为当前工程输入，已从主树移除。
- [当前地图设计与代码入口](../../../map_art_plan.md)，[世界地图和进度](../../../level_integration.md#世界地图与进度)。

旧版模型制作方案、骨架参考、Godot 4.7样例接入和原交付记录分别见 [方案](https://github.com/breztop/wecook/blob/1f9e4ea9e9c331f163037257dcc798b7883b73f6/docs/assets/map/docs/PLAN.md)、[骨架参考](https://github.com/breztop/wecook/blob/1f9e4ea9e9c331f163037257dcc798b7883b73f6/docs/assets/map/docs/REF_SKELETON_W1.md)、[旧接入](https://github.com/breztop/wecook/blob/1f9e4ea9e9c331f163037257dcc798b7883b73f6/docs/assets/map/docs/GODOT.md)、[旧交付说明](https://github.com/breztop/wecook/blob/1f9e4ea9e9c331f163037257dcc798b7883b73f6/docs/assets/map/docs/README.md)。当前工程的尺度与功能以真实代码为准。
