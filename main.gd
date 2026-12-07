extends Node3D
# SALVAGE PANIC 3D - co-op online 1-4. Rescata botin, llevalo al camion, cobra y mejora al equipo.
# PC: WASD/flechas mover | ESPACIO,F agarrar | R revivir | SHIFT dash | Q,E camara | M mic
# Movil: stick izquierdo mover | AGARRAR (toca para agarrar/soltar) | arrastra a la derecha para girar la camara

const PORT := 7777
const W := 1280.0
const H := 720.0
const S := 0.03
const TRUCK := Rect2(20, 260, 140, 200)
const ROUND_TIME := 180.0
const COLORS := [Color("ff5d5d"), Color("5dafff"), Color("ffd45d"), Color("6bff8a")]
const VOICE_RATE := 16000
const SAVE_PATH := "user://salvage_save.cfg"
const UP_KEYS := ["price", "speed", "grip", "muscle", "hp", "time", "dash"]
const UPS := {
	"price": {"name": "Mejor trato", "desc": "+12% dinero por botín", "maxlv": 8, "base": 200},
	"speed": {"name": "Botas veloces", "desc": "+8% velocidad", "maxlv": 6, "base": 150},
	"grip": {"name": "Brazos largos", "desc": "Agarras de más lejos", "maxlv": 5, "base": 120},
	"muscle": {"name": "Fuerza", "desc": "Nv3: cargas lo pesado solo", "maxlv": 3, "base": 400},
	"hp": {"name": "Armadura", "desc": "+1 vida", "maxlv": 3, "base": 250},
	"time": {"name": "Reloj", "desc": "+15 s por día", "maxlv": 5, "base": 180},
	"dash": {"name": "Impulso", "desc": "El dash recarga más rápido", "maxlv": 5, "base": 140},
}

var mobile := OS.has_feature("mobile")
var in_game := false
var uid := 0
var state: Dictionary = {}
var inputs := {}
var snap_t := 0.0
# interfaz
var ui: CanvasLayer
var ip_edit: LineEdit
var msg: Label
var host_ip := ""
var hud_layer: CanvasLayer
var hud: Control
var shop: CanvasLayer
var shop_title: Label
var shop_info: Label
var shop_go: Button
var up_btns := {}
var shop_t := 0.0
# mundo 3D
var world: Node3D
var cam: Camera3D
var cam_yaw := 0.0
var cam_focus := Vector3.ZERO
var pnodes := {}
var lnodes := {}
var mnodes := []
var mats := {}
var popups := []
# tactil
var stick_idx := -1
var stick_c := Vector2.ZERO
var stick_vec := Vector2.ZERO
var cam_idx := -1
var tbtn := {}
var grab_latched := false
var grab_t := 0.0
# efectos
var shake := 0.0
var sfx := {}
var sfx_pool := []
var sfx_i := 0
# voz
var mic_on := true
var capture: AudioEffectCapture
var voices := {}
var voice_players := {}
var talking := {}
var vad_hold := 0.0

func _ready() -> void:
	randomize()
	state = _default_state()
	if mobile:
		OS.request_permissions()
	_build_sfx()
	_build_world()
	_build_hud()
	_build_shop()
	_build_menu()
	multiplayer.peer_connected.connect(func(id): if multiplayer.is_server(): _add_player(id))
	multiplayer.peer_disconnected.connect(func(id): state.players.erase(id); inputs.erase(id))
	multiplayer.connected_to_server.connect(_enter_game)
	multiplayer.connection_failed.connect(func(): msg.text = "No se pudo conectar")
	multiplayer.server_disconnected.connect(func():
		multiplayer.multiplayer_peer = null
		get_tree().reload_current_scene())

# ---------- ESTADO Y NUMEROS ----------
func _default_state() -> Dictionary:
	return {"players": {}, "loot": [], "mons": [], "bank": 0, "time": ROUND_TIME, "phase": 3,
		"spawn": 3.0, "combo": 1, "ctime": 0.0, "money": 0, "day": 1, "quota": _quota_for(1),
		"qdone": false, "bonus": 0, "delivered": 0, "seq": 0,
		"ups": {"price": 0, "speed": 0, "grip": 0, "muscle": 0, "hp": 0, "time": 0, "dash": 0}}

func _quota_for(day: int) -> int:
	return 450 + 150 * (day - 1)

func _lv(key: String) -> int:
	return int(state.ups.get(key, 0))

func _speed() -> float:
	return 190.0 * (1.0 + 0.08 * _lv("speed"))

func _grab_range() -> float:
	return 60.0 + 12.0 * _lv("grip")

func _max_hp() -> int:
	return 3 + _lv("hp")

func _price_mult() -> float:
	return 1.0 + 0.12 * _lv("price")

func _round_time() -> float:
	return ROUND_TIME + 15.0 * _lv("time")

func _dash_cd() -> float:
	return maxf(0.6, 1.6 - 0.2 * _lv("dash"))

func _carry_slow() -> float:
	return minf(0.9, 0.6 + 0.1 * _lv("muscle"))

func _need(l) -> int:
	return 2 if (l.heavy and _lv("muscle") < 3) else 1

func _cost(key: String) -> int:
	return int(round(float(UPS[key].base) * pow(1.55, _lv(key)) / 5.0)) * 5

