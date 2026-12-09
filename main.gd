extends Node3D
# SALVAGE PANIC: RUTA 51 - cooperativo online de 1 a 4 jugadores.
# Conduce un camion de plataforma 51 millas hasta el Area 51: busca casas y coches,
# vende en los pueblos, mejora el camion y defiendete de aliens y monstruos gigantes.
# PC: WASD mover | E o ESPACIO accion | F o clic izq. disparar | CTRL correr | SHIFT bloqueo cámara | Q esquivar | B tienda | M mic | ESC menu | clic der. girar camara, rueda o +/- zoom, flechas girar/inclinar
# Movil: stick izquierdo | botones ACCION / DISPARO / CORRER | arrastra a la derecha para girar la camara (2 dedos: zoom)

const PORT := 7777
const UPM := 80.0
const MILES := 51
const START_Z := 60.0
const GATE_Z := 4140.0
const TOWN_R := 48.0
const DAY_LEN := 260.0
const CAM_PITCH_MIN := 0.08
const CAM_PITCH_MAX := 1.4
const CAM_DIST_MIN := 3.0
const CAM_DIST_MAX := 45.0
const BAG_CAP := 5
const MOUNTS := [
	{"key": "turret", "name": "Bed Gun", "cd": 0.5, "dmg": 8.0, "per": 6.0, "rng": 22.0},
	{"key": "roof", "name": "Roof Gun", "cd": 0.5, "dmg": 10.0, "per": 8.0, "rng": 22.0},
	{"key": "auto", "name": "Auto Gun", "cd": 0.25, "dmg": 12.0, "per": 8.0, "rng": 26.0}]
const MIDBOSSES := [
	{"name": "IRONBACK", "mile": 15.0, "hp": 2400.0},
	{"name": "STILTWALKER", "mile": 26.0, "hp": 3200.0},
	{"name": "PATIENT ZERO", "mile": 36.0, "hp": 4200.0},
	{"name": "SAND WORM", "mile": 40.0, "hp": 4800.0}]
const SURVIVORS := ["Dusty", "Lulu Calloway", "Dr. Rosalind Pike", "Lucky Vance", "Earl"]
const CLASS_KIT := ["escopeta", "pistola", "pistola", "bate", "pistola", "bate", "escopeta", "pistola", "pistola", "pistola", "pistola", "pistola", "escopeta"]
const CLASS_COST := [0, 0, 0, 0, 150, 120, 180, 200, 160, 140, 170, 260, 220]
const AMMO_MAX := 60

const AMMO_START := 30
const AMMO_SHORT := {"pistol": "pistola", "shell": "escopeta", "mini": "minigun", "sniper": "sniper", "drum": "lanzagranadas"}
const WEAPONS := {
	"pistola": {"name": "Pistola compacta", "dmg": 14.0, "cd": 0.35, "rng": 26.0, "ammo": "pistol", "n": 1, "cost": 0, "desc": "Precisa, un blanco"},
	"escopeta": {"name": "Escopeta", "dmg": 10.0, "cd": 0.9, "rng": 16.0, "ammo": "shell", "n": 3, "cost": 120, "desc": "Hasta 3 blancos juntos"},
	"minigun": {"name": "Minigun", "dmg": 6.0, "cd": 0.1, "rng": 24.0, "ammo": "mini", "n": 1, "cost": 260, "desc": "Rafaga muy rapida"},
	"bate": {"name": "Bate", "dmg": 32.0, "cd": 0.65, "rng": 3.6, "ammo": "", "n": 1, "cost": 40, "desc": "Cuerpo a cuerpo, sin municion"},
	"sniper": {"name": "Heavy Sniper", "dmg": 60.0, "cd": 1.1, "rng": 40.0, "ammo": "sniper", "n": 1, "cost": 180, "desc": "Largo alcance, un blanco"},
	"drum": {"name": "Drum Launcher", "dmg": 40.0, "cd": 1.6, "rng": 20.0, "ammo": "drum", "n": 3, "cost": 240, "desc": "Explosivo: salpica a 3 objetivos"}}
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
const M_WIND := 7

const TOWNS := [
	{"name": "Haskins County", "mile": 0, "mult": 1.0},
	{"name": "Mill Creek", "mile": 10, "mult": 1.1},
	{"name": "Elder Creek", "mile": 21, "mult": 0.95},
	{"name": "Badlands", "mile": 32, "mult": 1.2},
	{"name": "Hollow Creek", "mile": 43, "mult": 1.3}]

const CLASSES := [
	{"name": "Soldado", "desc": "Más daño de fuego", "dmg": 16.0, "cd": 0.24, "rng": 26.0},
	{"name": "Médico", "desc": "Revive x2 y cura cerca", "dmg": 11.0, "cd": 0.30, "rng": 24.0},
	{"name": "Mecánico", "desc": "Repara x3, conduce mejor", "dmg": 13.0, "cd": 0.30, "rng": 24.0},
	{"name": "Chatarrero", "desc": "Busca el doble de rápido", "dmg": 12.0, "cd": 0.28, "rng": 24.0},
	{"name": "Tirador", "desc": "25% de golpes críticos (x2)", "dmg": 14.0, "cd": 0.28, "rng": 30.0},
	{"name": "Corredor", "desc": "+18% velocidad, corre gastando la mitad", "dmg": 11.0, "cd": 0.28, "rng": 24.0},
	{"name": "Tanque", "desc": "Recibe un 25% menos de daño", "dmg": 12.0, "cd": 0.30, "rng": 24.0},
	{"name": "Sigiloso", "desc": "Los aliens te detectan a menos distancia", "dmg": 13.0, "cd": 0.28, "rng": 24.0},
	{"name": "Conductor", "desc": "El camión va un 15% más rápido", "dmg": 12.0, "cd": 0.28, "rng": 24.0},
	{"name": "Negociante", "desc": "+15% al vender la carga", "dmg": 12.0, "cd": 0.28, "rng": 24.0},
	{"name": "Explorador", "desc": "Busca más rápido y encuentra más munición", "dmg": 12.0, "cd": 0.28, "rng": 24.0},
	{"name": "Lázaro", "desc": "Revive con el 70% de vida (no el 40%)", "dmg": 12.0, "cd": 0.28, "rng": 24.0},
	{"name": "Pirotécnico", "desc": "Disparos con explosión que salpica", "dmg": 12.0, "cd": 0.30, "rng": 24.0}]

const ITEMS := {
	0: {"name": "Chatarra", "value": 25},
	1: {"name": "Electrónica", "value": 55},
	2: {"name": "Joyas", "value": 95},
	3: {"name": "Caja fuerte", "value": 230},
	4: {"name": "Bidón de gasolina", "value": 0},
	5: {"name": "Botiquín", "value": 0},
	6: {"name": "Espécimen alien", "value": 200},
	8: {"name": "Cuerpo", "value": 0}}

# pesos de botin por tipo de lugar (casa, coche, parada) para los items 0..5
const LOOT_W := {
	0: [30, 22, 14, 6, 12, 16],
	1: [25, 10, 3, 0, 40, 10],
	2: [15, 15, 15, 10, 25, 20]}

const MON := {
	0: {"name": "Gris", "hp": 40.0, "spd": 4.3, "dmg": 9.0, "reach": 1.9, "cd": 1.0, "rad": 0.45, "wind": 0.45},
	1: {"name": "Rápido", "hp": 24.0, "spd": 7.6, "dmg": 7.0, "reach": 1.8, "cd": 0.8, "rad": 0.4, "wind": 0.28},
	2: {"name": "Gigante", "hp": 560.0, "spd": 3.2, "dmg": 34.0, "reach": 5.0, "cd": 1.6, "rad": 1.5, "wind": 0.9},
	3: {"name": "JEFE DEL ÁREA 51", "hp": 6500.0, "spd": 2.8, "dmg": 48.0, "reach": 7.0, "cd": 1.8, "rad": 2.2, "wind": 0.8}}

const UP_KEYS := ["engine", "tank", "armor", "eff", "boots", "dmg", "vest", "deal", "turret", "bag", "blower", "roof", "auto", "front", "tow", "ram"]
const UPS := {
	"engine": {"name": "Motor", "desc": "+8% velocidad del camión", "maxlv": 6, "base": 220, "cur": "scrap"},
	"tank": {"name": "Depósito", "desc": "+25 de gasolina máxima", "maxlv": 5, "base": 160, "cur": "scrap"},
	"armor": {"name": "Blindaje", "desc": "+30 vida del camión", "maxlv": 5, "base": 200, "cur": "scrap"},
	"eff": {"name": "Eficiencia", "desc": "-8% consumo de gasolina", "maxlv": 5, "base": 180, "cur": "scrap"},
	"boots": {"name": "Botas", "desc": "+8% velocidad a pie", "maxlv": 5, "base": 150},
	"dmg": {"name": "Munición", "desc": "+12% daño de armas", "maxlv": 8, "base": 200},
	"vest": {"name": "Chaleco", "desc": "+15 vida del equipo", "maxlv": 5, "base": 180},
	"deal": {"name": "Regateo", "desc": "+10% al vender", "maxlv": 6, "base": 220},
	"turret": {"name": "Bed Gun", "desc": "Minigun en la caja: dispara sola y gasta Minigun Ammo", "maxlv": 3, "base": 200, "cur": "scrap"},
	"bag": {"name": "Mochila grande", "desc": "+1 hueco de mochila por nivel (máx. 3)", "maxlv": 3, "base": 120},
	"blower": {"name": "Soplador", "desc": "+8% velocidad máxima del camión por nivel", "maxlv": 3, "base": 350, "cur": "scrap"},
	"roof": {"name": "Roof Gun", "desc": "Segunda ametralladora en el techo, dispara sola", "maxlv": 3, "base": 450, "cur": "scrap"},
	"auto": {"name": "Auto Gun", "desc": "Dispara sola al doble de cadencia", "maxlv": 3, "base": 1200, "cur": "scrap"},
	"front": {"name": "Front Armor", "desc": "Arrolla restos y monstruos sin dañar el camión", "maxlv": 1, "base": 200, "cur": "scrap"},
	"tow": {"name": "Tow Trailer", "desc": "Remolque extra: +20% al valor de venta por nivel", "maxlv": 3, "base": 400, "cur": "scrap"},
	"ram": {"name": "Steel Ram", "desc": "Refuerzo de embestida: más daño a los monstruos arrollados", "maxlv": 3, "base": 550, "cur": "scrap"}}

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
var ammo_btn: Button
var tammo_btn: Button
var code_edit: LineEdit
var wpn_btns := {}
var pending_wsel := -1
var shift_lock := false
var shoulder := 0.0
var cnodes := {}
var cap_t := 30.0
var s4_t := 0.0
var saved_money := 0
var saved_unl := [0, 1, 2, 3]
var saved_ach := []
var saved_day := -1
var saved_streak := 0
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
var cam_pitch := 0.49
var cam_dist := 19.0
var cam_zoom_t := 19.0
var cam_touch := {}
var pinch_d := 0.0
var slam_t := 9.0
var slam_charge := 0.0
var storm_t := 0.0
var storm_next := 90.0
var ob_grid := {}
var town_seen := -1
var boss_raged := false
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
	return {"seed": 1, "loop": 0, "phase": 0, "tod": 0.30, "storm": 0.0, "money": 0, "scrap": 0, "caps": [], "rescued": 0, "objs": _objs_default(), "mboss": [0, 0, 0, 0], "unlocked": [0, 1, 2, 3], "kills": 0, "boss": 0,
		"truck": {"z": START_Z, "v": 0.0, "tammo": 60, "fuel": 100.0, "fmax": 100.0, "hp": 100.0, "hmax": 100.0,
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


func _is_scrap(key: String) -> bool:
	return str(UPS[key].get("cur", "money")) == "scrap"

# precio en su moneda: chatarra = 1/10 del coste base
func _price(key: String) -> int:
	if _is_scrap(key):
		return int(round(float(_cost(key)) / 10.0))
	return _cost(key)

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
	saved_money = int(cf.get_value("save", "money", 0))
	state.scrap = int(cf.get_value("save", "scrap", 0))
	saved_unl = cf.get_value("save", "unlocked", [0, 1, 2, 3])
	saved_ach = cf.get_value("save", "ach", [])
	saved_day = int(cf.get_value("save", "last_day", -1))
	saved_streak = int(cf.get_value("save", "streak", 0))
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
	cf.set_value("save", "money", _host_money())
	cf.set_value("save", "scrap", state.scrap)
	cf.set_value("save", "unlocked", _host_unl())
	cf.set_value("save", "ach", saved_ach)
	cf.set_value("save", "last_day", saved_day)
	cf.set_value("save", "streak", saved_streak)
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
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.05, 0.08, 0.9)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	ui.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(minf(640.0, _vp().x - 56.0), 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var t := Label.new()
	t.text = "SALVAGE PANIC"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 56)
	t.add_theme_color_override("font_color", Color("ffe066"))
	box.add_child(t)
	var st := Label.new()
	st.text = "RUTA 51  ·  De Villa Maíz al Área 51"
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.add_theme_font_size_override("font_size", 22)
	st.add_theme_color_override("font_color", Color("6bff8a"))
	box.add_child(st)

	var howp := PanelContainer.new()
	box.add_child(howp)
	var howv := VBoxContainer.new()
	howv.add_theme_constant_override("separation", 6)
	howp.add_child(howv)
	var how_title := Label.new()
	how_title.text = "CÓMO JUGAR"
	how_title.add_theme_font_size_override("font_size", 20)
	how_title.add_theme_color_override("font_color", Color("ffe066"))
	howv.add_child(how_title)
	for line in [
		"1. Sube al camión y conduce hasta el Área 51 (51 millas).",
		"2. Busca botín en casas, coches y paradas (flecha amarilla): mantén ACCIÓN.",
		"3. Vende la carga en los pueblos, repostar y mejorar en la TIENDA.",
		"4. Aguanta la noche, los aliens y las tormentas. Derrota al jefe para ganar.",
	]:
		var l := Label.new()
		l.text = line
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 17)
		howv.add_child(l)

	ip_edit = LineEdit.new()
	ip_edit.placeholder_text = "Código de sala (ABCDE-FGHJK) o IP"
	ip_edit.add_theme_font_size_override("font_size", 26)
	ip_edit.custom_minimum_size = Vector2(0, 56)
	ip_edit.text = _load_last_code()
	box.add_child(ip_edit)

	var defs := [["UNIRSE A LA PARTIDA DE UN AMIGO", _join, 24, 68],
		["CREAR PARTIDA (soy el host)", _host.bind(false), 24, 68],
		["NUEVA PARTIDA (borra el progreso)", _host.bind(true), 18, 52]]
	for b in defs:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(0, int(b[3]))
		btn.add_theme_font_size_override("font_size", int(b[2]))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(b[1])
		box.add_child(btn)

	var tips := Label.new()
	tips.text = "El host crea la partida y comparte su CÓDIGO (sale en pantalla). El otro jugador lo escribe arriba y pulsa UNIRSE. Si no conecta: abre el puerto UDP 7777 en el router, o usad Tailscale/ZeroTier y escribid la IP."
	tips.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tips.add_theme_font_size_override("font_size", 15)
	tips.add_theme_color_override("font_color", Color("9aa6bd"))
	box.add_child(tips)
	msg = Label.new()
	msg.add_theme_font_size_override("font_size", 20)
	msg.add_theme_color_override("font_color", Color("ff9a9a"))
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
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	multiplayer.multiplayer_peer = null
	get_tree().reload_current_scene()

