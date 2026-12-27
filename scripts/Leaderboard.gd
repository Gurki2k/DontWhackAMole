extends Control
class_name Leaderboard

signal closed

## Seconds before going back to the menu when shown by itself.
@export var attract_time := 10.0
@export var row_scene: PackedScene
@export var rank_colours: PackedColorArray

var HTTPRequestNode: HTTPRequest
var ScoreList: VBoxContainer
var _loaded := false
var _stale := false
var _timeLeft := 0.0
var _byItself := false


func _ready() -> void:
	HTTPRequestNode = get_node("%LeaderboardRequest")
	ScoreList = get_node("%ScoreList")
	PopulateLeaderboard()


# by_itself: opened by the idle timer, so it also closes by itself
func Open(by_itself: bool) -> void:
	_byItself = by_itself
	_timeLeft = attract_time if by_itself else INF
	$AnyButton.visible = by_itself
	$Back.visible = not by_itself
	if _stale:
		PopulateLeaderboard()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_timeLeft -= delta
	if _timeLeft <= 0.0:
		_timeLeft = INF
		closed.emit()


# opened by itself: any button goes back
func _input(event: InputEvent) -> void:
	if _byItself and is_visible_in_tree() and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		closed.emit()


func _on_back_pressed() -> void:
	closed.emit()


func PopulateLeaderboard() -> int:
	_stale = false
	return HTTPRequestNode.request(LoggedInUser.BASE_URL + "/get-leaderboard", LoggedInUser.JSON_HEADERS, HTTPClient.METHOD_GET, "{}")


func _on_leaderboard_request_request_completed(_result: int, responseCode: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var ok := responseCode == 200 or responseCode == 201
	# only refresh quickly while the list is empty
	(get_node("UpdateLeaderboard") as Timer).start(60.0 if ok else 5.0)
	if not ok and _loaded:
		return # keep showing the last good scores
	_loaded = ok

	for child in ScoreList.get_children():
		child.queue_free()
	(get_node("%Message") as Label).visible = not ok
	if not ok:
		return

	var response: Variant = JSON.parse_string(body.get_string_from_utf8())
	var dict: Dictionary = response if response is Dictionary else {}

	# one row per player: their best score
	var PlayerScores: Array = []
	for key in dict:
		PlayerScores.append([str(key), int(LoggedInUser.BestScore(dict[key]))])
	PlayerScores.sort_custom(func(a, b): return a[1] > b[1])

	for i in mini(PlayerScores.size(), 10):
		_addRow(i, PlayerScores[i][0], PlayerScores[i][1])


func _addRow(index: int, player: String, points: int) -> void:
	var row := row_scene.instantiate() as Control
	(row.get_node("Rank") as Label).text = ["1ST", "2ND", "3RD"][index] if index < 3 else "%dTH" % (index + 1)
	(row.get_node("Name") as Label).text = player.left(24)
	(row.get_node("Score") as Label).text = "%06d" % points
	if not rank_colours.is_empty():
		row.modulate = rank_colours[mini(index, rank_colours.size() - 1)]
	ScoreList.add_child(row)


# nobody is looking while it's hidden, so fetch on the next open instead
func _on_update_leaderboard_timeout() -> void:
	if is_visible_in_tree() or not _loaded:
		PopulateLeaderboard()
	else:
		_stale = true
