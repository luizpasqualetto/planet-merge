extends Node
## The online leaderboard (backend/ in this repo: API Gateway + Lambda +
## DynamoDB). Off until an API URL is set in Project Settings >
## planet_merge/leaderboard/api_url (the build workflow fills it from the
## repository variable LEADERBOARD_API_URL). Everything here fails softly: the
## local Highscores tables keep working without a connection.

signal loaded(mode: String)
signal submit_finished(ok: bool)

const SETTING := "planet_merge/leaderboard/api_url"
const LIMIT := 50
const TIMEOUT := 8.0
## A fetched board is reused this long before asking the server again.
const FRESH_SECONDS := 20.0

## Board per mode: Array of {rank, id, name, score, tier, date}.
var boards := {}
var _fetched_at := {}
## Error code of the last failed fetch per mode ("" when it worked).
var load_errors := {}
var loading := {}

var submitting := false
## Set when a game over sends a score, so the Highscores screen opens on the
## online board and says how it went.
var just_submitted := false
## Result of the last submit: id and rank of the entry, or an error code.
var last_id := ""
var last_rank := -1
var last_mode := ""
var last_error := ""

var api_url := ""


func _ready() -> void:
	set_url(str(ProjectSettings.get_setting(SETTING, "")))


func set_url(url: String) -> void:
	api_url = url.strip_edges().trim_suffix("/")
	boards.clear()
	_fetched_at.clear()
	load_errors.clear()


func enabled() -> bool:
	return api_url != ""


## True when a score could get onto the online board, judged from the last
## board fetched (or always, when there isn't one yet).
func qualifies(score: int, mode: String) -> bool:
	if not enabled() or score <= 0:
		return false
	var b: Array = boards.get(mode, [])
	if not boards.has(mode) or b.size() < LIMIT:
		return true
	return score > int(b[-1].score)


## Fetches the top scores of a mode. Emits `loaded` either way; check
## load_errors[mode] for a failure.
func fetch(mode: String, force := false) -> void:
	if not enabled() or loading.get(mode, false):
		return
	if not force and boards.has(mode) and Time.get_ticks_msec() / 1000.0 - _fetched_at.get(mode, -1e9) < FRESH_SECONDS:
		loaded.emit(mode)
		return
	loading[mode] = true
	var res := await _request("/scores?mode=%s&limit=%d" % [mode, LIMIT], HTTPClient.METHOD_GET, "")
	loading[mode] = false
	if res.ok and res.data is Dictionary and res.data.get("scores") is Array:
		boards[mode] = _clean_rows(res.data.scores)
		_fetched_at[mode] = Time.get_ticks_msec() / 1000.0
		load_errors[mode] = ""
	else:
		load_errors[mode] = res.error
	loaded.emit(mode)


## Rows from the server, typed and trimmed, so a bad response can't break the
## table.
static func _clean_rows(rows: Array) -> Array:
	var out := []
	for r in rows:
		if not r is Dictionary:
			continue
		out.append({rank = int(r.get("rank", out.size() + 1)), id = str(r.get("id", "")),
				name = str(r.get("name", "???")).substr(0, Highscores.NAME_MAX),
				score = int(r.get("score", 0)), tier = int(r.get("tier", 0)),
				date = str(r.get("date", ""))})
	return out


## Posts a finished run. Returns true when the server stored it; last_rank and
## last_id then point at the new entry, else last_error says why not.
func submit(player: String, score: int, tier: int, seconds: float, mode: String) -> bool:
	if not enabled() or submitting:
		return false
	submitting = true
	just_submitted = true
	last_mode = mode
	last_id = ""
	last_rank = -1
	last_error = ""
	var body := JSON.stringify({name = player, score = score, tier = tier,
			seconds = snappedf(seconds, 0.1), mode = mode})
	var res := await _request("/scores", HTTPClient.METHOD_POST, body)
	submitting = false
	var ok: bool = res.ok and res.data is Dictionary and res.data.has("id")
	if ok:
		last_id = str(res.data.id)
		last_rank = int(res.data.get("rank", -1))
		# The board changed; the next look at it asks the server again.
		_fetched_at.erase(mode)
	else:
		last_error = res.error
	submit_finished.emit(ok)
	return ok


## One HTTP call. Returns {ok, code, data, error}; error is the server's code
## ("rate_limited", "name_rejected", ...) or "offline" when nothing came back.
func _request(path: String, method: int, body: String) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	add_child(http)
	var headers := PackedStringArray(["Content-Type: application/json"]) if body != "" else PackedStringArray()
	var out := {ok = false, code = 0, data = null, error = "offline"}
	if http.request(api_url + path, headers, method, body) != OK:
		http.queue_free()
		return out
	var r: Array = await http.request_completed
	http.queue_free()
	out.code = int(r[1])
	if r[0] != HTTPRequest.RESULT_SUCCESS:
		return out
	out.data = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	out.ok = out.code >= 200 and out.code < 300
	if not out.ok:
		out.error = str(out.data.get("error", "server")) if out.data is Dictionary else "server"
	else:
		out.error = ""
	return out