func _on_connected() -> void:
	joining = false
	_enter_game()

func _enter_game() -> void:
	in_game = true
	uid = multiplayer.get_unique_id()
	cam_pitch = 0.63
	cam_dist = 13.6
	cam_zoom_t = 13.6
	banner_text = "Sube al camión (ACCIÓN junto a la cabina) y busca botín en casas y coches"
	banner_until = _now() + 9.0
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
		"noammo":
			_play("empty")
			_popup3("SIN MUNICIÓN", wp + Vector3(0, 1.6, 0), Color("ff5d5d"), 40)
		"ammo":
			_play("pick")
			_popup3("+%d munición" % b, wp + Vector3(0, 1.6, 0), Color("ffe066"), 40)
		"bagfull":
			_play("empty")
			_popup3("Mochila llena", wp + Vector3(0, 1.6, 0), Color("aab2c0"), 40)
		"scrap":
			_play("bank")
			_popup3("+%d chatarra" % a, wp + Vector3(0, 1.6, 0), Color("d9b26a"), 40)
		"rescued":
			_play("revive")
			_popup3("¡RESCATADO! +$%d +%d chatarra" % [a, b], wp + Vector3(0, 2.0, 0), Color("6bff8a"), 40)
			_burst(wp, Color("6bff8a"), 16)
		"badcode":
			_play("empty")
			_popup3("Código no válido o ya canjeado", wp + Vector3(0, 1.6, 0), Color("ff5d5d"), 40)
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
		"menu": Vector2(vp.x - 55, 270), "shop": Vector2(vp.x - 55, 350), "dodge": Vector2(vp.x - 330, vp.y - 230), "wpn": Vector2(vp.x - 245, vp.y - 290)}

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
		elif key.physical_keycode >= KEY_1 and key.physical_keycode <= KEY_4:
			pending_wsel = int(key.physical_keycode) - int(KEY_1)
		elif key.physical_keycode == KEY_SHIFT:
			shift_lock = not shift_lock
		elif key.physical_keycode == KEY_B:
			if shop.visible:
				shop_open = false
			elif _shop_ok():
				shop_open = true
	var wb := e as InputEventMouseButton
	if wb and wb.pressed and not _ui_blocking():
		if wb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(0.88)
		elif wb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.0 / 0.88)
	var mm := e as InputEventMouseMotion
	var lock_look := shift_lock and not mobile and not _ui_blocking()
	if mm and ((mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0 or lock_look):
		cam_yaw -= mm.relative.x * 0.005
		cam_pitch = clampf(cam_pitch + mm.relative.y * 0.004, CAM_PITCH_MIN, CAM_PITCH_MAX)
	if not mobile:
		return
	var lay := _layout()
	var tch := e as InputEventScreenTouch
	if tch:
		var p := tch.position
		if tch.pressed:
			if _ui_blocking():
				pass
			elif p.distance_to(lay.mic) < 46.0:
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
			elif p.distance_to(lay.dodge) < 56.0:
				tbtn[tch.index] = "dodge"
			elif p.distance_to(lay.wpn) < 48.0:
				_cycle_wpn()
			elif p.x < _vp().x * 0.45:
				stick_idx = tch.index
				stick_c = p
				stick_vec = Vector2.ZERO
			else:
				cam_touch[tch.index] = p
		else:
			tbtn.erase(tch.index)
			if tch.index == stick_idx:
				stick_idx = -1
				stick_vec = Vector2.ZERO
			cam_touch.erase(tch.index)
			pinch_d = 0.0
	var drg := e as InputEventScreenDrag
	if drg:
		if drg.index == stick_idx:
			stick_vec = ((drg.position - stick_c) / 100.0).limit_length(1.0)
		elif cam_touch.has(drg.index):
			cam_touch[drg.index] = drg.position
			if cam_touch.size() >= 2:
				var vals: Array = cam_touch.values()
				var fa: Vector2 = vals[0]
				var fb: Vector2 = vals[1]
				var dd := fa.distance_to(fb)
				if pinch_d > 0.0 and dd > 1.0:
					_zoom(pinch_d / dd)
				pinch_d = dd
			else:
				cam_yaw -= drg.relative.x * 0.006
				cam_pitch = clampf(cam_pitch + drg.relative.y * 0.005, CAM_PITCH_MIN, CAM_PITCH_MAX)

func _zoom(f: float) -> void:
	cam_zoom_t = clampf(cam_zoom_t * f, CAM_DIST_MIN, CAM_DIST_MAX)

func _read_input() -> Dictionary:
	var blocked := _ui_blocking()
	var raw := Vector2(float(_k(KEY_D)) - float(_k(KEY_A)), float(_k(KEY_S)) - float(_k(KEY_W)))
	var act := _k(KEY_E) or _k(KEY_SPACE)
	var fire := _k(KEY_F)
	var spr := _k(KEY_CTRL)
	var dodge := _k(KEY_Q)
	if not mobile and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not blocked:
		fire = true
	if mobile:
		if stick_vec.length() > 0.12:
			raw = stick_vec
		var held := tbtn.values()
		act = act or held.has("act") or _now() < act_latch
		fire = fire or held.has("fire")
		spr = spr or held.has("spr")
		dodge = dodge or held.has("dodge")
	if blocked:
		raw = Vector2.ZERO
		act = false
		fire = false
		spr = false
		dodge = false
	raw = raw.limit_length(1.0)
	var f := Vector2(-sin(cam_yaw), cos(cam_yaw))
	var r := Vector2(-f.y, f.x)
	var dir := f * (-raw.y) + r * raw.x
	var out := {"dir": dir, "thr": -raw.y, "act": act, "fire": fire, "spr": spr, "dodge": dodge, "wsel": pending_wsel, "lock": shift_lock, "yaw": cam_yaw}
	pending_wsel = -1
	return out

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
	if id == 1:
		_daily_bonus()
	var idx := _free_idx()
	var tz: float = state.truck.z
	state.players[id] = {"pos": Vector2(-0.9 + float(idx % 2) * 1.8, tz - 1.8 + floorf(idx / 2.0) * 2.2),
		"hp": _pmaxhp(), "dn": false, "cl": idx % 4, "ix": idx, "it": -1, "pr": 0.0,
		"seat": false, "ang": 0.0, "st": 1.0, "rv": 0.0, "dg": 0.0, "dv": Vector2.ZERO,
		"bag": [], "ammo": {"pistol": AMMO_START, "shell": 0, "mini": 0, "sniper": 0, "drum": 0}, "wpn": "pistola", "guns": ["pistola"], "codes": [], "og": false, "money": (saved_money if id == 1 else 0), "unl": ((saved_unl.duplicate() if id == 1 else [0, 1, 2, 3]))}
	pex[id] = {"prev": false, "inv": 0.0, "fcd": 0.0, "tgt": -1, "dodge": 0.0, "dprev": false}

func _simulate(delta: float) -> void:
	if int(state.phase) != 0:
		return
	state.tod = fposmod(float(state.tod) + delta / DAY_LEN, 1.0)
	_sim_truck(delta)
	_sim_players(delta)
	_sim_monsters(delta)
	_turret_tick(delta)
	_sim_spawn(delta)
	_sim_storm(delta)
	_sim_survivors(delta)
	_sim_objectives(delta)
	state.t_run = float(state.get("t_run", 0.0)) + delta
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
	if dcl == 8:
		vmax *= 1.15
	vmax *= 1.0 + 0.08 * float(_lv("blower"))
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
	zmax = minf(zmax, _obj_limit())
	var nz := old_z + v * delta
	if nz > zmax:
		nz = zmax
		v = 0.0
	var dz := nz - old_z
	tk.z = nz
	tk.v = v
	tk.fuel = maxf(0.0, float(tk.fuel) - _fuel_use() * (v / 7.0) * delta * (1.0 + 0.5 * float(state.get("storm", 0.0))))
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


func _bag_cap() -> int:
	return BAG_CAP + _lv("bag")

func _can_hold(p: Dictionary) -> bool:
	var bag: Array = p.bag
	return int(p.it) == -1 or bag.size() < _bag_cap()

func _has_load(p: Dictionary) -> bool:
	var bag: Array = p.bag
	return int(p.it) != -1 or not bag.is_empty()

# mete un objeto: primero en la mano, luego en la mochila. false si no cabe
func _give(p: Dictionary, kind: int) -> bool:
	if int(p.it) == -1:
		p.it = kind
		return true
	var bag: Array = p.bag
	if bag.size() < _bag_cap():
		bag.append(kind)
		return true
	return false

# saca lo que se lleva (mano primero, luego mochila). -1 si no hay nada
func _pop_held(p: Dictionary) -> int:
	if int(p.it) != -1:
		var k := int(p.it)
		p.it = -1
		return k
	var bag: Array = p.bag
	if bag.is_empty():
		return -1
	return int(bag.pop_front())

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

	for c in state.caps:
		if pos.distance_to(Vector2(float(c[1]), float(c[2]))) < 3.2:
			return {"k": "rescue", "i": int(c[0])}
	var can := _can_hold(p)
	if can and pos.distance_to(Vector2(0.0, tz + 4.4)) < 2.7:
		return {"k": "sit"}
	if can:
		var si := _near_spot(pos)
		if si >= 0:
			return {"k": "search", "i": si}
		if absf(pos.x) < 5.5 and pos.y > tz - 5.0 and pos.y < tz + 9.0 and float(tk.hp) < float(tk.hmax) - 0.5:
			return {"k": "repair"}
		var ii := _near_item(pos)
		if ii >= 0:
			return {"k": "pick", "i": ii}
	if _has_load(p):
		return {"k": "drop"}
	return {"k": ""}

func _sim_players(delta: float) -> void:
	var tk: Dictionary = state.truck
	var tz: float = tk.z
	var reviving := {}
	var zmax := GATE_Z + 130.0 if int(state.boss) == 2 else GATE_Z - 3.0
	for id in state.players:
		var p: Dictionary = state.players[id]
		var x: Dictionary = pex[id]
		var inp: Dictionary = inputs.get(id, {})
		var ws := int(inp.get("wsel", -1))
		var owned: Array = p.guns
		if ws >= 0 and ws < owned.size():
			p.wpn = str(owned[ws])
		var act: bool = bool(inp.get("act", false))
		var edge: bool = act and not bool(x.prev)
		x.prev = act
		x.inv = maxf(0.0, float(x.inv) - delta)
		x.fcd = maxf(0.0, float(x.fcd) - delta)
		x.dodge = maxf(0.0, float(x.dodge) - delta)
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
						dp.hp = _pmaxhp() * (0.7 if int(p.cl) == 11 else 0.4)
						dp.rv = 0.0
						fx_r.rpc("revive", dp.pos, did, 0, "")
				"rescue":
					_rescue_tick(p, int(tg.i), delta)
				"leave":
					if edge:
						p.seat = false
						p.pos = Vector2(0.0, tz + 1.6)
				"sit":
					if edge:
						_ach("road", "Hit the Road")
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
					_alert_mons(p.pos, 15.0)
					var need := 1.8
					if int(p.cl) == 3 or int(p.cl) == 10:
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
			if int(p.cl) == 5:
				spd *= 1.18
			if bool(inp.get("spr", false)) and dir.length() > 0.2 and float(p.st) > 0.02:
				spd *= 1.55
				p.st = maxf(0.0, float(p.st) - delta / (7.0 if int(p.cl) == 5 else 3.5))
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
			var dodge_now := bool(inp.get("dodge", false))
			if dodge_now and not bool(x.dprev) and float(p.dg) <= 0.0 and float(p.st) >= 0.25 and not searching:
				var dvec: Vector2 = dir if dir.length() > 0.15 else Vector2(-sin(float(p.ang)), -cos(float(p.ang)))
				p.dv = dvec.normalized()
				p.dg = 0.35
				p.st = float(p.st) - 0.25
				x.dodge = 0.35
			x.dprev = dodge_now
			if float(p.dg) > 0.0:
				np += p.dv * 9.0 * delta
				p.dg = maxf(0.0, float(p.dg) - delta)
			np = _push_out(np, 0.4)
			np.y = clampf(np.y, 4.0, zmax)
			p.pos = np
			if dir.length() > 0.15:
				p.ang = atan2(-dir.x, -dir.y)
			if bool(inp.get("lock", false)):
				var yaw_l := float(inp.get("yaw", 0.0))
				p.ang = atan2(sin(yaw_l), -cos(yaw_l))
			if _has_load(p) and absf(np.x) < 2.2 and np.y > tz - 3.4 and np.y < tz + 3.2:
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
	var w: Dictionary = WEAPONS[str(p.wpn)]
	var cl: Dictionary = CLASSES[int(p.cl)]
	var pos: Vector2 = p.pos
	var ammo: Dictionary = p.ammo
	var at := str(w.ammo)
	if at != "" and int(ammo[at]) <= 0:
		if float(x.fcd) <= 0.0:
			x.fcd = 0.6
			p.reload = _now()
			fx_r.rpc("noammo", pos, 0, 0, "")
		return
	var mons: Array = state.mons
	var bi := -1
	var best := float(w.rng)
	for i in mons.size():
		var m: Array = mons[i]
		if float(m[M_HP]) <= 0.0:
			continue
		var d := pos.distance_to(Vector2(float(m[M_X]), float(m[M_Z]))) - float(MON[int(m[M_T])].rad)
		if d < best:
			best = d
			bi = i
	if bi < 0:
		return
	if at != "":
		ammo[at] = int(ammo[at]) - 1
	var main: Array = mons[bi]
	var mpos := Vector2(float(main[M_X]), float(main[M_Z]))
	p.ang = atan2(-(mpos.x - pos.x), -(mpos.y - pos.y))
	x.fcd = float(w.cd)
	p.shot = _now()
	var victims: Array = [bi]
	if int(w.n) > 1 or int(p.cl) == 12:
		for i in mons.size():
			if i == bi:
				continue
			var m2: Array = mons[i]
			if float(m2[M_HP]) <= 0.0:
				continue
			if Vector2(float(m2[M_X]), float(m2[M_Z])).distance_to(mpos) < 4.0:
				victims.append(i)
	victims = victims.slice(0, 3 if int(p.cl) == 12 else int(w.n))
	for vi in victims:
		var tm: Array = mons[int(vi)]
		var tpos := Vector2(float(tm[M_X]), float(tm[M_Z]))
		var dmg := float(w.dmg) * _dmg_mult() * randf_range(0.85, 1.15) * float(cl.dmg) / 13.0
		if int(p.cl) == 4 and randf() < 0.25:
			dmg *= 2.0
		if int(p.cl) == 12 and int(vi) != bi:
			dmg *= 0.5
		tm[M_HP] = float(tm[M_HP]) - dmg
		fx_shot.rpc(id, pos, tpos, true)

func _hurt_player(id: int, dmg: float) -> void:
	var p: Dictionary = state.players[id]
	var x: Dictionary = pex[id]
	if float(x.inv) > 0.0 or float(x.dodge) > 0.0:
		return
	x.inv = 0.4
	if int(p.cl) == 6:
		dmg *= 0.75
	p.hp = float(p.hp) - dmg
	fx_r.rpc("hurt", p.pos, id, int(dmg), "")
	if float(p.hp) <= 0.0:
		p.hp = 0.0
		p.dn = true
		p.seat = false
		p.rv = 0.0
		while _has_load(p):
			_drop_item(p)
		fx_r.rpc("down", p.pos, id, 0, "")

func _spawn_item(kind: int, pos: Vector2) -> void:
	seq += 1
	state.items.append([seq, kind, pos.x, pos.y])
	if state.items.size() > 50:
		state.items.remove_at(0)

func _drop_item(p: Dictionary) -> void:
	var pos: Vector2 = p.pos
	var k := _pop_held(p)
	if k >= 0:
		_spawn_item(k, pos + Vector2(0.0, 1.4))

func _take_item(p: Dictionary, iid: int) -> void:
	var items: Array = state.items
	for i in items.size():
		var it: Array = items[i]
		if int(it[0]) == iid:
			if not _give(p, int(it[1])):
				return
			p.pick = _now()
			fx_r.rpc("pickup", p.pos, int(it[1]), 0, "")
			items.remove_at(i)
			return

func _deposit(p: Dictionary) -> void:
	var kind := _pop_held(p)
	if kind < 0:
		return
	var tk: Dictionary = state.truck
	var pos := Vector2(0.0, float(tk.z))
	match kind:
		4:
			tk.fuel = minf(float(tk.fmax), float(tk.fuel) + 30.0)
			fx_r.rpc("fuel", pos, kind, 30, "")
		8:
			tk.fuel = minf(float(tk.fmax), float(tk.fuel) + 18.0)
			fx_r.rpc("fuel", pos, 8, 18, "")
		0:
			state.scrap = int(state.scrap) + 2
			fx_r.rpc("scrap", pos, 2, 0, "")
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
	if randf() < (0.35 if int(p.cl) == 10 else 0.2):
		var at_f: String = ["pistol", "shell", "mini"][randi() % 3]
		var am_f: Dictionary = p.ammo
		am_f[at_f] = mini(AMMO_MAX, int(am_f[at_f]) + 12)
		fx_r.rpc("ammo", pos, 12, 0, AMMO_SHORT[at_f])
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
	if _give(p, kind):
		fx_r.rpc("loot", pos, kind, 0, "")
	else:
		_spawn_item(kind, pos + Vector2(0.0, 1.0))
		fx_r.rpc("bagfull", pos, kind, 0, "")

func _on_mon_death(m: Array) -> void:
	state.kills = int(state.kills) + 1
	if int(state.kills) == 1:
		_ach("primera", "Primer alien")
	if int(state.kills) == 100:
		_ach("cien", "Cazador de 100 aliens")
	var mid_ex = mex.get(int(m[M_ID]))
	var is_mid: bool = mid_ex != null and (mid_ex as Dictionary).has("mid")
	if is_mid:
		var mi := int((mid_ex as Dictionary).mid)
		state.mboss[mi] = 2
		fx_r.rpc("banner", Vector2.ZERO, 0, 0, str((mid_ex as Dictionary).name) + " ABATIDO")
	if int(m[M_T]) == 3 and not is_mid:
		_ach("jefe", "Derrotó al jefe del Área 51")
		_ach("out", "Made It Out")
	var pos := Vector2(float(m[M_X]), float(m[M_Z]))
	var t := int(m[M_T])
	fx_r.rpc("boom", pos, t, 0, "")
	if t <= 1 and randf() < 0.35:
		_spawn_item(8, pos)
	if t == 2 or randf() < (0.06 if t == 1 else 0.04):
		_spawn_item(6, pos)
	if t == 2 and randf() < 0.5:
		_spawn_item(4, pos + Vector2(1.5, 0.0))
	if t == 3 and not is_mid:
		state.boss = 2
		state.phase = 2
		state.cause = "boss"
		fx_r.rpc("win", Vector2.ZERO, 0, 0, "¡Derrotaste al jefe del Área 51!")
		_save()


func _add_ob(rc: Rect2) -> void:
	var k := int(floorf((rc.position.y + rc.size.y * 0.5) / 20.0))
	if not ob_grid.has(k):
		ob_grid[k] = []
	ob_grid[k].append(rc)

func _push_rect(p: Vector2, r: float, rc: Rect2) -> Vector2:
	var c := Vector2(clampf(p.x, rc.position.x, rc.end.x), clampf(p.y, rc.position.y, rc.end.y))
	var d := p - c
	var dl := d.length()
	if dl >= r:
		return p
	if dl < 0.0001:
		var dxl := p.x - rc.position.x
		var dxr := rc.end.x - p.x
		var dyt := p.y - rc.position.y
		var dyb := rc.end.y - p.y
		var mn := minf(minf(dxl, dxr), minf(dyt, dyb))
		if mn == dxl:
			return Vector2(rc.position.x - r, p.y)
		if mn == dxr:
			return Vector2(rc.end.x + r, p.y)
		if mn == dyt:
			return Vector2(p.x, rc.position.y - r)
		return Vector2(p.x, rc.end.y + r)
	return c + d / dl * r

# empuja un circulo (radio r) fuera de casas, coches, tienda y, opcionalmente, del camion
func _push_out(pos: Vector2, r: float, with_truck: bool = false) -> Vector2:
	var p := pos
	var k0 := floori((pos.y - 10.0) / 20.0)
	var k1 := floori((pos.y + 10.0) / 20.0)
	for k in range(k0, k1 + 1):
		if ob_grid.has(k):
			for ob in ob_grid[k]:
				p = _push_rect(p, r, ob)
	if with_truck:
		var tz: float = state.truck.z
		p = _push_rect(p, r, Rect2(Vector2(-1.8, tz - 3.2), Vector2(3.6, 11.0)))
	return p

# los disparos y pasos cerca de un monstruo lo despiertan
func _alert_mons(pos: Vector2, r: float) -> void:
	for m in state.mons:
		if pos.distance_to(Vector2(float(m[M_X]), float(m[M_Z]))) < r:
			var ex = mex.get(int(m[M_ID]))
			if ex != null:
				ex["hunt"] = 4.0

func _spawn_mon(t: int, pos: Vector2) -> void:
	var st: Dictionary = MON[t]
	seq += 1
	var prog := _progress()
	if t == 3:
		prog = 0.0
	var hp := float(st.hp) * (1.0 + 0.9 * prog) * (1.0 + 0.35 * float(state.loop))
	state.mons.append([seq, t, pos.x, pos.y, hp, hp, 0.0, 0.0])
	mex[seq] = {"cd": randf_range(0.2, 1.0), "wind": 0.0, "hunt": 0.0, "wp": pos, "wt": randf_range(0.5, 3.0)}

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
	var night := maxf(1.0 - _daylight(), 0.7 * float(state.get("storm", 0.0)))
	var aggro := 16.0 + 14.0 * night
	var z_lo := tz - 3.0
	var z_hi := tz + 7.6
	for idx in mons.size():
		var m: Array = mons[idx]
		var t := int(m[M_T])
		var st: Dictionary = MON[t]
		var ex: Dictionary = mex[int(m[M_ID])]
		ex.cd = maxf(0.0, float(ex.cd) - delta)
		ex.hunt = maxf(0.0, float(ex.hunt) - delta)
		if t == 3:
			ex.hunt = 999.0
		var pos := Vector2(float(m[M_X]), float(m[M_Z]))
		var tp_id := 0
		var best := 1.0e9
		for id in state.players:
			var p: Dictionary = state.players[id]
			if p.dn or p.seat:
				continue
			var dd: float = pos.distance_to(p.pos) * (1.8 if int(p.cl) == 7 else 1.0)
			if dd < best:
				best = dd
				tp_id = id
		var truck_pt := Vector2(clampf(pos.x, -1.7, 1.7), clampf(pos.y, z_lo, z_hi))
		var d_truck := pos.distance_to(truck_pt)
		var mode := 0
		var tgt := pos
		var spd := float(st.spd) * (1.0 + 0.12 * night)
		if t == 3 and boss_raged:
			spd *= 1.35
		if tp_id != 0 and (best < aggro or float(ex.hunt) > 0.0) and not (t >= 2 and d_truck < 26.0):
			mode = 1
			tgt = state.players[tp_id].pos
			if best < aggro:
				ex.hunt = 5.0
		elif absf(pos.y - tz) < 30.0 and absf(pos.x) < 28.0:
			mode = 2
			tgt = truck_pt
		if mode == 0:
			# deambular sin perseguir a nadie
			spd *= 0.35
			ex.wt = float(ex.wt) - delta
			if float(ex.wt) <= 0.0 or pos.distance_to(ex.wp) < 0.8:
				ex.wp = Vector2(clampf(pos.x + randf_range(-9.0, 9.0), -30.0, 30.0), pos.y + randf_range(-9.0, 9.0))
				ex.wt = randf_range(2.0, 4.0)
			tgt = ex.wp
		var dist := pos.distance_to(tgt)
		if dist > float(st.reach) * 0.8:
			var step := (tgt - pos).normalized() * spd * delta
			pos += step
			m[M_ANG] = atan2(-step.x, -step.y)
		# separacion entre monstruos (no se apilan)
		for oi in mons.size():
			if oi == idx:
				continue
			var o: Array = mons[oi]
			var sep := pos - Vector2(float(o[M_X]), float(o[M_Z]))
			var sl := sep.length()
			var min_d := float(st.rad) + float(MON[int(o[M_T])].rad)
			if sl < min_d and sl > 0.001:
				pos += sep / sl * (min_d - sl) * 0.5
		pos = _push_out(pos, float(st.rad), true)
		m[M_X] = pos.x
		m[M_Z] = pos.y
		# ataque con aviso: primero se prepara (windup) y luego golpea
		var dist2 := pos.distance_to(tgt)
		if mode != 0 and dist2 <= float(st.reach) and float(ex.cd) <= 0.0 and float(ex.wind) <= 0.0:
			ex.wind = float(st.wind)
		if float(ex.wind) > 0.0:
			if mode == 0:
				ex.wind = 0.0
			else:
				ex.wind = float(ex.wind) - delta
				if float(ex.wind) <= 0.0:
					ex.wind = 0.0
					ex.cd = float(st.cd)
					if dist2 <= float(st.reach) * 1.3:
						if mode == 2:
							tk.hp = float(tk.hp) - float(st.dmg) * (1.0 if t >= 2 else 0.35)
							fx_r.rpc("tdmg", Vector2(pos.x, tz), 0, 0, "")
						else:
							_hurt_player(tp_id, float(st.dmg) * (1.0 + 0.15 * float(state.loop)))
		m[M_WIND] = float(ex.wind)
		# embestida del camion: los pequeños mueren, los grandes pierden vida
		if v > 2.0 and absf(pos.x) < 1.7 + float(st.rad) and pos.y > tz + 4.5 and pos.y < tz + 9.0:
			if t <= 1:
				m[M_HP] = 0.0
			else:
				m[M_HP] = float(m[M_HP]) - 70.0 * delta * (v / 7.0) * (1.0 + float(_lv("ram")))
				if _lv("front") <= 0:
					tk.hp = float(tk.hp) - 3.0 * delta
				v = minf(v, 2.2)
				tk.v = v
	if int(state.boss) == 1:
		_boss_tick(delta)

func _boss_tick(delta: float) -> void:
	var mons: Array = state.mons
	var boss: Array = []
	for m2 in mons:
		if int(m2[M_T]) == 3 and float(m2[M_HP]) > 0.0:
			boss = m2
			break
	if boss.is_empty():
		return
	var bpos := Vector2(float(boss[M_X]), float(boss[M_Z]))
	if not boss_raged and float(boss[M_HP]) < float(boss[M_MHP]) * 0.5:
		boss_raged = true
		fx_r.rpc("banner", Vector2.ZERO, 0, 0, "¡EL JEFE SE ENFURECE! Ataca más rápido")
	minion_t -= delta
	if minion_t <= 0.0:
		minion_t = 6.0 if boss_raged else 8.0
		if mons.size() < 18:
			for _i in 2:
				_spawn_mon(0, bpos + Vector2(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0)))
	slam_t -= delta
	if slam_t <= 0.0 and slam_charge <= 0.0:
		slam_charge = 1.2 if boss_raged else 1.8
		slam_t = 6.0 if boss_raged else 9.0
		fx_r.rpc("banner", Vector2.ZERO, 0, 0, "¡EL JEFE PREPARA UN PISOTÓN! ¡Aléjate del camión!")
	if slam_charge > 0.0:
		slam_charge -= delta
		if slam_charge <= 0.0:
			_slam(bpos, 1.4 if boss_raged else 1.0)