func _load_save() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	state.money = int(cf.get_value("save", "money", 0))
	state.day = maxi(1, int(cf.get_value("save", "day", 1)))
	var saved = cf.get_value("save", "ups", {})
	if saved is Dictionary:
		for k in UP_KEYS:
			state.ups[k] = int(saved.get(k, 0))
	state.quota = _quota_for(state.day)

func _save() -> void:
	if not multiplayer.is_server():
		return
	var cf := ConfigFile.new()
	cf.set_value("save", "money", state.money)
	cf.set_value("save", "day", state.day)
	cf.set_value("save", "ups", state.ups)
	cf.save(SAVE_PATH)

# ---------- MENU ----------
func _build_menu() -> void:
	ui = CanvasLayer.new()
	ui.layer = 3
	add_child(ui)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	var t := Label.new()
	t.text = "SALVAGE PANIC"
	t.add_theme_font_size_override("font_size", 64)
	box.add_child(t)
	var s := Label.new()
	s.text = "Rescata botín, llévalo al camión y cobra según su valor. Mejora a tu equipo en el taller."
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.add_theme_font_size_override("font_size", 20)
	box.add_child(s)
	ip_edit = LineEdit.new()
	ip_edit.text = "127.0.0.1"
	ip_edit.add_theme_font_size_override("font_size", 28)
	box.add_child(ip_edit)
	for b in [["JUGAR / CREAR PARTIDA (host)", _host], ["UNIRSE (IP de arriba)", _join]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(0, 76)
		btn.add_theme_font_size_override("font_size", 28)
		btn.pressed.connect(b[1])
		box.add_child(btn)
	msg = Label.new()
	msg.add_theme_font_size_override("font_size", 22)
	box.add_child(msg)

func _host() -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 3) != OK:
		msg.text = "Error creando servidor"
		return
	multiplayer.multiplayer_peer = peer
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169."):
			host_ip = a
			break
	_enter_game()
	_load_save()
	_add_player(1)
	state.phase = 3

func _join() -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip_edit.text.strip_edges(), PORT) != OK:
		msg.text = "IP invalida"
		return
	multiplayer.multiplayer_peer = peer
	msg.text = "Conectando..."

func _enter_game() -> void:
	in_game = true
	uid = multiplayer.get_unique_id()
	ui.hide()
	_setup_mic()

# ---------- RED ----------
@rpc("any_peer", "unreliable_ordered")
func send_input(inp: Dictionary) -> void:
	inputs[multiplayer.get_remote_sender_id()] = inp

@rpc("authority", "unreliable_ordered")
func sync_state(s: Dictionary) -> void:
	state = s

@rpc("any_peer", "reliable")
func buy_req(key: String) -> void:
	if multiplayer.is_server():
		_do_buy(key)

@rpc("authority", "call_local", "reliable")
func fx(kind: String, pos: Vector2, val: int, combo: int) -> void:
	var wp := _w3(pos, 1.0)
	match kind:
		"pick": _play("pick")
		"dash":
			_play("dash")
			_burst(wp, Color("aaccff"), 6)
		"bank":
			_play("bank%d" % clampi(combo, 1, 3))
			_popup3("+$%d" % val, _w3(pos, 2.2), Color("ffe066"), 72 if val >= 150 else 52)
			_burst(wp, Color("ffe066"), 16)
			shake = maxf(shake, 3.0 + combo)
		"quota":
			_play("win")
			_popup3("¡CUOTA CUMPLIDA!", _w3(pos, 3.0), Color("6bff8a"), 80)
		"hit":
			_play("hit")
			_burst(wp, Color("ff5d5d"), 10)
			shake = maxf(shake, 9.0)
		"down":
			_play("down")
			shake = maxf(shake, 12.0)
		"revive":
			_play("revive")
			_burst(wp, Color("6bff8a"), 14)
		"win": _play("win")
		"lose": _play("lose")
		"buy": _play("buy")

# ---------- ENTRADA ----------
func _k(c: Key) -> bool:
	return Input.is_physical_key_pressed(c)

func _vp() -> Vector2:
	return get_viewport().get_visible_rect().size

func _layout() -> Dictionary:
	var vp := _vp()
	return {"stick": Vector2(170, vp.y - 160), "grab": Vector2(vp.x - 150, vp.y - 130),
		"rev": Vector2(vp.x - 310, vp.y - 80), "dash": Vector2(vp.x - 120, vp.y - 290),
		"mic": Vector2(vp.x - 60, 90)}

func _input(e: InputEvent) -> void:
	if not in_game:
		return
	var key := e as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == KEY_M:
		_toggle_mic()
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
			if p.distance_to(lay.mic) < 50.0:
				_toggle_mic()
			elif state.phase == 0:
				if p.distance_to(lay.grab) < 80.0:
					grab_latched = not grab_latched
					grab_t = _now()
				elif p.distance_to(lay.rev) < 62.0:
					tbtn[tch.index] = "revive"
				elif p.distance_to(lay.dash) < 62.0:
					tbtn[tch.index] = "dash"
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
	var d := Vector2(
		float(_k(KEY_D) or _k(KEY_RIGHT)) - float(_k(KEY_A) or _k(KEY_LEFT)),
		float(_k(KEY_S) or _k(KEY_DOWN)) - float(_k(KEY_W) or _k(KEY_UP)))
	var g := _k(KEY_SPACE) or _k(KEY_F)
	var r := _k(KEY_R)
	var ds := _k(KEY_SHIFT)
	if mobile and state.phase == 0:
		if stick_vec.length() > 0.12:
			d = stick_vec
		var held := tbtn.values()
		r = r or held.has("revive")
		ds = ds or held.has("dash")
		var me = state.players.get(uid)
		if grab_latched and me != null and int(me.grab) == -1 and _now() - grab_t > 0.4:
			grab_latched = false
		g = g or grab_latched
	return {"dir": d.limit_length(1.0).rotated(-cam_yaw), "grab": g, "revive": r, "dash": ds}

