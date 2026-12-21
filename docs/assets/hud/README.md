# wecook 局内 HUD

上传样稿按 1280×720 制作，移植到 [对局场景](../../../wecook/ui/gameplay_hud.tscn) 和[订单卡片](../../../wecook/ui/order_card.tscn)，复用游戏的 CanvasLayer。原稿中的六个 SVG 和新增图标位于 `res://assets/ui/icons/`。原始效果图仅作设计参考。

Presenter 按当前关卡、模式和本机玩家生成数据。订单卡最多显示四张，最后八秒提示紧急，匹配手持物时高亮。双人模式各自显示持有物和交互提示。练习隐藏计分和订单进度。联机提示显示本机身份及连接延迟。

厨房相机覆盖整个视口。四张订单卡片沿左上方横排，右上角显示关卡、暂停按钮及联机状态。左下角显示得分和星级，右下角显示时间。底部中间为单人操作与教学提示或两名玩家的独立提示。暂停菜单列出目标、餐具、连续交付和键位。

主页、选关、大厅和局内弹窗共用 `moon_dock_theme.tres`。标题字体 Lilita One 与正文字体 Lato Black 随项目分发，许可见 [Lilita One](../../../wecook/assets/ui/fonts/Lilita-OFL.txt) 和 [Lato](../../../wecook/assets/ui/fonts/Lato-OFL.txt)。
