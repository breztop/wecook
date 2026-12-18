extends Resource
class_name KitProcess
## 工序：切 / 煮 / 煎 / 炸 / 烤 / 搅拌 / 蒸 / 串烤 / 篝火烤 / 喷火烤 / 倒杯 / 装盘。
##
## 数据源 projects/food/src/food_index.json（processes[]），12 条。
## 这里只有玩法口径（要什么工具、处理什么、卡在哪），实现留在厨具与机关资源里。

@export var id: String = ""
@export var cn: String = ""
@export var en: String = ""
## 需要哪些工具（人话，用于提示）
@export var tools: String = ""
## 能处理什么（人话，用于提示）
@export var target: String = ""
## 已知的坑，例如「碗要取出才能用」
@export var note: String = ""
