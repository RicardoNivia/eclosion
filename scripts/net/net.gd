## Conexión con el servidor Nakama (que guarda todo en PostgreSQL): cuentas, sesión y partida en la nube.
## Usa la API HTTP de Nakama directamente (sin complementos):
##   POST /v2/account/authenticate/email   → crear cuenta o entrar
##   POST /v2/account/session/refresh      → renovar la sesión
##   GET  /v2/account                      → datos de la cuenta
##   PUT  /v2/storage  ·  POST /v2/storage → escribir / leer la partida (colección "partida", clave "principal")
## La sesión se guarda en user://sesion.cfg (no en la partida). Los servidores se levantan con server/docker-compose.yml.
class_name Net
extends Node

const DEFAULT_SERVER := "http://127.0.0.1:7350"
const SERVER_KEY := "eclosion-dev"          ## = NAKAMA_SERVER_KEY de server/.env
const SESSION_PATH := "user://sesion.cfg"
const COLLECTION := "partida"
const KEY := "principal"
const PUSH_DELAY := 1.5

signal status_changed

static var inst: Net
static var token := ""
static var refresh_token := ""
static var user_id := ""
static var online := false
static var last_error := ""
static var _loaded := false

var _push_timer: Timer
var _pushing := false


func _ready() -> void:
	inst = self
	_load_session()
	_push_timer = Timer.new()
	_push_timer.one_shot = true
	_push_timer.wait_time = PUSH_DELAY
	_push_timer.timeout.connect(_push_now)
	add_child(_push_timer)
	# cada vez que la partida se guarda en disco, se programa la subida a la nube
	Store.on_saved = func():
		if Net.has_session():
			_push_timer.start()


func _exit_tree() -> void:
	if inst == self:
		inst = null


static func server() -> String:
	return str(Store.settings.get("servidor", DEFAULT_SERVER)).rstrip("/")


static func has_session() -> bool:
	_load_session()
	return refresh_token != ""


# ------------------------------------------------------------------ sesión en disco
static func _load_session() -> void:
	if _loaded:
		return
	_loaded = true
	var cf := ConfigFile.new()
	if cf.load(SESSION_PATH) == OK:
		token = cf.get_value("sesion", "token", "")
		refresh_token = cf.get_value("sesion", "refresh", "")
		user_id = cf.get_value("sesion", "uid", "")


static func _save_session() -> void:
	var cf := ConfigFile.new()
	cf.set_value("sesion", "token", token)
	cf.set_value("sesion", "refresh", refresh_token)
	cf.set_value("sesion", "uid", user_id)
	cf.save(SESSION_PATH)


static func _clear_session() -> void:
	token = ""
	refresh_token = ""
	user_id = ""
	online = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SESSION_PATH))


## Lee los datos de un JWT de Nakama (uid, exp, usn).
static func _jwt(t: String) -> Dictionary:
	var parts := t.split(".")
	if parts.size() < 2:
		return {}
	var b := parts[1].replace("-", "+").replace("_", "/")
	while b.length() % 4 != 0:
		b += "="
	var d = JSON.parse_string(Marshalls.base64_to_utf8(b))
	return d if d is Dictionary else {}


static func _expired(t: String) -> bool:
	var exp := float(_jwt(t).get("exp", 0))
	return exp <= Time.get_unix_time_from_system() + 30.0


# ------------------------------------------------------------------ HTTP
## Hace una petición y devuelve {ok, code, data, error}.
func _request(method: int, path: String, body = null, auth := "bearer") -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 10.0
	add_child(http)
	var headers := PackedStringArray(["Content-Type: application/json", "Accept: application/json"])
	if auth == "basic":
		headers.append("Authorization: Basic " + Marshalls.utf8_to_base64(SERVER_KEY + ":"))
	elif token != "":
		headers.append("Authorization: Bearer " + token)
	var err := http.request(server() + path, headers, method, "" if body == null else JSON.stringify(body))
	if err != OK:
		http.queue_free()
		return {"ok": false, "code": 0, "data": {}, "error": "No se pudo iniciar la conexión."}
	var res: Array = await http.request_completed
	http.queue_free()
	var result: int = res[0]
	var code: int = res[1]
	var text: String = (res[3] as PackedByteArray).get_string_from_utf8()
	var data = JSON.parse_string(text) if text != "" else {}
	if not data is Dictionary:
		data = {}
	if result != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "code": 0, "data": {}, "error": "No se pudo conectar con el servidor (%s). Revisa que esté encendido." % server()}
	if code >= 200 and code < 300:
		return {"ok": true, "code": code, "data": data, "error": ""}
	return {"ok": false, "code": code, "data": data, "error": _friendly(code, str(data.get("message", "")))}


static func _friendly(code: int, msg: String) -> String:
	var m := msg.to_lower()
	if m.contains("password") and (m.contains("8") or m.contains("short") or m.contains("length")):
		return "La contraseña debe tener al menos 8 caracteres."
	if m.contains("email") and m.contains("invalid"):
		return "Ese correo no es válido."
	if m.contains("username") and (m.contains("in use") or m.contains("exists") or m.contains("already")):
		return "Ese nombre de domador ya está en uso."
	match code:
		401:
			return "Correo o contraseña incorrectos."
		404:
			return "No existe una cuenta con ese correo."
		409:
			return "Ese correo o nombre ya está en uso."
		400:
			return "Revisa los datos: %s" % msg if msg != "" else "Revisa los datos."
	return "El servidor respondió con un error (%d)." % code