func _slam(bpos: Vector2, k: float) -> void:
	var tk: Dictionary = state.truck
	var tz: float = tk.z
	var rad := 13.0
	fx_r.rpc("boom", bpos, 3, 0, "")
	for id in state.players:
		var p: Dictionary = state.players[id]
		if p.dn or p.seat:
			continue
		if bpos.distance_to(p.pos) < rad:
			_hurt_player(id, 40.0 * k)
	if bpos.distance_to(Vector2(0.0, tz)) < rad + 2.0:
		tk.hp = float(tk.hp) - 45.0 * k
		tk.v = minf(float(tk.v), 3.0)
		fx_r.rpc("tdmg", Vector2(0.0, tz), 0, 0, "")




func _turret_tick(delta: float) -> void:
	var tk: Dictionary = state.truck
	var mons: Array = state.mons
	for mt in MOUNTS:
		var lv := _lv(str(mt.key))
		if lv <= 0:
			continue
		var kcd := "tcd_" + str(mt.key)
		var tcd := float(tk.get(kcd, 0.0)) - delta
		if tcd > 0.0:
			tk[kcd] = tcd
			continue
		var origin := Vector2(0.0, float(tk.z) + 1.8)
		var bi := -1
		var best := float(mt.rng)
		for i in mons.size():
			var m: Array = mons[i]
			if float(m[M_HP]) <= 0.0:
				continue
			var d := origin.distance_to(Vector2(float(m[M_X]), float(m[M_Z]))) - float(MON[int(m[M_T])].rad)
			if d < best:
				best = d
				bi = i
		if bi < 0:
			tk[kcd] = 0.0
			continue
		if int(tk.get("tammo", 0)) <= 0:
			tk[kcd] = 0.5
			continue
		tk.tammo = int(tk.tammo) - 1
		tk[kcd] = float(mt.cd)
		var tm: Array = mons[bi]
		tm[M_HP] = float(tm[M_HP]) - (float(mt.dmg) + float(mt.per) * float(lv)) * _dmg_mult()
		fx_shot.rpc(0, origin, Vector2(float(tm[M_X]), float(tm[M_Z])), true)

