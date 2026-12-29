extends RefCounted
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Layout = preload("res://modes/restaurant/building/layout.gd")
const Day = preload("res://modes/restaurant/rules/day.gd")
static var english: Translation
static var chinese: Translation


static func install(locale):
	if not english:
		english = Translation.new()
		english.locale = "en"
		for text in UI:
			english.add_message(text, UI[text])
		for key in Menu.MACHINES:
			if key in Menu.sources or Menu.MACHINES[key][0].to_utf8_buffer().size() == Menu.MACHINES[key][0].length(): continue
			english.add_message(Menu.MACHINES[key][0], NAMES.get("m_" + key, key.capitalize()))
		for i in Menu.Book.FAMILIES.size():
			english.add_message(Menu.Book.FAMILIES[i], Menu.Book.FAMILY_EN[i])
		for i in Layout.TITLES.size():
			english.add_message(Layout.TITLES[i], Layout.THEMES[i].capitalize())
		for i in 6:
			english.add_message(
				Layout.NAMES[i],
				["Corner", "Main Street", "Atrium", "Twin kitchens", "Garden", "Downtown"][i]
			)
		for key in Day.EVENTS:
			english.add_message(Day.EVENTS[key], PERKS[key])
		TranslationServer.add_translation(english)
		# Restaurant sources are Chinese. Register identity translations so
		# the project's English fallback cannot mix English into a Chinese UI.
		chinese = Translation.new()
		chinese.locale = "zh_CN"
		for key in english.get_message_list():
			chinese.add_message(key, key)
		TranslationServer.add_translation(chinese)
	TranslationServer.set_locale(locale)


