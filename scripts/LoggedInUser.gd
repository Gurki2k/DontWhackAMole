extends Node
## Autoload singleton (was res://scripts/LoggedInUser.cs). Reachable globally as
## `LoggedInUser` and at `/root/LoggedInUser`.

const BASE_URL := "https://forwardvector.uksouth.cloudapp.azure.com/dwam"
const JSON_HEADERS: PackedStringArray = ["Content-Type: application/json"]

## DEBUG: when true, every hat is treated as already owned so you can equip and
## test them from the shop without buying. On automatically in the editor and
## debug builds, off in release exports. Hard-set it to true/false to override.
var DEBUG_UNLOCK_ALL_HATS := OS.is_debug_build()

var HTTPRequestNode: HTTPRequest
var UnlocksHTTPRequest: HTTPRequest
var CurrencyHTTPRequest: HTTPRequest
var GetUnlocksHTTPRequest: HTTPRequest
var GetHighscoreHTTPRequest: HTTPRequest

var Unlockables := UnlockableContentManager.new()
var UsernameLabel: Label

var LoggedIn: bool
var Email: String
var Username: String

## Firebase Auth tokens from the last successful login. TokenExpiresAt is a unix
## timestamp (0 = none). Cleared on logout / SetDefaultUser.
var IdToken: String
var RefreshToken: String
var LocalId: String
var TokenExpiresAt: float = 0.0

var UserHighScore: int

var UnlockablesArray: Array[UnlockableContent]
var Unlockables_dict: Dictionary
var EquippedHatIndex: int = -1
var CurrentHat: Node3D

var AccountCurrency: int

var BuyRequestID: int = -1

## Account writes run one at a time, and reads wait for them.
var _pendingPurchase: int = -1 # hat being saved, -1 = none
var _coinsInFlight := false
var _queuedCoins: int = 0
var _refreshQueued := false

var _sendingHighscore: int = 0
var _submittedHighscore: int = 0 # best the server is known to have
var Player: Mole


func _ready() -> void:
	UnlockablesArray = Unlockables.UnlockedContent
	SetDefaultUser()


## Signs out and wipes everything from the previous account.
func SetDefaultUser() -> void:
	SetUsername("Guest")
	LoggedIn = false
	Email = ""
	IdToken = ""
	RefreshToken = ""
	LocalId = ""
	TokenExpiresAt = 0.0
	UserHighScore = 0
	_submittedHighscore = 0
	AccountCurrency = 0
	BuyRequestID = -1
	_pendingPurchase = -1
	_coinsInFlight = false
	_queuedCoins = 0
	_refreshQueued = false
	for c in UnlockablesArray:
		Unlockables_dict[c.ContentID] = false
	UpdateShopUI()


## Server values can be missing or the wrong type.
static func Num(value: Variant) -> float:
	return float(value) if value is float or value is int else 0.0


## `highscore` arrives as a number or as a list of numbers.
static func BestScore(value: Variant) -> float:
	if not value is Array:
		return Num(value)
	var best := 0.0
	for v in value:
		best = maxf(best, Num(v))
	return best


func SetTokens(id_token: String, refresh_token: String, expires_in: Variant, local_id: String) -> void:
	IdToken = id_token
	RefreshToken = refresh_token
	LocalId = local_id
	var secs := float(str(expires_in)) if str(expires_in) != "" else 0.0
	TokenExpiresAt = Time.get_unix_time_from_system() + secs if secs > 0.0 else 0.0


func TokenValid() -> bool:
	return IdToken != "" and Time.get_unix_time_from_system() < TokenExpiresAt


func SetUnlocksDict(unlockables: Variant) -> void:
	UpdateUnlockablesDict(unlockables)
	UpdateShopUI()


