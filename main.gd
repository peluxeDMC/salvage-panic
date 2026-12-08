extends Node3D
# SALVAGE PANIC: RUTA 51 - cooperativo online de 1 a 4 jugadores.
# Conduce un camion de plataforma 51 millas hasta el Area 51: busca casas y coches,
# vende en los pueblos, mejora el camion y defiendete de aliens y monstruos gigantes.
# PC: WASD mover | E o ESPACIO accion | F o clic izq. disparar | SHIFT correr | B tienda | M mic | ESC menu | flechas: camara
# Movil: stick izquierdo | botones ACCION / DISPARO / CORRER | arrastra a la derecha para girar la camara

const PORT := 7777
const UPM := 80.0
const MILES := 51
const START_Z := 60.0
const GATE_Z := 4140.0
const TOWN_R := 48.0
const DAY_LEN := 260.0
const VOICE_RATE := 16000
const SAVE_PATH := "user://ruta51_save.cfg"
const SETTINGS_PATH := "user://ruta51_settings.cfg"
const B32 := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const COLORS := [Color("ff5d5d"), Color("5dafff"), Color("ffd45d"), Color("6bff8a")]
const M_ID := 0
const M_T := 1
const M_X := 2
const M_Z := 3
const M_HP := 4
const M_MHP := 5
const M_ANG := 6

const TOWNS := [
	{"name": "Villa Maíz", "mile": 0, "mult": 1.0},
	{"name": "Rancho Seco", "mile": 10, "mult": 1.1},
	{"name": "Puerto Polvo", "mile": 21, "mult": 0.95},
	{"name": "Mesa Roja", "mile": 32, "mult": 1.2},
	{"name": "Última Parada", "mile": 43, "mult": 1.3}]

const CLASSES := [
	{"name": "Soldado", "desc": "Más daño de fuego", "dmg": 16.0, "cd": 0.24, "rng": 26.0},
	{"name": "Médico", "desc": "Revive x2 y cura cerca", "dmg": 11.0, "cd": 0.30, "rng": 24.0},
	{"name": "Mecánico", "desc": "Repara x3, conduce mejor", "dmg": 13.0, "cd": 0.30, "rng": 24.0},
	{"name": "Chatarrero", "desc": "Busca el doble de rápido", "dmg": 12.0, "cd": 0.28, "rng": 24.0}]

const ITEMS := {
	0: {"name": "Chatarra", "value": 25},
	1: {"name": "Electrónica", "value": 55},
	2: {"name": "Joyas", "value": 95},
	3: {"name": "Caja fuerte", "value": 230},
	4: {"name": "Bidón de gasolina", "value": 0},
	5: {"name": "Botiquín", "value": 0},
	6: {"name": "Cristal alien", "value": 160}}

# pesos de botin por tipo de lugar (casa, coche, parada) para los items 0..5
const LOOT_W := {
	0: [30, 22, 14, 6, 12, 16],
	1: [25, 10, 3, 0, 40, 10],
	2: [15, 15, 15, 10, 25, 20]}

const MON := {
	0: {"name": "Gris", "hp": 40.0, "spd": 4.3, "dmg": 9.0, "reach": 1.9, "cd": 1.0},
	1: {"name": "Rápido", "hp": 24.0, "spd": 7.6, "dmg": 7.0, "reach": 1.8, "cd": 0.8},
	2: {"name": "Gigante", "hp": 560.0, "spd": 3.2, "dmg": 34.0, "reach": 5.0, "cd": 1.6},
	3: {"name": "JEFE DEL ÁREA 51", "hp": 6500.0, "spd": 2.8, "dmg": 48.0, "reach": 7.0, "cd": 1.8}}

const UP_KEYS := ["engine", "tank", "armor", "eff", "boots", "dmg", "vest", "deal"]
const UPS := {
	"engine": {"name": "Motor", "desc": "+8% velocidad del camión", "maxlv": 6, "base": 220},
	"tank": {"name": "Depósito", "desc": "+25 de gasolina máxima", "maxlv": 5, "base": 160},
	"armor": {"name": "Blindaje", "desc": "+30 vida del camión", "maxlv": 5, "base": 200},
	"eff": {"name": "Eficiencia", "desc": "-8% consumo de gasolina", "maxlv": 5, "base": 180},
	"boots": {"name": "Botas", "desc": "+8% velocidad a pie", "maxlv": 5, "base": 150},
	"dmg": {"name": "Munición", "desc": "+12% daño de armas", "maxlv": 8, "base": 200},
	"vest": {"name": "Chaleco", "desc": "+15 vida del equipo", "maxlv": 5, "base": 180},
	"deal": {"name": "Regateo", "desc": "+10% al vender", "maxlv": 6, "base": 220}}

var mobile := OS.has_feature("mobile")
var in_game := false
var is_host := false
var uid := 0
var state: Dictionary = {}
var inputs := {}
var pex := {}
var mex := {}
var seq := 0
var spawn_t := 3.0
var minion_t := 4.0
var boss_spawned := false
var snap_t := 0.0
var spots: Array = []
var built_seed := -1
var ui_t := 0.0
# interfaz
var ui: CanvasLayer
var ip_edit: LineEdit
var msg: Label
var hud_layer: CanvasLayer
var hud: Control
var shop: CanvasLayer
var shop_open := false
var shop_title: Label
var shop_info: Label
var class_btns: Array = []
var sell_btn: Button
var fuel_btn: Button
var fix_btn: Button
var up_btns := {}
var over_layer: CanvasLayer
var over_title: Label
var over_info: Label
var over_btn: Button
var info_layer: CanvasLayer
var info_label: Label
var banner_text := ""
var banner_until := 0.0
var hurt_flash := 0.0
# mundo 3D
var world: Node3D
var scenery: Node3D
var ground: MeshInstance3D
var ground_mat: StandardMaterial3D
var env: Environment
var sun: DirectionalLight3D
var cam: Camera3D
var cam_yaw := 0.0
var cam_focus := Vector3(0, 0, START_Z)
var truck_node: Node3D
var truck_z := START_Z
var wheels: Array = []
var cargo_boxes: Array = []
var head_lights: Array = []
var omni: OmniLight3D
var smoke: CPUParticles3D
var gate_door: Node3D
var ufo: Node3D
var markers: Array = []
var pnodes := {}
var mnodes := {}
var inodes := {}
var mats := {}
var vmat: StandardMaterial3D
var popups: Array = []
var shake := 0.0
var last_tdmg := 0.0
var pflash := {}
# tactil
var stick_idx := -1
var stick_c := Vector2.ZERO
var stick_vec := Vector2.ZERO
var cam_idx := -1
var tbtn := {}
var act_latch := 0.0
# audio
var sfx := {}
var sfx_pool: Array = []
var sfx_i := 0
var engine: AudioStreamPlayer
# voz
var mic_on := true
var capture: AudioEffectCapture
var voices := {}
var voice_players := {}
var talking := {}
var vad_hold := 0.0
# red
var upnp: UPNP
var upnp_thread: Thread
var upnp_state := ""
var pub_ip := ""
var http: HTTPRequest
var local_ips: Array = []
var joining := false
var join_start := 0.0

func _ready() -> void:
	randomize()
	state = _default_state()
	if mobile:
		OS.request_permissions()
	_build_sfx()
	_build_world_base()
	_build_hud()
	_build_shop()
	_build_overlay()
	_build_info()
	_build_menu()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_conn_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)

# ---------- ESTADO Y NUMEROS ----------
func _default_state() -> Dictionary:
	return {"seed": 1, "loop": 0, "phase": 0, "tod": 0.30, "money": 0, "kills": 0, "boss": 0,
		"truck": {"z": START_Z, "v": 0.0, "fuel": 100.0, "fmax": 100.0, "hp": 100.0, "hmax": 100.0,
			"cargo": 0, "drv": 0, "cp": 0},
		"players": {}, "mons": [], "items": [], "spots": PackedByteArray(),
		"ups": {"engine": 0, "tank": 0, "armor": 0, "eff": 0, "boots": 0, "dmg": 0, "vest": 0, "deal": 0},
		"cause": ""}

func _lv(key: String) -> int:
	return int(state.ups.get(key, 0))

func _max_speed() -> float:
	return 7.0 * (1.0 + 0.08 * _lv("engine"))

func _fuel_max() -> float:
	return 100.0 + 25.0 * _lv("tank")

func _truck_hmax() -> float:
	return 100.0 + 30.0 * _lv("armor")

func _fuel_use() -> float:
	return 0.24 * maxf(0.4, 1.0 - 0.08 * _lv("eff"))

func _pspeed() -> float:
	return 6.2 * (1.0 + 0.08 * _lv("boots"))

func _pmaxhp() -> float:
	return 100.0 + 15.0 * _lv("vest")

func _dmg_mult() -> float:
	return 1.0 + 0.12 * _lv("dmg")

func _sell_mult() -> float:
	return 1.0 + 0.10 * _lv("deal")

func _cost(key: String) -> int:
	return int(round(float(UPS[key].base) * pow(1.5, _lv(key)) / 5.0)) * 5

func _refresh_caps() -> void:
	var tk: Dictionary = state.truck
	tk.fmax = _fuel_max()
	tk.hmax = _truck_hmax()
	tk.fuel = minf(float(tk.fuel), float(tk.fmax))
	tk.hp = minf(float(tk.hp), float(tk.hmax))

func _tz(i: int) -> float:
	return START_Z + float(TOWNS[i].mile) * UPM

func _town_near(z: float, rad: float = TOWN_R) -> int:
	for i in TOWNS.size():
		if absf(z - _tz(i)) < rad:
			return i
	return -1

func _progress() -> float:
	return clampf((float(state.truck.z) - START_Z) / (GATE_Z - START_Z), 0.0, 1.0)

func _daylight() -> float:
	var elev := sin((float(state.tod) - 0.25) * TAU)
	return smoothstep(-0.18, 0.30, elev)

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

func _k(c: Key) -> bool:
	return Input.is_physical_key_pressed(c)

func _vp() -> Vector2:
	return get_viewport().get_visible_rect().size

func _load_save() -> bool:
	var cf := ConfigFile.new()
	state.seed = randi_range(1, 2000000000)
	if cf.load(SAVE_PATH) != OK:
		return false
	state.money = int(cf.get_value("save", "money", 0))
	state.loop = int(cf.get_value("save", "loop", 0))
	var sd := int(cf.get_value("save", "seed", 0))
	if sd > 0:
		state.seed = sd
	var saved = cf.get_value("save", "ups", {})
	if saved is Dictionary:
		for k in UP_KEYS:
			state.ups[k] = int(saved.get(k, 0))
	var tk: Dictionary = state.truck
	tk.cp = clampi(int(cf.get_value("save", "cp", 0)), 0, TOWNS.size() - 1)
	tk.z = _tz(int(tk.cp))
	_refresh_caps()
	tk.fuel = float(tk.fmax)
	tk.hp = float(tk.hmax)
	return true

func _save() -> void:
	if not is_host:
		return
	var cf := ConfigFile.new()
	cf.set_value("save", "money", state.money)
	cf.set_value("save", "loop", state.loop)
	cf.set_value("save", "seed", state.seed)
	cf.set_value("save", "cp", state.truck.cp)
	cf.set_value("save", "ups", state.ups)
	cf.save(SAVE_PATH)

func _load_last_code() -> String:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		return str(cf.get_value("net", "last", ""))
	return ""

func _save_last_code(code: String) -> void:
	var cf := ConfigFile.new()
	cf.set_value("net", "last", code)
	cf.save(SETTINGS_PATH)

# ---------- MENU Y CONEXION ----------
func _build_menu() -> void:
	ui = CanvasLayer.new()
	ui.layer = 3
	add_child(ui)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(660, 0)
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	var t := Label.new()
	t.text = "SALVAGE PANIC: RUTA 51"
	t.add_theme_font_size_override("font_size", 54)
	box.add_child(t)
	var s := Label.new()
	s.text = "Conduce el camión 51 millas hasta el Área 51. Busca botín, véndelo en los pueblos y sobrevive a los aliens."
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.add_theme_font_size_override("font_size", 20)
	box.add_child(s)
	ip_edit = LineEdit.new()
	ip_edit.placeholder_text = "Código de sala (ABCDE-FGHJK) o IP"
	ip_edit.add_theme_font_size_override("font_size", 28)
	ip_edit.text = _load_last_code()
	box.add_child(ip_edit)
	var defs := [["UNIRSE A LA PARTIDA DE UN AMIGO", _join, 26, 72],
		["CREAR PARTIDA (soy el host)", _host.bind(false), 26, 72],
		["NUEVA PARTIDA (borra el progreso)", _host.bind(true), 20, 50]]
	for b in defs:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(0, int(b[3]))
		btn.add_theme_font_size_override("font_size", int(b[2]))
		btn.pressed.connect(b[1])
		box.add_child(btn)
	var tips := Label.new()
	tips.text = "El host crea la partida y comparte su CÓDIGO (sale en pantalla). El otro jugador lo escribe arriba y pulsa UNIRSE. Si no conecta: abre el puerto UDP 7777 en el router, o usad Tailscale/ZeroTier y escribid la IP."
	tips.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tips.add_theme_font_size_override("font_size", 16)
	tips.add_theme_color_override("font_color", Color("b8c0d0"))
	box.add_child(tips)
	msg = Label.new()
	msg.add_theme_font_size_override("font_size", 22)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(msg)

func _use_compression(peer: ENetMultiplayerPeer) -> void:
	if peer.host != null:
		peer.host.compress(ENetConnection.COMPRESS_ZLIB)

func _host(fresh: bool) -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 3) != OK:
		msg.text = "No se pudo abrir el puerto UDP %d (¿hay otra partida abierta?)" % PORT
		return
	_use_compression(peer)
	multiplayer.multiplayer_peer = peer
	is_host = true
	state = _default_state()
	if fresh:
		DirAccess.remove_absolute(SAVE_PATH)
		state.seed = randi_range(1, 2000000000)
	else:
		_load_save()
	_refresh_caps()
	local_ips = _collect_ips()
	upnp_state = "trying"
	upnp_thread = Thread.new()
	upnp_thread.start(_upnp_setup)
	http = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(_on_ip)
	http.request("https://api.ipify.org")
	_enter_game()
	_add_player(1)
	_save()

