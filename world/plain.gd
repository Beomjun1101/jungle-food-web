class_name Plain
extends RefCounted
## A web page can draw and work less than an app: simpler light, no helper threads.

static func page() -> bool: return OS.has_feature("web")
static func light() -> bool: return RenderingServer.get_current_rendering_method() == "gl_compatibility"
