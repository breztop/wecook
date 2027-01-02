# 测试组织与简化

测试按共享实际入口、完整规则流程、真实输入/联机、视觉和故障专项分层。重复启动游戏、选关、导航、布局网格遍历应以同一个参数化驱动执行，不复制一份新脚本；不同菜谱、加工时钟、物件碰撞、跨端同步等独有断言保留。不要为了行数删除真实覆盖或把所有测试改为假状态。

## 上菜模式公共测试入口

- `godot --headless --path wecook --script tests/restaurant/course_entry.gd`：实际地图、每课稳定ID、导航、停车、预览、开局、营业、返回。默认全12课，`-- --chapter=11` 选择一课；真实图形环境下另加 `--capture=/absolute/path`（先创建目录）。
- `godot --headless --path wecook --script tests/restaurant/course_route_audit.gd`：七类布局旧/新预期路线，完整设备占格、双向镜像与可达性，统一实际BFS，保留所有106个原断言。不要把路线测量等同于自动缩短刻意游戏动线。
- `python3 scripts/test_restaurant.py --players 2 --chapter 10 --cook --hud`：正常真实双端LAN，经正式地图进入第10课，个人设置和缩放隔离、完成一道卷饼/洗盘、双方收入与餐盘一致、返旗。其余已有课程同一命令选章，保留对应独立料理测试。

新增课程时更新 course_entry.gd 中独立的期望值、真实地图驾驶路线和联机菜谱入口；不要再为一个相同入口新建整份脚本。历史版本发布说明中的旧脚本名属于当时版本，可由Git获取。

## 本次清理

10个入口脚本514行→1个99行；7个路线脚本337行→1个199行。17个旧GD→2个，净减553行，移除16个对应UID，不计为源码。Python实际驱动+1行，测试源码总净减552。完整开发线427→412个GD、44,010→43,457行（不计UID），公开375→360个。原17个脚本274项均0失败，共享入口171项、路线106项共277/0，真实独立公开与完整开发均通过。Python第10课键入 --cook --hud 实际两端1菜4净盘13收入，返旗与跨竞技均通过。游戏运行代码和版本不变。

第11课新增用共用入口测试和原油炸营业测试：`godot --headless --path wecook --script tests/restaurant/fries_service_flow.gd -- --chapter=11`、`python3 scripts/test_restaurant.py --players 2 --chapter 11 --cook --hud`。不增加独立同类测试脚本；原第3课无参数继续运行。

第12课复用原海鲜营业、单人及多人实测入口：`godot --headless --path wecook --script tests/restaurant/seafood_service_flow.gd -- --soup`、`godot --headless --path wecook --script tests/restaurant/seafood_solo_flow.gd -- --soup`、`python3 scripts/test_restaurant.py --players 2 --chapter 12 --cook --hud`。
