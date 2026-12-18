# wecook 局内 HUD

上传样稿按 1280×720 制作，移植到 [对局场景](../../../wecook/ui/gameplay_hud.tscn) 和[订单卡片](../../../wecook/ui/order_card.tscn)，复用游戏的 CanvasLayer。六个 SVG 位于 `res://ui/icons/`。原始效果图仅作设计参考。

Presenter 按当前关卡、模式和本机玩家生成数据。订单卡最多显示四张，最后八秒提示紧急，匹配手持物时高亮。双人模式各自显示持有物和交互提示。练习隐藏计分和订单进度。联机提示显示本机身份及连接延迟。