func _physics_process(delta: float) -> void:
	if not in_game:
		return
	var inp := _read_input()
	if multiplayer.is_server():
		inputs[1] = inp
		_simulate(delta)
		snap_t += delta
		if snap_t >= 0.05:
			snap_t = 0.0
			sync_state.rpc(state)
	else:
		send_input.rpc_id(1, inp)

# ---------- SIMULACION (host) ----------
func _free_idx() -> int:
	var used := []
	for id in state.players:
		used.append(state.players[id].idx)
	for i in 4:
		if not used.has(i):
			return i
	return 0

func _add_player(id: int) -> void:
	var idx := _free_idx()
	state.players[id] = {"pos": Vector2(200, 300 + idx * 40), "hp": _max_hp(), "down": false,
		"grab": -1, "rev": 0.0, "idx": idx, "dash": 0.0, "dcd": 0.0, "ddir": Vector2.ZERO}

func _next_id() -> int:
	state.seq = int(state.seq) + 1
	return int(state.seq)

func _spawn_loot() -> void:
	state.loot = []
	var n := mini(30, 12 + 2 * int(state.day))
	for i in n:
		var r := randf()
		var l := {"id": _next_id(), "pos": Vector2(randf_range(330, W - 50), randf_range(50, H - 50)),
			"heavy": false, "gold": false, "kind": 0, "value": 25, "held": false}
		if r < 0.28:
			l.heavy = true
			l.kind = 3
			l.value = 140
		elif r < 0.40:
			l.kind = 2
			l.value = 70
		elif r < 0.65:
			l.kind = 1
			l.value = 45
		l.value = int(l.value * randf_range(0.85, 1.25) / 5.0) * 5
		state.loot.append(l)
	state.loot.append({"id": _next_id(), "pos": Vector2(W - 70, randf_range(100, H - 100)),
		"heavy": false, "gold": true, "kind": 4, "value": 300, "held": false})

func _new_round() -> void:
	state.bank = 0
	state.delivered = 0
	state.bonus = 0
	state.quota = _quota_for(int(state.day))
	state.qdone = false
	state.time = _round_time()
	state.phase = 0
	state.spawn = 3.0
	state.combo = 1
	state.ctime = 0.0
	state.mons = []
	_spawn_loot()
	for id in state.players:
		var p = state.players[id]
		p.pos = Vector2(200, 300 + int(p.idx) * 40)
		p.hp = _max_hp()
		p.down = false
		p.grab = -1
		p.rev = 0.0
		p.dash = 0.0
		p.dcd = 0.0

func _end_round() -> void:
	if state.qdone:
		state.phase = 1
		state.bonus = int(state.quota * 0.25)
		state.money += state.bonus
		fx.rpc("win", Vector2.ZERO, 0, 1)
	else:
		state.phase = 2
		state.bonus = 0
		fx.rpc("lose", Vector2.ZERO, 0, 1)
	_save()

func _go_pressed() -> void:
	if not multiplayer.is_server():
		return
	if state.phase == 1:
		state.day += 1
	if state.phase != 0:
		_new_round()

func _buy(key: String) -> void:
	if multiplayer.is_server():
		_do_buy(key)
	else:
		buy_req.rpc_id(1, key)

func _do_buy(key: String) -> void:
	if state.phase == 0 or not UPS.has(key):
		return
	var lv := _lv(key)
	if lv >= int(UPS[key].maxlv):
		return
	var c := _cost(key)
	if state.money < c:
		return
	state.money -= c
	state.ups[key] = lv + 1
	_save()
	fx.rpc("buy", Vector2.ZERO, c, 1)

func _nearest_loot(pos: Vector2) -> int:
	var best := -1
	var bd := _grab_range()
	for l in state.loot:
		var d: float = l.pos.distance_to(pos)
		if d < bd:
			bd = d
			best = l.id
	return best