func _rescue_tick(p: Dictionary, cid: int, delta: float) -> void:
	var caps: Array = state.caps
	for i in caps.size():
		var c: Array = caps[i]
		if int(c[0]) != cid:
			continue
		var rate := 1.0 / 2.5
		if int(p.cl) == 1:
			rate = 1.0 / 1.6
		c[3] = minf(1.0, float(c[3]) + rate * delta)
		if float(c[3]) >= 1.0:
			caps.remove_at(i)
			state.rescued = mini(9, int(state.rescued) + 1)
			_ach("rescate", "Rescatador")
			p.money = int(p.money) + 80
			state.scrap = int(state.scrap) + 4
			fx_r.rpc("rescued", Vector2(float(c[1]), float(c[2])), 80, 4, "")
		return

func _sim_survivors(delta: float) -> void:
	var tk: Dictionary = state.truck
	var tz := float(tk.z)
	var caps: Array = state.caps
	var i := caps.size() - 1
	while i >= 0:
		var c: Array = caps[i]
		if float(c[2]) < tz - 60.0 or float(c[2]) > tz + 140.0:
			caps.remove_at(i)
		i -= 1
	cap_t -= delta
	if cap_t <= 0.0:
		cap_t = randf_range(40.0, 60.0)
		if caps.size() < 2 and _town_near(tz) < 0:
			var sx := (1.0 if randf() < 0.5 else -1.0) * randf_range(10.5, 12.0)
			var sz := tz + randf_range(45.0, 110.0)
			var spot := Vector2(sx, sz)
			if _town_near(sz) < 0 and _push_out(spot, 0.6).distance_to(spot) < 0.01:
				seq += 1
				caps.append([seq, sx, sz, 0.0, SURVIVORS[(int(state.rescued) + caps.size()) % 5]])
				fx_r.rpc("banner", Vector2.ZERO, 0, 0, "Hay un superviviente atrapado al borde de la carretera")
	# los rescatados reparan el camion poco a poco (hasta 3)
	var rs := mini(3, int(state.rescued))
	if rs > 0 and float(tk.hp) < float(tk.hmax):
		tk.hp = minf(float(tk.hmax), float(tk.hp) + float(rs) * delta)


func _host_money() -> int:
	if state.players.has(1):
		return int((state.players[1] as Dictionary).money)
	return saved_money