func _join() -> void:
	var target := _parse_target(ip_edit.text)
	if target.is_empty():
		msg.text = "Código o IP no válidos"
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(str(target.ip), int(target.port)) != OK:
		msg.text = "No se pudo iniciar la conexión"
		return
	_use_compression(peer)
	multiplayer.multiplayer_peer = peer
	_save_last_code(ip_edit.text)
	joining = true
	join_start = _now()
	msg.text = "Conectando a %s ..." % str(target.ip)

func _parse_target(text: String) -> Dictionary:
	var s := text.strip_edges()
	if s == "":
		return {}
	if s.find(".") != -1 or s.find(":") != -1:
		var parts := s.split(":")
		var port := PORT
		if parts.size() >= 2 and parts[1].is_valid_int():
			port = int(parts[1])
		return {"ip": parts[0], "port": port}
	return _decode_code(s)

func _encode_code(ip: String, port: int) -> String:
	var parts := ip.split(".")
	if parts.size() != 4:
		return ""
	var n := 0
	for p in parts:
		n = (n << 8) | (int(p) & 255)
	n = (n << 16) | (port & 0xFFFF)
	var out := ""
	for i in 10:
		out = B32[n & 31] + out
		n = n >> 5
	return out.substr(0, 5) + "-" + out.substr(5)

func _decode_code(code: String) -> Dictionary:
	var c := code.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if c.length() != 10:
		return {}
	var n := 0
	for ch in c:
		var idx := B32.find(ch)
		if idx < 0:
			return {}
		n = (n << 5) | idx
	var port := n & 0xFFFF
	var ipn := n >> 16
	var ip := "%d.%d.%d.%d" % [(ipn >> 24) & 255, (ipn >> 16) & 255, (ipn >> 8) & 255, ipn & 255]
	return {"ip": ip, "port": port}

func _collect_ips() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		var s: String = a
		if s.count(".") == 3 and not s.begins_with("127.") and not s.begins_with("169.254."):
			out.append(s)
	return out

func _room_code() -> String:
	if pub_ip == "":
		return ""
	return _encode_code(pub_ip, PORT)

# abre el puerto UDP en el router (UPnP) sin bloquear el juego
func _upnp_setup() -> void:
	var u := UPNP.new()
	var err := u.discover(2000, 2, "InternetGatewayDevice")
	if err != UPNP.UPNP_RESULT_SUCCESS:
		upnp_state = "fail"
		return
	var gw := u.get_gateway()
	if gw == null or not gw.is_valid_gateway():
		upnp_state = "fail"
		return
	var r := u.add_port_mapping(PORT, PORT, "SalvagePanic", "UDP", 0)
	if r != UPNP.UPNP_RESULT_SUCCESS:
		upnp_state = "fail"
		return
	upnp = u
	var ext := u.query_external_address()
	if pub_ip == "" and ext.count(".") == 3:
		pub_ip = ext
	upnp_state = "ok"

func _upnp_cleanup() -> void:
	if upnp != null:
		upnp.delete_port_mapping(PORT, "UDP")
		upnp = null