func _simulate(delta: float) -> void:
	if state.phase != 0:
		return
	state.time -= delta
	state.ctime -= delta
	if state.ctime <= 0:
		state.combo = 1
	var elapsed: float = _round_time() - state.time
	var day: int = state.day
	var players: Dictionary = state.players
	var spd := _speed()
	for id in players:
		var p = players[id]
		var inp: Dictionary = inputs.get(id, {"dir": Vector2.ZERO, "grab": false, "revive": false, "dash": false})
		p.dcd -= delta
		if p.down:
			p.grab = -1
			continue
		if inp.grab:
			if p.grab == -1:
				p.grab = _nearest_loot(p.pos)
				if p.grab != -1:
					fx.rpc("pick", p.pos, 0, 1)
		else:
			p.grab = -1
		var dir: Vector2 = inp.dir.limit_length(1.0)
		if inp.dash and p.dcd <= 0 and p.grab == -1 and dir != Vector2.ZERO:
			p.dash = 0.16
			p.dcd = _dash_cd()
			p.ddir = dir.normalized()
			fx.rpc("dash", p.pos, 0, 1)
		var step := Vector2.ZERO
		if p.dash > 0:
			p.dash -= delta
			step = p.ddir * spd * 2.9 * delta
		else:
			step = dir * spd * (_carry_slow() if p.grab != -1 else 1.0) * delta
		p.pos = (p.pos + step).clamp(Vector2(12, 12), Vector2(W - 12, H - 12))
	for id in players:
		var dn = players[id]
		if not dn.down:
			continue
		var helped := false
		for oid in players:
			var o = players[oid]
			if not o.down and inputs.get(oid, {}).get("revive", false) and o.pos.distance_to(dn.pos) < 55:
				helped = true
		dn.rev = dn.rev + delta if helped else maxf(0.0, dn.rev - delta)
		if dn.rev >= 2.0:
			dn.down = false
			dn.hp = mini(2, _max_hp())
			dn.rev = 0.0
			fx.rpc("revive", dn.pos, 0, 1)
	var release := _grab_range() + 30.0
	var keep := []
	for l in state.loot:
		var gs := []
		for id in players:
			var gp = players[id]
			if gp.grab == l.id and not gp.down:
				if gp.pos.distance_to(l.pos) > release:
					gp.grab = -1
				else:
					gs.append(gp.pos)
		var need := _need(l)
		l.held = gs.size() >= need
		if l.held:
			var c := Vector2.ZERO
			for g in gs:
				c += g
			l.pos = c / gs.size() + Vector2(0, -22)
		if gs.is_empty() and TRUCK.has_point(l.pos):
			state.combo = mini(3, state.combo + 1) if state.ctime > 0 else 1
			state.ctime = 4.0
			var gain := int(l.value * _price_mult() * (1.0 + 0.25 * (state.combo - 1)))
			state.bank += gain
			state.money += gain
			state.delivered += 1
			fx.rpc("bank", l.pos, gain, state.combo)
			if not state.qdone and state.bank >= state.quota:
				state.qdone = true
				fx.rpc("quota", l.pos, 0, 1)
		else:
			keep.append(l)
	state.loot = keep
	state.spawn -= delta
	if state.spawn <= 0 and state.mons.size() < mini(40, 20 + 2 * day):
		state.spawn = maxf(0.9, 4.0 - elapsed / 60.0 - 0.15 * day)
		state.mons.append({"pos": Vector2(W - 10, randf_range(20, H - 20)), "cd": 0.0})
	for m in state.mons:
		m.cd = maxf(0.0, m.cd - delta)
		var target = null
		var bd := 99999.0
		for id in players:
			var tp = players[id]
			if tp.down:
				continue
			var dist: float = tp.pos.distance_to(m.pos)
			if dist < bd:
				bd = dist
				target = tp
		if target == null:
			continue
		var np: Vector2 = m.pos + (target.pos - m.pos).normalized() * (95.0 + elapsed * 0.2 + 5.0 * day) * delta
		if not TRUCK.grow(10).has_point(np):
			m.pos = np
		if bd < 22 and m.cd <= 0:
			m.cd = 1.0
			target.hp -= 1
			target.grab = -1
			fx.rpc("hit", target.pos, 0, 1)
			if target.hp <= 0:
				target.down = true
				fx.rpc("down", target.pos, 0, 1)
	var alive := false
	for id in players:
		if not players[id].down:
			alive = true
	if state.loot.is_empty() or state.time <= 0 or not alive:
		_end_round()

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
	c.radial_segments = 14
	c.rings = 1
	return c

func _cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 14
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

func _w3(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3((p.x - W * 0.5) * S, y, (p.y - H * 0.5) * S)

# ---------- MUNDO 3D ----------
func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0f1420")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9b6d8")
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58.0, -35.0, 0.0)
	sun.light_energy = 1.0
	sun.shadow_enabled = not mobile
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.position = Vector3(0, 12, 8)
	add_child(cam)
	cam.current = true
	world = Node3D.new()
	add_child(world)
	var outer := PlaneMesh.new()
	outer.size = Vector2(200, 200)
	world.add_child(_mi(outer, _mat(Color("131824")), Vector3(0, -0.03, 0)))
	var arena := PlaneMesh.new()
	arena.size = Vector2(W * S, H * S)
	world.add_child(_mi(arena, _mat(Color("2b3242"))))
	var aw := W * S
	var ah := H * S
	for i in range(-4, 5):
		world.add_child(_mi(_box(Vector3(0.05, 0.02, ah)), _mat(Color("343c4f")), Vector3(i * 4.0, 0.01, 0)))
	for i in range(-2, 3):
		world.add_child(_mi(_box(Vector3(aw, 0.02, 0.05)), _mat(Color("343c4f")), Vector3(0, 0.01, i * 4.0)))
	var danger := _mi(_box(Vector3(2.2, 0.02, ah)), _mat(Color(0.8, 0.1, 0.1, 0.28)), _w3(Vector2(W - 36, H * 0.5), 0.02))
	world.add_child(danger)
	var wall := _mat(Color("1b2130"))
	world.add_child(_mi(_box(Vector3(aw + 1.0, 1.2, 0.5)), wall, Vector3(0, 0.6, -ah * 0.5 - 0.25)))
	world.add_child(_mi(_box(Vector3(aw + 1.0, 1.2, 0.5)), wall, Vector3(0, 0.6, ah * 0.5 + 0.25)))
	world.add_child(_mi(_box(Vector3(0.5, 1.2, ah)), wall, Vector3(-aw * 0.5 - 0.25, 0.6, 0)))
	world.add_child(_mi(_box(Vector3(0.5, 1.2, ah)), wall, Vector3(aw * 0.5 + 0.25, 0.6, 0)))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			world.add_child(_mi(_cyl(0.1, 0.12, 3.2), _mat(Color("4a5368")), Vector3(sx * (aw * 0.5 + 0.2), 1.6, sz * (ah * 0.5 + 0.2))))
			world.add_child(_mi(_sph(0.28), _mat(Color("ffe9a8"), 1.4), Vector3(sx * (aw * 0.5 + 0.2), 3.3, sz * (ah * 0.5 + 0.2))))
	for i in 22:
		var side := 1.0 if randf() < 0.5 else -1.0
		var px := randf_range(-aw * 0.5 - 2.0, aw * 0.5 + 2.0)
		var pz := side * randf_range(ah * 0.5 + 1.5, ah * 0.5 + 9.0)
		var hh := randf_range(0.6, 2.2)
		var tone := randf_range(0.18, 0.34)
		if randf() < 0.5:
			world.add_child(_mi(_box(Vector3(randf_range(1.0, 2.2), hh, randf_range(1.0, 2.2))), _mat(Color(tone, tone + 0.04, tone + 0.1)), Vector3(px, hh * 0.5, pz)))
		else:
			world.add_child(_mi(_cyl(0.6, 0.6, hh), _mat(Color(tone + 0.1, tone * 0.7, tone * 0.5)), Vector3(px, hh * 0.5, pz)))
	_build_truck()

