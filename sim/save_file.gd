class_name SaveFile
extends RefCounted
## One saved life on disk. The last two are kept: if the newest is damaged, the one before is used.
## Form: "JFW" + version, checksum, then the packed data. Only plain data is read, never objects.

const MARK := "JFWLIFE1"

static func write(path: String, d: Dictionary) -> bool:
	var raw := var_to_bytes(d)
	var body := raw.compress(FileAccess.COMPRESSION_ZSTD)
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null: return false
	f.store_buffer(MARK.to_ascii_buffer())
	f.store_32(raw.size())
	f.store_buffer(_sum(body))
	f.store_buffer(body)
	f.flush()
	var bad := f.get_error() != OK
	f.close()
	if bad or _body(path + ".new").is_empty(): return false
	if not _body(path).is_empty(): DirAccess.rename_absolute(path, path + ".old")
	return DirAccess.rename_absolute(path + ".new", path) == OK

## {state: "ok" | "old" (the newest was damaged) | "broken" | "none", data}
static func read(path: String) -> Dictionary:
	var there := FileAccess.file_exists(path)
	var d: Variant = _load(path)
	if d != null: return {"state": "ok", "data": d}
	d = _load(path + ".old")
	if d != null: return {"state": "old", "data": d}
	return {"state": "broken" if there else "none", "data": {}}

static func remove(path: String) -> void:
	for p: String in [path, path + ".old", path + ".new"]: if FileAccess.file_exists(p): DirAccess.remove_absolute(p)

static func _sum(b: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	if not b.is_empty(): h.update(b)
	return h.finish()

## The file without its head, or nothing if a single byte is wrong.
static func _body(path: String) -> PackedByteArray:
	if not FileAccess.file_exists(path): return []
	var b := FileAccess.get_file_as_bytes(path)
	if b.size() < 45 or b.slice(0, 8).get_string_from_ascii() != MARK or b.slice(12, 44) != _sum(b.slice(44)): return []
	return b

static func _load(path: String) -> Variant:
	var b := _body(path)
	if b.is_empty() or b.decode_u32(8) > 64000000: return null
	var d: Variant = bytes_to_var(b.slice(44).decompress(b.decode_u32(8), FileAccess.COMPRESSION_ZSTD))
	return d if d is Dictionary else null