## Si el token venció, lo renueva con el refresh token. Devuelve false si hay que volver a entrar.
func _ensure_token() -> bool:
	if token != "" and not _expired(token):
		return true
	if refresh_token == "" or _expired(refresh_token):
		return false
	var r := await _request(HTTPClient.METHOD_POST, "/v2/account/session/refresh", {"token": refresh_token}, "basic")
	if not r.ok:
		return false
	token = r.data.get("token", "")
	refresh_token = r.data.get("refresh_token", refresh_token)
	_save_session()
	return token != ""


# ------------------------------------------------------------------ API pública
## Crea una cuenta (create = true, con nombre) o entra con correo y contraseña.
## Al entrar, trae la partida de la nube (o sube la local si la cuenta es nueva). Devuelve {ok, error}.
static func login_email(email: String, password: String, create: bool, username := "") -> Dictionary:
	if inst == null:
		return {"ok": false, "error": "Sin conexión."}
	var path := "/v2/account/authenticate/email?create=%s" % ("true" if create else "false")
	if create and username.strip_edges() != "":
		path += "&username=" + username.strip_edges().uri_encode()
	var r := await inst._request(HTTPClient.METHOD_POST, path, {"email": email.strip_edges(), "password": password}, "basic")
	if not r.ok:
		last_error = r.error
		return {"ok": false, "error": r.error}
	token = r.data.get("token", "")
	refresh_token = r.data.get("refresh_token", "")
	user_id = str(_jwt(token).get("uid", ""))
	_save_session()
	await inst._load_account(email)
	var created: bool = r.data.get("created", false)
	await inst._sync("crear" if created else "entrar")
	return {"ok": true, "error": "", "created": created}


## Retoma la sesión guardada al abrir el juego (en segundo plano).
static func resume() -> void:
	if inst == null or not has_session():
		return
	if not await inst._ensure_token():
		online = false
		inst.status_changed.emit()
		return
	await inst._load_account("")
	await inst._sync("retomar")


static func logout() -> void:
	if inst != null and token != "":
		inst._request(HTTPClient.METHOD_POST, "/v2/session/logout", {"token": token, "refresh_token": refresh_token})
	_clear_session()
	Store.profile = {}
	Store.save()
	if inst:
		inst.status_changed.emit()


func _load_account(email: String) -> void:
	var r := await _request(HTTPClient.METHOD_GET, "/v2/account")
	if not r.ok:
		return
	var u: Dictionary = r.data.get("user", {})
	user_id = str(u.get("id", user_id))
	Store.profile = {"name": str(u.get("display_name", "")) if str(u.get("display_name", "")) != "" else str(u.get("username", "Domador")),
		"email": str(r.data.get("email", email)), "user_id": user_id}
	online = true
	status_changed.emit()


## Sincroniza la partida:
##   "crear"   → cuenta nueva: sube la partida local.
##   "entrar"  → si la cuenta ya tiene partida en la nube, se usa esa (nunca se pisa con la local).
##   "retomar" → misma cuenta en este equipo: gana la más reciente.
func _sync(mode: String) -> void:
	if not await _ensure_token():
		return
	var cloud := {}
	if mode != "crear":
		var r := await _request(HTTPClient.METHOD_POST, "/v2/storage", {"object_ids": [{"collection": COLLECTION, "key": KEY, "user_id": user_id}]})
		if r.ok:
			var objs: Array = r.data.get("objects", [])
			if not objs.is_empty():
				var v = JSON.parse_string(str(objs[0].get("value", "{}")))
				if v is Dictionary:
					cloud = v
	var local_newer := float(cloud.get("t", 0)) < float(Store.settings.get("t_local", 0)) - 5.0
	if cloud.is_empty() or (mode == "retomar" and local_newer):
		await _push_now()
	else:
		Store.from_dict(cloud)
		Store.settings["t_local"] = float(cloud.get("t", 0))
		var cb := Store.on_saved
		Store.on_saved = Callable()
		Store.save()
		Store.on_saved = cb
	online = true
	status_changed.emit()


func _push_now() -> void:
	if _pushing or not has_session():
		return
	_pushing = true
	if await _ensure_token():
		var d := Store.to_dict(false)
		var t := Time.get_unix_time_from_system()
		d.t = t
		var r := await _request(HTTPClient.METHOD_PUT, "/v2/storage", {"objects": [{"collection": COLLECTION, "key": KEY,
			"value": JSON.stringify(d), "permission_read": 1, "permission_write": 1}]})
		online = r.ok
		if r.ok:
			Store.settings["t_local"] = t
		else:
			last_error = r.error
		status_changed.emit()
	_pushing = false


## ¿Responde el servidor? (para mostrar el estado en la pantalla de cuenta)
static func ping() -> bool:
	if inst == null:
		return false
	var r := await inst._request(HTTPClient.METHOD_GET, "/healthcheck", null, "none")
	return r.ok