func _host_unl() -> Array:
	if state.players.has(1):
		return (state.players[1] as Dictionary).unl
	return saved_unl

# reparte una recompensa a los que estan en el camion
func _pay_crew(tz: float, amount: int) -> void:
	for id in state.players:
		var pl: Dictionary = state.players[id]
		if pl.dn:
			continue
		if pl.pos.distance_to(Vector2(0.0, tz)) < 12.0:
			pl.money = int(pl.money) + amount

func _ach(id: String, title: String) -> void:
	if saved_ach.has(id):
		return
	saved_ach.append(id)
	fx_r.rpc("banner", Vector2.ZERO, 0, 0, "¡Insignia: %s!" % title)
	_save()

# racha diaria: cada dia que se juega suma un dia de racha (max 7 dias pagan)
func _daily_bonus() -> void:
	var day := int(Time.get_unix_time_from_system()) / 86400
	if saved_day == day:
		return
	if saved_day == day - 1:
		saved_streak = mini(saved_streak + 1, 99)
	else:
		saved_streak = 1
	saved_day = day
	var bonus := mini(saved_streak, 7) * 25
	saved_money += bonus
	fx_r.rpc("banner", Vector2.ZERO, 0, 0, "Racha diaria: día %d · +$%d" % [saved_streak, bonus])
	_save()

func _death_anim(n: Node3D) -> void:
	var tw := create_tween()
	tw.tween_property(n, "rotation_degrees:x", 80.0, 0.35)
	tw.parallel().tween_property(n, "position:y", -0.4, 0.5)
	tw.tween_callback(n.queue_free)

func _spawn_mid(i: int) -> void:
	var d: Dictionary = MIDBOSSES[i]
	var zb := START_Z + float(d.mile) * UPM
	_spawn_mon(3, Vector2(0.0, zb + 6.0))
	var mm: Array = state.mons[-1]
	mm[M_HP] = float(d.hp)
	mm[M_MHP] = float(d.hp)
	var ex: Dictionary = mex[int(mm[M_ID])]
	ex["mid"] = i
	ex["name"] = str(d.name)

func _objs_default() -> Array:
	return [
		{"name": "RELEVO DE GENERADOR", "kind": "relay", "z": GATE_Z - 480.0, "prog": 0.0, "done": false},
		{"name": "ASCENSOR S-4", "kind": "s4", "z": GATE_Z - 200.0, "prog": 0.0, "done": false}]

func _next_obj() -> Dictionary:
	for o in state.objs:
		var od: Dictionary = o
		if not bool(od.done):
			return od
	return {}

func _obj_limit() -> float:
	for i in MIDBOSSES.size():
		if int(state.mboss[i]) == 1:
			return START_Z + float(MIDBOSSES[i].mile) * UPM - 8.0
	var nob := _next_obj()
	if nob.is_empty():
		return 1.0e9
	return float(nob.z) - 8.0

# relevo: hay que parar y mantener ACCION junto al camion (8 s). S-4: parar y aguantar 45 s con oleadas
func _sim_objectives(delta: float) -> void:
	var nob := _next_obj()
	if nob.is_empty():
		return
	var tk: Dictionary = state.truck
	var tz := float(tk.z)
	var z := float(nob.z)
	if float(tk.v) > 1.0 or tz < z - 14.0 or tz > z + 14.0:
		return
	var crew := 0
	var acting := 0
	for id in state.players:
		var pl: Dictionary = state.players[id]
		if pl.dn:
			continue
		if Vector2(float(pl.pos.x), float(pl.pos.y)).distance_to(Vector2(0.0, tz)) < 12.0:
			crew += 1
			var inp: Dictionary = inputs.get(id, {})
			if bool(inp.get("act", false)):
				acting += 1
	if crew == 0:
		return
	if str(nob.kind) == "relay":
		if acting > 0:
			nob.prog = minf(1.0, float(nob.prog) + delta / 8.0)
	else:
		nob.prog = minf(1.0, float(nob.prog) + delta / 45.0)
		s4_t -= delta
		if s4_t <= 0.0:
			s4_t = 2.5
			if state.mons.size() < 16:
				var side := 1.0 if randf() < 0.5 else -1.0
				_spawn_mon(1 if randf() < 0.6 else 0, Vector2(side * randf_range(7.0, 14.0), tz + randf_range(-6.0, 14.0)))
	if float(nob.prog) >= 1.0:
		nob.done = true
		if str(nob.kind) == "s4":
			_ach("s4", "Ascensor S-4")
		if str(nob.kind) == "relay":
			tk.fuel = minf(float(tk.fmax), float(tk.fuel) + 40.0)
			tk.hp = minf(float(tk.hmax), float(tk.hp) + 30.0)
			_pay_crew(tz, 100)
			state.scrap = int(state.scrap) + 6
			fx_r.rpc("banner", Vector2.ZERO, 0, 0, "¡Generador de relevo instalado! Gasolina y reparaciones recibidas")
		else:
			_pay_crew(tz, 150)
			state.scrap = int(state.scrap) + 10
			fx_r.rpc("banner", Vector2.ZERO, 0, 0, "¡Ascensor S-4 desbloqueado! Solo queda la base del Área 51")
		fx_r.rpc("rescued", Vector2(0.0, tz), 150 if str(nob.kind) == "s4" else 100, 0, "")

func _sim_storm(delta: float) -> void:
	if float(state.get("storm", 0.0)) > 0.0:
		storm_t -= delta
		if storm_t <= 0.0:
			state.storm = 0.0
			storm_next = randf_range(70.0, 130.0)
			fx_r.rpc("banner", Vector2.ZERO, 0, 0, "La tormenta de arena se aleja")
	else:
		storm_next -= delta
		if storm_next <= 0.0 and _town_near(float(state.truck.z)) < 0:
			state.storm = 1.0
			storm_t = 35.0
			fx_r.rpc("banner", Vector2.ZERO, 0, 0, "¡TORMENTA DE ARENA! Se ve menos, gastáis más gasolina y salen más aliens")

func _sim_spawn(delta: float) -> void:
	spawn_t -= delta
	if spawn_t > 0.0:
		return
	var tk: Dictionary = state.truck
	var tz: float = tk.z
	var night := maxf(1.0 - _daylight(), 0.7 * float(state.get("storm", 0.0)))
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
	for i in MIDBOSSES.size():
		var zb := START_Z + float(MIDBOSSES[i].mile) * UPM
		if int(state.mboss[i]) == 0 and tz > zb - 100.0:
			state.mboss[i] = 1
			_spawn_mid(i)
			fx_r.rpc("boss", Vector2.ZERO, 0, 0, "¡%s SE ACERCA!" % str(MIDBOSSES[i].name))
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
			var ci := clampi(int(arg), 0, CLASSES.size() - 1)
			var ul: Array = p.unl
			if not ul.has(ci):
				var cc := int(CLASS_COST[ci])
				if int(p.money) < cc:
					return
				p.money = int(p.money) - cc
				ul.append(ci)
			p.cl = ci
			var kit := str(CLASS_KIT[ci])
			var kit_guns: Array = p.guns
			if not kit_guns.has(kit):
				kit_guns.append(kit)
				var kit_at := str(WEAPONS[kit].ammo)
				if kit_at != "":
					var kit_am: Dictionary = p.ammo
					kit_am[kit_at] = mini(AMMO_MAX, int(kit_am[kit_at]) + 20)
			p.wpn = kit
			_save()
			fx_r.rpc("buy", p.pos, 0, 0, "")
		"sell":
			var cargo := int(tk.cargo)
			if cargo <= 0:
				return
			var gain := int(round(float(cargo) * float(TOWNS[ti].mult) * _sell_mult()))
			if int(p.cl) == 9:
				gain = int(gain * 1.15)
			gain = int(float(gain) * (1.0 + 0.2 * float(_lv("tow"))))
			p.money = int(p.money) + gain
			if gain >= 200:
				_ach("venta", "Gran venta")
			tk.cargo = 0
			fx_r.rpc("sell", Vector2(0.0, float(tk.z)), 0, gain, "")
			_save()
		"fuel":
			if int(p.money) < 45 or float(tk.fuel) >= float(tk.fmax) - 1.0:
				return
			p.money = int(p.money) - 45
			tk.fuel = minf(float(tk.fmax), float(tk.fuel) + 25.0)
			fx_r.rpc("buy", p.pos, 0, 0, "")
			_save()
		"repair":
			var missing := float(tk.hmax) - float(tk.hp)
			var price := maxi(10, int(missing * 1.2))
			if missing < 1.0 or int(p.money) < price:
				return
			p.money = int(p.money) - price
			tk.hp = float(tk.hmax)
			fx_r.rpc("buy", p.pos, 0, 0, "")
			_save()

		"tammo":
			var tam_t := int(state.truck.tammo)
			if tam_t >= 120 or int(p.money) < 5:
				return
			p.money = int(p.money) - 5
			state.truck.tammo = mini(120, tam_t + 30)
			fx_r.rpc("buy", p.pos, 0, 0, "")
			_save()
		"code":
			var cc := str(arg)
			var codes_used: Array = p.codes
			if codes_used.has(cc):
				fx_r.rpc("badcode", p.pos, 0, 0, "")
				return
			if cc == "LAUNCH30" or cc == "MORESTAMPS":
				p.money = int(p.money) + 50
			elif cc == "OGFLAG":
				p.og = true
			else:
				fx_r.rpc("badcode", p.pos, 0, 0, "")
				return
			codes_used.append(cc)
			fx_r.rpc("buy", p.pos, 0, 0, "")
			_save()
		"wpn":
			if not WEAPONS.has(arg):
				return
			var guns: Array = p.guns
			if not guns.has(arg):
				var wc := int(WEAPONS[arg].cost)
				if int(p.money) < wc:
					return
				p.money = int(p.money) - wc
				guns.append(arg)
			p.wpn = arg
			fx_r.rpc("buy", p.pos, 0, 0, "")
			_save()
		"ammo":
			var at_s := str(WEAPONS[str(p.wpn)].ammo)
			var am_s: Dictionary = p.ammo
			if at_s == "" or int(p.money) < 40 or int(am_s[at_s]) >= AMMO_MAX:
				return
			p.money = int(p.money) - 40
			am_s[at_s] = mini(AMMO_MAX, int(am_s[at_s]) + 30)
			fx_r.rpc("buy", p.pos, 0, 0, "")
			_save()
		"buy":
			if not UPS.has(arg):
				return
			var lv := _lv(arg)
			var u: Dictionary = UPS[arg]
			if lv >= int(u.maxlv):
				return
			var c := _price(arg)
			if _is_scrap(arg):
				if int(state.scrap) < c:
					return
				state.scrap = int(state.scrap) - c
			else:
				if int(p.money) < c:
					return
				p.money = int(p.money) - c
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
		p.dg = 0.0
		p.bag = []
		p.ammo = {"pistol": AMMO_START, "shell": 0, "mini": 0, "sniper": 0, "drum": 0}
	state.phase = 0
	state.cause = ""
	spawn_t = 4.0
	boss_spawned = false
	state.boss = 0
	minion_t = 4.0
	slam_t = 9.0
	slam_charge = 0.0
	storm_t = 0.0
	storm_next = 90.0
	state.storm = 0.0
	boss_raged = false
	state.caps = []
	state.rescued = 0
	cap_t = 30.0
	state.objs = _objs_default()
	state.mboss = [0, 0, 0, 0]
	s4_t = 0.0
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
		_add_ob(Rect2(Vector2(cx - w * 0.5, zp - d * 0.5), Vector2(w, d)))
		spots.append({"id": id, "pos": Vector2(door, zp), "t": 0})
	elif typ == 1:
		var cx2 := side * rng.randf_range(7.4, 9.0)
		var yaw := rng.randf_range(-0.5, 0.5)
		g.cb.append(_xf(Vector3(2.0, 0.9, 4.3), Vector3(cx2, 0.65, zp), yaw))
		g.cbc.append(Color.from_hsv(rng.randf(), 0.6, 0.55))
		g.cc.append(_xf(Vector3(1.7, 0.7, 2.1), Vector3(cx2, 1.4, zp), yaw))
		_add_ob(Rect2(Vector2(cx2 - 1.1, zp - 2.3), Vector2(2.2, 4.6)))
		spots.append({"id": id, "pos": Vector2(cx2, zp), "t": 1})
	else:
		var door2 := side * rng.randf_range(11.0, 14.0)
		var cx3 := door2 + side * 2.4
		g.sb.append(_xf(Vector3(4.2, 2.8, 3.6), Vector3(cx3, 1.4, zp)))
		g.sbc.append(Color("c97b2e"))
		g.sa.append(_xf(Vector3(5.4, 0.25, 5.4), Vector3(cx3 - side * 1.2, 3.1, zp)))
		g.sac.append(Color("a83232"))
		_add_ob(Rect2(Vector2(cx3 - 2.2, zp - 1.9), Vector2(4.4, 3.8)))
		spots.append({"id": id, "pos": Vector2(door2, zp), "t": 2})