## `unlockables` comes from a server response - it may not be a Dictionary, and
## its keys may be out of range. Only accept int keys that map to a real hat.
func UpdateUnlockablesDict(unlockables: Variant) -> void:
	if not unlockables is Dictionary:
		return
	for key in (unlockables as Dictionary).keys():
		if str(key).is_valid_int():
			var idx := int(key)
			if idx >= 0 and idx < UnlockablesArray.size():
				Unlockables_dict[idx] = unlockables[key] is bool and unlockables[key]


func GetUnlocksDict() -> Dictionary:
	return Unlockables_dict


func LoginInitialisation() -> void:
	HTTPRequestNode = get_node("../Node3D/UI/HighscoreRequest")
	UnlocksHTTPRequest = get_node("../Node3D/UnlocksRequest")
	CurrencyHTTPRequest = get_node("../Node3D/CurrencyUpdateRequest")
	GetUnlocksHTTPRequest = get_node("../Node3D/UnlocksInfo")
	GetHighscoreHTTPRequest = get_node("../Node3D/UI/GetHighscore")
	Player = get_node("../Node3D/Mole")

	UsernameLabel = get_node("../Node3D/UI/Menu/Menu/AccountMenu/MarginContainer/LoggedInScreen/VBoxContainer/UserLabel")

	# time out instead of hanging, never follow redirects
	for r: HTTPRequest in get_node("../Node3D").find_children("*", "HTTPRequest"):
		r.timeout = 15.0
		r.max_redirects = 0
	HTTPRequestNode.request_completed.connect(_on_highscore_sent)

	SetDefaultUser()


func SetUsername(username: String) -> void:
	Username = username
	if UsernameLabel != null:
		UsernameLabel.text = username


func Login(username: String, email: String, response: Dictionary) -> void:
	SetDefaultUser()
	SetUsername(username)
	Email = email
	LoggedIn = true
	SetTokens(str(response.get("id_token", "")), str(response.get("refresh_token", "")), response.get("expires_in", ""), str(response.get("local_id", "")))
	Player.LoadLocalScores()
	SetServerHighscore(BestScore(response.get("highscore", 0)))


func Logout() -> void:
	# replies for the old account must not land on whoever is next
	for r: HTTPRequest in [HTTPRequestNode, UnlocksHTTPRequest, CurrencyHTTPRequest, GetUnlocksHTTPRequest, GetHighscoreHTTPRequest]:
		r.cancel_request()
	UnequipHat()
	SetDefaultUser()
	Player.LoadLocalScores()


func SetServerHighscore(value: float) -> void:
	SetHighscore(value)
	_submittedHighscore = UserHighScore
	Player.SetHighScore(UserHighScore)


func SetHighscore(value: float) -> void:
	UserHighScore = int(value)


func GetHighscore() -> float:
	return float(UserHighScore)


func CheckUnlockedContent(contentBuyID: int) -> void:
	if not LoggedIn:
		return
	BuyRequestID = contentBuyID
	GetUnlockedContentRequest()


## Saves the unlock first, coins are taken once the server has it.
func FinalBuyCheck() -> void:
	var id := BuyRequestID
	BuyRequestID = -1
	if _pendingPurchase >= 0 or Unlockables_dict.get(id, true) or AccountCurrency < UnlockablesArray[id].ContentPrice or not CanUnlock(id):
		return
	Unlockables_dict[id] = true
	if UpdateUnlockedContentRequest(Unlockables_dict) == OK:
		_pendingPurchase = id
	else:
		Unlockables_dict[id] = false


func OnUnlocksSaved(ok: bool) -> void:
	var id := _pendingPurchase
	_pendingPurchase = -1
	if id < 0:
		return
	if ok:
		AccountCurrency -= UnlockablesArray[id].ContentPrice
		UpdateUserCurrency(-UnlockablesArray[id].ContentPrice)
		SteamManager.Unlock("ACH_FIRST_HAT")
		if UnlockablesArray.all(func(c): return c.Requires >= 0 or Unlockables_dict[c.ContentID]):
			SteamManager.Unlock("ACH_ALL_HATS")
	else:
		Unlockables_dict[id] = false
	UpdateShopUI()
	_runQueuedRefresh()


