extends Panel
class_name LoginScreen

## Never print responses here: they hold tokens, and Godot logs stdout.

var EmailInput: LineEdit
var PasswordInput: LineEdit
var HTTPRequestNode: HTTPRequest

var User: Node
var ErrorPanel: Panel
var LoggedInPage: Panel
var ErrorMessage: Label
var Login: Button
var RegistrationPanel: Registration

var _busy := false
var _email := "" # the address the in-flight request was sent for


func _ready() -> void:
	EmailInput = get_node("%Email")
	PasswordInput = get_node("%Password")
	HTTPRequestNode = get_node("%LoginRequest")
	Login = get_node("%LoginConfirm")
	LoggedInPage = get_node("%LoggedInScreen")
	RegistrationPanel = get_node("%RegistrationScreen")
	ErrorPanel = get_node("%ErrorPanel")
	ErrorMessage = get_node("%ErrorMessage")
	User = get_node("/root/LoggedInUser")

	ErrorPanel.hide()


func _notification(what: int) -> void:
	# don't leave a typed password behind for the next person at the machine
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready() and not is_visible_in_tree():
		PasswordInput.text = ""


func _on_login_email_field_text_changed(_newText: String) -> void:
	ErrorPanel.hide()


func _on_login_email_field_text_submitted(_newText: String) -> void:
	PasswordInput.grab_focus()


func _on_login_password_field_text_changed(_newText: String) -> void:
	ErrorPanel.hide()


func _on_login_password_field_text_submitted(_newText: String) -> void:
	LoginWith(EmailInput.text, PasswordInput.text)


func _on_login_button_pressed() -> void:
	LoginWith(EmailInput.text, PasswordInput.text)


## The only place a login is sent from - Registration uses it too.
func LoginWith(email: String, password: String) -> void:
	if _busy or User.LoggedIn:
		return
	_email = email.strip_edges()
	if _email == "" or password == "":
		_showError("Enter your email and password")
		return
	var body := UserRegCreditentials.create(_email, password, true).to_json()
	if HTTPRequestNode.request(User.BASE_URL + "/get-user/login", User.JSON_HEADERS, HTTPClient.METHOD_POST, body) != OK:
		_showError("Can't reach the server")
		return
	_setBusy(true)


func _on_login_request_request_completed(result: int, responseCode: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_setBusy(false)
	if result != HTTPRequest.RESULT_SUCCESS or responseCode >= 500:
		_showError("Can't reach the server, try again later")
		return

	var response: Variant = JSON.parse_string(body.get_string_from_utf8())
	var dict: Dictionary = response if response is Dictionary else {}
	if responseCode != 200 or int(User.Num(dict.get("status_code", 200))) != 200:
		if str(dict.get("response_text", "")).contains("TOO_MANY_ATTEMPTS_TRY_LATER"):
			_showError("Too Many Attempts Try Again Later")
		else:
			_showError("Invalid Login")
		return

	PasswordInput.text = ""
	var username: Variant = dict.get("username", "")
	if not username is String or username.strip_edges() == "":
		# Valid login, but no profile was ever saved for it.
		RegistrationPanel.FinishProfile(_email)
		return

	User.Login(username, _email, dict)
	ErrorPanel.hide()
	RegistrationPanel.hide()
	hide()
	LoggedInPage.show()
	User.GetHighscoreRequest()


func _on_logout_pressed() -> void:
	User.Logout()
	EmailInput.text = ""
	LoggedInPage.hide()
	show()


func _setBusy(busy: bool) -> void:
	_busy = busy
	Login.disabled = busy
	EmailInput.editable = not busy
	PasswordInput.editable = not busy


func _showError(message: String) -> void:
	if not is_visible_in_tree():
		return # the player already left this page
	ErrorMessage.text = message
	ErrorPanel.show()
	(ErrorPanel.get_node("HideTimer") as Timer).start()