func _build_scenery(sd: int) -> void:
	if scenery != null:
		scenery.queue_free()
	scenery = Node3D.new()
	world.add_child(scenery)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	spots = []
	ob_grid = {}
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
	_build_objectives()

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
	_add_ob(Rect2(Vector2(gx - 10.0, z - 12.0), Vector2(12.0, 8.0)))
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


func _build_objectives() -> void:
	var defs := [[GATE_Z - 480.0, "RELEVO DE GENERADOR", Color("ffe066")], [GATE_Z - 200.0, "ASCENSOR S-4", Color("4cf0ff")]]
	for d in defs:
		var z: float = d[0]
		var col: Color = d[2]
		for sx in [-7.0, 7.0]:
			scenery.add_child(_mi(_cyl(0.3, 0.3, 7.0), _mat(Color("4a5368")), Vector3(sx, 3.5, z)))
		scenery.add_child(_mi(_box(Vector3(15.6, 0.8, 0.4)), _mat(col, 0.8), Vector3(0, 7.0, z)))
		var lab := _label(str(d[1]), 60, col)
		lab.position = Vector3(0, 8.2, z)
		scenery.add_child(lab)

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
	var body := _mi(_cap(0.3, 0.9), _mat(col), Vector3(0, 0.8, 0))
	n.add_child(body)
	n.add_child(_mi(_sph(0.24), _mat(Color("f1c9a5")), Vector3(0, 1.5, 0)))
	var legs: Array = []
	var arms: Array = []
	for s in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(s * 0.16, 0.62, 0)
		hip.add_child(_mi(_box(Vector3(0.18, 0.6, 0.2)), _mat(Color("2b3142")), Vector3(0, -0.3, 0)))
		n.add_child(hip)
		legs.append(hip)
		var sh := Node3D.new()
		sh.position = Vector3(s * 0.38, 1.28, 0)
		sh.add_child(_mi(_box(Vector3(0.16, 0.6, 0.16)), _mat(col.darkened(0.15)), Vector3(0, -0.3, 0)))
		n.add_child(sh)
		arms.append(sh)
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
		"tag": tag, "col": col, "cl": -1, "item": -2, "legs": legs, "arms": arms})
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
	if cl >= 4:
		acc.add_child(_mi(_box(Vector3(0.26, 0.26, 0.26)), _mat(Color.from_hsv(float(cl) / 13.0, 0.75, 1.0), 0.8), Vector3(0, 1.9, 0)))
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
		8:
			n.add_child(_mi(_box(Vector3(0.8, 0.3, 0.4)), _mat(Color("5f7d3a")), Vector3(0, 0.2, 0)))
			n.add_child(_mi(_sph(0.2), _mat(Color("7fa38c")), Vector3(0.45, 0.25, 0)))
		_:
			n.add_child(_mi(_cyl(0.0, 0.26, 0.5), _mat(Color("6bff8a"), 1.6), Vector3(0, 0.75, 0)))
			n.add_child(_mi(_cyl(0.26, 0.0, 0.5), _mat(Color("6bff8a"), 1.6), Vector3(0, 0.25, 0)))
	return n



func _make_captive() -> Node3D:
	var n := Node3D.new()
	n.add_child(_mi(_box(Vector3(0.6, 1.0, 0.4)), _mat(Color("c0392b")), Vector3(0, 0.9, 0)))
	n.add_child(_mi(_sph(0.25), _mat(Color("f1c9a5")), Vector3(0, 1.7, 0)))
	n.add_child(_mi(_box(Vector3(0.6, 0.15, 0.15)), _mat(Color("8a8f99")), Vector3(0, 1.1, -0.3)))
	n.add_child(_mi(_box(Vector3(0.9, 0.12, 0.12)), _mat(Color("ffd23a"), 0.8), Vector3(0, 0.05, 0.0)))
	var lab := _label("", 36, Color("ffe066"))
	lab.position = Vector3(0, 2.6, 0)
	n.add_child(lab)
	n.set_meta("lab", lab)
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
	root.add_child(_mi(_cap(0.28, 0.9), _mat(col), Vector3(0, 0.8, 0)))
	var head := Node3D.new()
	head.position = Vector3(0, 1.5, 0)
	root.add_child(head)
	head.add_child(_mi(_sph(0.36, 0.6), _mat(col.lightened(0.12))))
	for ox in [-0.15, 0.15]:
		head.add_child(_mi(_sph(0.1), _mat(eye, 1.5 if t >= 1 else 0.0), Vector3(ox, 0.05, -0.3)))
	var arms: Array = []
	var legs: Array = []
	for s in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(s * 0.36, 1.2, 0)
		sh.add_child(_mi(_box(Vector3(0.14, 0.7, 0.14)), _mat(col.darkened(0.2)), Vector3(0, -0.35, 0)))
		root.add_child(sh)
		arms.append(sh)
		var hip := Node3D.new()
		hip.position = Vector3(s * 0.18, 0.5, 0)
		hip.add_child(_mi(_box(Vector3(0.16, 0.56, 0.16)), _mat(col.darkened(0.3)), Vector3(0, -0.28, 0)))
		root.add_child(hip)
		legs.append(hip)
	if t >= 2:
		for k in 5:
			var sp := _mi(_cyl(0.0, 0.12, 0.5), _mat(col.darkened(0.4)), Vector3(-0.3 + float(k) * 0.15, 0.3 + float(k % 2) * 0.1, 0.0))
			head.add_child(sp)
	if t == 3:
		root.add_child(_mi(_sph(0.2), _mat(Color("ff2fd0"), 2.0), Vector3(0, 0.9, -0.28)))
		for hx in [-0.25, 0.25]:
			head.add_child(_mi(_cyl(0.0, 0.1, 0.6), _mat(Color("e8d8b0")), Vector3(hx, 0.45, 0)))
	var lab: Label3D = null
	if t >= 2:
		lab = _label("", 44 if t == 2 else 60, Color("ff8080"))
		lab.position = Vector3(0, 1.9 * sc + 0.5, 0)
		n.add_child(lab)
	n.set_meta("m", {"root": root, "head": head, "label": lab, "t": t, "arms": arms, "legs": legs})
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
		body.position.y = 0.3 if down else 0.8 + (0.05 * absf(sin(t * 12.0)) if moving and not seat else 0.0)

		body.rotation_degrees.x = 90.0 if down else 0.0
		var sw := 0.7 * sin(t * 11.0 + float(id)) if (moving and not seat and not down) else 0.0
		var pl_legs: Array = meta.legs
		var pl_arms: Array = meta.arms
		pl_legs[0].rotation.x = sw
		pl_legs[1].rotation.x = -sw
		pl_arms[0].rotation.x = -sw * 0.7
		pl_arms[1].rotation.x = sw * 0.7
		if t - float((state.players[id] as Dictionary).get("shot", -10.0)) < 0.12:
			pl_arms[1].rotation.x = -1.3
		if t - float((state.players[id] as Dictionary).get("reload", -10.0)) < 0.8:
			pl_arms[0].rotation.x = -1.0 + 0.5 * sin(t * 18.0)
		if t - float((state.players[id] as Dictionary).get("pick", -10.0)) < 0.3:
			pl_arms[0].rotation.x = -1.4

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
	for vid in voice_players.keys():
		if not state.players.has(vid):
			voice_players[vid].queue_free()
			voice_players.erase(vid)
			voices.erase(vid)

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
		var msc := 1.0
		if mt == 2:
			msc = 3.2
		elif mt == 3:
			msc = 5.5
		var wind := float(m[M_WIND])
		var root: Node3D = mmeta.root
		var pump := 1.0 + (0.12 * sin(t * 30.0) if wind > 0.0 else 0.0)
		var hpv := float(m[M_HP])
		var hp_prev: float = mn.get_meta("hpv", hpv)
		if hpv < hp_prev - 0.01:
			mn.set_meta("hit", t)
		mn.set_meta("hpv", hpv)
		var since := t - float(mn.get_meta("hit", -10.0))
		if since < 0.15:
			pump *= 1.0 + 0.3 * (1.0 - since / 0.15)
		root.scale = Vector3(msc, msc, msc) * pump
		root.position.y = 0.06 * msc * absf(sin(t * 8.0 + float(mid)))
		var swing := 0.6 * sin(t * 9.0 + float(mid))
		var m_arms: Array = mmeta.arms
		var m_legs: Array = mmeta.legs
		for li in 2:
			var side := -1.0 if li == 0 else 1.0
			m_legs[li].rotation.x = swing * side
			m_arms[li].rotation.x = -1.6 if wind > 0.0 else -swing * side * 0.6
		var lab = mmeta.label
		if lab != null:
			lab.text = "%s %d" % [str(MON[mt].name), int(float(m[M_HP]))]
	for mid in mnodes.keys():
		if not seen.has(mid):
			_death_anim(mnodes[mid])
			mnodes.erase(mid)

	# supervivientes atrapados
	var seen_c := {}
	for c in state.caps:
		var cid := int(c[0])
		seen_c[cid] = true
		var cn: Node3D = cnodes.get(cid)
		if cn == null:
			cn = _make_captive()
			world.add_child(cn)
			cnodes[cid] = cn
		cn.position = Vector3(float(c[1]), 0.0, float(c[2]))
		var clab: Label3D = cn.get_meta("lab")
		var sname := str(c[4]) if c.size() > 4 else "Superviviente"
		clab.text = sname + " · " + (("RESCATAR %d%%" % int(float(c[3]) * 100.0)) if float(c[3]) > 0.0 else "¡AYUDA! Mantén ACCIÓN")
		cn.rotation.y = sin(t * 2.0 + float(cid)) * 0.3
		cn.rotation.z = (0.12 * sin(t * 25.0)) if float(c[3]) > 0.0 else 0.0
	for cid in cnodes.keys():
		if not seen_c.has(cid):
			cnodes[cid].queue_free()
			cnodes.erase(cid)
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
	var storm := float(state.get("storm", 0.0))
	var sky := night_c.lerp(day_c, d).lerp(dusk, sunset * 0.55).lerp(Color("b08a5a"), 0.6 * storm)
	env.background_color = sky
	env.fog_light_color = sky
	env.fog_density = 0.004 + 0.009 * night + 0.03 * storm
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
	if in_game:
		var mn: Node3D = pnodes.get(uid)
		if mn != null:
			focus = mn.position
	else:
		cam_yaw += delta * 0.12
	var sh_t := 1.0 if (shift_lock and in_game and not mobile) else 0.0
	shoulder = lerpf(shoulder, sh_t, 1.0 - exp(-10.0 * delta))
	focus += Vector3(-cos(cam_yaw), 0.0, -sin(cam_yaw)) * (1.1 * shoulder)
	cam_focus = cam_focus.lerp(focus, 1.0 - exp(-8.0 * delta))
	cam_dist = lerpf(cam_dist, cam_zoom_t, 1.0 - exp(-10.0 * delta))
	var off := Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), -cos(cam_yaw) * cos(cam_pitch)) * cam_dist
	var jitter := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * shake * 0.02
	cam.position = cam_focus + off + jitter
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
		"rescue":
			return "Mantén ACCIÓN para RESCATAR al superviviente"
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
	var ob := _next_obj()
	if not ob.is_empty() and float(state.truck.z) > float(ob.z) - 40.0:
		return "Frena junto a la marca (%s): relevo = mantén ACCIÓN junto al camión; S-4 = aguanta parado 45 s" % str(ob.name)
	if _shop_ok():
		return "Estás en un pueblo: abre la TIENDA para vender, repostar y mejorar"
	return "Busca casas, coches y paradas (flecha amarilla) · Conduce hasta el Área 51"