func _build_truck() -> void:
	var tw := TRUCK.size.x * S
	var tl := TRUCK.size.y * S
	var t := Node3D.new()
	t.position = _w3(TRUCK.get_center())
	world.add_child(t)
	t.add_child(_mi(_box(Vector3(tw, 0.5, tl)), _mat(Color("2c5a3a")), Vector3(0, 0.4, 0)))
	t.add_child(_mi(_box(Vector3(tw - 0.5, 0.04, tl - 0.5)), _mat(Color("6bff8a"), 0.9), Vector3(0, 0.67, 0)))
	t.add_child(_mi(_box(Vector3(0.25, 0.7, tl)), _mat(Color("1f4a2c")), Vector3(-tw * 0.5 + 0.12, 1.0, 0)))
	var cab_z := -tl * 0.5 - 0.9
	t.add_child(_mi(_box(Vector3(tw - 0.4, 1.9, 1.7)), _mat(Color("3e8f55")), Vector3(0, 1.0, cab_z)))
	t.add_child(_mi(_box(Vector3(tw - 1.1, 0.7, 0.06)), _mat(Color("9fd8ff"), 0.4), Vector3(0, 1.45, cab_z - 0.87)))
	for wz in [-tl * 0.3, tl * 0.3, cab_z]:
		for sx in [-1.0, 1.0]:
			var wheel := _mi(_cyl(0.42, 0.42, 0.4), _mat(Color("15171c")), Vector3(sx * (tw * 0.5 - 0.05), 0.4, wz))
			wheel.rotation_degrees = Vector3(0, 0, 90)
			t.add_child(wheel)
	var lab := _label("CAMIÓN", 64, Color("6bff8a"))
	lab.position = Vector3(0, 3.0, 0)
	t.add_child(lab)

func _make_player(idx: int) -> Node3D:
	var col: Color = COLORS[idx % 4]
	var n := Node3D.new()
	var body := _mi(_cap(0.34, 1.3), _mat(col), Vector3(0, 0.75, 0))
	n.add_child(body)
	n.add_child(_mi(_box(Vector3(0.4, 0.16, 0.12)), _mat(Color("1b1d26")), Vector3(0, 1.05, -0.28)))
	n.add_child(_mi(_box(Vector3(0.42, 0.55, 0.22)), _mat(col.darkened(0.35)), Vector3(0, 0.8, 0.34)))
	var ring := _mi(_tor(0.5, 0.6), _mat(Color.WHITE if idx == _idx_of(uid) else col, 0.6), Vector3(0, 0.04, 0))
	n.add_child(ring)
	var talk := _mi(_tor(0.72, 0.8), _mat(Color("5dafff"), 1.5), Vector3(0, 0.06, 0))
	talk.visible = false
	n.add_child(talk)
	var hearts := []
	for i in 7:
		var h := _mi(_sph(0.07), _mat(Color("ff5d5d"), 1.0), Vector3(0, 1.85, 0))
		n.add_child(h)
		hearts.append(h)
	var tag := _label("", 40, Color("6bff8a"))
	tag.position = Vector3(0, 2.3, 0)
	tag.visible = false
	n.add_child(tag)
	n.set_meta("p", {"body": body, "talk": talk, "hearts": hearts, "tag": tag, "col": col})
	return n

func _idx_of(id: int) -> int:
	var p = state.players.get(id)
	if p == null:
		return -1
	return int(p.idx)