func _on_ip(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if code != 200:
		return
	var s := body.get_string_from_utf8().strip_edges()
	if s.count(".") == 3 and s.length() < 16:
		pub_ip = s

func _poll_net() -> void:
	if upnp_thread != null and not upnp_thread.is_alive():
		upnp_thread.wait_to_finish()
		upnp_thread = null
	if joining and _now() - join_start > 12.0:
		joining = false
		multiplayer.multiplayer_peer = null
		msg.text = "Sin respuesta del host. Revisa el código, que el host tenga la partida abierta y el puerto UDP %d abierto." % PORT

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_upnp_cleanup()

func _quit_to_menu() -> void:
	_upnp_cleanup()
	multiplayer.multiplayer_peer = null
	get_tree().reload_current_scene()

func _on_connected() -> void:
	joining = false
	_enter_game()

func _enter_game() -> void:
	in_game = true
	uid = multiplayer.get_unique_id()
	ui.hide()
	_setup_mic()
	shop_open = true
	if not engine.playing:
		engine.play()

func _on_conn_failed() -> void:
	joining = false
	msg.text = "No se pudo conectar. Revisa el código y que el host esté en línea."

func _on_server_gone() -> void:
	_quit_to_menu()

func _on_peer_connected(id: int) -> void:
	if is_host:
		_add_player(id)

func _on_peer_disconnected(id: int) -> void:
	if is_host:
		state.players.erase(id)
		pex.erase(id)
		inputs.erase(id)

# ---------- RED ----------
@rpc("any_peer", "unreliable_ordered")
func send_input(inp: Dictionary) -> void:
	if is_host:
		inputs[multiplayer.get_remote_sender_id()] = inp

@rpc("authority", "unreliable_ordered")
func sync_state(s: Dictionary) -> void:
	state = s

@rpc("any_peer", "reliable")
func shop_req(action: String, arg: String) -> void:
	if is_host:
		_shop_do(multiplayer.get_remote_sender_id(), action, arg)

@rpc("authority", "call_local", "unreliable")
func fx_shot(sid: int, from: Vector2, to: Vector2, _hit: bool) -> void:
	var a := Vector3(from.x, 1.3, from.y)
	var b := Vector3(to.x, 1.0, to.y)
	_tracer(a, b, Color("ffe9a0"))
	_burst(b, Color("b7ff6b"), 4)
	pflash[sid] = _now() + 0.08
	_play("shot")

@rpc("authority", "call_local", "reliable")
func fx_r(kind: String, pos: Vector2, a: int, b: int, s: String) -> void:
	var wp := Vector3(pos.x, 1.2, pos.y)
	match kind:
		"banner":
			banner_text = s
			banner_until = _now() + 4.5
			_play("town")
		"boss":
			banner_text = s
			banner_until = _now() + 5.0
			shake = 14.0
			_play("boss")
		"loot":
			_play("pick")
			_popup3(str(ITEMS[a].name), wp + Vector3(0, 1.6, 0), Color("ffe066"), 44)
		"pickup":
			_play("pick")
		"empty":
			_play("empty")
			_popup3("Vacío", wp + Vector3(0, 1.6, 0), Color("aab2c0"), 40)
		"dep":
			_play("bank")
			_popup3("+$%d en el camión" % b, Vector3(0, 3.0, pos.y), Color("ffe066"), 52)
			_burst(Vector3(0, 1.6, pos.y), Color("ffe066"), 10)
		"fuel":
			_play("buy")
			_popup3("+%d gasolina" % b, Vector3(0, 3.0, pos.y), Color("ff9a3c"), 52)
		"heal":
			_play("revive")
			_popup3("+%d vida al equipo" % b, Vector3(0, 3.0, pos.y), Color("6bff8a"), 52)
		"sell":
			_play("bank3")
			_popup3("VENDIDO +$%d" % b, Vector3(0, 4.0, pos.y), Color("ffe066"), 80)
			_burst(Vector3(0, 2.0, pos.y), Color("ffe066"), 20)
			shake = maxf(shake, 4.0)
		"hurt":
			if a == uid:
				hurt_flash = 1.0
				shake = maxf(shake, 8.0)
				_play("hit")
			_burst(wp, Color("ff5d5d"), 8)
		"down":
			_play("down")
			shake = maxf(shake, 10.0)
		"revive":
			_play("revive")
			_burst(wp, Color("6bff8a"), 14)
		"tdmg":
			if _now() - last_tdmg > 0.25:
				last_tdmg = _now()
				shake = maxf(shake, 4.0)
				_play("thud")
		"boom":
			_play("boom")
			_burst(wp, Color("b7ff6b") if a < 2 else Color("ff5d9a"), 10 if a < 2 else 30)
			if a >= 2:
				shake = maxf(shake, 8.0)
		"buy":
			_play("buy")
		"win":
			banner_text = s
			banner_until = _now() + 8.0
			_play("win")
		"lose":
			_play("lose")

# ---------- ENTRADA ----------
func _layout() -> Dictionary:
	var vp := _vp()
	return {"act": Vector2(vp.x - 150, vp.y - 130), "fire": Vector2(vp.x - 330, vp.y - 90),
		"spr": Vector2(vp.x - 135, vp.y - 300), "mic": Vector2(vp.x - 55, 190),
		"menu": Vector2(vp.x - 55, 270), "shop": Vector2(vp.x - 55, 350)}

func _ui_blocking() -> bool:
	return shop.visible or info_layer.visible or over_layer.visible

func _shop_ok() -> bool:
	if not in_game:
		return false
	var tk: Dictionary = state.truck
	var me = state.players.get(uid)
	if me == null or me.dn or me.seat:
		return false
	return _town_near(float(tk.z)) >= 0 and float(tk.v) < 1.5

func _toggle_info() -> void:
	info_layer.visible = not info_layer.visible

func _input(e: InputEvent) -> void:
	if not in_game:
		return
	var key := e as InputEventKey
	if key and key.pressed and not key.echo:
		if key.physical_keycode == KEY_M:
			_toggle_mic()
		elif key.physical_keycode == KEY_ESCAPE:
			_toggle_info()
		elif key.physical_keycode == KEY_B:
			if shop.visible:
				shop_open = false
			elif _shop_ok():
				shop_open = true
	var mm := e as InputEventMouseMotion
	if mm and (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
		cam_yaw -= mm.relative.x * 0.005
	if not mobile:
		return
	var lay := _layout()
	var tch := e as InputEventScreenTouch
	if tch:
		var p := tch.position
		if tch.pressed:
			if p.distance_to(lay.mic) < 46.0:
				_toggle_mic()
			elif p.distance_to(lay.menu) < 46.0:
				_toggle_info()
			elif p.distance_to(lay.shop) < 46.0 and not _ui_blocking():
				if _shop_ok():
					shop_open = true
			elif _ui_blocking():
				pass
			elif p.distance_to(lay.act) < 92.0:
				tbtn[tch.index] = "act"
				act_latch = _now() + 0.15
			elif p.distance_to(lay.fire) < 80.0:
				tbtn[tch.index] = "fire"
			elif p.distance_to(lay.spr) < 64.0:
				tbtn[tch.index] = "spr"
			elif p.x < _vp().x * 0.45:
				stick_idx = tch.index
				stick_c = p
				stick_vec = Vector2.ZERO
			else:
				cam_idx = tch.index
		else:
			tbtn.erase(tch.index)
			if tch.index == stick_idx:
				stick_idx = -1
				stick_vec = Vector2.ZERO
			if tch.index == cam_idx:
				cam_idx = -1
	var drg := e as InputEventScreenDrag
	if drg:
		if drg.index == stick_idx:
			stick_vec = ((drg.position - stick_c) / 100.0).limit_length(1.0)
		elif drg.index == cam_idx:
			cam_yaw -= drg.relative.x * 0.006

func _read_input() -> Dictionary:
	var blocked := _ui_blocking()
	var raw := Vector2(float(_k(KEY_D)) - float(_k(KEY_A)), float(_k(KEY_S)) - float(_k(KEY_W)))
	var act := _k(KEY_E) or _k(KEY_SPACE)
	var fire := _k(KEY_F)
	var spr := _k(KEY_SHIFT)
	if not mobile and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not blocked:
		fire = true
	if mobile:
		if stick_vec.length() > 0.12:
			raw = stick_vec
		var held := tbtn.values()
		act = act or held.has("act") or _now() < act_latch
		fire = fire or held.has("fire")
		spr = spr or held.has("spr")
	if blocked:
		raw = Vector2.ZERO
		act = false
		fire = false
		spr = false
	raw = raw.limit_length(1.0)
	var f := Vector2(-sin(cam_yaw), cos(cam_yaw))
	var r := Vector2(-f.y, f.x)
	var dir := f * (-raw.y) + r * raw.x
	return {"dir": dir, "thr": -raw.y, "act": act, "fire": fire, "spr": spr}

func _physics_process(delta: float) -> void:
	if not in_game:
		return
	var inp := _read_input()
	if is_host:
		inputs[1] = inp
		_simulate(delta)
		snap_t += delta
		if snap_t >= 0.05:
			snap_t = 0.0
			sync_state.rpc(state)
	else:
		send_input.rpc_id(1, inp)

# ---------- SIMULACION (solo el host) ----------
func _free_idx() -> int:
	var used := []
	for id in state.players:
		used.append(int(state.players[id].ix))
	for i in 4:
		if not used.has(i):
			return i
	return 0

func _add_player(id: int) -> void:
	var idx := _free_idx()
	var tz: float = state.truck.z
	state.players[id] = {"pos": Vector2(-0.9 + float(idx % 2) * 1.8, tz - 1.8 + floorf(idx / 2.0) * 2.2),
		"hp": _pmaxhp(), "dn": false, "cl": idx % 4, "ix": idx, "it": -1, "pr": 0.0,
		"seat": false, "ang": 0.0, "st": 1.0, "rv": 0.0}
	pex[id] = {"prev": false, "inv": 0.0, "fcd": 0.0, "tgt": -1}

func _simulate(delta: float) -> void:
	if int(state.phase) != 0:
		return
	state.tod = fposmod(float(state.tod) + delta / DAY_LEN, 1.0)
	_sim_truck(delta)
	_sim_players(delta)
	_sim_monsters(delta)
	_sim_spawn(delta)
	_sim_checks()

func _sim_truck(delta: float) -> void:
	var tk: Dictionary = state.truck
	var drv := 0
	var dcl := -1
	for id in state.players:
		var p: Dictionary = state.players[id]
		if p.seat and not p.dn:
			drv = id
			dcl = int(p.cl)
	tk.drv = drv
	var thr := 0.0
	if drv != 0:
		var inp: Dictionary = inputs.get(drv, {})
		thr = float(inp.get("thr", 0.0))
	var vmax := _max_speed()
	if dcl == 2:
		vmax *= 1.1
	if float(tk.fuel) <= 0.0:
		vmax = 0.0
	var v: float = tk.v
	if drv != 0 and thr > 0.15:
		v = move_toward(v, vmax, 3.2 * delta)
	elif drv != 0 and thr < -0.15:
		v = move_toward(v, 0.0, 7.0 * delta)
	else:
		v = move_toward(v, 0.0, (1.4 if drv != 0 else 3.5) * delta)
	var old_z: float = tk.z
	var zmax := GATE_Z + 100.0 if int(state.boss) == 2 else GATE_Z - 14.0
	var nz := old_z + v * delta
	if nz > zmax:
		nz = zmax
		v = 0.0
	var dz := nz - old_z
	tk.z = nz
	tk.v = v
	tk.fuel = maxf(0.0, float(tk.fuel) - _fuel_use() * (v / 7.0) * delta)
	for id in state.players:
		var p2: Dictionary = state.players[id]
		if p2.seat:
			continue
		var pp: Vector2 = p2.pos
		if absf(pp.x) < 2.3 and pp.y > old_z - 3.4 and pp.y < old_z + 3.4:
			p2.pos = Vector2(pp.x, pp.y + dz)

func _near_spot(pos: Vector2) -> int:
	var fl: PackedByteArray = state.spots
	var best := -1
	var bd := 3.8
	for s in spots:
		var sid: int = s.id
		if sid >= fl.size() or fl[sid] != 0:
			continue
		var d: float = pos.distance_to(s.pos)
		if d < bd:
			bd = d
			best = sid
	return best

func _near_item(pos: Vector2) -> int:
	var best := -1
	var bd := 3.0
	for it in state.items:
		var d := pos.distance_to(Vector2(float(it[2]), float(it[3])))
		if d < bd:
			bd = d
			best = int(it[0])
	return best

# que haria el boton ACCION para este jugador (lo usan el host y la interfaz)
func _act_target(id: int) -> Dictionary:
	var p = state.players.get(id)
	if p == null or p.dn:
		return {"k": ""}
	if p.seat:
		return {"k": "leave"}
	var tk: Dictionary = state.truck
	var tz: float = tk.z
	var pos: Vector2 = p.pos
	for oid in state.players:
		if oid == id:
			continue
		var o: Dictionary = state.players[oid]
		if o.dn and pos.distance_to(o.pos) < 3.2:
			return {"k": "revive", "i": oid}
	var empty: bool = int(p.it) == -1
	if empty and pos.distance_to(Vector2(0.0, tz + 4.4)) < 2.7:
		return {"k": "sit"}
	if empty:
		var si := _near_spot(pos)
		if si >= 0:
			return {"k": "search", "i": si}
		if absf(pos.x) < 5.5 and pos.y > tz - 5.0 and pos.y < tz + 9.0 and float(tk.hp) < float(tk.hmax) - 0.5:
			return {"k": "repair"}
		var ii := _near_item(pos)
		if ii >= 0:
			return {"k": "pick", "i": ii}
		return {"k": ""}
	return {"k": "drop"}

func _sim_players(delta: float) -> void:
	var tk: Dictionary = state.truck
	var tz: float = tk.z
	var reviving := {}
	var zmax := GATE_Z + 130.0 if int(state.boss) == 2 else GATE_Z - 3.0
	for id in state.players:
		var p: Dictionary = state.players[id]
		var x: Dictionary = pex[id]
		var inp: Dictionary = inputs.get(id, {})
		var act: bool = bool(inp.get("act", false))
		var edge: bool = act and not bool(x.prev)
		x.prev = act
		x.inv = maxf(0.0, float(x.inv) - delta)
		x.fcd = maxf(0.0, float(x.fcd) - delta)
		if p.dn:
			p.pr = 0.0
			continue
		var tg: Dictionary = _act_target(id)
		var kind := str(tg.k)
		var searching := false
		if act:
			match kind:
				"revive":
					var did := int(tg.i)
					reviving[did] = true
					var dp: Dictionary = state.players[did]
					var rate := 1.0 / 3.0
					if int(p.cl) == 1:
						rate *= 2.2
					dp.rv = float(dp.rv) + rate * delta
					if float(dp.rv) >= 1.0:
						dp.dn = false
						dp.hp = _pmaxhp() * 0.4
						dp.rv = 0.0
						fx_r.rpc("revive", dp.pos, did, 0, "")
				"leave":
					if edge:
						p.seat = false
						p.pos = Vector2(0.0, tz + 1.6)
				"sit":
					if edge:
						var taken := false
						for oid in state.players:
							if state.players[oid].seat:
								taken = true
						if not taken:
							p.seat = true
							p.pos = Vector2(0.0, tz + 4.4)
				"search":
					var sid := int(tg.i)
					if int(x.tgt) != sid:
						x.tgt = sid
						p.pr = 0.0
					searching = true
					var need := 1.8
					if int(p.cl) == 3:
						need = 0.9
					p.pr = float(p.pr) + delta / need
					if float(p.pr) >= 1.0:
						p.pr = 0.0
						x.tgt = -1
						_do_search(p, sid)
				"repair":
					var rr := 6.0
					if int(p.cl) == 2:
						rr = 18.0
					tk.hp = minf(float(tk.hmax), float(tk.hp) + rr * delta)
				"pick":
					if edge:
						_take_item(p, int(tg.i))
				"drop":
					if edge:
						_drop_item(p)
		if not searching:
			p.pr = 0.0
			x.tgt = -1
		if p.seat:
			p.pos = Vector2(0.0, tz + 4.4)
		else:
			var dir: Vector2 = inp.get("dir", Vector2.ZERO)
			dir = dir.limit_length(1.0)
			var spd := _pspeed()
			if bool(inp.get("spr", false)) and dir.length() > 0.2 and float(p.st) > 0.02:
				spd *= 1.55
				p.st = maxf(0.0, float(p.st) - delta / 3.5)
			else:
				p.st = minf(1.0, float(p.st) + delta / 5.0)
			var held := int(p.it)
			if held == 3:
				spd *= 0.65
			elif held != -1:
				spd *= 0.92
			var np: Vector2 = p.pos
			np += dir * spd * delta
			np.x = clampf(np.x, -70.0, 70.0)
			np.y = clampf(np.y, 4.0, zmax)
			p.pos = np
			if dir.length() > 0.15:
				p.ang = atan2(-dir.x, -dir.y)
			if int(p.it) != -1 and absf(np.x) < 2.2 and np.y > tz - 3.4 and np.y < tz + 3.2:
				_deposit(p)
		if bool(inp.get("fire", false)) and float(x.fcd) <= 0.0:
			_shoot(id, p, x)
	# el medico cura a los que tiene cerca
	for id in state.players:
		var m: Dictionary = state.players[id]
		if m.dn or int(m.cl) != 1:
			continue
		var mp: Vector2 = m.pos
		for oid in state.players:
			var o: Dictionary = state.players[oid]
			if o.dn:
				continue
			if mp.distance_to(o.pos) < 7.0:
				o.hp = minf(_pmaxhp(), float(o.hp) + 2.5 * delta)
	for id in state.players:
		var d: Dictionary = state.players[id]
		if d.dn and not reviving.has(id):
			d.rv = maxf(0.0, float(d.rv) - 0.4 * delta)

func _shoot(id: int, p: Dictionary, x: Dictionary) -> void:
	var cl: Dictionary = CLASSES[int(p.cl)]
	var pos: Vector2 = p.pos
	var best := float(cl.rng)
	var bi := -1
	var mons: Array = state.mons
	for i in mons.size():
		var m: Array = mons[i]
		if float(m[M_HP]) <= 0.0:
			continue
		var d := pos.distance_to(Vector2(float(m[M_X]), float(m[M_Z])))
		if d < best:
			best = d
			bi = i
	if bi < 0:
		return
	var tm: Array = mons[bi]
	tm[M_HP] = float(tm[M_HP]) - float(cl.dmg) * _dmg_mult() * randf_range(0.85, 1.15)
	var tpos := Vector2(float(tm[M_X]), float(tm[M_Z]))
	p.ang = atan2(-(tpos.x - pos.x), -(tpos.y - pos.y))
	x.fcd = float(cl.cd)
	fx_shot.rpc(id, pos, tpos, true)

func _hurt_player(id: int, dmg: float) -> void:
	var p: Dictionary = state.players[id]
	var x: Dictionary = pex[id]
	if float(x.inv) > 0.0:
		return
	x.inv = 0.4
	p.hp = float(p.hp) - dmg
	fx_r.rpc("hurt", p.pos, id, int(dmg), "")
	if float(p.hp) <= 0.0:
		p.hp = 0.0
		p.dn = true
		p.seat = false
		p.rv = 0.0
		if int(p.it) != -1:
			_drop_item(p)
		fx_r.rpc("down", p.pos, id, 0, "")

func _spawn_item(kind: int, pos: Vector2) -> void:
	seq += 1
	state.items.append([seq, kind, pos.x, pos.y])
	if state.items.size() > 50:
		state.items.remove_at(0)

func _drop_item(p: Dictionary) -> void:
	var pos: Vector2 = p.pos
	_spawn_item(int(p.it), pos + Vector2(0.0, 1.4))
	p.it = -1

func _take_item(p: Dictionary, iid: int) -> void:
	var items: Array = state.items
	for i in items.size():
		var it: Array = items[i]
		if int(it[0]) == iid:
			p.it = int(it[1])
			fx_r.rpc("pickup", p.pos, int(it[1]), 0, "")
			items.remove_at(i)
			return

func _deposit(p: Dictionary) -> void:
	var kind := int(p.it)
	p.it = -1
	var tk: Dictionary = state.truck
	var pos := Vector2(0.0, float(tk.z))
	match kind:
		4:
			tk.fuel = minf(float(tk.fmax), float(tk.fuel) + 30.0)
			fx_r.rpc("fuel", pos, kind, 30, "")
		5:
			for oid in state.players:
				var o: Dictionary = state.players[oid]
				if not o.dn:
					o.hp = minf(_pmaxhp(), float(o.hp) + 45.0)
			fx_r.rpc("heal", pos, kind, 45, "")
		_:
			var val := int(ITEMS[kind].value)
			if int(p.cl) == 3:
				val = int(val * 1.15)
			tk.cargo = int(tk.cargo) + val
			fx_r.rpc("dep", pos, kind, val, "")

func _do_search(p: Dictionary, sid: int) -> void:
	var fl: PackedByteArray = state.spots
	if sid >= 0 and sid < fl.size():
		fl[sid] = 1
		state.spots = fl
	var s: Dictionary = spots[sid]
	var pos: Vector2 = p.pos
	if randf() < 0.1:
		fx_r.rpc("empty", pos, 0, 0, "")
		return
	var w: Array = LOOT_W[int(s.t)]
	var tot := 0
	for v in w:
		tot += int(v)
	var r := randi_range(0, tot - 1)
	var kind := 0
	for i in w.size():
		r -= int(w[i])
		if r < 0:
			kind = i
			break
	p.it = kind
	fx_r.rpc("loot", pos, kind, 0, "")

func _on_mon_death(m: Array) -> void:
	state.kills = int(state.kills) + 1
	var pos := Vector2(float(m[M_X]), float(m[M_Z]))
	var t := int(m[M_T])
	fx_r.rpc("boom", pos, t, 0, "")
	if t == 2 or randf() < (0.06 if t == 1 else 0.04):
		_spawn_item(6, pos)
	if t == 2 and randf() < 0.5:
		_spawn_item(4, pos + Vector2(1.5, 0.0))
	if t == 3:
		state.boss = 2
		state.phase = 2
		state.cause = "boss"
		fx_r.rpc("win", Vector2.ZERO, 0, 0, "¡Derrotaste al jefe del Área 51!")
		_save()

func _spawn_mon(t: int, pos: Vector2) -> void:
	var st: Dictionary = MON[t]
	seq += 1
	var prog := _progress()
	if t == 3:
		prog = 0.0
	var hp := float(st.hp) * (1.0 + 0.9 * prog) * (1.0 + 0.35 * float(state.loop))
	state.mons.append([seq, t, pos.x, pos.y, hp, hp, 0.0])
	mex[seq] = {"cd": randf_range(0.2, 1.0)}

func _sim_monsters(delta: float) -> void:
	var tk: Dictionary = state.truck
	var tz: float = tk.z
	var v: float = tk.v
	var mons: Array = state.mons
	var i := mons.size() - 1
	while i >= 0:
		var dead: Array = mons[i]
		var gone := false
		if float(dead[M_HP]) <= 0.0:
			_on_mon_death(dead)
			gone = true
		elif int(dead[M_T]) != 3 and absf(float(dead[M_Z]) - tz) > 120.0:
			gone = true
		if gone:
			mex.erase(int(dead[M_ID]))
			mons.remove_at(i)
		i -= 1
	var night := 1.0 - _daylight()
	var z_lo := tz - 3.0
	var z_hi := tz + 7.6
	for idx in mons.size():
		var m: Array = mons[idx]
		var t := int(m[M_T])
		var st: Dictionary = MON[t]
		var ex: Dictionary = mex[int(m[M_ID])]
		ex.cd = maxf(0.0, float(ex.cd) - delta)
		var pos := Vector2(float(m[M_X]), float(m[M_Z]))
		var tp_id := 0
		var best := 1.0e9
		for id in state.players:
			var p: Dictionary = state.players[id]
			if p.dn or p.seat:
				continue
			var dd: float = pos.distance_to(p.pos)
			if dd < best:
				best = dd
				tp_id = id
		var truck_pt := Vector2(clampf(pos.x, -1.7, 1.7), clampf(pos.y, z_lo, z_hi))
		var d_truck := pos.distance_to(truck_pt)
		var go_truck := tp_id == 0 or best > 38.0 or (t >= 2 and d_truck < 26.0)
		var tgt := truck_pt
		if not go_truck:
			tgt = state.players[tp_id].pos
		var dist := pos.distance_to(tgt)
		var spd := float(st.spd) * (1.0 + 0.12 * night)
		if dist > float(st.reach) * 0.8:
			var step := (tgt - pos).normalized() * spd * delta
			pos += step
			m[M_ANG] = atan2(-step.x, -step.y)
		if dist <= float(st.reach) and float(ex.cd) <= 0.0:
			ex.cd = float(st.cd)
			if go_truck:
				var tdmg := float(st.dmg) * (1.0 if t >= 2 else 0.35)
				tk.hp = float(tk.hp) - tdmg
				fx_r.rpc("tdmg", Vector2(pos.x, tz), 0, 0, "")
			else:
				_hurt_player(tp_id, float(st.dmg) * (1.0 + 0.15 * float(state.loop)))
		m[M_X] = pos.x
		m[M_Z] = pos.y
		# embestida del camion
		if v > 2.0 and absf(pos.x) < 2.7 and pos.y > tz + 4.5 and pos.y < tz + 9.0:
			if t <= 1:
				m[M_HP] = 0.0
			else:
				m[M_HP] = float(m[M_HP]) - 70.0 * delta * (v / 7.0)
				tk.hp = float(tk.hp) - 3.0 * delta
				v = minf(v, 2.2)
				tk.v = v
	# el jefe invoca esbirros
	if int(state.boss) == 1:
		minion_t -= delta
		if minion_t <= 0.0:
			minion_t = 7.0
			for m2 in mons:
				if int(m2[M_T]) == 3 and mons.size() < 16:
					for k in 2:
						_spawn_mon(0, Vector2(float(m2[M_X]) + randf_range(-5.0, 5.0), float(m2[M_Z]) + randf_range(-5.0, 5.0)))

func _sim_spawn(delta: float) -> void:
	spawn_t -= delta
	if spawn_t > 0.0:
		return
	var tk: Dictionary = state.truck
	var tz: float = tk.z
	var night := 1.0 - _daylight()
	var prog := _progress()
	spawn_t = lerpf(4.2, 1.4, night) * lerpf(1.0, 0.55, prog) * randf_range(0.8, 1.2)
	if _town_near(tz) >= 0:
		return
	var cap := int(8.0 + 14.0 * prog + 8.0 * night + 3.0 * float(state.loop))
	if state.mons.size() >= cap:
		return
	var alive := false
	for id in state.players:
		if not state.players[id].dn:
			alive = true
	if not alive:
		return
	var side := 1.0 if randf() < 0.5 else -1.0
	var sp := Vector2(side * randf_range(26.0, 42.0), tz + randf_range(-30.0, 60.0))
	if _town_near(sp.y) >= 0:
		return
	var giants := 0
	for m in state.mons:
		if int(m[M_T]) == 2:
			giants += 1
	var t := 0
	var roll := randf()
	if giants < 1 + int(prog * 3.0) and roll < 0.03 + 0.10 * prog + 0.07 * night:
		t = 2
	elif roll < 0.18 + 0.25 * night + 0.20 * prog:
		t = 1
	_spawn_mon(t, sp)

func _sim_checks() -> void:
	var tk: Dictionary = state.truck
	var tz: float = tk.z
	var ti := _town_near(tz)
	if ti > int(tk.cp):
		tk.cp = ti
		fx_r.rpc("banner", Vector2.ZERO, 0, 0, "Pueblo alcanzado: %s (punto de control)" % str(TOWNS[ti].name))
		_save()
	if not boss_spawned and tz > GATE_Z - 100.0:
		boss_spawned = true
		state.boss = 1
		_spawn_mon(3, Vector2(0.0, GATE_Z + 6.0))
		fx_r.rpc("boss", Vector2.ZERO, 0, 0, "¡EL JEFE DEL ÁREA 51 SE ACERCA!")
	var alive := false
	for id in state.players:
		if not state.players[id].dn:
			alive = true
	if not alive:
		state.phase = 1
		state.cause = "Todo el equipo cayó."
		fx_r.rpc("lose", Vector2.ZERO, 0, 0, "")
	elif float(tk.hp) <= 0.0:
		tk.hp = 0.0
		state.phase = 1
		state.cause = "El camión quedó destruido."
		fx_r.rpc("lose", Vector2.ZERO, 0, 0, "")

# ---------- TIENDA / REINICIOS ----------
func _shop_do(id: int, action: String, arg: String) -> void:
	if not state.players.has(id):
		return
	var tk: Dictionary = state.truck
	var ti := _town_near(float(tk.z))
	if ti < 0 or float(tk.v) > 1.5:
		return
	var p: Dictionary = state.players[id]
	match action:
		"class":
			p.cl = clampi(int(arg), 0, CLASSES.size() - 1)
			fx_r.rpc("buy", p.pos, 0, 0, "")
		"sell":
			var cargo := int(tk.cargo)
			if cargo <= 0:
				return
			var gain := int(round(float(cargo) * float(TOWNS[ti].mult) * _sell_mult()))
			state.money = int(state.money) + gain
			tk.cargo = 0
			fx_r.rpc("sell", Vector2(0.0, float(tk.z)), 0, gain, "")
			_save()
		"fuel":
			if int(state.money) < 60 or float(tk.fuel) >= float(tk.fmax) - 1.0:
				return
			state.money = int(state.money) - 60
			tk.fuel = minf(float(tk.fmax), float(tk.fuel) + 25.0)
			fx_r.rpc("buy", p.pos, 0, 0, "")
			_save()
		"repair":
			var missing := float(tk.hmax) - float(tk.hp)
			var price := maxi(10, int(missing * 1.2))
			if missing < 1.0 or int(state.money) < price:
				return
			state.money = int(state.money) - price
			tk.hp = float(tk.hmax)
			fx_r.rpc("buy", p.pos, 0, 0, "")
			_save()
		"buy":
			if not UPS.has(arg):
				return
			var lv := _lv(arg)
			var u: Dictionary = UPS[arg]
			if lv >= int(u.maxlv):
				return
			var c := _cost(arg)
			if int(state.money) < c:
				return
			state.money = int(state.money) - c
			state.ups[arg] = lv + 1
			_refresh_caps()
			fx_r.rpc("buy", p.pos, 0, 0, "")
			_save()

func _shop_send(action: String, arg: String) -> void:
	if is_host:
		_shop_do(1, action, arg)
	else:
		shop_req.rpc_id(1, action, arg)

func _retry_pressed() -> void:
	if not is_host:
		return
	if int(state.phase) == 2:
		state.loop = int(state.loop) + 1
		state.seed = randi_range(1, 2000000000)
		state.truck.cp = 0
		boss_spawned = false
		state.boss = 0
		_reset_run(true)
	else:
		_reset_run(false)

func _reset_run(fresh: bool) -> void:
	var tk: Dictionary = state.truck
	tk.z = _tz(int(tk.cp))
	tk.v = 0.0
	tk.fuel = float(tk.fmax) * (1.0 if fresh else 0.6)
	tk.hp = float(tk.hmax)
	tk.cargo = 0
	tk.drv = 0
	state.mons = []
	state.items = []
	mex.clear()
	for id in state.players:
		var p: Dictionary = state.players[id]
		var idx := int(p.ix)
		p.pos = Vector2(-0.9 + float(idx % 2) * 1.8, float(tk.z) - 1.8 + floorf(idx / 2.0) * 2.2)
		p.hp = _pmaxhp()
		p.dn = false
		p.it = -1
		p.pr = 0.0
		p.seat = false
		p.rv = 0.0
	state.phase = 0
	state.cause = ""
	spawn_t = 4.0
	_save()

# ---------- MATERIALES Y FORMAS ----------
func _mat(c: Color, glow: float = 0.0) -> StandardMaterial3D:
	var key := "%s_%.2f" % [c.to_html(true), glow]
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	mats[key] = m
	return m

func _vmat() -> StandardMaterial3D:
	if vmat == null:
		vmat = StandardMaterial3D.new()
		vmat.vertex_color_use_as_albedo = true
		vmat.roughness = 0.9
	return vmat

func _mi(mesh: Mesh, material: Material, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = pos
	return m

func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _sph(r: float, h: float = -1.0) -> SphereMesh:
	var sp := SphereMesh.new()
	sp.radius = r
	sp.height = r * 2.0 if h < 0.0 else h
	sp.radial_segments = 12
	sp.rings = 6
	return sp

func _cyl(rt: float, rb: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = 12
	c.rings = 1
	return c

func _cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 4
	return c

func _tor(ri: float, ro: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = ri
	t.outer_radius = ro
	t.rings = 24
	t.ring_segments = 6
	return t

func _label(t: String, size: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = col
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	return l

func _multi(mesh: Mesh, xf: Array, cols: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _vmat()
	return mi

func _xf(sc: Vector3, pos: Vector3, yaw: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(sc), pos)

# ---------- MUNDO 3D ----------
func _build_world_base() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8fb8e8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c8d8ff")
	env.ambient_light_energy = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color("8fb8e8")
	env.fog_density = 0.004
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sun.light_energy = 1.0
	sun.shadow_enabled = not mobile
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 66.0
	cam.far = 450.0
	cam.position = Vector3(0, 8, START_Z - 12.0)
	add_child(cam)
	cam.current = true
	world = Node3D.new()
	add_child(world)
	var gm := PlaneMesh.new()
	gm.size = Vector2(900, 900)
	ground_mat = StandardMaterial3D.new()
	ground_mat.albedo_color = Color("5b8a3c")
	ground_mat.roughness = 1.0
	ground = _mi(gm, ground_mat, Vector3(0, -0.06, START_Z))
	world.add_child(ground)
	for i in 14:
		var mk := _mi(_cyl(0.0, 0.3, 0.55), _mat(Color("ffe066"), 1.6), Vector3(0, -50, 0))
		mk.visible = false
		world.add_child(mk)
		markers.append(mk)
	_build_truck()

func _ensure_world() -> void:
	var sd := int(state.get("seed", 1))
	if sd == built_seed:
		return
	built_seed = sd
	_build_scenery(sd)
	if is_host:
		var fl := PackedByteArray()
		fl.resize(spots.size())
		state.spots = fl

func _place_spot(g: Dictionary, rng: RandomNumberGenerator, zp: float, side: float, typ: int) -> void:
	var id := spots.size()
	if typ == 0:
		var door := side * rng.randf_range(9.0, 18.0)
		var cx := door + side * 3.2
		var w := rng.randf_range(5.0, 7.0)
		var d := rng.randf_range(4.8, 6.5)
		g.hb.append(_xf(Vector3(w, 3.2, d), Vector3(cx, 1.6, zp)))
		g.hbc.append(Color.from_hsv(rng.randf(), rng.randf_range(0.1, 0.35), rng.randf_range(0.65, 0.9)))
		g.hr.append(_xf(Vector3(w + 0.8, 1.9, d + 0.8), Vector3(cx, 4.1, zp)))
		g.hrc.append(Color.from_hsv(rng.randf_range(0.0, 0.1), 0.5, rng.randf_range(0.3, 0.5)))
		spots.append({"id": id, "pos": Vector2(door, zp), "t": 0})
	elif typ == 1:
		var cx2 := side * rng.randf_range(7.4, 9.0)
		var yaw := rng.randf_range(-0.5, 0.5)
		g.cb.append(_xf(Vector3(2.0, 0.9, 4.3), Vector3(cx2, 0.65, zp), yaw))
		g.cbc.append(Color.from_hsv(rng.randf(), 0.6, 0.55))
		g.cc.append(_xf(Vector3(1.7, 0.7, 2.1), Vector3(cx2, 1.4, zp), yaw))
		spots.append({"id": id, "pos": Vector2(cx2, zp), "t": 1})
	else:
		var door2 := side * rng.randf_range(11.0, 14.0)
		var cx3 := door2 + side * 2.4
		g.sb.append(_xf(Vector3(4.2, 2.8, 3.6), Vector3(cx3, 1.4, zp)))
		g.sbc.append(Color("c97b2e"))
		g.sa.append(_xf(Vector3(5.4, 0.25, 5.4), Vector3(cx3 - side * 1.2, 3.1, zp)))
		g.sac.append(Color("a83232"))
		spots.append({"id": id, "pos": Vector2(door2, zp), "t": 2})

func _build_scenery(sd: int) -> void:
	if scenery != null:
		scenery.queue_free()
	scenery = Node3D.new()
	world.add_child(scenery)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	spots = []
	var z0 := -140.0
	var z1 := GATE_Z + 340.0
	var zc := (z0 + z1) * 0.5
	var rl := z1 - z0
	# carretera y lineas
	scenery.add_child(_mi(_box(Vector3(12.0, 0.1, rl)), _mat(Color("30333a")), Vector3(0, 0.0, zc)))
	scenery.add_child(_mi(_box(Vector3(0.22, 0.12, rl)), _mat(Color("d8d8d8")), Vector3(-5.6, 0.01, zc)))
	scenery.add_child(_mi(_box(Vector3(0.22, 0.12, rl)), _mat(Color("d8d8d8")), Vector3(5.6, 0.01, zc)))
	var dx: Array = []
	var dc: Array = []
	var zz := z0
	while zz < z1:
		dx.append(_xf(Vector3(0.25, 0.05, 3.6), Vector3(0, 0.08, zz)))
		dc.append(Color("f2c744"))
		zz += 9.0
	scenery.add_child(_multi(_box(Vector3.ONE), dx, dc))
	# arboles, cactus y rocas
	var tr_x: Array = []
	var tr_c: Array = []
	var cn_x: Array = []
	var cn_c: Array = []
	var ca_x: Array = []
	var ca_c: Array = []
	var ar_x: Array = []
	var ar_c: Array = []
	var ro_x: Array = []
	var ro_c: Array = []
	for i in 1000:
		var pz := rng.randf_range(z0, z1)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var px := side * rng.randf_range(16.0, 110.0)
		if _town_near(pz, TOWN_R + 12.0) >= 0 and absf(px) < 46.0:
			continue
		var prog := clampf((pz - START_Z) / (GATE_Z - START_Z), 0.0, 1.0)
		var sc := rng.randf_range(0.8, 1.5)
		if rng.randf() < 1.0 - smoothstep(0.30, 0.65, prog):
			tr_x.append(_xf(Vector3(0.7 * sc, 3.0 * sc, 0.7 * sc), Vector3(px, 1.5 * sc, pz)))
			tr_c.append(Color("6b4a2b"))
			cn_x.append(_xf(Vector3(3.4 * sc, 3.0 * sc, 3.4 * sc), Vector3(px, 3.8 * sc, pz)))
			cn_c.append(Color(rng.randf_range(0.14, 0.26), rng.randf_range(0.38, 0.55), 0.16))
		else:
			ca_x.append(_xf(Vector3(0.9 * sc, 3.6 * sc, 0.9 * sc), Vector3(px, 1.8 * sc, pz)))
			ca_c.append(Color("4f8a46"))
			ar_x.append(_xf(Vector3(0.5 * sc, 1.4 * sc, 0.5 * sc), Vector3(px + 0.7 * sc, 2.4 * sc, pz)))
			ar_c.append(Color("4f8a46"))
	for i in 380:
		var rz := rng.randf_range(z0, z1)
		var rs := 1.0 if rng.randf() < 0.5 else -1.0
		var rx := rs * rng.randf_range(10.0, 120.0)
		if _town_near(rz, TOWN_R + 12.0) >= 0 and absf(rx) < 46.0:
			continue
		var rp := clampf((rz - START_Z) / (GATE_Z - START_Z), 0.0, 1.0)
		var sy := rng.randf_range(0.8, 2.2)
		ro_x.append(_xf(Vector3(rng.randf_range(1.2, 3.5), sy, rng.randf_range(1.2, 3.0)), Vector3(rx, sy * 0.3, rz), rng.randf() * 3.0))
		var gv := rng.randf_range(0.35, 0.55)
		ro_c.append(Color(gv + 0.1 * rp, gv, gv - 0.05 * rp))
	scenery.add_child(_multi(_cyl(0.5, 0.5, 1.0), tr_x, tr_c))
	scenery.add_child(_multi(_sph(0.5), cn_x, cn_c))
	scenery.add_child(_multi(_cyl(0.5, 0.5, 1.0), ca_x, ca_c))
	scenery.add_child(_multi(_cyl(0.5, 0.5, 1.0), ar_x, ar_c))
	scenery.add_child(_multi(_sph(0.5), ro_x, ro_c))
	# postes de luz
	var po_x: Array = []
	var po_c: Array = []
	var pzz := z0
	var flip := 1.0
	while pzz < z1:
		po_x.append(_xf(Vector3(0.22, 7.0, 0.22), Vector3(flip * 8.6, 3.5, pzz)))
		po_c.append(Color("5a4630"))
		po_x.append(_xf(Vector3(2.4, 0.18, 0.18), Vector3(flip * 8.6, 6.6, pzz)))
		po_c.append(Color("5a4630"))
		pzz += 45.0
		flip = -flip
	scenery.add_child(_multi(_box(Vector3.ONE), po_x, po_c))
	# casas, coches y paradas (lugares de busqueda)
	var g := {"hb": [], "hbc": [], "hr": [], "hrc": [], "cb": [], "cbc": [], "cc": [],
		"sb": [], "sbc": [], "sa": [], "sac": []}
	var sz := START_Z + 55.0
	while sz < GATE_Z - 100.0:
		sz += rng.randf_range(15.0, 28.0)
		var sside := 1.0 if rng.randf() < 0.5 else -1.0
		var roll := rng.randf()
		var typ := 0
		if roll >= 0.5 and roll < 0.78:
			typ = 1
		elif roll >= 0.78:
			typ = 2
		if _town_near(sz, TOWN_R) >= 0:
			continue
		_place_spot(g, rng, sz, sside, typ)
	for ti in TOWNS.size():
		var tzc := _tz(ti)
		for j in 8:
			var tside := 1.0 if j % 2 == 0 else -1.0
			_place_spot(g, rng, tzc + rng.randf_range(-38.0, 38.0), tside, 0 if j % 3 != 0 else 2)
	scenery.add_child(_multi(_box(Vector3.ONE), g.hb, g.hbc))
	var prism := PrismMesh.new()
	prism.size = Vector3.ONE
	scenery.add_child(_multi(prism, g.hr, g.hrc))
	scenery.add_child(_multi(_box(Vector3.ONE), g.cb, g.cbc))
	scenery.add_child(_multi(_box(Vector3.ONE), g.cc, _fill(g.cc.size(), Color("1d2630"))))
	scenery.add_child(_multi(_box(Vector3.ONE), g.sb, g.sbc))
	scenery.add_child(_multi(_box(Vector3.ONE), g.sa, g.sac))
	for ti2 in TOWNS.size():
		_build_town(ti2)
	_build_signs()
	_build_area51()

func _fill(n: int, c: Color) -> Array:
	var out: Array = []
	for i in n:
		out.append(c)
	return out

func _build_town(ti: int) -> void:
	var z := _tz(ti)
	var nm := str(TOWNS[ti].name)
	scenery.add_child(_mi(_box(Vector3(70.0, 0.06, 64.0)), _mat(Color("6f7480")), Vector3(0, 0.03, z)))
	# portico sobre la carretera
	for sx in [-7.5, 7.5]:
		scenery.add_child(_mi(_cyl(0.35, 0.35, 8.0), _mat(Color("4a5368")), Vector3(sx, 4.0, z - 36.0)))
	scenery.add_child(_mi(_box(Vector3(16.0, 1.8, 0.5)), _mat(Color("2a4d7a")), Vector3(0, 8.4, z - 36.0)))
	var lab := _label("%s  -  MILLA %d" % [nm, int(TOWNS[ti].mile)], 90, Color("ffffff"))
	lab.position = Vector3(0, 8.4, z - 36.5)
	scenery.add_child(lab)
	# gasolinera
	var gx := -22.0
	scenery.add_child(_mi(_box(Vector3(14.0, 0.5, 8.0)), _mat(Color("d83a3a")), Vector3(gx, 5.2, z + 8.0)))
	for cxp in [-6.0, 6.0]:
		for czp in [-3.0, 3.0]:
			scenery.add_child(_mi(_cyl(0.25, 0.25, 5.0), _mat(Color("cfd3da")), Vector3(gx + cxp, 2.5, z + 8.0 + czp)))
	for px in [-2.5, 2.5]:
		scenery.add_child(_mi(_box(Vector3(0.9, 1.8, 0.7)), _mat(Color("e8e8e8")), Vector3(gx + px, 0.9, z + 8.0)))
		scenery.add_child(_mi(_box(Vector3(0.7, 0.5, 0.05)), _mat(Color("ffe066"), 1.2), Vector3(gx + px, 1.5, z + 7.6)))
	var glab := _label("GASOLINA", 60, Color("ffe066"))
	glab.position = Vector3(gx, 6.6, z + 8.0)
	scenery.add_child(glab)
	# tienda
	scenery.add_child(_mi(_box(Vector3(12.0, 4.2, 8.0)), _mat(Color("b9a37a")), Vector3(gx - 4.0, 2.1, z - 8.0)))
	scenery.add_child(_mi(_box(Vector3(12.6, 0.4, 8.6)), _mat(Color("7a3b2b")), Vector3(gx - 4.0, 4.4, z - 8.0)))
	var slab := _label("TIENDA", 60, Color("ffffff"))
	slab.position = Vector3(gx - 4.0, 5.6, z - 8.0)
	scenery.add_child(slab)
	# farolas del pueblo
	for k in 6:
		var lx := 8.0 if k % 2 == 0 else -8.0
		var lz := z - 30.0 + float(k) * 12.0
		scenery.add_child(_mi(_cyl(0.12, 0.12, 5.0), _mat(Color("4a5368")), Vector3(lx, 2.5, lz)))
		scenery.add_child(_mi(_sph(0.35), _mat(Color("ffe9a8"), 2.0), Vector3(lx, 5.1, lz)))

func _build_signs() -> void:
	var m := 5
	while m < MILES:
		var z := START_Z + float(m) * UPM
		scenery.add_child(_mi(_cyl(0.08, 0.08, 2.6), _mat(Color("8a8f99")), Vector3(8.2, 1.3, z)))
		scenery.add_child(_mi(_box(Vector3(2.0, 1.1, 0.12)), _mat(Color("2f7a46")), Vector3(8.2, 2.7, z)))
		var l := _label("MILLA %d" % m, 40, Color.WHITE)
		l.position = Vector3(8.2, 2.7, z - 0.2)
		scenery.add_child(l)
		m += 5

func _build_area51() -> void:
	var z := GATE_Z
	var fence := _mat(Color("5d6470"))
	scenery.add_child(_mi(_box(Vector3(120.0, 5.0, 0.7)), fence, Vector3(-66.0, 2.5, z)))
	scenery.add_child(_mi(_box(Vector3(120.0, 5.0, 0.7)), fence, Vector3(66.0, 2.5, z)))
	for sx in [-7.0, 7.0]:
		scenery.add_child(_mi(_box(Vector3(2.4, 10.0, 2.4)), _mat(Color("3a3f4a")), Vector3(sx, 5.0, z)))
	scenery.add_child(_mi(_box(Vector3(16.0, 2.6, 2.4)), _mat(Color("3a3f4a")), Vector3(0, 10.5, z)))
	var lab := _label("ÁREA 51", 150, Color("6bff8a"))
	lab.position = Vector3(0, 10.5, z - 2.0)
	scenery.add_child(lab)
	gate_door = Node3D.new()
	gate_door.position = Vector3(0, 0, z)
	gate_door.add_child(_mi(_box(Vector3(11.6, 7.0, 0.5)), _mat(Color("8a93a3")), Vector3(0, 3.5, 0)))
	gate_door.add_child(_mi(_box(Vector3(11.6, 0.5, 0.6)), _mat(Color("d83a3a"), 0.8), Vector3(0, 3.5, -0.1)))
	scenery.add_child(gate_door)
	# base
	scenery.add_child(_mi(_box(Vector3(200.0, 0.08, 260.0)), _mat(Color("5c5560")), Vector3(0, 0.02, z + 140.0)))
	for hx in [-45.0, 45.0]:
		scenery.add_child(_mi(_box(Vector3(30.0, 11.0, 24.0)), _mat(Color("7b8390")), Vector3(hx, 5.5, z + 70.0)))
		scenery.add_child(_mi(_sph(15.0, 10.0), _mat(Color("9aa3b2")), Vector3(hx, 11.0, z + 70.0)))
	scenery.add_child(_mi(_sph(20.0, 24.0), _mat(Color("2c4a56"), 0.5), Vector3(0, 0.0, z + 190.0)))
	scenery.add_child(_mi(_cyl(0.6, 0.8, 14.0), _mat(Color("aab2c0")), Vector3(-70.0, 7.0, z + 110.0)))
	var dish := _mi(_sph(7.0, 3.0), _mat(Color("dfe4ee")), Vector3(-70.0, 14.5, z + 110.0))
	dish.rotation_degrees = Vector3(-40.0, 0, 0)
	scenery.add_child(dish)
	# ovni
	ufo = Node3D.new()
	ufo.position = Vector3(25.0, 26.0, z + 90.0)
	ufo.add_child(_mi(_sph(9.0, 3.4), _mat(Color("9aa3b2")), Vector3.ZERO))
	ufo.add_child(_mi(_sph(3.6, 4.6), _mat(Color("7bf0ff"), 1.2), Vector3(0, 1.6, 0)))
	ufo.add_child(_mi(_tor(8.0, 9.0), _mat(Color("6bff8a"), 2.0), Vector3(0, -0.2, 0)))
	scenery.add_child(ufo)
	var ul := OmniLight3D.new()
	ul.light_color = Color("6bff8a")
	ul.omni_range = 60.0
	ul.light_energy = 1.2
	ul.position = Vector3(25.0, 20.0, z + 90.0)
	scenery.add_child(ul)

func _build_truck() -> void:
	truck_node = Node3D.new()
	truck_node.position = Vector3(0, 0, START_Z)
	world.add_child(truck_node)
	var chassis := _mat(Color("2b2f36"))
	var body := _mat(Color("3f7f5a"))
	var rust := _mat(Color("8a5a2b"))
	truck_node.add_child(_mi(_box(Vector3(3.2, 0.5, 10.6)), chassis, Vector3(0, 0.65, 2.3)))
	truck_node.add_child(_mi(_box(Vector3(3.4, 0.3, 6.0)), rust, Vector3(0, 1.0, 0.0)))
	truck_node.add_child(_mi(_box(Vector3(0.12, 0.5, 6.0)), body, Vector3(-1.64, 1.4, 0)))
	truck_node.add_child(_mi(_box(Vector3(0.12, 0.5, 6.0)), body, Vector3(1.64, 1.4, 0)))
	truck_node.add_child(_mi(_box(Vector3(3.4, 0.5, 0.12)), body, Vector3(0, 1.4, -2.94)))
	# cabina abierta
	truck_node.add_child(_mi(_box(Vector3(3.2, 0.25, 2.8)), body, Vector3(0, 0.95, 4.4)))
	truck_node.add_child(_mi(_box(Vector3(3.4, 0.18, 3.0)), body, Vector3(0, 3.05, 4.4)))
	for px in [-1.6, 1.6]:
		for pz in [3.1, 5.7]:
			truck_node.add_child(_mi(_box(Vector3(0.14, 2.0, 0.14)), chassis, Vector3(px, 2.0, pz)))
	truck_node.add_child(_mi(_box(Vector3(3.2, 0.9, 0.12)), body, Vector3(0, 1.5, 3.0)))
	truck_node.add_child(_mi(_box(Vector3(3.0, 0.5, 0.3)), chassis, Vector3(0, 1.5, 5.6)))
	truck_node.add_child(_mi(_box(Vector3(3.0, 1.1, 0.06)), _mat(Color(0.6, 0.85, 1.0, 0.35)), Vector3(0, 2.4, 5.8)))
	truck_node.add_child(_mi(_box(Vector3(3.0, 1.0, 1.9)), body, Vector3(0, 1.5, 6.7)))
	truck_node.add_child(_mi(_box(Vector3(2.6, 0.6, 0.1)), chassis, Vector3(0, 1.4, 7.68)))
	truck_node.add_child(_mi(_box(Vector3(3.4, 0.3, 0.3)), chassis, Vector3(0, 0.8, 7.8)))
	for hx in [-1.0, 1.0]:
		truck_node.add_child(_mi(_sph(0.2), _mat(Color("fff2b0"), 1.5), Vector3(hx, 1.6, 7.7)))
		var sl := SpotLight3D.new()
		sl.position = Vector3(hx, 1.6, 7.8)
		sl.rotation_degrees = Vector3(-4.0, 180.0, 0.0)
		sl.spot_range = 60.0
		sl.spot_angle = 32.0
		sl.light_energy = 0.0
		truck_node.add_child(sl)
		head_lights.append(sl)
	omni = OmniLight3D.new()
	omni.position = Vector3(0, 4.2, 1.0)
	omni.omni_range = 22.0
	omni.light_color = Color("ffe9b8")
	omni.light_energy = 0.0
	truck_node.add_child(omni)
	for wz in [-1.8, 1.2, 6.2]:
		for sx in [-1.6, 1.6]:
			var pivot := Node3D.new()
			pivot.position = Vector3(sx, 0.55, wz)
			var wm := _mi(_cyl(0.55, 0.55, 0.45), _mat(Color("15171c")))
			wm.rotation_degrees = Vector3(0, 0, 90)
			pivot.add_child(wm)
			pivot.add_child(_mi(_box(Vector3(0.5, 0.2, 0.2)), _mat(Color("8a8f99")), Vector3(0, 0, 0)))
			truck_node.add_child(pivot)
			wheels.append(pivot)
	var cv := Node3D.new()
	cv.position = Vector3(0, 1.15, -0.2)
	truck_node.add_child(cv)
	var cols := [Color("9aa3b2"), Color("4cc9f0"), Color("c77dff"), Color("ffd700"), Color("ff9a3c"), Color("6c7480")]
	for i in 6:
		var b := _mi(_box(Vector3(0.9, 0.7, 0.9)), _mat(cols[i]), Vector3(-0.8 + float(i % 3) * 0.8, 0.35 + floorf(i / 3.0) * 0.7, -1.2 + float(i % 2) * 1.5))
		b.visible = false
		cv.add_child(b)
		cargo_boxes.append(b)
	smoke = CPUParticles3D.new()
	smoke.amount = 18
	smoke.lifetime = 1.4
	smoke.direction = Vector3.UP
	smoke.spread = 25.0
	smoke.gravity = Vector3(0, 1.2, 0)
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 2.0
	smoke.mesh = _sph(0.3)
	smoke.material_override = _mat(Color(0.18, 0.18, 0.18, 0.7))
	smoke.local_coords = false
	smoke.position = Vector3(0, 2.1, 6.5)
	smoke.emitting = false
	truck_node.add_child(smoke)

func _make_player(idx: int) -> Node3D:
	var col: Color = COLORS[idx % 4]
	var n := Node3D.new()
	var body := _mi(_cap(0.32, 1.25), _mat(col), Vector3(0, 0.72, 0))
	n.add_child(body)
	n.add_child(_mi(_sph(0.26), _mat(Color("f1c9a5")), Vector3(0, 1.5, 0)))
	n.add_child(_mi(_box(Vector3(0.12, 0.12, 0.6)), _mat(Color("22252d")), Vector3(0.25, 1.0, -0.35)))
	var ring := _mi(_tor(0.5, 0.58), _mat(col, 0.6), Vector3(0, 0.04, 0))
	n.add_child(ring)
	var flash := _mi(_sph(0.16), _mat(Color("ffe9a0"), 2.0), Vector3(0.25, 1.0, -0.75))
	flash.visible = false
	n.add_child(flash)
	var talk := _mi(_tor(0.7, 0.78), _mat(Color("5dafff"), 1.5), Vector3(0, 0.06, 0))
	talk.visible = false
	n.add_child(talk)
	var acc := Node3D.new()
	n.add_child(acc)
	var carry := Node3D.new()
	carry.position = Vector3(0, 2.3, 0)
	n.add_child(carry)
	var tag := _label("", 34, Color.WHITE)
	tag.position = Vector3(0, 2.75, 0)
	n.add_child(tag)
	n.set_meta("p", {"body": body, "talk": talk, "flash": flash, "acc": acc, "carry": carry,
		"tag": tag, "col": col, "cl": -1, "item": -2})
	return n

func _set_class_vis(meta: Dictionary, cl: int) -> void:
	var acc: Node3D = meta.acc
	for c in acc.get_children():
		c.queue_free()
	match cl:
		0:
			acc.add_child(_mi(_sph(0.29, 0.36), _mat(Color("4b5a3a")), Vector3(0, 1.68, 0)))
		1:
			acc.add_child(_mi(_box(Vector3(0.36, 0.1, 0.04)), _mat(Color("ffffff")), Vector3(0, 0.95, 0.35)))
			acc.add_child(_mi(_box(Vector3(0.1, 0.36, 0.04)), _mat(Color("ff3b3b")), Vector3(0, 0.95, 0.36)))
			acc.add_child(_mi(_cyl(0.27, 0.27, 0.12), _mat(Color("ffffff")), Vector3(0, 1.7, 0)))
		2:
			acc.add_child(_mi(_cyl(0.3, 0.3, 0.14), _mat(Color("ffd23a")), Vector3(0, 1.72, 0)))
			acc.add_child(_mi(_box(Vector3(0.12, 0.7, 0.12)), _mat(Color("8a8f99")), Vector3(-0.38, 0.9, 0.1)))
		3:
			acc.add_child(_mi(_box(Vector3(0.5, 0.6, 0.3)), _mat(Color("7a4a1a")), Vector3(0, 0.9, 0.42)))
			acc.add_child(_mi(_box(Vector3(0.42, 0.1, 0.1)), _mat(Color("4cf0ff"), 1.0), Vector3(0, 1.52, -0.22)))
	meta.cl = cl

func _make_item(kind: int) -> Node3D:
	var n := Node3D.new()
	match kind:
		0:
			n.add_child(_mi(_box(Vector3(0.6, 0.4, 0.5)), _mat(Color("9aa3b2")), Vector3(0, 0.25, 0)))
			n.add_child(_mi(_cyl(0.12, 0.12, 0.3), _mat(Color("6c7480")), Vector3(0.1, 0.6, 0)))
		1:
			n.add_child(_mi(_box(Vector3(0.6, 0.35, 0.45)), _mat(Color("4cc9f0"), 0.6), Vector3(0, 0.22, 0)))
		2:
			n.add_child(_mi(_sph(0.28), _mat(Color("c77dff"), 1.2), Vector3(0, 0.35, 0)))
		3:
			n.add_child(_mi(_box(Vector3(0.9, 0.9, 0.9)), _mat(Color("3a3f4a")), Vector3(0, 0.45, 0)))
			n.add_child(_mi(_sph(0.12), _mat(Color("ffd700"), 1.0), Vector3(0, 0.5, -0.46)))
		4:
			n.add_child(_mi(_box(Vector3(0.5, 0.7, 0.28)), _mat(Color("d83a3a")), Vector3(0, 0.4, 0)))
			n.add_child(_mi(_box(Vector3(0.2, 0.15, 0.12)), _mat(Color("ffd23a")), Vector3(0.1, 0.82, 0)))
		5:
			n.add_child(_mi(_box(Vector3(0.6, 0.4, 0.4)), _mat(Color("f4f4f4")), Vector3(0, 0.25, 0)))
			n.add_child(_mi(_box(Vector3(0.36, 0.1, 0.05)), _mat(Color("ff3b3b")), Vector3(0, 0.25, -0.21)))
			n.add_child(_mi(_box(Vector3(0.1, 0.3, 0.05)), _mat(Color("ff3b3b")), Vector3(0, 0.25, -0.22)))
		_:
			n.add_child(_mi(_cyl(0.0, 0.26, 0.5), _mat(Color("6bff8a"), 1.6), Vector3(0, 0.75, 0)))
			n.add_child(_mi(_cyl(0.26, 0.0, 0.5), _mat(Color("6bff8a"), 1.6), Vector3(0, 0.25, 0)))
	return n

func _make_monster(t: int) -> Node3D:
	var n := Node3D.new()
	var sc := 1.0
	var col := Color("7fa38c")
	var eye := Color("0a0a0a")
	match t:
		1:
			sc = 0.85
			col = Color("9b7fc4")
			eye = Color("ff4040")
		2:
			sc = 3.2
			col = Color("7a2f4a")
			eye = Color("ffcc00")
		3:
			sc = 5.5
			col = Color("5a1030")
			eye = Color("ff2060")
	var root := Node3D.new()
	root.scale = Vector3(sc, sc, sc)
	n.add_child(root)
	root.add_child(_mi(_cap(0.28, 1.0), _mat(col), Vector3(0, 0.6, 0)))
	root.add_child(_mi(_sph(0.38, 0.62), _mat(col.lightened(0.12)), Vector3(0, 1.38, 0)))
	for ex in [-0.16, 0.16]:
		root.add_child(_mi(_sph(0.11), _mat(eye, 1.5 if t >= 1 else 0.0), Vector3(ex, 1.42, -0.3)))
	for ax in [-0.42, 0.42]:
		root.add_child(_mi(_box(Vector3(0.1, 0.6, 0.1)), _mat(col.darkened(0.2)), Vector3(ax, 0.75, -0.1)))
	if t >= 2:
		for k in 5:
			var sp := _mi(_cyl(0.0, 0.12, 0.5), _mat(col.darkened(0.4)), Vector3(-0.3 + float(k) * 0.15, 1.0 + float(k % 2) * 0.2, 0.32))
			sp.rotation_degrees = Vector3(40, 0, 0)
			root.add_child(sp)
	if t == 3:
		root.add_child(_mi(_sph(0.2), _mat(Color("ff2fd0"), 2.0), Vector3(0, 0.8, -0.28)))
		for hx in [-0.25, 0.25]:
			root.add_child(_mi(_cyl(0.0, 0.1, 0.6), _mat(Color("e8d8b0")), Vector3(hx, 1.85, 0)))
	var lab: Label3D = null
	if t >= 2:
		lab = _label("", 44 if t == 2 else 60, Color("ff8080"))
		lab.position = Vector3(0, 1.9 * sc + 0.5, 0)
		n.add_child(lab)
	n.set_meta("m", {"root": root, "label": lab, "t": t})
	return n

# ---------- VISTA (estado -> nodos 3D) ----------
func _ground_y(pos: Vector2, seat: bool, tz: float) -> float:
	if seat:
		return 1.05
	if absf(pos.x) < 1.75 and pos.y > tz - 3.0 and pos.y < tz + 3.0:
		return 1.18
	return 0.0

func _update_view(delta: float) -> void:
	var k := 1.0 - exp(-14.0 * delta)
	var kr := 1.0 - exp(-12.0 * delta)
	var t := _now()
	var tk: Dictionary = state.truck
	var tz: float = tk.z
	truck_z = lerpf(truck_z, tz, k)
	if absf(truck_z - tz) > 30.0:
		truck_z = tz
	truck_node.position = Vector3(0, 0, truck_z)
	var spin := float(tk.v) * delta * 1.9
	for w in wheels:
		w.rotation.x += spin
	var cargo := int(tk.cargo)
	var nbox := clampi(int(ceil(float(cargo) / 70.0)), 0, 6) if cargo > 0 else 0
	for i in cargo_boxes.size():
		cargo_boxes[i].visible = i < nbox
	var night := 1.0 - _daylight()
	for sl in head_lights:
		sl.light_energy = 3.0 * night
	omni.light_energy = 1.6 * night
	smoke.emitting = float(tk.hp) < float(tk.hmax) * 0.35
	if gate_door != null:
		gate_door.visible = int(state.boss) != 2
	if ufo != null:
		ufo.rotation.y += delta * 0.6
		ufo.position.y = 26.0 + sin(t * 0.8) * 1.5
	engine.pitch_scale = 0.7 + clampf(float(tk.v) / 7.0, 0.0, 1.4) * 0.9
	engine.volume_db = -22.0 + clampf(float(tk.v) / 7.0, 0.0, 1.0) * 10.0 if int(tk.drv) != 0 else -30.0
	# jugadores
	for id in state.players:
		var p: Dictionary = state.players[id]
		var n: Node3D = pnodes.get(id)
		var ppos: Vector2 = p.pos
		var seat: bool = p.seat
		var gy := _ground_y(ppos, seat, tz)
		var tp := Vector3(ppos.x, gy, ppos.y)
		if n == null:
			n = _make_player(int(p.ix))
			world.add_child(n)
			n.position = tp
			pnodes[id] = n
		var meta: Dictionary = n.get_meta("p")
		var dv := tp - n.position
		n.position = n.position.lerp(tp, k)
		var down: bool = p.dn
		n.rotation.y = lerp_angle(n.rotation.y, float(p.ang), kr)
		var body: MeshInstance3D = meta.body
		var moving := Vector2(dv.x, dv.z).length() > 0.04
		body.position.y = 0.3 if down else 0.72 + (0.05 * absf(sin(t * 12.0)) if moving and not seat else 0.0)
		body.rotation_degrees.x = 90.0 if down else 0.0
		body.material_override = _mat(Color("777777")) if down else _mat(meta.col)
		var talk: MeshInstance3D = meta.talk
		talk.visible = talking.get(id, 0.0) > t
		var flash: MeshInstance3D = meta.flash
		flash.visible = float(pflash.get(id, 0.0)) > t
		if int(meta.cl) != int(p.cl):
			_set_class_vis(meta, int(p.cl))
		var carry: Node3D = meta.carry
		if int(meta.item) != int(p.it):
			for c in carry.get_children():
				c.queue_free()
			if int(p.it) != -1:
				var iv := _make_item(int(p.it))
				iv.scale = Vector3(0.8, 0.8, 0.8)
				carry.add_child(iv)
			meta.item = int(p.it)
		var tag: Label3D = meta.tag
		var cname := str(CLASSES[int(p.cl)].name)
		if down:
			tag.text = "AYUDA %d%%" % int(float(p.rv) * 100.0)
			tag.modulate = Color("ff5d5d")
		else:
			tag.text = "%s %d" % [cname, int(float(p.hp))]
			tag.modulate = Color("ffffff") if float(p.hp) > _pmaxhp() * 0.35 else Color("ff9a3c")
	for id in pnodes.keys():
		if not state.players.has(id):
			pnodes[id].queue_free()
			pnodes.erase(id)
	# monstruos
	var seen := {}
	for m in state.mons:
		var mid := int(m[M_ID])
		seen[mid] = true
		var mn: Node3D = mnodes.get(mid)
		var mt := int(m[M_T])
		var mp := Vector3(float(m[M_X]), 0.0, float(m[M_Z]))
		if mn == null:
			mn = _make_monster(mt)
			world.add_child(mn)
			mn.position = mp
			mnodes[mid] = mn
		var mmeta: Dictionary = mn.get_meta("m")
		mn.position = mn.position.lerp(mp, k)
		mn.rotation.y = lerp_angle(mn.rotation.y, float(m[M_ANG]), kr)
		var sc := 1.0
		if mt == 2:
			sc = 3.2
		elif mt == 3:
			sc = 5.5
		var root: Node3D = mmeta.root
		root.position.y = 0.08 * sc * absf(sin(t * 8.0 + float(mid)))
		var lab = mmeta.label
		if lab != null:
			lab.text = "%s %d" % [str(MON[mt].name), int(float(m[M_HP]))]
	for mid in mnodes.keys():
		if not seen.has(mid):
			mnodes[mid].queue_free()
			mnodes.erase(mid)
	# objetos en el suelo
	var seen_i := {}
	for it in state.items:
		var iid := int(it[0])
		seen_i[iid] = true
		var inode: Node3D = inodes.get(iid)
		if inode == null:
			inode = _make_item(int(it[1]))
			world.add_child(inode)
			inode.position = Vector3(float(it[2]), 0.0, float(it[3]))
			inodes[iid] = inode
		inode.rotation.y += delta * 1.5
		inode.position.y = 0.1 + 0.08 * sin(t * 4.0 + float(iid))
	for iid in inodes.keys():
		if not seen_i.has(iid):
			inodes[iid].queue_free()
			inodes.erase(iid)
	_update_markers(t)

# marcadores sobre los lugares que aun se pueden buscar
func _update_markers(t: float) -> void:
	var fl: PackedByteArray = state.spots
	var near: Array = []
	for s in spots:
		var sid: int = s.id
		if sid >= fl.size() or fl[sid] != 0:
			continue
		var dz: float = absf(float(s.pos.y) - cam_focus.z)
		if dz < 55.0:
			near.append([dz, s])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for i in markers.size():
		var mk: MeshInstance3D = markers[i]
		if i < near.size():
			var sp: Vector2 = near[i][1].pos
			mk.visible = true
			mk.position = Vector3(sp.x, 3.4 + 0.25 * sin(t * 3.0 + float(i)), sp.y)
			mk.rotation.y = t * 2.0
		else:
			mk.visible = false

func _update_env(_delta: float) -> void:
	var d := _daylight()
	var night := 1.0 - d
	var day_c := Color("8fb8e8")
	var night_c := Color("0b1020")
	var dusk := Color("e8895a")
	var sunset := clampf(1.0 - absf(d - 0.4) * 3.0, 0.0, 1.0)
	var sky := night_c.lerp(day_c, d).lerp(dusk, sunset * 0.55)
	env.background_color = sky
	env.fog_light_color = sky
	env.fog_density = 0.004 + 0.009 * night
	env.ambient_light_color = Color("2a3560").lerp(Color("c8d8ff"), d)
	env.ambient_light_energy = lerpf(0.45, 0.85, d)
	sun.light_energy = lerpf(0.05, 1.0, d)
	sun.rotation_degrees = Vector3(-18.0 - 40.0 * d, -30.0, 0.0)
	var p := _progress()
	var gc := Color("5b8a3c").lerp(Color("c9a15a"), smoothstep(0.25, 0.6, p)).lerp(Color("6b5a6e"), smoothstep(0.85, 1.0, p))
	ground_mat.albedo_color = gc
	ground.position = Vector3(cam_focus.x, -0.06, cam_focus.z)

func _update_camera(delta: float) -> void:
	var focus := Vector3(0, 0, truck_z)
	var dist := 17.0
	var hgt := 9.0
	if in_game:
		dist = 11.0
		hgt = 8.0
		var mn: Node3D = pnodes.get(uid)
		if mn != null:
			focus = mn.position
	else:
		cam_yaw += delta * 0.12
	cam_focus = cam_focus.lerp(focus, 1.0 - exp(-8.0 * delta))
	var jitter := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * shake * 0.02
	cam.position = cam_focus + Vector3(sin(cam_yaw) * dist, hgt, -cos(cam_yaw) * dist) + jitter
	cam.look_at(cam_focus + Vector3(0, 1.3, 0), Vector3.UP)

func _popup3(text: String, pos: Vector3, col: Color, size: int) -> void:
	var l := _label(text, size, col)
	l.position = pos
	world.add_child(l)
	popups.append({"n": l, "age": 0.0, "y": pos.y})

func _update_popups(delta: float) -> void:
	for q in popups:
		q.age += delta
		var lab: Label3D = q.n
		lab.position.y = float(q.y) + float(q.age) * 2.0
		var c := lab.modulate
		c.a = clampf(1.0 - float(q.age) / 1.4, 0.0, 1.0)
		lab.modulate = c
		if q.age >= 1.4:
			lab.queue_free()
	popups = popups.filter(func(q): return q.age < 1.4)

func _burst(pos: Vector3, col: Color, n: int) -> void:
	var pt := CPUParticles3D.new()
	pt.amount = n
	pt.lifetime = 0.7
	pt.one_shot = true
	pt.explosiveness = 1.0
	pt.direction = Vector3.UP
	pt.spread = 70.0
	pt.gravity = Vector3(0, -9.0, 0)
	pt.initial_velocity_min = 2.5
	pt.initial_velocity_max = 5.5
	pt.mesh = _sph(0.08)
	pt.material_override = _mat(col, 1.2)
	pt.position = pos
	world.add_child(pt)
	pt.emitting = true
	get_tree().create_timer(1.3).timeout.connect(func(): if is_instance_valid(pt): pt.queue_free())

func _tracer(a: Vector3, b: Vector3, col: Color) -> void:
	var dist := a.distance_to(b)
	if dist < 0.1:
		return
	var m := _mi(_box(Vector3(0.06, 0.06, dist)), _mat(col, 2.0))
	world.add_child(m)
	m.look_at_from_position((a + b) * 0.5, b, Vector3.UP)
	get_tree().create_timer(0.07).timeout.connect(func(): if is_instance_valid(m): m.queue_free())

# ---------- SONIDO (generado por codigo) ----------
func _beep(freq: float, dur: float, vol: float = 0.3, slide: float = 0.0) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var f := freq + slide * float(i) / n
		ph += TAU * f / rate
		var e := 1.0 - float(i) / n
		data.encode_s16(i * 2, int(sin(ph) * e * vol * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

func _noise(dur: float, vol: float = 0.3) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var e := 1.0 - float(i) / n
		data.encode_s16(i * 2, int((randf() * 2.0 - 1.0) * e * e * vol * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

# zumbido de motor en bucle (50 Hz, 20 ciclos exactos)
func _engine_wav() -> AudioStreamWAV:
	var rate := 22050
	var n := 8820
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var ph := TAU * 50.0 * float(i) / rate
		var s := sin(ph) + 0.55 * sin(2.0 * ph) + 0.3 * sin(3.0 * ph) + 0.15 * sin(5.0 * ph)
		data.encode_s16(i * 2, int(s * 0.16 * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w

func _build_sfx() -> void:
	sfx = {"pick": _beep(700, 0.06, 0.25), "shot": _noise(0.09, 0.22), "hit": _beep(150, 0.18, 0.4, -70),
		"thud": _beep(90, 0.12, 0.4, -30), "down": _beep(110, 0.5, 0.4, -70), "revive": _beep(600, 0.25, 0.3, 500),
		"bank": _beep(620, 0.16, 0.3, 300), "bank3": _beep(820, 0.25, 0.3, 450), "buy": _beep(880, 0.14, 0.3, 500),
		"boom": _noise(0.22, 0.35), "empty": _beep(260, 0.12, 0.25, -100), "town": _beep(520, 0.4, 0.3, 300),
		"win": _beep(700, 0.9, 0.3, 700), "lose": _beep(200, 0.9, 0.35, -150), "boss": _beep(70, 1.0, 0.5, 40)}
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		sfx_pool.append(p)
	engine = AudioStreamPlayer.new()
	engine.stream = _engine_wav()
	engine.volume_db = -30.0
	add_child(engine)

func _play(n: String) -> void:
	var p: AudioStreamPlayer = sfx_pool[sfx_i % sfx_pool.size()]
	sfx_i += 1
	p.stream = sfx[n]
	p.play()

# ---------- VOZ POR PROXIMIDAD ----------
func _setup_mic() -> void:
	var idx := AudioServer.get_bus_index("Mic")
	if idx == -1:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Mic")
		AudioServer.set_bus_mute(idx, true)
		AudioServer.add_bus_effect(idx, AudioEffectCapture.new())
	capture = AudioServer.get_bus_effect(idx, 0) as AudioEffectCapture
	var mp := AudioStreamPlayer.new()
	mp.stream = AudioStreamMicrophone.new()
	mp.bus = "Mic"
	add_child(mp)
	mp.play()

func _toggle_mic() -> void:
	mic_on = not mic_on

func _voice_tick(delta: float) -> void:
	if capture == null:
		return
	var avail := capture.get_frames_available()
	if avail <= 0:
		return
	var frames := capture.get_buffer(avail)
	if not mic_on:
		return
	var step := maxi(1, int(AudioServer.get_mix_rate() / VOICE_RATE))
	var rate := int(AudioServer.get_mix_rate() / step)
	var n := frames.size() / step
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var peak := 0.0
	for i in n:
		var s := 0.0
		for j in step:
			s += frames[i * step + j].x
		s /= step
		peak = maxf(peak, absf(s))
		bytes.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	if peak > 0.02:
		vad_hold = 0.4
	else:
		vad_hold -= delta
	if vad_hold <= 0 or n == 0:
		return
	talking[uid] = _now() + 0.3
	if is_host:
		_relay(1, bytes, rate)
	else:
		voice_send.rpc_id(1, bytes, rate)

@rpc("any_peer", "unreliable")
func voice_send(bytes: PackedByteArray, rate: int) -> void:
	if is_host:
		_relay(multiplayer.get_remote_sender_id(), bytes, rate)

@rpc("authority", "unreliable")
func voice_recv(sender: int, bytes: PackedByteArray, rate: int) -> void:
	_play_voice(sender, bytes, rate)

func _relay(sender: int, bytes: PackedByteArray, rate: int) -> void:
	for pid in multiplayer.get_peers():
		if pid != sender:
			voice_recv.rpc_id(pid, sender, bytes, rate)
	if sender != 1:
		_play_voice(sender, bytes, rate)

func _prox_vol(id: int) -> float:
	var a = state.players.get(id)
	var b = state.players.get(uid)
	if a == null or b == null:
		return 1.0
	var d: float = a.pos.distance_to(b.pos)
	return clampf(1.0 - (d - 14.0) / 45.0, 0.08, 1.0)

func _play_voice(id: int, bytes: PackedByteArray, rate: int) -> void:
	if not voices.has(id):
		var gen := AudioStreamGenerator.new()
		gen.mix_rate = AudioServer.get_mix_rate()
		gen.buffer_length = 0.4
		var pl := AudioStreamPlayer.new()
		pl.stream = gen
		add_child(pl)
		pl.play()
		voice_players[id] = pl
		voices[id] = pl.get_stream_playback()
	var pb: AudioStreamGeneratorPlayback = voices[id]
	voice_players[id].volume_db = linear_to_db(_prox_vol(id))
	talking[id] = _now() + 0.3
	var mixr := AudioServer.get_mix_rate()
	var n := bytes.size() / 2
	var out := mini(int(n * mixr / rate), pb.get_frames_available())
	for i in out:
		var s := bytes.decode_s16(mini(n - 1, int(i * rate / mixr)) * 2) / 32768.0
		pb.push_frame(Vector2(s, s))

# ---------- HUD ----------
func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 1
	add_child(hud_layer)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	hud_layer.add_child(hud)

func _t(text: String, pos: Vector2, size: int = 20, col: Color = Color.WHITE) -> void:
	hud.draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _tc(text: String, y: float, size: int, col: Color) -> void:
	hud.draw_string(ThemeDB.fallback_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, hud.size.x, size, col)

func _tr(text: String, xr: float, y: float, size: int, col: Color) -> void:
	hud.draw_string(ThemeDB.fallback_font, Vector2(xr - 400.0, y), text, HORIZONTAL_ALIGNMENT_RIGHT, 400.0, size, col)

func _tat(text: String, c: Vector2, size: int, col: Color) -> void:
	hud.draw_string(ThemeDB.fallback_font, c + Vector2(-100, 7), text, HORIZONTAL_ALIGNMENT_CENTER, 200, size, col)

func _bar(x: float, y: float, w: float, h: float, ratio: float, col: Color) -> void:
	hud.draw_rect(Rect2(x, y, w, h), Color(0, 0, 0, 0.55))
	hud.draw_rect(Rect2(x, y, w * clampf(ratio, 0.0, 1.0), h), col)

func _ctx_hint() -> String:
	var me = state.players.get(uid)
	if me == null:
		return ""
	if me.dn:
		return "Estás caído: un compañero debe revivirte (mantiene ACCIÓN cerca de ti)"
	var tg := _act_target(uid)
	match str(tg.k):
		"revive":
			return "Mantén ACCIÓN para REVIVIR"
		"leave":
			return "Palanca arriba = acelerar, abajo = frenar  ·  ACCIÓN: bajar del asiento"
		"sit":
			return "ACCIÓN: sentarte a conducir"
		"search":
			return "Mantén ACCIÓN para BUSCAR aquí"
		"repair":
			return "Mantén ACCIÓN para REPARAR el camión"
		"pick":
			return "ACCIÓN: agarrar objeto"
		"drop":
			return "Llévalo a la plataforma del camión  ·  ACCIÓN: soltar"
	if _shop_ok():
		return "Estás en un pueblo: abre la TIENDA para vender, repostar y mejorar"
	return "Busca casas, coches y paradas (flecha amarilla) · Conduce hasta el Área 51"

func _draw_hud() -> void:
	if not in_game:
		return
	var vp := hud.size
	var tk: Dictionary = state.truck
	var me = state.players.get(uid)
	var now := _now()
	if hurt_flash > 0.0:
		hud.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.8, 0.05, 0.05, 0.32 * hurt_flash))
	# ruta
	var bw := 560.0
	var bx := (vp.x - bw) * 0.5
	var prog := _progress()
	_bar(bx, 34, bw, 14, prog, Color("6bff8a"))
	for i in TOWNS.size():
		hud.draw_rect(Rect2(bx + bw * float(TOWNS[i].mile) / float(MILES) - 2.0, 29, 4, 24), Color("ffe066"))
	hud.draw_rect(Rect2(bx + bw - 4.0, 27, 7, 28), Color("ff5d5d"))
	_tc("MILLA %.1f / %d" % [prog * float(MILES), MILES], 26, 20, Color.WHITE)
	# camion
	var fr := float(tk.fuel) / float(tk.fmax)
	var hr := float(tk.hp) / float(tk.hmax)
	_bar(bx, 62, 272, 16, fr, Color("ff9a3c") if fr > 0.2 else Color("ff3b30"))
	_bar(bx + 288.0, 62, 272, 16, hr, Color("ff5d5d"))
	_t("GASOLINA %d" % int(float(tk.fuel)), Vector2(bx + 6, 76), 14, Color.WHITE)
	_t("CAMIÓN %d" % int(float(tk.hp)), Vector2(bx + 294, 76), 14, Color.WHITE)
	if float(tk.fuel) <= 0.0:
		_tc("¡SIN GASOLINA! Busca bidones rojos o repostar en un pueblo", 108, 24, Color("ff5d5d"))
	# jefe
	if int(state.boss) == 1:
		for m in state.mons:
			if int(m[M_T]) == 3:
				_bar(bx, 90, bw, 16, float(m[M_HP]) / float(m[M_MHP]), Color("ff2fd0"))
				_tc("JEFE DEL ÁREA 51", 104, 18, Color.WHITE)
	# estado del jugador
	if me != null:
		var cname := str(CLASSES[int(me.cl)].name)
		_t(cname.to_upper(), Vector2(20, 30), 22, COLORS[int(me.ix) % 4])
		_bar(20, 40, 240, 16, float(me.hp) / _pmaxhp(), Color("6bff8a"))
		_bar(20, 60, 240, 8, float(me.st), Color("5dafff"))
		if int(me.it) != -1:
			_t("Llevas: %s" % str(ITEMS[int(me.it)].name), Vector2(20, 94), 20, Color("ffe066"))
	# dinero, carga, hora
	_tr("$%d" % int(state.money), vp.x - 20.0, 40, 32, Color("ffd700"))
	_tr("Carga en camión: $%d" % int(tk.cargo), vp.x - 20.0, 68, 20, Color("ffe066"))
	var hh := int(float(state.tod) * 24.0)
	var mm := int(fposmod(float(state.tod) * 24.0, 1.0) * 60.0)
	var night := 1.0 - _daylight()
	_tr("%02d:%02d  %s" % [hh, mm, "NOCHE" if night > 0.6 else ("DÍA" if night < 0.3 else "ATARDECER")], vp.x - 20.0, 94, 20, Color("c8d8ff"))
	_tr("MIC: %s" % ("ON" if mic_on else "OFF"), vp.x - 20.0, 118, 18, Color("6bff8a") if mic_on else Color("ff5d5d"))
	# mensajes
	if now < banner_until:
		_tc(banner_text, 190, 36, Color("ffe066"))
	if me != null and float(me.pr) > 0.0:
		_bar(vp.x * 0.5 - 130.0, vp.y - 128.0, 260, 16, float(me.pr), Color("ffe066"))
		_tc("BUSCANDO...", vp.y - 134.0, 18, Color.WHITE)
	if me != null and me.dn:
		hud.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.1, 0.0, 0.0, 0.35))
		_tc("ESTÁS CAÍDO", vp.y * 0.5, 60, Color("ff5d5d"))
	_tc(_ctx_hint(), vp.y - 40.0, 22, Color("e8eefc"))
	if is_host and state.players.size() < 2:
		var code := _room_code()
		_t("Código de sala: %s" % (code if code != "" else "obteniendo IP pública..."), Vector2(20, vp.y - 14.0), 20, Color("aab2c0"))
	if mobile:
		var lay := _layout()
		var stick_pos := Vector2(170, vp.y - 160)
		if stick_idx != -1:
			stick_pos = stick_c
		hud.draw_circle(stick_pos, 100.0, Color(1, 1, 1, 0.10))
		hud.draw_circle(stick_pos + stick_vec * 70.0, 40.0, Color(1, 1, 1, 0.35))
		var tg := _act_target(uid)
		var alabel: String = {"revive": "REVIVIR", "leave": "BAJAR", "sit": "SENTAR", "search": "BUSCAR", "repair": "REPARAR",
			"pick": "AGARRAR", "drop": "SOLTAR"}.get(str(tg.k), "ACCIÓN")
		var items := [[lay.act, 80.0, alabel], [lay.fire, 68.0, "DISPARO"], [lay.spr, 54.0, "CORRER"],
			[lay.mic, 40.0, "MIC"], [lay.menu, 40.0, "MENÚ"]]
		if _shop_ok():
			items.append([lay.shop, 40.0, "TIENDA"])
		for b in items:
			hud.draw_circle(b[0], b[1], Color(1, 1, 1, 0.18))
			_tat(str(b[2]), b[0], 16 if float(b[1]) < 60.0 else 20, Color.WHITE)

# ---------- TIENDA ----------
func _mkbtn(text: String, w: float, h: float, fs: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", fs)
	return b

func _build_shop() -> void:
	shop = CanvasLayer.new()
	shop.layer = 2
	add_child(shop)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(1000, 0)
	vb.add_theme_constant_override("separation", 7)
	panel.add_child(vb)
	shop_title = Label.new()
	shop_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_title.add_theme_font_size_override("font_size", 34)
	vb.add_child(shop_title)
	shop_info = Label.new()
	shop_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_info.add_theme_font_size_override("font_size", 22)
	shop_info.add_theme_color_override("font_color", Color("ffe066"))
	vb.add_child(shop_info)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 8)
	vb.add_child(crow)
	for i in CLASSES.size():
		var cb := _mkbtn("", 242, 62, 17)
		cb.pressed.connect(_shop_send.bind("class", str(i)))
		crow.add_child(cb)
		class_btns.append(cb)
	var arow := HBoxContainer.new()
	arow.add_theme_constant_override("separation", 8)
	vb.add_child(arow)
	sell_btn = _mkbtn("", 326, 62, 19)
	sell_btn.pressed.connect(_shop_send.bind("sell", ""))
	arow.add_child(sell_btn)
	fuel_btn = _mkbtn("", 326, 62, 19)
	fuel_btn.pressed.connect(_shop_send.bind("fuel", ""))
	arow.add_child(fuel_btn)
	fix_btn = _mkbtn("", 326, 62, 19)
	fix_btn.pressed.connect(_shop_send.bind("repair", ""))
	arow.add_child(fix_btn)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 7)
	vb.add_child(grid)
	for key in UP_KEYS:
		var b := _mkbtn("", 496, 60, 18)
		b.pressed.connect(_shop_send.bind("buy", key))
		grid.add_child(b)
		up_btns[key] = b
	var close := _mkbtn("CERRAR Y SEGUIR (B)", 0, 60, 24)
	close.pressed.connect(func(): shop_open = false)
	vb.add_child(close)
	shop.visible = false

func _refresh_shop() -> void:
	var tk: Dictionary = state.truck
	var ti := _town_near(float(tk.z))
	if ti < 0:
		return
	var money := int(state.money)
	var me = state.players.get(uid)
	shop_title.text = "%s  ·  Milla %d" % [str(TOWNS[ti].name), int(TOWNS[ti].mile)]
	var cargo := int(tk.cargo)
	var pay := int(round(float(cargo) * float(TOWNS[ti].mult) * _sell_mult()))
	shop_info.text = "Dinero: $%d      Carga en el camión: $%d (aquí pagan $%d)" % [money, cargo, pay]
	for i in class_btns.size():
		var cb: Button = class_btns[i]
		var cur: bool = me != null and int(me.cl) == i
		cb.text = "%s%s\n%s" % [str(CLASSES[i].name), "  (ACTUAL)" if cur else "", str(CLASSES[i].desc)]
		cb.disabled = cur
	sell_btn.text = "VENDER CARGA\n+$%d" % pay
	sell_btn.disabled = cargo <= 0
	fuel_btn.text = "GASOLINA +25\n$60  (%d/%d)" % [int(float(tk.fuel)), int(float(tk.fmax))]
	fuel_btn.disabled = money < 60 or float(tk.fuel) >= float(tk.fmax) - 1.0
	var missing := float(tk.hmax) - float(tk.hp)
	var price := maxi(10, int(missing * 1.2))
	fix_btn.text = "REPARAR CAMIÓN\n$%d  (%d/%d)" % [price if missing >= 1.0 else 0, int(float(tk.hp)), int(float(tk.hmax))]
	fix_btn.disabled = missing < 1.0 or money < price
	for key in UP_KEYS:
		var b: Button = up_btns[key]
		var lv := _lv(key)
		var u: Dictionary = UPS[key]
		if lv >= int(u.maxlv):
			b.text = "%s  [MÁX]\n%s" % [str(u.name), str(u.desc)]
			b.disabled = true
		else:
			var c := _cost(key)
			b.text = "%s  Nv %d/%d  ·  $%d\n%s" % [str(u.name), lv, int(u.maxlv), c, str(u.desc)]
			b.disabled = money < c

# ---------- FIN DE PARTIDA / MENU DE SALA ----------
func _build_overlay() -> void:
	over_layer = CanvasLayer.new()
	over_layer.layer = 4
	add_child(over_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	over_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	over_layer.add_child(center)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(760, 0)
	vb.add_theme_constant_override("separation", 14)
	center.add_child(vb)
	over_title = Label.new()
	over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_title.add_theme_font_size_override("font_size", 56)
	vb.add_child(over_title)
	over_info = Label.new()
	over_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	over_info.add_theme_font_size_override("font_size", 24)
	vb.add_child(over_info)
	over_btn = _mkbtn("", 0, 80, 28)
	over_btn.pressed.connect(_retry_pressed)
	vb.add_child(over_btn)
	over_layer.visible = false

func _build_info() -> void:
	info_layer = CanvasLayer.new()
	info_layer.layer = 5
	add_child(info_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	info_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	info_layer.add_child(center)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(760, 0)
	vb.add_theme_constant_override("separation", 12)
	center.add_child(vb)
	info_label = Label.new()
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.add_theme_font_size_override("font_size", 22)
	vb.add_child(info_label)
	var mic := _mkbtn("Activar / silenciar micrófono", 0, 60, 22)
	mic.pressed.connect(_toggle_mic)
	vb.add_child(mic)
	var close := _mkbtn("Cerrar", 0, 60, 22)
	close.pressed.connect(_toggle_info)
	vb.add_child(close)
	var quit := _mkbtn("Salir al menú principal", 0, 60, 22)
	quit.pressed.connect(_quit_to_menu)
	vb.add_child(quit)
	info_layer.visible = false

func _info_text() -> String:
	var s := "MENÚ DE LA PARTIDA\n\n"
	if is_host:
		var code := _room_code()
		s += "Código de sala (compártelo con tu amigo): %s\n" % (code if code != "" else "obteniendo IP pública...")
		s += "IP pública: %s   Puerto UDP: %d\n" % [pub_ip if pub_ip != "" else "?", PORT]
		s += "IP local / VPN: %s\n" % (", ".join(PackedStringArray(local_ips)) if local_ips.size() > 0 else "?")
		match upnp_state:
			"ok":
				s += "Router: puerto abierto automáticamente (UPnP).\n"
			"fail":
				s += "Router: UPnP no disponible. Abre el puerto UDP %d hacia este equipo o usad Tailscale/ZeroTier (el amigo escribe la IP de la VPN en vez del código).\n" % PORT
			_:
				s += "Router: abriendo puerto...\n"
		s += "Jugadores conectados: %d / 4\n" % state.players.size()
	else:
		s += "Conectado a la partida del host.\n"
	s += "\nPC: WASD mover · E acción · F o clic disparar · SHIFT correr · B tienda · M micrófono · flechas girar cámara\n"
	s += "Conducir: siéntate en la cabina (ACCIÓN), palanca arriba = acelerar, abajo = frenar."
	return s

func _refresh_ui() -> void:
	if not in_game:
		return
	var me = state.players.get(uid)
	if me != null and shop_open and not _shop_ok():
		shop_open = false
	shop.visible = shop_open and _shop_ok()
	if shop.visible:
		_refresh_shop()
	var ph := int(state.phase)
	over_layer.visible = ph != 0
	if ph != 0:
		var tk: Dictionary = state.truck
		if ph == 1:
			over_title.text = "VIAJE FRACASADO"
			over_info.text = "%s\nVolveréis al último pueblo (%s). Se pierde la carga del camión; el dinero y las mejoras se conservan." % [str(state.cause), str(TOWNS[int(tk.cp)].name)]
			over_btn.text = ("REINTENTAR DESDE %s" % str(TOWNS[int(tk.cp)].name).to_upper()) if is_host else "Esperando al host..."
		else:
			over_title.text = "¡VICTORIA!"
			over_info.text = "Llegasteis al Área 51 y derrotasteis al jefe. Monstruos abatidos: %d" % int(state.kills)
			over_btn.text = "NUEVA RUTA (más difícil)" if is_host else "Esperando al host..."
		over_btn.disabled = not is_host
	if info_layer.visible:
		info_label.text = _info_text()

# ---------- BUCLE ----------
func _process(delta: float) -> void:
	_voice_tick(delta)
	_poll_net()
	shake = maxf(0.0, shake - 30.0 * delta)
	hurt_flash = maxf(0.0, hurt_flash - 2.5 * delta)
	_ensure_world()
	if in_game:
		if _k(KEY_LEFT):
			cam_yaw += 1.8 * delta
		if _k(KEY_RIGHT):
			cam_yaw -= 1.8 * delta
		_update_view(delta)
	_update_env(delta)
	_update_camera(delta)
	_update_popups(delta)
	hud.queue_redraw()
	ui_t += delta
	if ui_t > 0.15:
		ui_t = 0.0
		_refresh_ui()
