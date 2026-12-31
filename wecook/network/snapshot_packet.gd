extends RefCounted
## Shared bounded compressed packet transport for dynamic kitchen snapshots.
## Domain validators inspect fields before applying state; no objects are decoded.

static func encode(fields: Array) -> PackedByteArray:
	return var_to_bytes(fields).compress(FileAccess.COMPRESSION_DEFLATE)


static func decode(data: PackedByteArray, wire_limit: int, decoded_limit: int, fields: int) -> Array:
	if data.is_empty() or data.size() > wire_limit:
		return []
	var bytes := data.decompress_dynamic(decoded_limit, FileAccess.COMPRESSION_DEFLATE)
	if bytes.is_empty():
		return []
	var packet = bytes_to_var(bytes)
	return packet if packet is Array and packet.size() == fields else []