func _cycle_wpn() -> void:
	var me = state.players.get(uid)
	if me == null:
		return
	var guns: Array = me.guns
	if guns.is_empty():
		return
	var idx := guns.find(str(me.wpn))
	pending_wsel = (idx + 1) % guns.size()

func _ammo_txt(p: Dictionary) -> String:
	var at := str(WEAPONS[str(p.wpn)].ammo)
	if at == "":
		return "MUN —"
	var am: Dictionary = p.ammo
	return "MUN %d" % int(am[at])

func _panel(x: float, y: float, w: float, h: float) -> void:
	hud.draw_rect(Rect2(x, y, w, h), Color(0.04, 0.05, 0.08, 0.62))
	hud.draw_rect(Rect2(x, y, w, 2.0), Color(1, 1, 1, 0.14))

func _draw_hud() -> void:
	if not in_game:
		return
	var vp := hud.size
	var tk: Dictionary = state.truck
	var me = state.players.get(uid)
	var now := _now()
	if hurt_flash > 0.0:
		hud.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.8, 0.05, 0.05, 0.32 * hurt_flash))
	var storm := float(state.get("storm", 0.0))
	var prog := _progress()
	# barra de ruta arriba: marcas de pueblos y posicion del camion
	var rw := vp.x - 24.0
	hud.draw_rect(Rect2(12.0, 10.0, rw, 12.0), Color(0, 0, 0, 0.5))
	hud.draw_rect(Rect2(12.0, 10.0, rw * prog, 12.0), Color("6bff8a"))
	for i in TOWNS.size():
		var tx := 12.0 + rw * float(TOWNS[i].mile) / float(MILES)
		hud.draw_rect(Rect2(tx - 2.0, 6.0, 4.0, 20.0), Color("ffffff") if i <= int(tk.cp) else Color("ffe066"))
	hud.draw_rect(Rect2(12.0 + rw - 3.0, 4.0, 6.0, 24.0), Color("ff5d5d"))
	# panel izquierdo: jugador, gasolina y camion
	_panel(12.0, 40.0, 290.0, 190.0)
	if me != null:
		var cname := str(CLASSES[int(me.cl)].name)
		_t(cname.to_upper(), Vector2(24, 64), 20, COLORS[int(me.ix) % 4])
		_t(str(WEAPONS[str(me.wpn)].name), Vector2(165, 64), 14, Color("c8d8ff"))
		_bar(24, 70, 266, 12, float(me.hp) / _pmaxhp(), Color("6bff8a"))
		_t("VIDA %d / %d" % [int(float(me.hp)), int(_pmaxhp())], Vector2(24, 96), 14, Color.WHITE)
		_bar(24, 102, 266, 6, float(me.st), Color("5dafff"))
		_t("Mano: %s" % (str(ITEMS[int(me.it)].name) if int(me.it) != -1 else "vacía"), Vector2(24, 124), 18, Color("ffe066"))
		_t(_ammo_txt(me), Vector2(190, 96), 14, Color("ffe066"))
	var fr := float(tk.fuel) / float(tk.fmax)
	var hr := float(tk.hp) / float(tk.hmax)
	_t("GASOLINA %d / %d" % [int(float(tk.fuel)), int(float(tk.fmax))], Vector2(24, 146), 14, Color.WHITE)
	_bar(24, 150, 266, 12, fr, Color("ff9a3c") if fr > 0.2 else Color("ff3b30"))
	_t("CAMIÓN %d / %d" % [int(maxf(0.0, float(tk.hp))), int(float(tk.hmax))], Vector2(24, 172), 14, Color.WHITE)
	_bar(24, 176, 266, 12, hr, Color("ff5d5d"))
	# siguiente parada o Area 51
	var ni := int(tk.cp) + 1
	var next_txt := ""
	var nob := _next_obj()
	if not nob.is_empty():
		next_txt = "Objetivo: %s · %.1f mi" % [str(nob.name), maxf(0.0, (float(nob.z) - float(tk.z)) / UPM)]
	elif ni < TOWNS.size():
		next_txt = "Siguiente: %s · %.1f mi" % [str(TOWNS[ni].name), maxf(0.0, (_tz(ni) - float(tk.z)) / UPM)]
	else:
		next_txt = "Área 51 · %.1f mi" % maxf(0.0, (GATE_Z - float(tk.z)) / UPM)
	_t(next_txt, Vector2(24, 214), 15, Color("c8d8ff"))
	if me != null:
		var bag: Array = me.bag
		for si in _bag_cap():
			var sx := 12.0 + float(si) * 36.0
			hud.draw_rect(Rect2(sx, 236.0, 32.0, 40.0), Color(0.04, 0.05, 0.08, 0.7))
			if si < bag.size():
				hud.draw_rect(Rect2(sx + 2.0, 239.0, 28.0, 34.0), Color(0.3, 0.42, 0.55, 0.9))
				_t(str(ITEMS[int(bag[si])].name).substr(0, 3), Vector2(sx + 4.0, 260.0), 10, Color.WHITE)
			else:
				_t(str(si + 1), Vector2(sx + 11.0, 262.0), 12, Color(1, 1, 1, 0.3))
	# panel derecho: dinero, carga, hora y microfono
	_panel(vp.x - 302.0, 40.0, 290.0, 128.0)
	_tr("$%d" % (int(me.money) if me != null else 0), vp.x - 24.0, 74, 32, Color("ffd700"))
	_tr("Carga $%d · Chatarra %d · Rescatados %d" % [int(tk.cargo), int(state.scrap), int(state.rescued)], vp.x - 24.0, 100, 17, Color("ffe066"))
	var hh := int(float(state.tod) * 24.0)
	var mm := int(fposmod(float(state.tod) * 24.0, 1.0) * 60.0)
	var night := 1.0 - _daylight()
	var phase_txt := "NOCHE" if night > 0.6 else ("DÍA" if night < 0.3 else "ATARDECER")
	_tr("%02d:%02d  %s" % [hh, mm, phase_txt], vp.x - 24.0, 124, 17, Color("c8d8ff"))
	_tr("MIC %s · SHIFT LOCK %s" % [("ON" if mic_on else "OFF"), ("ON" if shift_lock else "OFF")], vp.x - 24.0, 150, 15, Color("6bff8a") if mic_on else Color("ff5d5d"))
	# mensajes centrales
	if now < banner_until:
		_tc(banner_text, 246, 30, Color("ffe066"))
	if storm > 0.0:
		_tc("TORMENTA DE ARENA", 282, 18, Color("ffb35c"))
	if int(state.boss) == 1:
		for m in state.mons:
			if int(m[M_T]) == 3 and float(m[M_HP]) > 0.0:
				var bw := minf(600.0, vp.x - 40.0)
				var bx := (vp.x - bw) * 0.5
				_tc("OVERSEER · JEFE FINAL", 300, 16, Color.WHITE)
				_bar(bx, 306, bw, 14, float(m[M_HP]) / float(m[M_MHP]), Color("ff2fd0"))
				break
	for m in state.mons:
		var mdx = mex.get(int(m[M_ID]))
		if mdx != null and (mdx as Dictionary).has("mid") and float(m[M_HP]) > 0.0:
			var bw2 := minf(600.0, vp.x - 40.0)
			_tc(str((mdx as Dictionary).name), 300, 16, Color.WHITE)
			_bar((vp.x - bw2) * 0.5, 306, bw2, 14, float(m[M_HP]) / float(m[M_MHP]), Color("ff2fd0"))
			break

	for c in state.caps:
		if c.size() > 4 and str(c[4]) == "Earl":
			_tc("Help Earl %dm" % int(absf(float(c[2]) - float(tk.z))), 360, 16, Color("6bff8a"))
	var nob2 := _next_obj()
	if not nob2.is_empty() and float(tk.z) > float(nob2.z) - 40.0:
		_tc("%s  %d%%" % [str(nob2.name), int(float(nob2.prog) * 100.0)], 330, 18, Color("ffe066"))
		_bar(vp.x * 0.5 - 200.0, 336, 400, 12, float(nob2.prog), Color("ffe066"))
	if me != null and float(me.pr) > 0.0:
		_bar(vp.x * 0.5 - 130.0, vp.y - 128.0, 260, 16, float(me.pr), Color("ffe066"))
		_tc("BUSCANDO...", vp.y - 134.0, 18, Color.WHITE)
	if me != null and me.dn:
		hud.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.1, 0.0, 0.0, 0.35))
		_tc("ESTÁS CAÍDO", vp.y * 0.5, 60, Color("ff5d5d"))
	if shift_lock and not mobile:
		var cc := vp * 0.5
		hud.draw_line(cc + Vector2(-9, 0), cc + Vector2(9, 0), Color(1, 1, 1, 0.85), 2.0)
		hud.draw_line(cc + Vector2(0, -9), cc + Vector2(0, 9), Color(1, 1, 1, 0.85), 2.0)
	# barra de ayuda contextual
	hud.draw_rect(Rect2(0.0, vp.y - 58.0, vp.x, 44.0), Color(0, 0, 0, 0.45))
	_tc(_ctx_hint(), vp.y - 40.0, 22, Color("e8eefc"))
	if is_host and state.players.size() < 2:
		var code := _room_code()
		_t("Código de sala: %s" % (code if code != "" else "obteniendo IP pública..."), Vector2(20, vp.y - 14.0), 18, Color("aab2c0"))
	if mobile:
		var lay := _layout()
		var stick_pos := Vector2(170, vp.y - 160)
		if stick_idx != -1:
			stick_pos = stick_c
		hud.draw_circle(stick_pos, 100.0, Color(1, 1, 1, 0.10))
		hud.draw_circle(stick_pos + stick_vec * 70.0, 40.0, Color(1, 1, 1, 0.35))
		var tg := _act_target(uid)
		var alabel: String = {"revive": "REVIVIR", "rescue": "RESCATAR", "leave": "BAJAR", "sit": "SENTAR", "search": "BUSCAR", "repair": "REPARAR",
			"pick": "AGARRAR", "drop": "SOLTAR"}.get(str(tg.k), "ACCIÓN")
		var items := [[lay.act, 80.0, alabel], [lay.fire, 68.0, "DISPARO"], [lay.spr, 54.0, "CORRER"],
			[lay.dodge, 50.0, "ESQUIVA"], [lay.wpn, 44.0, "ARMA"], [lay.mic, 40.0, "MIC"], [lay.menu, 40.0, "MENÚ"]]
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


func _section(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color("ffe066"))
	return l

func _sbtn(text: String, h: float, fs: int) -> Button:
	var b := _mkbtn(text, 0, h, fs)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b