func _make_loot(l) -> Node3D:
	var n := Node3D.new()
	var top := 0.8
	if l.gold:
		n.add_child(_mi(_box(Vector3(1.0, 0.4, 0.55)), _mat(Color("ffd700"), 0.9), Vector3(0, 0.25, 0)))
		n.add_child(_mi(_box(Vector3(0.8, 0.12, 0.35)), _mat(Color("fff2a0"), 1.2), Vector3(0, 0.5, 0)))
		top = 0.9
	elif l.heavy:
		n.add_child(_mi(_box(Vector3(1.1, 0.95, 1.1)), _mat(Color("ff9a3c")), Vector3(0, 0.48, 0)))
		n.add_child(_mi(_box(Vector3(1.14, 0.18, 1.14)), _mat(Color("7a4a1a")), Vector3(0, 0.3, 0)))
		n.add_child(_mi(_box(Vector3(1.14, 0.18, 1.14)), _mat(Color("7a4a1a")), Vector3(0, 0.7, 0)))
		top = 1.3
	else:
		match int(l.kind):
			1:
				n.add_child(_mi(_box(Vector3(0.6, 0.35, 0.45)), _mat(Color("4cc9f0"), 0.5), Vector3(0, 0.2, 0)))
				n.add_child(_mi(_box(Vector3(0.3, 0.05, 0.2)), _mat(Color("0b3a4a")), Vector3(0, 0.4, 0)))
			2:
				n.add_child(_mi(_sph(0.28), _mat(Color("c77dff"), 1.1), Vector3(0, 0.35, 0)))
			_:
				n.add_child(_mi(_box(Vector3(0.55, 0.45, 0.55)), _mat(Color("9aa3b2")), Vector3(0, 0.25, 0)))
				n.add_child(_mi(_cyl(0.12, 0.12, 0.3), _mat(Color("6c7480")), Vector3(0.1, 0.6, 0)))
	var txt := "$%d" % int(l.value * _price_mult())
	if _need(l) > 1:
		txt += " (x2)"
	var lab := _label(txt, 40, Color("ffe066"))
	lab.position = Vector3(0, top + 0.5, 0)
	n.add_child(lab)
	return n

func _make_monster() -> Node3D:
	var n := Node3D.new()
	n.add_child(_mi(_sph(0.5, 0.9), _mat(Color("c0392b")), Vector3(0, 0.5, 0)))
	n.add_child(_mi(_sph(0.12), _mat(Color.WHITE, 0.8), Vector3(-0.2, 0.7, -0.4)))
	n.add_child(_mi(_sph(0.12), _mat(Color.WHITE, 0.8), Vector3(0.2, 0.7, -0.4)))
	n.add_child(_mi(_cyl(0.0, 0.12, 0.35), _mat(Color("7a1f17")), Vector3(-0.25, 1.05, 0.05)))
	n.add_child(_mi(_cyl(0.0, 0.12, 0.35), _mat(Color("7a1f17")), Vector3(0.25, 1.05, 0.05)))
	return n

# ---------- VISTA (estado -> nodos 3D) ----------
func _update_view(delta: float) -> void:
	var k := 1.0 - exp(-14.0 * delta)
	var kr := 1.0 - exp(-12.0 * delta)
	var t := _now()
	for id in state.players:
		var p = state.players[id]
		var n: Node3D = pnodes.get(id)
		if n == null:
			n = _make_player(int(p.idx))
			world.add_child(n)
			n.position = _w3(p.pos)
			pnodes[id] = n
		var meta: Dictionary = n.get_meta("p")
		var tp := _w3(p.pos)
		var dv := tp - n.position
		n.position = n.position.lerp(tp, k)
		var down: bool = p.down
		if dv.length() > 0.03 and not down:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-dv.x, -dv.z), kr)
		var body: MeshInstance3D = meta.body
		body.position.y = 0.3 if down else 0.75 + (0.05 * absf(sin(t * 12.0)) if dv.length() > 0.03 else 0.0)
		body.rotation_degrees.x = 90.0 if down else 0.0
		body.material_override = _mat(Color("777777")) if down else _mat(meta.col)
		var talk: MeshInstance3D = meta.talk
		talk.visible = talking.get(id, 0.0) > t
		var hp: int = p.hp
		var hearts: Array = meta.hearts
		for i in hearts.size():
			var h: MeshInstance3D = hearts[i]
			h.visible = (not down) and i < hp
			h.position.x = (float(i) - (hp - 1) * 0.5) * 0.18
		var tag: Label3D = meta.tag
		tag.visible = down
		if down:
			tag.text = "AYUDA (R) %d%%" % int(float(p.rev) / 2.0 * 100.0)
	for id in pnodes.keys():
		if not state.players.has(id):
			pnodes[id].queue_free()
			pnodes.erase(id)
	var seen := {}
	for l in state.loot:
		var lid: int = l.id
		seen[lid] = true
		var ln: Node3D = lnodes.get(lid)
		if ln == null:
			ln = _make_loot(l)
			world.add_child(ln)
			ln.position = _w3(l.pos)
			lnodes[lid] = ln
		var held: bool = l.held
		var ltp := _w3(l.pos, 1.6 + 0.08 * sin(t * 6.0) if held else 0.0)
		ln.position = ln.position.lerp(ltp, k)
		if l.gold or int(l.kind) == 2:
			ln.rotation.y += delta * 1.8
	for lid in lnodes.keys():
		if not seen.has(lid):
			lnodes[lid].queue_free()
			lnodes.erase(lid)
	var ms: Array = state.mons
	for i in ms.size():
		var m = ms[i]
		if i >= mnodes.size():
			var created := _make_monster()
			world.add_child(created)
			created.position = _w3(m.pos)
			mnodes.append(created)
		var mn: Node3D = mnodes[i]
		var mt := _w3(m.pos)
		var mv := mt - mn.position
		mn.position = mn.position.lerp(mt, k)
		mn.position.y = 0.06 * absf(sin(t * 8.0 + i))
		if mv.length() > 0.02:
			mn.rotation.y = lerp_angle(mn.rotation.y, atan2(-mv.x, -mv.z), kr)
	while mnodes.size() > ms.size():
		var old: Node3D = mnodes.pop_back()
		old.queue_free()

