extends Node
## Talks to the portfolio page on the web build. Uses get_interface rather than
## JavaScriptBridge.eval, which the site's strict CSP would block.

## The portfolio saves its language under this localStorage key ("en" or "pt").
const LANG_KEY := "lang"


func is_web() -> bool:
	return OS.has_feature("web")


func site_language() -> String:
	if not is_web():
		return ""
	var storage = JavaScriptBridge.get_interface("localStorage")
	if storage == null:
		return ""
	var v = storage.getItem(LANG_KEY)
	return str(v) if v != null else ""


func prefers_reduced_motion() -> bool:
	if not is_web():
		return false
	var w = JavaScriptBridge.get_interface("window")
	if w == null:
		return false
	var mq = w.matchMedia("(prefers-reduced-motion: reduce)")
	return mq != null and bool(mq.matches)


func set_site_language(code: String) -> void:
	if not is_web():
		return
	var storage = JavaScriptBridge.get_interface("localStorage")
	if storage != null:
		storage.setItem(LANG_KEY, code)


## On the web a game can't close its tab, so Exit returns to the portfolio.
func exit_game() -> void:
	if is_web():
		JavaScriptBridge.get_interface("location").assign("/")
	else:
		get_tree().quit()
