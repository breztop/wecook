extends RefCounted

const COUNTER_FIELDS := [
	&"score", &"served", &"missed", &"unserved", &"streak", &"best_streak", &"clean_plates",
	&"dirty_plates", &"plates_washed", &"food_burned", &"food_discarded", &"late_deductions",
]
const SEAT_COUNT := 4

var elapsed: float
## The level clock, which can wait for the first delivery.
var shift_time: float
var phase: int
var counters: PackedInt32Array
var served_counts: PackedInt32Array
var positions: PackedVector3Array
var angles: PackedFloat32Array
## Uses -1 for a vacant seat, otherwise the held item including empty hands.
var hands: PackedInt32Array
var notices: PackedStringArray
var focus: PackedInt32Array
var station_progress: PackedFloat32Array
var station_items: PackedInt32Array
var station_working: PackedByteArray
var order_recipes: PackedInt32Array
var order_deadlines: PackedFloat32Array
