class_name SaveFile
extends RefCounted
## One saved life on disk. The last two are kept: if the newest is damaged, the one before is used.
## Form: "JFW" + version, checksum, then the packed data. Only plain data is read, never objects.

const MARK := "JFWLIFE1"
## A second place that is safe at once (see PageShelf); it always holds the newest save, or nothing.
static var twin: RefCounted = null

static func shelve(path: String, text: String) -> void:
	if twin != null and not twin.put(path, text): twin.drop(path)      # no room: better nothing than something old

static func shelved(path: String) -> String: return "" if twin == null else twin.take(path)

## During play, yield between the expensive parts. Only the final step touches either
## live copy. These stages only read a snapshot, never the changing forest.
var _path: String
var _state: Dictionary
var _raw: PackedByteArray
var _body_bytes: PackedByteArray
var _page_bytes: PackedByteArray
var _raw_size: int
var _stage := 0
var done := false

func _init(path: String, snapshot: Dictionary) -> void:
	_path = path
	_state = snapshot

func step() -> bool:
	_stage += 1
	match _stage:
		1:
			_raw = var_to_bytes(_state)
			_raw_size = _raw.size()
			_state = {}
		2:
			_body_bytes = _raw.compress(FileAccess.COMPRESSION_ZSTD)
			_raw = PackedByteArray()
		3:
			if not _prepare():
				done = true
				return false
		4:
			done = true
			return _publish()
	return true

## Pausing, leaving and dying still finish the entire save immediately.
static func write(path: String, d: Dictionary) -> bool:
	var job := SaveFile.new(path, d)
	while not job.done:
		if not job.step(): return false
	return true

func _prepare() -> bool:
	if twin != null:
		# IndexedDB can still be reading the directory on the next frame.
		# Build the same file header in memory without exposing a .new entry.
		_page_bytes = MARK.to_ascii_buffer()
		_page_bytes.resize(12)
		_page_bytes.encode_u32(8, _raw_size)
		_page_bytes.append_array(_sum(_body_bytes))
		_page_bytes.append_array(_body_bytes)
		return not _whole(_page_bytes).is_empty()
	var f := FileAccess.open(_path + ".new", FileAccess.WRITE)
	if f == null: return false
	f.store_buffer(MARK.to_ascii_buffer())
	f.store_32(_raw_size)
	f.store_buffer(_sum(_body_bytes))
	f.store_buffer(_body_bytes)
	f.flush()
	var bad := f.get_error() != OK
	f.close()
	return not bad and not _body(_path + ".new").is_empty()

## Keep both filenames stable while the browser asynchronously copies its
## virtual filesystem. Never overwrite the fallback with a corrupt file.
static func _store_page_bytes(path: String, data: PackedByteArray) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null: return false
	var ok := f.store_buffer(data)
	f.close()
	return ok and FileAccess.get_file_as_bytes(path) == data

static func store_page(path: String, data: PackedByteArray, previous: PackedByteArray) -> bool:
	if not previous.is_empty() and not _store_page_bytes(path + ".old", previous): return false
	return _store_page_bytes(path, data)

func _publish() -> bool:
	if not _page_bytes.is_empty():
		if not store_page(_path, _page_bytes, _body(_path)): return false
		shelve(_path, Marshalls.raw_to_base64(_page_bytes))
		return true
	if not _body(_path).is_empty(): DirAccess.rename_absolute(_path, _path + ".old")
	if DirAccess.rename_absolute(_path + ".new", _path) != OK: return false
	return true

## {state: "ok" | "old" (the newest was damaged) | "broken" | "none", data}
static func read(path: String) -> Dictionary:
	var there := FileAccess.file_exists(path)
	var text := shelved(path)
	var d: Variant = null if text == "" else _open(_whole(Marshalls.base64_to_raw(text)))
	if d != null: return {"state": "ok", "data": d}
	d = _load(path)
	if d != null: return {"state": "ok", "data": d}
	d = _load(path + ".old")
	if d != null: return {"state": "old", "data": d}
	return {"state": "broken" if there else "none", "data": {}}

static func remove(path: String) -> void:
	if twin != null: twin.drop(path)
	for p: String in [path, path + ".old", path + ".new"]: if FileAccess.file_exists(p): DirAccess.remove_absolute(p)

static func _sum(b: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	if not b.is_empty(): h.update(b)
	return h.finish()

## The file without its head, or nothing if a single byte is wrong.
static func _body(path: String) -> PackedByteArray:
	if not FileAccess.file_exists(path): return []
	return _whole(FileAccess.get_file_as_bytes(path))

static func _whole(b: PackedByteArray) -> PackedByteArray:
	if b.size() < 45 or b.slice(0, 8).get_string_from_ascii() != MARK or b.slice(12, 44) != _sum(b.slice(44)): return []
	return b

static func _load(path: String) -> Variant: return _open(_body(path))

static func _open(b: PackedByteArray) -> Variant:
	if b.is_empty() or b.decode_u32(8) > 64000000: return null
	var d: Variant = bytes_to_var(b.slice(44).decompress(b.decode_u32(8), FileAccess.COMPRESSION_ZSTD))
	return d if d is Dictionary else null
