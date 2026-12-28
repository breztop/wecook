# WeCook 2D UI 样式
所有普通页面共享 `wecook/assets/ui/moon_dock_theme.tres`，项目级主题同时覆盖动态生成的控件和弹窗。
- 主操作使用金色 Button；次级操作用 Paper；危险操作用 Berry；不常用入口用 Quiet。
- Ticket 是浅色信息卡；Chip 是深海绿色半透明状态牌；DialogPanel 是暖纸色模态面板。
- 保留原有 Lilita / Lato 中文回退和食材 SVG；开关、滑块、下拉箭头为小型共享 SVG。
- 订单超时使用珊瑚红，正常进度使用海绿色。保持触控区域和 safe rect 算法不变。
- 图鉴保留实体书纸面、字体与翻页设计，复用共享控件继承。自由厨房与挑战使用相同按钮、状态牌和面板。
- 样式资源不包含游戏状态、网络同步、模型、关卡逻辑。
- 中文字体沿用同一 Noto Sans CJK SC Bold，补齐当前 UI 翻译和星级符号；字体回退直接配置在共享主题。
