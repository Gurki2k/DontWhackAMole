extends Panel
class_name Registration

## Never print responses here: they may hold the password.

enum Step { IDLE, CREATE_ACCOUNT, SAVE_PROFILE }

var NameInput: LineEdit
var EmailInput: LineEdit
var PasswordInput: LineEdit
var ConfirmPasswordInput: LineEdit
var HTTPRequestNode: HTTPRequest

var ErrorPanel: Panel
var ErrorMessage: Label
var LoginScreenPanel: LoginScreen
var RegisterConfirm: Button
var User: Node

var _step := Step.IDLE

## What was checked on submit, so exactly that gets sent.
var _username := ""
var _email := ""
var _password := ""

## Email whose account exists but has no profile yet.
var _accountEmail := ""

const EMAIL_PATTERN := "^[a-zA-Z0-9_.+-]+@[a-zA-Z0-9-]+\\.[a-zA-Z0-9-.]+$"
const STRONG_PW_PATTERN := "^(?=.*[a-z])(?=.*[A-Z])(?=.*\\d).{6,}$"
const USERNAME_PATTERN := "^[\\p{L}a-zA-Z0-9_-]{1,24}$"


func _regex_matches(pattern: String, subject: String) -> bool:
	return RegEx.create_from_string(pattern).search(subject) != null


func _ready() -> void:
	NameInput = get_node("%UsernameReg")
	EmailInput = get_node("%EmailReg")
	PasswordInput = get_node("%PasswordReg")
	ConfirmPasswordInput = get_node("%PasswordRegConfirm")
	HTTPRequestNode = get_node("%RegRequest")
	LoginScreenPanel = get_node("%LoginScreen")
	ErrorPanel = get_node("%ErrorPanel")
	ErrorMessage = get_node("%ErrorMessage")
	RegisterConfirm = get_node("%RegisterConfirm")
	User = get_node("/root/LoggedInUser")


func _notification(what: int) -> void:
	# don't leave typed passwords behind for the next person at the machine
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready() and not is_visible_in_tree():
		_clearPasswordFields()


#region FORM
func _on_username_reg_text_changed(newText: String) -> void:
	var problem := UsernameProblem(newText)
	if problem != "":
		_showError(problem)
	else:
		ErrorPanel.hide()


func _on_username_reg_text_submitted(_newText: String) -> void:
	EmailInput.grab_focus()


func _on_email_reg_text_changed(_newText: String) -> void:
	ErrorPanel.hide()


func _on_email_reg_text_submitted(_newText: String) -> void:
	PasswordInput.grab_focus()


func _on_password_reg_text_changed(_newText: String) -> void:
	ErrorPanel.hide()


func _on_password_reg_text_submitted(_newText: String) -> void:
	ConfirmPasswordInput.grab_focus()


func _on_password_reg_confirm_text_changed(_newText: String) -> void:
	ErrorPanel.hide()


func _on_password_reg_confirm_text_submitted(_newText: String) -> void:
	Submit()


func _on_register_pressed() -> void:
	Submit()


## "" when fine, otherwise the message to show.
func UsernameProblem(username: String) -> String:
	# "Guest" is what signed-out players are called
	if username.to_lower() == "guest" or UsernameFilter.contains_slur(username):
		return "That username isn't allowed"
	if not _regex_matches(USERNAME_PATTERN, username):
		return "Username must be 1-24 letters, numbers, - or _"
	return ""


func _formProblem() -> String:
	var problem := UsernameProblem(NameInput.text)
	if problem != "":
		return problem
	if not _regex_matches(EMAIL_PATTERN, EmailInput.text.strip_edges()):
		return "Invalid Email"
	if PasswordInput.text != ConfirmPasswordInput.text:
		return "Passwords Must Match"
	if not _regex_matches(STRONG_PW_PATTERN, PasswordInput.text):
		return "Password must be at least 6 characters with an uppercase letter, a lowercase letter and a digit."
	return ""
#endregion


#region REQUESTS
func Submit() -> void:
	if _step != Step.IDLE or User.LoggedIn:
		return
	var problem := _formProblem()
	if problem != "":
		_showError(problem)
		return
	_username = NameInput.text
	_email = EmailInput.text.strip_edges()
	_password = PasswordInput.text
	ErrorPanel.hide()
	if _email == _accountEmail:
		_saveProfile()
	else:
		# username goes along so the server can check it before making the account
		_send(Step.CREATE_ACCOUNT, "/create-user", UserRegCreditentials.create(_email, _password, true, _username).to_json())


func _saveProfile() -> void:
	_send(Step.SAVE_PROFILE, "/save-user", UserCreditentials.create(_username, _email, User.GetHighscore(), User.GetUnlocksDict()).to_json())


func _send(step: Step, path: String, body: String) -> void:
	if HTTPRequestNode.request(User.BASE_URL + path, User.JSON_HEADERS, HTTPClient.METHOD_POST, body) != OK:
		_fail("Can't reach the server")
		return
	_step = step
	RegisterConfirm.disabled = true


## Login worked but has no profile: let the player pick a username.
func FinishProfile(email: String) -> void:
	_accountEmail = email
	EmailInput.text = email
	LoginScreenPanel.hide()
	show()
	_showError("No profile found for this email. Pick a username and re-enter your password to finish.")


func _on_reg_request_request_completed(result: int, responseCode: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var step := _step
	_step = Step.IDLE
	if result != HTTPRequest.RESULT_SUCCESS or responseCode >= 500:
		_fail("Can't reach the server, try again later")
		return

	var response: Variant = JSON.parse_string(body.get_string_from_utf8())
	var dict: Dictionary = response if response is Dictionary else {}
	# create-user answers HTTP 200 with the real status inside the body
	var status := int(User.Num(dict.get("status_code", responseCode)))
	var ok := responseCode in [200, 201] and status in [200, 201]

	if not ok:
		_fail(_describeError(str(dict.get("response_text", "")) + str(dict.get("error", "")), step))
	elif step == Step.CREATE_ACCOUNT:
		_accountEmail = _email
		_saveProfile()
	elif step == Step.SAVE_PROFILE:
		_accountEmail = ""
		RegisterConfirm.disabled = false
		hide()
		LoginScreenPanel.show()
		LoginScreenPanel.LoginWith(_email, _password)
		_password = ""


func _describeError(serverText: String, step: Step) -> String:
	if serverText.contains("EMAIL_EXISTS"):
		return "That email is already registered"
	if serverText.contains("username is taken"):
		return "That username is taken, pick another"
	if serverText.contains("username isn't allowed"):
		return "That username isn't allowed"
	if serverText.contains("TOO_MANY_ATTEMPTS_TRY_LATER"):
		return "Too Many Attempts Try Again Later"
	if step == Step.SAVE_PROFILE:
		return "Couldn't save your username, press Register to try again"
	return "Registration failed"
#endregion


func _fail(message: String) -> void:
	_password = ""
	RegisterConfirm.disabled = false
	_showError(message)


func _clearPasswordFields() -> void:
	PasswordInput.text = ""
	ConfirmPasswordInput.text = ""


func _showError(message: String) -> void:
	if not is_visible_in_tree():
		return # the player already left this page
	ErrorMessage.text = message
	ErrorPanel.show()
	(ErrorPanel.get_node("HideTimer") as Timer).start()
