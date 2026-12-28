class_name PageShelf
extends RefCounted
## The browser's own small store. It is written at once, while files on a web page reach the disk
## some seconds later: too late if the page is closed in between.

const NAME := "jungle-food-web:"
var _store: JavaScriptObject

func _init() -> void: _store = JavaScriptBridge.get_interface("jungleShelf")

func put(k: String, v: String) -> bool: return _store != null and _store.put(NAME + k, v) == true

func take(k: String) -> String:
	var v: Variant = _store.take(NAME + k) if _store != null else null
	return v if v is String else ""

func drop(k: String) -> void: if _store != null: _store.drop(NAME + k)
