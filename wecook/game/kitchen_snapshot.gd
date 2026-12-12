extends RefCounted

const Frame := preload("res://kitchen/kitchen_frame.gd")
const FIELD_TYPES := [
	TYPE_FLOAT, TYPE_FLOAT, TYPE_INT, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT32_ARRAY,
	TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_INT32_ARRAY,
	TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_FLOAT32_ARRAY,
	TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_INT32_ARRAY,
	TYPE_PACKED_FLOAT32_ARRAY,
]


static func encode(frame: Frame) -> PackedByteArray:
	return var_to_bytes([
		frame.elapsed, frame.shift_time, frame.phase, frame.counters, frame.served_counts,
		frame.positions, frame.angles, frame.hands, frame.notices, frame.focus,
		frame.station_progress, frame.station_items, frame.station_working,
		frame.order_recipes, frame.order_deadlines,
	])


static func decode(bytes: PackedByteArray) -> Frame:
	if bytes.is_empty():
		return null
	var fields: Variant = bytes_to_var(bytes)
	if not fields is Array or fields.size() != FIELD_TYPES.size():
		return null
	for index in FIELD_TYPES.size():
		if typeof(fields[index]) != FIELD_TYPES[index]:
			return null

	var frame := Frame.new()
	frame.elapsed = fields[0]
	frame.shift_time = fields[1]
	frame.phase = fields[2]
	frame.counters = fields[3]
	frame.served_counts = fields[4]
	frame.positions = fields[5]
	frame.angles = fields[6]
	frame.hands = fields[7]
	frame.notices = fields[8]
	frame.focus = fields[9]
	frame.station_progress = fields[10]
	frame.station_items = fields[11]
	frame.station_working = fields[12]
	frame.order_recipes = fields[13]
	frame.order_deadlines = fields[14]
	return frame
