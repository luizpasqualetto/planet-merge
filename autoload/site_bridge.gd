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


var _told_ready := false


## Tells the web page's loading screen (web/shell.html) that the first screen
## has drawn, so it can fade out onto it. Only the first call does anything.
func game_ready() -> void:
	if _told_ready or not is_web():
		return
	_told_ready = true
	var w = JavaScriptBridge.get_interface("window")
	if w != null and w.planetMergeReady != null:
		w.planetMergeReady()


## The portfolio. While the game is served from another host (GitHub Pages or
## a subdomain), "Back to site" must name it in full; on the portfolio's own
## host "/" is enough.
const SITE_HOST := "pasqualetto.tech"
const SITE_URL := "https://pasqualetto.tech/"


## On the web a game can't close its tab, so Exit returns to the portfolio.
func exit_game() -> void:
	if is_web():
		var location = JavaScriptBridge.get_interface("location")
		location.assign(site_url(str(location.hostname)))
	else:
		get_tree().quit()


func site_url(host: String) -> String:
	return "/" if host == SITE_HOST or host == "www." + SITE_HOST else SITE_URL


## iPhones only open the on-screen keyboard when a text field gets focus inside
## the visitor's own tap, and Godot reacts to taps a frame later, so its own
## text boxes never get a keyboard there. On touch screens a real HTML <input>
## sits over the name box instead (see HtmlTextInput).
func wants_html_input() -> bool:
	return is_web() and DisplayServer.is_touchscreen_available()