func _build_shop() -> void:
	var wide := _vp().x >= 900.0
	shop = CanvasLayer.new()
	shop.layer = 2
	add_child(shop)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop.add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	shop.add_child(margin)
	var panel := PanelContainer.new()
	margin.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)
	shop_title = Label.new()
	shop_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_title.add_theme_font_size_override("font_size", 34)
	vb.add_child(shop_title)
	shop_info = Label.new()
	shop_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_info.add_theme_font_size_override("font_size", 20)
	shop_info.add_theme_color_override("font_color", Color("ffe066"))
	vb.add_child(shop_info)
	vb.add_child(_section("VENDER Y REPARAR"))
	var arow := GridContainer.new()
	arow.columns = 2 if wide else 1
	arow.add_theme_constant_override("h_separation", 8)
	arow.add_theme_constant_override("v_separation", 8)
	vb.add_child(arow)
	sell_btn = _sbtn("", 66, 18)
	sell_btn.pressed.connect(_shop_send.bind("sell", ""))
	arow.add_child(sell_btn)
	fuel_btn = _sbtn("", 66, 18)
	fuel_btn.pressed.connect(_shop_send.bind("fuel", ""))
	arow.add_child(fuel_btn)
	fix_btn = _sbtn("", 66, 18)
	fix_btn.pressed.connect(_shop_send.bind("repair", ""))
	arow.add_child(fix_btn)
	ammo_btn = _sbtn("", 66, 18)
	ammo_btn.pressed.connect(_shop_send.bind("ammo", ""))
	arow.add_child(ammo_btn)
	tammo_btn = _sbtn("", 66, 18)
	tammo_btn.pressed.connect(_shop_send.bind("tammo", ""))
	arow.add_child(tammo_btn)

	vb.add_child(_section("ARMAS (teclas 1-4 cambian de arma)"))
	var wrow := GridContainer.new()
	wrow.columns = 2 if wide else 1
	wrow.add_theme_constant_override("h_separation", 8)
	wrow.add_theme_constant_override("v_separation", 8)
	vb.add_child(wrow)
	for wid in WEAPONS.keys():
		var wb := _sbtn("", 66, 17)
		wb.pressed.connect(_shop_send.bind("wpn", str(wid)))
		wrow.add_child(wb)
		wpn_btns[str(wid)] = wb
	vb.add_child(_section("CAMBIAR DE CLASE"))
	var crow := GridContainer.new()
	crow.columns = 2 if wide else 1
	crow.add_theme_constant_override("h_separation", 8)
	crow.add_theme_constant_override("v_separation", 8)
	vb.add_child(crow)
	for i in CLASSES.size():
		var cb := _sbtn("", 66, 17)
		cb.pressed.connect(_shop_send.bind("class", str(i)))
		crow.add_child(cb)
		class_btns.append(cb)
	vb.add_child(_section("MEJORAS"))
	var grid := GridContainer.new()
	grid.columns = 2 if wide else 1
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)
	for key in UP_KEYS:
		var b := _sbtn("", 66, 17)
		b.pressed.connect(_shop_send.bind("buy", key))
		grid.add_child(b)
		up_btns[key] = b

	vb.add_child(_section("CÓDIGOS (SHOP → CODES)"))
	code_edit = LineEdit.new()
	code_edit.placeholder_text = "Escribe el código y pulsa REDEEM"
	code_edit.custom_minimum_size = Vector2(0, 52)
	vb.add_child(code_edit)
	var redeem := _sbtn("REDEEM", 52, 18)
	redeem.pressed.connect(func(): _shop_send("code", code_edit.text.strip_edges().to_upper()))
	vb.add_child(redeem)
	var close := _mkbtn("CERRAR Y SEGUIR (B)", 0, 60, 22)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(func(): shop_open = false)
	vb.add_child(close)
	shop.visible = false

func _refresh_shop() -> void:
	var tk: Dictionary = state.truck
	var ti := _town_near(float(tk.z))
	if ti < 0:
		return
	var money := int(state.players[uid].money) if state.players.has(uid) else 0
	var me = state.players.get(uid)
	var cargo := int(tk.cargo)
	var pay := int(round(float(cargo) * float(TOWNS[ti].mult) * _sell_mult()))
	shop_title.text = "%s  ·  Milla %d" % [str(TOWNS[ti].name), int(TOWNS[ti].mile)]
	shop_info.text = "Dinero: $%d   ·   Chatarra: %d   ·   Carga: $%d   ·   Aquí pagan x%.2f" % [money, int(state.scrap), cargo, float(TOWNS[ti].mult)]
	for i in class_btns.size():
		var cb: Button = class_btns[i]
		var cur: bool = me != null and int(me.cl) == i
		var unl: bool = me != null and (me.unl as Array).has(i)
		if cur:
			cb.text = "%s  · ACTUAL\n%s" % [str(CLASSES[i].name), str(CLASSES[i].desc)]
			cb.disabled = true
		elif unl:
			cb.text = "USAR %s\n%s" % [str(CLASSES[i].name), str(CLASSES[i].desc)]
			cb.disabled = false
		else:
			cb.text = "DESBLOQUEAR %s · $%d\n%s" % [str(CLASSES[i].name), int(CLASS_COST[i]), str(CLASSES[i].desc)]
			cb.disabled = money < int(CLASS_COST[i])
	# vender
	if cargo <= 0:
		sell_btn.text = "VENDER CARGA\nNo hay nada que vender"
		sell_btn.disabled = true
	else:
		sell_btn.text = "VENDER CARGA\n+$%d" % pay
		sell_btn.disabled = false
	# gasolina
	var fuel_now := int(float(tk.fuel))
	var fuel_max := int(float(tk.fmax))
	if float(tk.fuel) >= float(tk.fmax) - 1.0:
		fuel_btn.text = "GASOLINA\nDepósito lleno (%d/%d)" % [fuel_now, fuel_max]
		fuel_btn.disabled = true
	elif money < 45:
		fuel_btn.text = "GASOLINA +25\nTe faltan $%d (%d/%d)" % [45 - money, fuel_now, fuel_max]
		fuel_btn.disabled = true
	else:
		fuel_btn.text = "GASOLINA +25\n$45 (%d/%d)" % [fuel_now, fuel_max]
		fuel_btn.disabled = false
	# reparar
	var missing := float(tk.hmax) - float(tk.hp)
	var price := maxi(10, int(missing * 1.2))
	var hp_txt := "(%d/%d)" % [int(maxf(0.0, float(tk.hp))), int(float(tk.hmax))]
	if missing < 1.0:
		fix_btn.text = "REPARAR CAMIÓN\nYa está intacto %s" % hp_txt
		fix_btn.disabled = true
	elif money < price:
		fix_btn.text = "REPARAR CAMIÓN\nTe faltan $%d %s" % [price - money, hp_txt]
		fix_btn.disabled = true
	else:
		fix_btn.text = "REPARAR CAMIÓN\n$%d %s" % [price, hp_txt]
		fix_btn.disabled = false

	var at_now := str(WEAPONS[str(me.wpn)].ammo) if me != null else "pistol"
	var me_ammo := 0
	if me != null and at_now != "":
		me_ammo = int((me.ammo as Dictionary)[at_now])
	if at_now == "":
		ammo_btn.text = "MUNICIÓN\nLa bate no usa munición"
		ammo_btn.disabled = true
	elif me_ammo >= AMMO_MAX:
		ammo_btn.text = "MUNICIÓN %s\nLleno (%d/%d)" % [AMMO_SHORT[at_now], me_ammo, AMMO_MAX]
		ammo_btn.disabled = true
	elif money < 40:
		ammo_btn.text = "MUNICIÓN %s +30\nTe faltan $%d (%d/%d)" % [AMMO_SHORT[at_now], 40 - money, me_ammo, AMMO_MAX]
		ammo_btn.disabled = true
	else:
		ammo_btn.text = "MUNICIÓN %s +30\n$40 (%d/%d)" % [AMMO_SHORT[at_now], me_ammo, AMMO_MAX]
		ammo_btn.disabled = false
	var guns_now: Array = me.guns if me != null else ["pistola"]
	for wid in wpn_btns.keys():
		var wbtn: Button = wpn_btns[wid]
		var wd: Dictionary = WEAPONS[wid]
		var equipped: bool = me != null and str(me.wpn) == wid
		if equipped:
			wbtn.text = "%s · EQUIPADA\n%s" % [str(wd.name), str(wd.desc)]
			wbtn.disabled = true
		elif guns_now.has(wid):
			wbtn.text = "EQUIPAR %s\n%s" % [str(wd.name), str(wd.desc)]
			wbtn.disabled = false
		else:
			wbtn.text = "COMPRAR %s · $%d\n%s" % [str(wd.name), int(wd.cost), str(wd.desc)]
			wbtn.disabled = money < int(wd.cost)

	var tam := int(tk.tammo)
	if tam >= 120:
		tammo_btn.text = "MINIGUN AMMO\nLleno (%d/120)" % tam
		tammo_btn.disabled = true
	elif money < 5:
		tammo_btn.text = "MINIGUN AMMO +30\nTe faltan $%d (%d/120)" % [5 - money, tam]
		tammo_btn.disabled = true
	else:
		tammo_btn.text = "MINIGUN AMMO +30\n$5 (%d/120)" % tam
		tammo_btn.disabled = false
	# mejoras
	for key in UP_KEYS:
		var b: Button = up_btns[key]
		var lv := _lv(key)
		var u: Dictionary = UPS[key]
		var sc := _is_scrap(key)
		var c := _price(key)
		var have := int(state.scrap) if sc else money
		var cur_txt := ("%d chatarra" % c) if sc else ("$%d" % c)
		if lv >= int(u.maxlv):
			b.text = "%s  [MÁXIMO]\n%s" % [str(u.name), str(u.desc)]
			b.disabled = true
		elif have < c:
			b.text = "%s  Nv %d/%d · %s (te faltan %d)\n%s" % [str(u.name), lv, int(u.maxlv), cur_txt, c - have, str(u.desc)]
			b.disabled = true
		else:
			b.text = "%s  Nv %d/%d · %s\n%s" % [str(u.name), lv, int(u.maxlv), cur_txt, str(u.desc)]
			b.disabled = false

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
	s += "\nPC: WASD mover · E acción · F o clic disparar · CTRL correr · SHIFT bloqueo de cámara · Q esquivar · B tienda · M micrófono · clic der. girar cámara · rueda zoom · flechas girar/inclinar\n"
	s += "Conducir: siéntate en la cabina (ACCIÓN), palanca arriba = acelerar, abajo = frenar."
	return s

func _refresh_ui() -> void:
	if not in_game:
		return
	var me = state.players.get(uid)
	if me != null and shop_open and not _shop_ok():
		shop_open = false
	var ti_now := _town_near(float(state.truck.z))
	if ti_now < 0:
		town_seen = -1
	elif ti_now != town_seen:
		town_seen = ti_now
		banner_text = "Pueblo: pulsa B o TIENDA para vender, repostar y mejorar"
		banner_until = _now() + 5.0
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
			over_info.text = "Llegasteis al Área 51 y derrotasteis al jefe.\nAbatidos: %d · Rescatados: %d · Tiempo: %d min" % [int(state.kills), int(state.rescued), int(float(state.get("t_run", 0.0)) / 60.0)]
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
	if not mobile:
		var want := Input.MOUSE_MODE_CAPTURED if (shift_lock and in_game and not _ui_blocking()) else Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode != want:
			Input.mouse_mode = want
	if in_game:
		if _k(KEY_LEFT):
			cam_yaw += 1.8 * delta
		if _k(KEY_RIGHT):
			cam_yaw -= 1.8 * delta
		if _k(KEY_UP):
			cam_pitch = clampf(cam_pitch + 1.0 * delta, CAM_PITCH_MIN, CAM_PITCH_MAX)
		if _k(KEY_DOWN):
			cam_pitch = clampf(cam_pitch - 1.0 * delta, CAM_PITCH_MIN, CAM_PITCH_MAX)
		if _k(KEY_EQUAL) or _k(KEY_KP_ADD) or _k(KEY_PAGEUP):
			_zoom(pow(0.6, delta))
		if _k(KEY_MINUS) or _k(KEY_KP_SUBTRACT) or _k(KEY_PAGEDOWN):
			_zoom(pow(1.0 / 0.6, delta))
		_update_view(delta)
	_update_env(delta)
	_update_camera(delta)
	_update_popups(delta)
	hud.queue_redraw()
	ui_t += delta
	if ui_t > 0.15:
		ui_t = 0.0
		_refresh_ui()
