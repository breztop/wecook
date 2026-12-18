# 交付包索引 INDEX

> wecook 已合并原交付包。139 关的主题与菜品统一从[关卡映射](../../../../wecook/assets/scenes/themes/reference.json)读取。以下目录说明保留上游工程背景，当前路径见[素材概览](../../README.md)。

> 《胡闹厨房》物品库 **v3**：558 个 GLB + 558 个同名 .blend，不含角色。
> 校验 10,463 项通过 / 0 失败；全部 `DRACO = 0`，引擎可直接读。
> 只含模型：引擎侧样例工程不进包。

## 0. 两个包，别混

| 包 | 内容 | 二进制 |
| --- | --- | --- |
| `dist/food/` = `food_kit_v3` | 558 GLB + 558 .blend + meta + docs（本文件描述的就是它） | 有，约 70 MB |
| `dist/food_project/` = `food_project_v1` | Godot 4.7 工程 + 299 个 `.tres` + `gen_res.py` + 口径数据 + docs | **无**，2.9 MB 纯文本 |

工程包不带模型：资源库只引用「模型名词」，名词→文件的映射在
`godot/scripts/res/kit_models.gd` 的 `DIR` 一行。入口见 `START_HERE.md`。
（若你只拿到资产包，那包内没有工程包，§1 往后说的都是本包。）

## 1. 包内结构

```
food_kit_v3/
  models/          558 个 GLB，一层平铺，文件名 = 组件 ID
  source/blend/    558 个 .blend，与 models/ 同名，可直接改模
  meta/
    components.json  逐件技术参数：尺寸/包围盒/材质/关节/节点/内容物挂点
    catalog.json     逐件索引：558 条，中英文名 + 说明 + 交叉引用
    layouts.json     3 套可拼装厨房：模块/工作站/家具/订单
    first_kitchen.json  首间厨房验收场：布局 + 首批配方步骤 + 三态链
    schema.json      components 字段注释
  docs/            本文件与下列 10 份说明
```

## 2. 文档导航

| 文档 | 回答什么问题 |
| --- | --- |
| **`INDEX.md`** | 包内有什么、从哪开始（本文件） |
| **`CATALOG.md`** | **每一件物品是什么**：558 个 GLB 逐件名/尺寸/面数/用途 |
| **`WORKLOG.md`** | 这一版做了什么：新增、重做、修复、边界 |
| `README.md` | 怎么接进引擎：坐标系、尺度契约、构建链、覆盖率 |
| `DISH_KIT.md` | 菜品：5 种容器、19 种摆位、173 件逐件表 |
| `PREP_KIT.md` | 锅内三态 + 可拿取半成品 9 件：挂点、链条、怎么接 |
| `SCENE_KIT.md` | 主题 21 + 机关 19：节点、关节轴、平铺接缝 |
| `MOD_KIT.md` | 场景模块 21 件：落格约定、三槽材质、拼装器 |
| `FUR_KIT.md` | 家具 13 件：尺寸、占地、摆放规则 |
| `CONT_KIT.md` | 空碗/杯/托盘/脏盘 4 件容器 + 备料箱内衬 |

机读入口优先用 `meta/catalog.json`：一条记录对应一个 GLB，字段说明见
`CATALOG.md` 第 12 节。

## 3. 558 件怎么分

| 类别 | 件数 | 面数 | 查哪里 |
| --- | ---: | ---: | --- |
| 食材 `F_*` | 276（69 × 4 态） | 918,473 | `CATALOG.md` §2 |
| 成品菜 `D_*` | 173（108 + 12 补缺 + 53 变体） | 399,413 | `CATALOG.md` §3 / `DISH_KIT.md` |
| 厨具与容器 `K_*` | 26（21 工作站 + 4 容器 + 备料箱内衬） | 39,400 | `CATALOG.md` §4 / `CONT_KIT.md` |
| 锅内状态与半成品 `PC_/H_*` | 9（6 锅内 + 3 半成品） | 30,139 | `CATALOG.md` §5 / `PREP_KIT.md` |
| 关卡主题 `S_*` | 21 | 34,252 | `CATALOG.md` §6 / `SCENE_KIT.md` |
| 机关 `M_*` | 19 | 17,190 | `CATALOG.md` §7 / `SCENE_KIT.md` |
| 场景模块 `T_/W_/C_/P_*` | 21 | 1,996 | `CATALOG.md` §8 / `MOD_KIT.md` |
| 家具 `FU_*` | 13 | 5,500 | `CATALOG.md` §9 / `FUR_KIT.md` |
| **合计** | **558** | **1,446,363** | |

另有 **139 关**关卡数据与 **3 套**厨房布局，不是 GLB，在 `meta/` 里。
每个 GLB 都有一份同名 `.blend`（`source/blend/`），总共 558 个。

## 4. 30 秒接入

1. 读 `meta/catalog.json`，按 `kind` 过滤出需要的件。
2. `models/<id>.glb` 直接导入；不要解压，没有 Draco。
   要改模就打开 `source/blend/<id>.blend`，改完重新导出同名 GLB。
3. 轴向 Y 上，原点在**底面中心**，`bbox[0].y = 0`，放到地面即落地。
4. 格距 `0.6 m`；厨具台面高 `0.39 m`；食材落位 `0.425 m`（见 `meta/components.json` 的 `contract`）。
   家具台面按各自模型实测：`FU_COUNTER` 是 `0.36 m`，别混用。
5. 带关节的件（厨具/机关）按 `joints[].pivot / axis / range` 做 AnimationPlayer。
6. 菜品用 `_container` / `_content` 两个子节点；换容器不用重建内容。
7. 锅里的内容物挂 `contentSocket.node`（`K_PAN_content` / `K_POT_content`），
   跟着锅的变换走，不用每帧同步世界坐标。

## 5. 不在包里

| 项 | 状态 |
| --- | --- |
| 角色 / 厨师 / NPC | 不做（45 件，范围外） |
| 订单流程 / 出餐判定 / 客人 AI | 引擎侧 |
| `S_PECKENING` 专属主题 | 未建，复用 `S_FAIRGROUND` |
| 盘堆的堆叠网格 | 不做；`K_PLATE` 仍是单片，堆叠在引擎里实例化 |
| 杯盖 / 吸管 | 未建，随饮料玩法补 |
| 逐关完整布局 | 只给 3 套样例 |

逐项边界与原因见 `WORKLOG.md` 第 9 节。