## Tiers have to be bought in order.
func CanUnlock(id: int) -> bool:
	var needed: int = UnlockablesArray[id].Requires
	return needed < 0 or Unlockables_dict[needed]


func IsBuying() -> bool:
	return BuyRequestID >= 0 or _pendingPurchase >= 0


func OnUnlocksInfoFailed() -> void:
	BuyRequestID = -1 # or the purchase would go through on some later refresh


func UpdateShopUI() -> void:
	for key in Unlockables_dict.keys():
		if key >= 0 and key < UnlockablesArray.size():
			UnlockablesArray[key].IsUnlocked = DEBUG_UNLOCK_ALL_HATS or Unlockables_dict[key]


func EquipHat(hatIndex: int) -> void:
	UnequipHat()
	CurrentHat = UnlockablesArray[hatIndex].ContentScene.instantiate()
	(Player.get_node("HatMount") as Node3D).add_child(CurrentHat)
	EquippedHatIndex = hatIndex


func UnequipHat() -> void:
	if CurrentHat != null:
		CurrentHat.queue_free()
	CurrentHat = null
	EquippedHatIndex = -1


func GetUnlockedContentRequest() -> void:
	if not LoggedIn:
		return
	if _pendingPurchase >= 0 or _coinsInFlight:
		_refreshQueued = true
		return
	var userData := UserCreditentials.create(Username, Email, 0.0, Unlockables_dict)
	GetUnlocksHTTPRequest.request(BASE_URL + "/get-unlocks", JSON_HEADERS, HTTPClient.METHOD_GET, userData.to_json())


func _runQueuedRefresh() -> void:
	if _refreshQueued and _pendingPurchase < 0 and not _coinsInFlight:
		_refreshQueued = false
		GetUnlockedContentRequest()


## Sends the best score if the server doesn't have it yet.
func SubmitHighscore() -> void:
	if not LoggedIn or UserHighScore <= _submittedHighscore:
		return
	var userData := UserCreditentials.create(Username, Email, GetHighscore())
	if HTTPRequestNode.request(BASE_URL + "/update-highscore", JSON_HEADERS, HTTPClient.METHOD_POST, userData.to_json()) == OK:
		_sendingHighscore = UserHighScore


func _on_highscore_sent(_result: int, responseCode: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if responseCode == 200 or responseCode == 201:
		_submittedHighscore = _sendingHighscore


func GetHighscoreRequest() -> int:
	var userData := UserCreditentials.create(Username, Email)
	return GetHighscoreHTTPRequest.request(BASE_URL + "/get-highscore", JSON_HEADERS, HTTPClient.METHOD_GET, userData.to_json())


func UpdateUnlockedContentRequest(_unlockables_dict: Dictionary) -> int:
	var userData := UserCreditentials.create(Username, Email, 0.0, _unlockables_dict)
	return UnlocksHTTPRequest.request(BASE_URL + "/update-unlocks", JSON_HEADERS, HTTPClient.METHOD_POST, userData.to_json())


## Adds (or, when negative, spends) coins on the account.
func UpdateUserCurrency(CollectedCoins: int) -> void:
	if not LoggedIn:
		return
	_queuedCoins += CollectedCoins
	_sendCoins()


func _sendCoins() -> void:
	if _coinsInFlight or _queuedCoins == 0:
		return
	var userData := UserCreditentials.create(Username, Email, GetHighscore(), null, _queuedCoins)
	if CurrencyHTTPRequest.request(BASE_URL + "/update-user-currency", JSON_HEADERS, HTTPClient.METHOD_POST, userData.to_json()) == OK:
		_coinsInFlight = true
		_queuedCoins = 0


func OnCoinsSent() -> void:
	_coinsInFlight = false
	_sendCoins()
	_runQueuedRefresh()
