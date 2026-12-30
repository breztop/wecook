extends "res://tests/restaurant/lesson_service_flow.gd"
## Simplest lesson: move the existing decoration, chop and plate one basic
## salad, and serve exactly two guests on each of three days.
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")

func lesson_number()->int:return 1
func expected_customers()->Array:return [2,2,2]
func detail_dish()->String:return Menu.key(I.SALAD_DISH)
func decoration_target(_cell:Vector2i)->Vector2i:return Vector2i(-5,2)

func before_placement()->void:
	check(Tutorial.hint(r.s).contains("花艺"),"initial direction names the decoration")
	var controls:Array=game.ui._hud_shop.find_children("*","Button",true,false)
	check(controls.size()==1 and controls[0].text.contains("开始营业"),"starter prep only has open button")
	game.room.draw(r.s,0)
	check(is_instance_valid(game.room.opening_decor_guide) and game.room.opening_decor_guide.visible,"visible real flower target")
	var flower:=find_kind("decor")
	var cell:Vector2i=r.s.stations[flower].cell
	check(game.room.opening_decor_guide.position==Map.world(cell),"guide follows the actual furniture")
	# Cancelling in-place or moving a different object must not falsely
	# complete the flower exercise. The normal green preview handles pickup.
	check(r.arrange(0,flower,Vector2i.ZERO,false,positions).begins_with("面向"),"pick true decor")
	game.room.draw(r.s,0)
	check(not game.room.opening_decor_guide.visible and game.room.previews[0].visible,"held object uses regular placement preview")
	check(r.arrange(0,-1,cell,false,positions)=="已放置","cancel to original cell")
	check(not r.s.get("tutorial_placed",false),"same cell cancellation does not complete tutorial")
	var other:=find_kind("counter")
	var origin:Vector2i=r.s.stations[other].cell
	check(r.arrange(0,other,Vector2i.ZERO,false,positions).begins_with("面向"),"pick a non-decor object")
	check(r.arrange(0,-1,Vector2i(-4,-4),false,positions)=="已放置","actually move other object")
	check(not r.s.get("tutorial_placed",false),"other object not recognized as placement")
	check(r.arrange(0,other,Vector2i.ZERO,false,positions).begins_with("面向"),"pick other object again")
	check(r.arrange(0,-1,origin,false,positions)=="已放置","restore original aisle")
	game.room.draw(r.s,0)
	check(game.room.opening_decor_guide.visible,"guide returns after cancellation")
	var guide:Node3D=game.room.opening_decor_guide
	for repeat in 20: game.room.draw(r.s,0)
	check(is_same(guide,game.room.opening_decor_guide),"reuses same guide on repeated idle draws")
	await snap("before_placement")

func validate_layout()->void:
	check(r.s.stations[find_kind("decor")].cell==Vector2i(-5,2),"real placement to a different cell")
	check(r.s.get("tutorial_placed",false),"actual flower placement completes guidance")
	game.room.draw(r.s,0)
	check(not game.room.opening_decor_guide.visible,"no guide once placed or in service")
	check(is_equal_approx(Rules.Day.interval(r.s),[30.0,24.0,18.0][r.s.day-1]),"two guests with gradually closer arrival spacing")
	check(r.s.stations.filter(func(m):return m.kind=="table").size()==2,"just two tables")
	check(r.s.stations.filter(func(m):return m.kind=="board").size()==1,"single starter board")
	check(Rules.Day.arrival_menu(r.s)==[Menu.key(I.SALAD_DISH)],"one dish only")

func validate_totals()->void:
	check(handoffs==6,"each of six starter dishes can be handed off")
	check(r.s.rep>=3,"starter successful service")
func meal(g:Dictionary,render_order:bool)->bool:
	var prep:=find_kind("counter")
	var food:=[use_kind("lettuce"),use_kind("board"),work_kind("board",Menu.rules(r.s.family).chop_time),use_kind("rack"),use_kind("board"),action("use",prep)]
	if not execute(food,[action("order",g.table)] if g.state=="order" else []):return false
	check(r.s.stations[prep].item==g.dish,"actual shared lettuce salad")
	check(Tutorial.Opening.step(r.s).target==prep,"beginner guidance follows actual staged plate, not cook role")
	handoffs+=1
	if not execute([action("walk",find_kind("board"))],[action("use",prep)]):return false
	check(r.s.hands[1]==g.dish,"partner receives plated salad")
	check(Tutorial.Opening.step(r.s).target==g.table,"guide follows actual waiting table after handoff")
	if render_order:await snap("salad")
	return execute([],[action("serve",g.table)])
