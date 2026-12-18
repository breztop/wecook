# DELTA · v3 增量 13 件

> 只含这一轮动过的模型。其余件（盘、食材、菜品等）仍在全量包 `food_kit_v3` 里，
> 本包不重复提供。

## 1. 新增 10 件

| ID | 用途 | 尺寸 W×H×D | 面数 |
| --- | --- | --- | ---: |
| `PC_PATTY_RAW` | 生肉饼，煎锅内容物 | 0.117×0.017×0.114 | 1279 |
| `PC_PATTY_COOKED` | 熟肉饼，煎锅内容物 | 0.109×0.015×0.113 | 1280 |
| `PC_PATTY_BURNT` | 焦肉饼，煎锅内容物 | 0.105×0.013×0.105 | 1280 |
| `PC_SOUP_RAW` | 生汤面 + 浮料 | 0.376×0.184×0.376 | 5298 |
| `PC_SOUP_COOKED` | 熟汤面 + 浮料 | 0.376×0.180×0.376 | 6040 |
| `PC_SOUP_BURNT` | 焦汤面 + 浮料 | 0.376×0.130×0.376 | 5722 |
| `H_BURGER_BASE` | 半成品：面包底 + 肉饼 | 0.099×0.030×0.100 | 2140 |
| `H_BURGER_OPEN` | 半成品：加芝士生菜 | 0.099×0.070×0.100 | 3548 |
| `H_SOUP_PREP` | 半成品：一盘切好的汤料 | 0.300×0.079×0.300 | 3552 |
| `K_CRATE_LINER` | 备料箱通用内衬 | 0.356×0.243×0.356 | 1820 |

## 2. 替换 3 件（同名覆盖，别漏）

| ID | 改了什么 | 尺寸 W×H×D | 面数 |
| --- | --- | --- | ---: |
| `K_PAN` | 加空节点 K_PAN_content + contentSocket | 0.562×0.052×0.392 | 1072 |
| `K_POT` | 加空节点 K_POT_content + contentSocket | 0.576×0.299×0.454 | 3048 |
| `K_INGREDIENT_CRATE` | 实心块重做为空腔箱 + contents 挂点 + crate 口径 | 0.452×0.338×0.452 | 596 |

`K_PAN` / `K_POT` 只是多了挂点空节点，几何没动；`K_INGREDIENT_CRATE` 是
实心块改空腔，**必须换**，否则开盖仍是一块木头。

## 3. 怎么并进已有工程

```
1) models/*.glb 覆盖到工程的模型目录（13 个同名文件）
2) components.delta.json 按 id 覆盖 components.json 的同名条目，
   再把 prepIds 合并进去（新增 9 个 id）
3) 锅内内容物挂到 K_PAN_content / K_POT_content 节点下，
   位置用 contentSocket.loc（煎锅 z=0.010 / 汤锅 z=0.014）
4) 备料箱存货按 crate.floorZ 落位，总高不超过 crate.maxContentH
```

`first_kitchen.json` 一并给了：14 个站位 + 两道首批配方步骤 + 四条链，
用来核对这 13 件摆进厨房后是否对得上。它引用的盘/食材不在本包内。

## 4. 合计

`13 GLB / 13 .blend / 36675 面`，契约与全量包一致：格距 0.60 m、地面顶面 z=0、原点 bottom-center、glTF Y-up。