func _update_camera(delta: float) -> void:
	var target := Vector3.ZERO
	var zoom := 1.0
	if in_game and pnodes.has(uid):
		target = pnodes[uid].position
	else:
		cam_yaw += delta * 0.12
		zoom = 1.9
	cam_focus = cam_focus.lerp(target, 1.0 - exp(-6.0 * delta))
	var off := Vector3(sin(cam_yaw) * 7.0 * zoom, 9.5 * zoom, cos(cam_yaw) * 7.0 * zoom)
	var jitter := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * shake * 0.02
	cam.position = cam_focus + off + jitter
	cam.look_at(cam_focus + Vector3(0, 0.8, 0), Vector3.UP)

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
		c.a = clampf(1.0 - float(q.age) / 1.2, 0.0, 1.0)
		lab.modulate = c
		if q.age >= 1.2:
			lab.queue_free()
	popups = popups.filter(func(q): return q.age < 1.2)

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
		var env := 1.0 - float(i) / n
		data.encode_s16(i * 2, int(sin(ph) * env * vol * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

func _build_sfx() -> void:
	sfx = {"pick": _beep(700, 0.05), "dash": _beep(500, 0.09, 0.2, -300), "bank1": _beep(520, 0.14, 0.3, 200),
		"bank2": _beep(660, 0.16, 0.3, 300), "bank3": _beep(820, 0.2, 0.3, 450), "hit": _beep(160, 0.2, 0.4, -80),
		"down": _beep(110, 0.45, 0.4, -70), "revive": _beep(600, 0.25, 0.3, 500), "win": _beep(700, 0.6, 0.3, 700),
		"lose": _beep(200, 0.7, 0.35, -150), "buy": _beep(880, 0.14, 0.3, 500)}
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		sfx_pool.append(p)

func _play(n: String) -> void:
	var p: AudioStreamPlayer = sfx_pool[sfx_i % sfx_pool.size()]
	sfx_i += 1
	p.stream = sfx[n]
	p.play()

# ---------- VOZ POR PROXIMIDAD ----------
func _setup_mic() -> void:
	var idx := AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, "Mic")
	AudioServer.set_bus_mute(idx, true)
	capture = AudioEffectCapture.new()
	AudioServer.add_bus_effect(idx, capture)
	var mp := AudioStreamPlayer.new()
	mp.stream = AudioStreamMicrophone.new()
	mp.bus = "Mic"
	add_child(mp)
	mp.play()

func _toggle_mic() -> void:
	mic_on = not mic_on

func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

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
	if multiplayer.is_server():
		_relay(1, bytes, rate)
	else:
		voice_send.rpc_id(1, bytes, rate)

@rpc("any_peer", "unreliable")
func voice_send(bytes: PackedByteArray, rate: int) -> void:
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
	return clampf(1.0 - (d - 150.0) / 650.0, 0.08, 1.0)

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

# ---------- TALLER (tienda de mejoras) ----------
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
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	shop_title = Label.new()
	shop_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_title.add_theme_font_size_override("font_size", 44)
	vb.add_child(shop_title)
	shop_info = Label.new()
	shop_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_info.add_theme_font_size_override("font_size", 26)
	shop_info.add_theme_color_override("font_color", Color("ffe066"))
	vb.add_child(shop_info)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)
	for key in UP_KEYS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(490, 78)
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(_buy.bind(key))
		grid.add_child(b)
		up_btns[key] = b
	shop_go = Button.new()
	shop_go.custom_minimum_size = Vector2(0, 84)
	shop_go.add_theme_font_size_override("font_size", 30)
	shop_go.pressed.connect(_go_pressed)
	vb.add_child(shop_go)
	shop.visible = false

func _refresh_shop() -> void:
	if shop == null:
		return
	var ph: int = state.phase
	shop.visible = in_game and ph != 0
	if not shop.visible:
		return
	var money: int = state.money
	var day: int = state.day
	if ph == 3:
		shop_title.text = "TALLER - DÍA %d" % day
		shop_info.text = "Objetivo del día: $%d      Tienes: $%d" % [state.quota, money]
	elif ph == 1:
		shop_title.text = "¡DÍA %d COMPLETADO!" % day
		shop_info.text = "Botín $%d + bonus $%d (%d entregas)      Tienes: $%d" % [state.bank, state.bonus, state.delivered, money]
	else:
		shop_title.text = "DÍA %d FALLIDO" % day
		shop_info.text = "Juntaste $%d de $%d      Tienes: $%d" % [state.bank, state.quota, money]
	for key in UP_KEYS:
		var b: Button = up_btns[key]
		var lv := _lv(key)
		var u: Dictionary = UPS[key]
		if lv >= int(u.maxlv):
			b.text = "%s  [MAX]\n%s" % [u.name, u.desc]
			b.disabled = true
		else:
			var c := _cost(key)
			b.text = "%s  Nv %d/%d\n%s  -  $%d" % [u.name, lv, u.maxlv, u.desc, c]
			b.disabled = money < c
	var is_host := multiplayer.is_server()
	shop_go.disabled = not is_host
	if not is_host:
		shop_go.text = "Esperando al host..."
	elif ph == 1:
		shop_go.text = "SIGUIENTE DÍA (objetivo $%d)" % _quota_for(day + 1)
	elif ph == 2:
		shop_go.text = "REINTENTAR DÍA %d" % day
	else:
		shop_go.text = "EMPEZAR DÍA %d" % day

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

