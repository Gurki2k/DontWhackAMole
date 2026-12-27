extends Control
class_name ShopMenu

signal back

@export var stall: ShopFront

var _hats: Array[Array] = [] # one list per hat: the base, then its tiers in order
var _tier: Array[int] = [] # the tier each hat is showing
var _hat := 0
var _sure := false # buying takes two presses
var _buying := -1

@onready var _action: ShopBoard = stall.action


func _ready() -> void:
	for c: UnlockableContent in LoggedInUser.UnlockablesArray:
		if c.Requires < 0:
			_hats.append([c])
			_tier.append(0)
		else:
			for looks in _hats:
				if looks.back().ContentID == c.Requires:
					looks.append(c)
					break
	stall.hat_clicked.connect(func(i: int) -> void: _click(i, -1))
	stall.tier_clicked.connect(func(i: int) -> void: _click(-1, i))
	_action.pressed.connect(_on_action_pressed)
	stall.back.pressed.connect(_on_back_pressed)
	visibility_changed.connect(_on_visibility_changed)
	_refresh()


# open on what the player owns
func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		return
	for i in _hats.size():
		_tier[i] = 0
		for t in _hats[i].size():
			if _hats[i][t].IsUnlocked:
				_tier[i] = t
			if _hats[i][t].ContentID == LoggedInUser.EquippedHatIndex:
				_tier[i] = t
				_hat = i
				break
	_sure = false


# hat -1 = the current one
func _select(hat: int, tier: int) -> void:
	if hat >= 0:
		_hat = wrapi(hat, 0, _hats.size())
	_tier[_hat] = clampi(tier if tier >= 0 else _tier[_hat], 0, _hats[_hat].size() - 1)
	_sure = false
	$Move.play()


func _click(hat: int, tier: int) -> void:
	if is_visible_in_tree():
		_select(hat, tier)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_left", true) or event.is_action_pressed("left_hole", true):
		_select(wrapi(_hat - 1, 0, _hats.size()), -1)
	elif event.is_action_pressed("ui_right", true) or event.is_action_pressed("right_hole", true):
		_select(_hat + 1, -1)
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("top_hole", true):
		_select(-1, _tier[_hat] + 1)
	elif event.is_action_pressed("ui_down", true) or event.is_action_pressed("bottom_hole", true):
		_select(-1, maxi(_tier[_hat] - 1, 0))
	elif event.is_action_pressed("ui_accept"):
		_on_action_pressed()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_refresh()


func _refresh() -> void:
	if _buying >= 0 and not LoggedInUser.IsBuying():
		if LoggedInUser.UnlockablesArray[_buying].IsUnlocked:
			$Bought.play()
		_buying = -1

	for i in _hats.size():
		var c: UnlockableContent = _hats[i][_tier[i]]
		stall.Show(i, c, _isLocked(c))
		stall.tags[i].text = str(c.ContentPrice) if not c.IsUnlocked else ("Worn" if c.ContentID == LoggedInUser.EquippedHatIndex else "Yours")
	stall.Select(_hat)

	var hat: UnlockableContent = _hats[_hat][_tier[_hat]]
	stall.coins.text = str(LoggedInUser.AccountCurrency)
	stall.name_board.text = hat.ContentName
	stall.description.text = hat.Description if not _isLocked(hat) else "Get %s first" % LoggedInUser.UnlockablesArray[hat.Requires].ContentName
	for i in _hats[_hat].size():
		stall.ShowTier(i, i == _tier[_hat], _hats[_hat][i].IsUnlocked)

	var short: int = hat.ContentPrice - LoggedInUser.AccountCurrency
	var usable := false
	if hat.IsUnlocked:
		_action.text = "Take off" if LoggedInUser.EquippedHatIndex == hat.ContentID else "Wear it"
		usable = true
	elif _isLocked(hat):
		_action.text = "Locked"
	elif not LoggedInUser.LoggedIn:
		_action.text = "Log in"
	elif LoggedInUser.IsBuying():
		_action.text = "Buying..."
	elif short > 0:
		_action.text = "%d more" % short
	else:
		_action.text = "Sure?" if _sure else "Buy %d" % hat.ContentPrice
		usable = true
	_action.disabled = not usable


func _isLocked(hat: UnlockableContent) -> bool:
	return not hat.IsUnlocked and hat.Requires >= 0 and not LoggedInUser.UnlockablesArray[hat.Requires].IsUnlocked


func _on_action_pressed() -> void:
	if not is_visible_in_tree() or _action.disabled:
		return
	var hat: UnlockableContent = _hats[_hat][_tier[_hat]]
	if hat.IsUnlocked:
		$Wear.play()
		if LoggedInUser.EquippedHatIndex == hat.ContentID:
			LoggedInUser.UnequipHat()
		else:
			LoggedInUser.EquipHat(hat.ContentID)
	elif _sure:
		_sure = false
		ConfirmBuyItem(hat.ContentID)
	else:
		_sure = true
		$Move.play()


func ConfirmBuyItem(contentID: int) -> void:
	_buying = contentID
	LoggedInUser.CheckUnlockedContent(contentID)


func _on_back_pressed() -> void:
	if is_visible_in_tree():
		back.emit()
