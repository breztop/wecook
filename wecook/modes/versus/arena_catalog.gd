extends RefCounted
## Stable arena order, scene, local entry and registered room mode.
## Room mode IDs are existing switch-proposal strings, never network paths.
const NAMES := ["Sashimi Duel", "Kitchen Clash", "Canal Heat Race","Fry Combo Race","Bao Steam Race","Pizza Oven Race","Seafood Steam Race","Burger Race", "Pasta Race", "Burrito Relay Race"]
const BRIEFS := ["Separate kitchens · Short service route", "Shared kitchens · Carry crates", "Two sushi dishes · Heat and wash","Two fryers · Three fried dishes","Two proof racks · Two steamed buns","Two ovens · Return trays and wash plates","Catch, rinse and steam two seafood dishes","Two pans · Three burgers · Wash plates", "Two pots · Three pasta dishes · Wash plates", "Two prep wings · Three burritos · Wash plates"]
const MODES := [&"versus", &"versus_shared", &"versus_heat",&"versus_fry",&"versus_bao",&"versus_pizza",&"versus_seafood",&"versus_burger", &"versus_pasta", &"versus_wrap"]
const SCENES := [
	"res://modes/versus/levels/sashimi_arena/kitchen.tscn",
	"res://modes/versus/levels/shared_arena/kitchen.tscn",
	"res://modes/versus/levels/heat_arena/kitchen.tscn",
	"res://modes/versus/levels/fry_arena/kitchen.tscn",
	"res://modes/versus/levels/bao_arena/kitchen.tscn",
	"res://modes/versus/levels/pizza_arena/kitchen.tscn",
	"res://modes/versus/levels/seafood_arena/kitchen.tscn",
	"res://modes/versus/levels/burger_arena/kitchen.tscn",
	"res://modes/versus/levels/pasta_arena/kitchen.tscn",
	"res://modes/versus/levels/wrap_arena/kitchen.tscn",
]
const LOCAL_SCENES := [
	"res://modes/local_duel/local_duel_split.tscn",
	"res://modes/versus/levels/shared_arena/local_match.tscn",
	"res://modes/versus/levels/heat_arena/local_match.tscn",
	"res://modes/versus/levels/fry_arena/local_match.tscn",
	"res://modes/versus/levels/bao_arena/local_match.tscn",
	"res://modes/versus/levels/pizza_arena/local_match.tscn",
	"res://modes/versus/levels/seafood_arena/local_match.tscn",
	"res://modes/versus/levels/burger_arena/local_match.tscn",
	"res://modes/versus/levels/pasta_arena/local_match.tscn",
	"res://modes/versus/levels/wrap_arena/local_match.tscn",
]
const SOURCES := [
	"res://levels/level_01/level_01.tres",
	"res://levels/level_01/level_01.tres",
	"res://modes/versus/levels/heat_arena/rules.tres",
	"res://modes/versus/levels/fry_arena/rules.tres",
	"res://modes/versus/levels/bao_arena/rules.tres",
	"res://modes/versus/levels/pizza_arena/rules.tres",
	"res://modes/versus/levels/seafood_arena/rules.tres",
	"res://modes/versus/levels/burger_arena/rules.tres",
	"res://modes/versus/levels/pasta_arena/rules.tres",
	"res://modes/versus/levels/wrap_arena/rules.tres",
]

static func valid(index:int)->bool:
	return index in range(NAMES.size())