const PERKS = {
	"rush": "Rush hour · 2 more guests, +$3 per meal",
	"oven": "Power up · 25% faster prep",
	"calm": "Comfort · 25% more patience",
	"tips": "Press · +$4 per meal, 10s less patience",
	"regular": "Loyalty · +$18 on first sale",
	"clean": "Cleaning · $5 per day, no spills",
	"credit": "Grant · receive $65 now"
}
const NAMES = {
	"raw": "Beef",
	"catch": "Fresh fish",
	"redfruit": "Tomato",
	"greenfruit": "Cucumber",
	"bulb": "Onion",
	"hen": "Chicken",
	"root": "Carrot",
	"link": "Sausage",
	"cap": "Mushroom",
	"tropical": "Pineapple",
	"shell": "Egg",
	"rashers": "Bacon",
	"plate": "Plate",
	"dirty": "Dirty plate",
	"medium_meat": "Medium",
	"well_meat": "Well done",
	"m_board": "Board",
	"m_cold": "Freezer",
	"m_return": "Return",
	"m_rack": "Plates",
	"m_grab": "Grabber",
	"m_combine": "Combiner",
	"m_portion": "Portioner",
	"m_pass": "Pass",
	"m_drink": "Juice",
	"m_grill": "Grill",
	"m_counter": "Counter",
	"m_sink": "Sink",
	"m_washer": "Washer"
}
const UI = {
	"起火 · 灭火": "Fire · Extinguish",
	"取%s放砧板，按住工作。": "Take %s to the board and hold Work.",
	"放入%s，留意加热进度。": "Load %s and watch the heat meter.",
	"面向%s按拿放装盘。": "Face %s and tap Use to plate.",
	"面向%s按拿放组合食材。": "Face %s and tap Use to combine.",
	"先将手中物品放到空桌，空手按住工作。": "Set the item on a counter, then hold Work.",
	"取%s，面向%s按拿放装盘。": "Take %s, then Use at %s to plate.",
	"取%s，面向%s按拿放组合。": "Take %s, then Use at %s to combine.",
	"取走%s，继续在%s处理。": "Take %s, then use %s.",
	"先放手中食材到空桌，再取所需配料组合装盘。": "Set the ingredient down, then collect the other part.",
	"取%s，按菜谱准备。": "Take %s and prepare it.",
	"先清洗脏盘，再装盘。": "Wash dirty plates before plating.",
	"取所需配料，按菜谱组合装盘。": "Collect and combine the ingredients from the recipe.",

	"地面污渍 · 按住工作清理": "Spill · Hold work to clean",
	"面向空地按拿放，按旋转调整方向。": "Face an empty tile and tap Use; Rotate changes direction.",
	"将料理送到已点餐的顾客面前。": "Deliver the dish to the guest who ordered it.",
	"取走做好的料理，送给顾客。": "Pick up the finished dish and serve it.",
	"对着砧板按住工作键切菜。": "Face the board and hold Work to chop.",
	"留意加热进度，食物熟了再取。": "Watch the cooking meter; collect when ready.",
	"将食材放到砧板，按住工作切菜。": "Place the ingredient on the board and hold Work.",
	"将食材放入对应厨具，留意加热进度。": "Load the correct appliance and watch the cooking meter.",
	"用拿放将食材组合到净盘上。": "Use to combine the ingredients on a clean plate.",
	"按菜谱组合食材，再继续加工。": "Combine the recipe ingredients, then continue cooking.",
	"面向花艺按拿放，面向空地再次按拿放。": "Use: pick up decoration, then place on empty tile.",
	"家具放好后，点击开始营业。": "Once furniture is placed, select Open.",
	"客人入座后，面向餐桌按拿放点餐。": "When a guest is seated, face the table and tap Use to take the order.",
	"拿生菜放砧板，按住工作切菜。": "Take lettuce, place it on the board, and hold Work to chop.",
	"拿净盘，面向切好的菜按拿放装盘。": "Take a clean plate, face the chopped lettuce and tap Use.",
	"将沙拉送到已点餐的顾客面前。": "Deliver the salad to the guest who ordered it.",
	"收走脏盘放水槽，按住工作清洗。": "Collect the dirty plate, place it in the sink and hold Work.",
	"厨房共用合作模式食谱与厨具，按菜谱步骤完成。": "Cook using the same recipes and stations as Co-op.",

	"餐厅总部   /   经营模式": "Headquarters / Modes",
	"长期经营继承奖励，限时和种子挑战从同一基础开店。": "Long-term inherits rewards. Timed and seeded runs start fairly.",
	"10日限时": "10-day timed",
	"20日限时": "20-day timed",
	"长期经营": "Long-term",
	"种子挑战": "Seeded run",
	"十二日经营": "12-day career",
	"限时经营结束": "Timed run complete",
	"种子挑战成功": "Seeded run complete",
	"选择明日经营策略": "Choose tomorrow's policy",
	"条件不足，请选择其他项目": "Requirements not met; choose another option.",
	"旺场 · 多接两人，每单 +3，耐心 -10秒": "Rush · +2 diners, +$3/order, patience -10s",
	"慢享 · 耐心 +25%，每单 -2": "Slow service · patience +25%, -$2/order",
	"强火 · 加工 +25%，晨间费用 $10": "Fuel · prep +25%, $10 morning fee",
	"采购 · 设备价格 -3，每单 -1": "Deal · equipment -$3, -$1/order",
	"精品 · 每单 +5，耐心 -15秒": "Premium · +$5/order, patience -15s",
	"保洁 · 全天无污渍，晨间费用 $8": "Cleaning · no spills, $8 morning fee",
	"固定外带窗口": "Fixed pickup counter",
	"外带窗口": "Pickup counter",
	"等待外带顾客": "Waiting for pickup",
	"外带已交付": "Takeaway handed over",
	"预约": "Booked",
	"面向工作台":"Face a work station", "移动家具":"Move furniture",
	"按住工作键灭火":"Hold Work to extinguish", "按住工作键":"Hold Work",
	"●   营业准备中    /    EST. 2026": "●   OPENING SOON    /    EST. 2026",
	"街 角 小 馆": "DINER CO-OP",
	"十二日经营    ·    十一大菜系": "12 days   ·   11 menus",
	"餐厅总部   /   继续经营": "Headquarters  /  Continue",
	"三日快玩   ·   单人": "Quick play   ·   Solo",
	"三日快玩   ·   双人同屏": "Quick play   ·   Local duo",
	"多人联机": "Multiplayer",
	"设置": "Settings",
	"关于": "About",
	"退出": "Quit",
	"返回": "Back",
	"游戏设置": "Settings",
	"总音量": "Master",
	"街道环境声": "Street ambience",
	"公网服务器   ·   IPv4 地址及可选端口": "Server · IPv4 and optional port",
	"按键设置": "Keyboard",
	"保存并返回": "Save and return",
	"恢复默认地址": "Default address",
	"三日联机": "Quick play",
	"1 人": "Solo",
	"2 人": "2 players",
	"3 人": "3 players",
	"4 人": "4 players",
	"公网房间": "Online",
	"局域网": "LAN",
	"五位房间号   ·   不填密码即公开": "5 characters · Leave PIN blank for public room",
	"房间号": "Room code",
	"可选数字密码": "Optional PIN",
	"房主地址": "Host IP",
	"端口": "Port",
	"创建房间": "Host game",
	"加入房间": "Join game",
	"刷新公开房间": "Public rooms",
	"正在获取房间…": "Loading rooms…",
	"无法连接服务器": "Cannot connect",
	"服务器暂时不可用，请检查网络和设置": "Server unavailable. Check settings.",
	"暂无公开房间": "No public rooms",
	"公开房间": "Public rooms",
	"等待队友": "Waiting for team",
	"正在连接": "Connecting",
	"取消": "Cancel",
	"设备商店": "Shop",
	"净盘 ×2": "Plates ×2",
	"采购 / 研究": "Market",
	"卖出目标": "Sell target",
	"升级目标": "Upgrade",
	"开始营业 ↵": "Open ↵",
	"WASD 移动\nE 拿放 / 点餐\n空格 洗盘\nShift 冲刺": "WASD Move\nE Interact\nSpace Work\nShift Dash",
	"P2  方向键\n/ 拿放   0 洗盘\n. 旋转": "P2 Arrows\n/ Use  0 Work\n. Turn",
	"面向家具旋转": "Face to turn",
	"Q 旋转家具": "Q Turn",
	"抓取过滤": "Filter",
	"复制目标": "Copy",
	"菜谱": "Recipes",
	"菜谱  Tab": "Recipes  Tab",
	"暂停": "Pause",
	"退出房间": "Leave",
	"准备开店": "Preparation",
	"收尾": "Closing",
	"暂停营业": "Paused",
	"三日挑战成功": "Three days complete",
	"信誉耗尽": "Out of reputation",
	"今日打烊": "Day complete",
	"十二日经营成功": "Twelve days complete",
	"继续": "Resume",
	"为餐厅选一项长期改变": "Choose a perk",
	"准备下一天": "Next day",
	"继续无限经营": "Play endless",
	"重新开局": "Restart",
	"等待房主操作": "Waiting for host",
	"返回主菜单": "Main menu",
	"餐厅总部   /   十二日经营": "Headquarters   /   12 days",
	"存档一": "Slot 1",
	"存档二": "Slot 2",
	"存档三": "Slot 3",
	"种子": "Seed",
	"随机种子": "Random",
	"复制开局码": "Copy code",
	"粘贴开局码": "Paste code",
	"已复制开局码": "Run code copied",
	"已载入开局码": "Run code loaded",
	"开局码无效或人数与房间不一致": "Invalid code or party size mismatch",
	"开局码含菜系、户型、装修、人数和玩法。": "Code includes menu, floor, decor, party and mode.",
	"选择菜系、户型、装修和人数。三人及以上同屏需额外手柄。":
	"Choose menu, floor, decor and party size. Extra local players need pads.",
	"新开分店": "Start",
	"自由练习": "Practice",
	"长局联机": "Online career",
	"继续经营   ·   每天开店前自动保存": "Continue · Autosaves during preparation",
	"联机": "Host",
	"覆盖并开店": "Replace and open",
	"返回餐厅": "Return",
	"留到明天": "Reserve",
	"取消保留": "Unreserve",
	"刷新 $5": "Reroll $5",
	"更换主题 $10": "Decor $10",
	"研究折扣 $15": "Discount $15",
	"返回设置": "Settings",
	"点击按键后输入新键，Esc 取消": "Select an action, then press a new key. Esc cancels.",
	"等待新按键…": "Press a key…",
	"单人": "Solo",
	"同屏双人": "Local duo",
	"同屏三人": "Local trio",
	"同屏四人": "Local four",
	"空手": "Empty",
	"拿放": "Use",
	"工作": "Work",
	"冲刺": "Dash",
	"旋转": "Turn",
	"升级需研究台；复制含材料费及15金币，面向目标操作。":
	"Research desk required. Copy costs parts plus $15.",
	"保留最后一件必要设备": "Keep the last essential appliance",
	"保留至少一件洗盘设备": "Keep at least one washing appliance",
	"研究完成": "Research complete",
	"已购买": "Purchased",
	"已回收": "Sold",
	"金币不足": "Insufficient funds",
	"请先购买研究台": "Purchase a research desk first",
	"折扣已达上限": "Discount limit reached",
	"研究需要 15 金币": "Research costs $15",
	"不过滤": "No filter",
	"保留至少一个可用座位": "Keep at least one usable seat",
	"抓取臂从背后取物并沿箭头投放，组合器等配料齐再输出。":
	"Grabbers pull from behind and place in front. Combiners wait for ingredients."
}