func _txt(t: String, pos: Vector2, size: int = 20, col: Color = Color.WHITE) -> void:
	hud.draw_string(ThemeDB.fallback_font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _txtc(t: String, y: float, size: int, col: Color) -> void:
	hud.draw_string(ThemeDB.fallback_font, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, hud.size.x, size, col)

func _txtat(t: String, c: Vector2, size: int, col: Color) -> void:
	hud.draw_string(ThemeDB.fallback_font, c + Vector2(-100, 7), t, HORIZONTAL_ALIGNMENT_CENTER, 200, size, col)

func _mm(p: Vector2, origin: Vector2, mc: Vector2) -> Vector2:
	var v := (p - origin).rotated(cam_yaw) * 0.09
	return mc + v.limit_length(84.0)

func _draw_hud() -> void:
	if not in_game or state.phase != 0:
		return
	var vp := hud.size
	var bank: int = state.bank
	var quota: int = state.quota
	_txtc("DÍA %d      BOTÍN $%d / $%d" % [state.day, bank, quota], 40, 28, Color("ffe066"))
	var bw := 380.0
	var bx := (vp.x - bw) * 0.5
	hud.draw_rect(Rect2(bx, 52, bw, 10), Color("333844"))
	hud.draw_rect(Rect2(bx, 52, bw * clampf(float(bank) / float(quota), 0.0, 1.0), 10), Color("6bff8a") if state.qdone else Color("ffe066"))
	if state.qdone:
		_txtc("CUOTA CUMPLIDA - cada entrega extra suma", 92, 22, Color("6bff8a"))
	_txt("$%d" % state.money, Vector2(vp.x - 200, 40), 32, Color("ffd700"))
	_txt("%d s" % int(maxf(0.0, state.time)), Vector2(vp.x - 200, 76), 26)
	if state.combo > 1 and state.ctime > 0:
		_txtc("COMBO x%d" % state.combo, 126, 30, Color("ff9a3c"))
	_txt("MIC: " + ("ON" if mic_on else "OFF") + ("" if mobile else " (M)"), Vector2(vp.x - 200, 112), 18,
		Color("6bff8a") if mic_on else Color("ff5d5d"))
	if host_ip != "" and state.players.size() < 2:
		_txt("Tu IP: %s  (puerto UDP %d)" % [host_ip, PORT], Vector2(20, vp.y - 14), 20, Color("aaaaaa"))
	var me = state.players.get(uid)
	var origin := Vector2(W * 0.5, H * 0.5)
	if me != null:
		origin = me.pos
	var mc := Vector2(110, 180)
	hud.draw_circle(mc, 90.0, Color(0, 0, 0, 0.45))
	hud.draw_arc(mc, 90.0, 0.0, TAU, 40, Color(1, 1, 1, 0.25), 2.0)
	var trk := _mm(TRUCK.get_center(), origin, mc)
	hud.draw_rect(Rect2(trk - Vector2(6, 6), Vector2(12, 12)), Color("6bff8a"))
	for l in state.loot:
		var lc := Color("ffd700") if l.gold else (Color("ff9a3c") if l.heavy else Color("ffe066"))
		hud.draw_circle(_mm(l.pos, origin, mc), 3.0, lc)
	for m in state.mons:
		hud.draw_circle(_mm(m.pos, origin, mc), 3.0, Color("ff3b30"))
	for id in state.players:
		var pp = state.players[id]
		var pc: Color = COLORS[int(pp.idx) % 4]
		hud.draw_circle(_mm(pp.pos, origin, mc), 5.0 if id == uid else 4.0, Color.WHITE if id == uid else pc)
	if me != null and int(me.grab) != -1:
		_txtc("Llévalo al CAMIÓN (verde) y suéltalo", vp.y - 40, 24, Color("6bff8a"))
	elif float(state.time) > _round_time() - 10.0:
		_txtc("Agarra botín, llévalo al camión y cobra. ¡Cuidado con los monstruos!", vp.y - 40, 22, Color("dddddd"))
	if mobile:
		var lay := _layout()
		var sc: Vector2 = lay.stick
		if stick_idx != -1:
			sc = stick_c
		hud.draw_circle(sc, 100.0, Color(1, 1, 1, 0.10))
		hud.draw_circle(sc + stick_vec * 70.0, 40.0, Color(1, 1, 1, 0.35))
		var items := [[lay.grab, 70.0, "SOLTAR" if grab_latched else "AGARRAR"], [lay.rev, 52.0, "REVIVIR"],
			[lay.dash, 52.0, "DASH"], [lay.mic, 38.0, "MIC"]]
		for b in items:
			hud.draw_circle(b[0], b[1], Color(1, 1, 1, 0.18))
			_txtat(b[2], b[0], 16 if b[1] < 60.0 else 20, Color.WHITE)

# ---------- BUCLE ----------
func _process(delta: float) -> void:
	_voice_tick(delta)
	shake = maxf(0.0, shake - 30.0 * delta)
	if in_game:
		if _k(KEY_Q):
			cam_yaw += 1.8 * delta
		if _k(KEY_E):
			cam_yaw -= 1.8 * delta
		_update_view(delta)
	_update_camera(delta)
	_update_popups(delta)
	hud.queue_redraw()
	shop_t += delta
	if shop_t > 0.15:
		shop_t = 0.0
		_refresh_shop()
