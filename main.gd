extends Node2D

enum State { MENU, GAME, SHOP, INVENTORY, CHEAT, EATING, VICTORY, GAMEOVER, EPIDEMIC, POT_ANIM, CLEAR_SCENE }

const SHOP_NAMES: Array[String] = [
	"ПАТРОНЫ АК/ДРОБ", "ПАТРОНЫ МИНИГАН", "АПТЕЧКА", "ДРОБОВИК",
	"МИНИГАН", "ТОПОР", "МАРМЕЛАД", "ПОМОЩНИК", "ТАНК", "ЧИТ МЕНЮ", "ЭПИДЕМИЯ"
]
const SHOP_PRICES: Array[String] = [
	"50", "400", "125", "700", "1200", "10000", "15000",
	"10000", "50000", "300000", "5000000"
]
const SHOP_COSTS: Array[int] = [
	50, 400, 125, 700, 1200, 10000, 15000, 10000, 50000, 300000, 5000000
]

var state: int = State.MENU
var screen_size: Vector2 = Vector2(1152.0, 648.0)
var world_size: Vector2 = Vector2(2000.0, 1600.0)
var cam_offset: Vector2 = Vector2.ZERO

# Чит-меню и пароль 1111
var cheat_pin_open: bool = false
var cheat_pin_input: String = ""
var cheat_pin_error: String = ""
var god_mode: bool = false
var glitched_ui: bool = false
var eating_marmalade: bool = false

# Игрок
var player_pos: Vector2 = Vector2(1000.0, 800.0)
var player_hp: float = 100.0
var player_max_hp: float = 100.0
var player_speed: float = 240.0
var aim_dir: Vector2 = Vector2.RIGHT
var walk_phase: float = 0.0
var is_moving: bool = false
var damage_flash: float = 0.0
var invuln_timer: float = 0.0
var run_held: bool = false

# Ресурсы и оружие (0 АК-47, 1 Дробовик, 2 Миниган, 3 Топор, 4 Снаряд танка)
var leaves: int = 0
var ammo: int = 200
var tank_shells: int = 999
var tank_reload_cd: float = 0.0
var medkits: int = 1
var weapon_level: int = 0
var has_shotgun: bool = false
var has_minigun: bool = false
var has_axe: bool = false
var shoot_cd: float = 0.0
var recoil: float = 0.0
var axe_swing: float = 0.0
var kills: int = 0
var eat_timer: float = 0.0
var cheat_unlocked: bool = false
var helper_count: int = 0
var tank_count: int = 0
var boss_spawned: bool = false
var boss_timer: float = -1.0
var boss_respawn_timer: float = -1.0
var epidemic_timer: float = 0.0
var epidemic_spawn_timer: float = 0.0
var pot_timer: float = 0.0
var epidemic_used: bool = false

# Объекты
var bullets: Array = []
var enemies: Array = []
var helpers: Array = []
var tanks: Array = []
var pickups: Array = []
var particles: Array = []
var decals: Array = []
var casings: Array = []
var floats: Array = []
var motes: Array = []
var boss_tiles: Array = []
var molotovs: Array = []
var tank_shots: Array = []

var enemy_timer: float = 0.9
var pickup_timer: float = 2.0
var voice_bubble: float = 0.0
var shake: float = 0.0
var game_time: float = 0.0

# Ввод
var touch_id: int = -1
var touch_moved: bool = false
var move_vec: Vector2 = Vector2.ZERO
var stick_active: bool = false
var stick_origin: Vector2 = Vector2.ZERO
var shooting_hold: bool = false
var shoot_target: Vector2 = Vector2.ZERO
var last_mouse_time: float = 0.0
var press_start_pos: Vector2 = Vector2.ZERO
var press_target_id: String = ""

# Звук
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_cache: Dictionary = {}
var menu_music: AudioStream = null
var victory_music: AudioStream = null
var kill_sound: AudioStream = null
var epidemic_music: AudioStream = null
var voice_stream: AudioStream = null
var bg_player: AudioStreamPlayer = null

# Текстуры
var tex_menu_bg: Texture2D = null
var tex_pupsen: Texture2D = null
var tex_luntik: Texture2D = null
var tex_ak47: Texture2D = null
var tex_shotgun: Texture2D = null
var tex_minigun: Texture2D = null
var tex_marmalade: Texture2D = null
var tex_victory_bg: Texture2D = null
var tex_epidemic_bg: Texture2D = null
var tex_pot: Texture2D = null
var tex_boss: Texture2D = null
var tex_kuzya: Texture2D = null
var tex_grass: Texture2D = null
var tex_molotov: Texture2D = null
var tex_tank: Texture2D = null

func _ready() -> void:
	screen_size = get_viewport_rect().size
	get_viewport().size_changed.connect(_on_resize)
	_setup_world()
	_load_all_assets()
	_generate_motes()
	_setup_audio()
	bg_player = AudioStreamPlayer.new()
	bg_player.volume_db = -4.0
	add_child(bg_player)
	_play_menu_music()

func _on_resize() -> void:
	screen_size = get_viewport_rect().size
	_setup_world()

func _setup_world() -> void:
	world_size = Vector2(maxf(screen_size.x * 2.2, 2000.0), maxf(screen_size.y * 1.8, 1600.0))
	player_pos = world_size * 0.5

func _generate_motes() -> void:
	motes.clear()
	for i in 80:
		motes.append({
			"pos": Vector2(randf_range(0.0, world_size.x), randf_range(0.0, world_size.y)),
			"phase": randf() * TAU,
			"r": randf_range(1.5, 3.0)
		})

# ================= ЗАГРУЗКА =================
func _load_all_assets() -> void:
	var dirs: Array[String] = ["/storage/emulated/0/Download", "/sdcard/Download"]
	var files: Array[String] = []
	for dpath in dirs:
		var d: DirAccess = DirAccess.open(dpath)
		if d != null:
			d.list_dir_begin()
			var fn: String = d.get_next()
			while fn != "":
				if not d.current_is_dir():
					var low: String = fn.to_lower()
					if low.ends_with(".jpg") or low.ends_with(".jpeg") or low.ends_with(".png") or low.ends_with(".webp") or low.ends_with(".mp3") or low.ends_with(".wav") or low.ends_with(".ogg"):
						files.append(dpath + "/" + fn)
				fn = d.get_next()
			d.list_dir_end()

	for full_path in files:
		var low: String = full_path.to_lower()
		if low.ends_with(".mp3") or low.ends_with(".wav") or low.ends_with(".ogg"):
			if low.find("пупсень и в") != -1:
				if victory_music == null:
					victory_music = _load_audio(full_path, false)
			elif low.find("lv_0_") != -1:
				if kill_sound == null:
					kill_sound = _load_audio(full_path, false)
			elif low.find("khochu-marmelad") != -1:
				if menu_music == null:
					menu_music = _load_audio(full_path, true)
			elif low.find("лунтик - заг") != -1 or low.find("luntik") != -1:
				if epidemic_music == null:
					epidemic_music = _load_audio(full_path, true)
			elif low.find("pupsen_voice") != -1:
				if voice_stream == null:
					voice_stream = _load_audio(full_path, false)
		else:
			if low.find("avoi7yqsa") != -1 or low.find("cleanpng") != -1:
				if tex_tank == null:
					tex_tank = _load_img_tex(full_path, 1)
			elif low.find("6c90f4cc") != -1:
				if tex_victory_bg == null:
					tex_victory_bg = _load_img_tex(full_path, 0)
			elif low.find("hqdefault (3)") != -1:
				tex_epidemic_bg = _load_img_tex(full_path, 0)
			elif low.find("hqdefault") != -1 and tex_epidemic_bg == null:
				tex_epidemic_bg = _load_img_tex(full_path, 0)
			elif low.find("коктейль-мо") != -1 or low.find("molotov") != -1 or low.find("7551524") != -1:
				if tex_molotov == null:
					tex_molotov = _load_img_tex(full_path, 1)
			elif low.find("3flg1q3u") != -1:
				if tex_pot == null:
					tex_pot = _load_img_tex(full_path, 1)
			elif low.find("maxresdefault (2)") != -1:
				if tex_boss == null:
					tex_boss = _load_img_tex(full_path, 1)
			elif low.find("395b97b8") != -1:
				if tex_kuzya == null:
					tex_kuzya = _load_img_tex(full_path, 3)
			elif low.find("88664") != -1:
				if tex_shotgun == null:
					tex_shotgun = _load_img_tex(full_path, 1)
			elif low.find("dkaaagm9dua") != -1:
				if tex_minigun == null:
					tex_minigun = _load_img_tex(full_path, 1)
			elif low.find("none-422429036") != -1 or low.find("marmalade") != -1:
				if tex_marmalade == null:
					tex_marmalade = _load_img_tex(full_path, 1)
			elif low.find("maxresdefault (1)") != -1:
				if tex_menu_bg == null:
					tex_menu_bg = _load_img_tex(full_path, 0)
			elif low.find("maxresdefault") != -1 and low.find("(1)") == -1 and low.find("(2)") == -1:
				if tex_luntik == null:
					tex_luntik = _load_img_tex(full_path, 2)
			elif low.find("134322") != -1 or low.find("pupsen") != -1:
				if tex_pupsen == null:
					tex_pupsen = _load_img_tex(full_path, 3)
			elif low.find("metralhadora") != -1 or low.find("ak47") != -1:
				if tex_ak47 == null:
					tex_ak47 = _load_img_tex(full_path, 1)
			elif low.find("3811405243") != -1:
				if tex_grass == null:
					tex_grass = _load_img_tex(full_path, 0)

func _load_audio(path: String, loop: bool) -> AudioStream:
	if not FileAccess.file_exists(path):
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var low: String = path.to_lower()
	if low.ends_with(".mp3"):
		var mp3: AudioStreamMP3 = AudioStreamMP3.new()
		mp3.data = bytes
		mp3.loop = loop
		return mp3
	elif low.ends_with(".ogg"):
		var ogg: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_buffer(bytes)
		if ogg != null:
			ogg.loop = loop
		return ogg
	elif low.ends_with(".wav"):
		var wav: AudioStreamWAV = AudioStreamWAV.new()
		wav.data = bytes
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
		return wav
	return null

func _load_img_tex(path: String, mode: int) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	var img: Image = Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	img.convert(Image.FORMAT_RGBA8)
	img = _limit_size(img, 300)
	if mode == 0:
		return ImageTexture.create_from_image(img)
	elif mode == 1:
		_flood_bw(img, true)
		img = _crop_transparent(img, 2)
	elif mode == 2:
		_flood_bw(img, false)
		img = _crop_transparent(img, 2)
	else:
		_round_corners(img)
		img = _crop_transparent(img, 2)
	return ImageTexture.create_from_image(img)

func _limit_size(img: Image, max_side: int) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var m: int = maxi(w, h)
	if m <= max_side:
		return img
	var sc: float = float(max_side) / float(m)
	img.resize(maxi(1, int(float(w) * sc)), maxi(1, int(float(h) * sc)), Image.INTERPOLATE_BILINEAR)
	return img

func _flood_bw(img: Image, remove_white: bool) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w <= 0 or h <= 0:
		return
	var total: int = w * h
	var visited: PackedByteArray = PackedByteArray()
	visited.resize(total)
	var queue: PackedInt32Array = PackedInt32Array()
	for x in w:
		queue.append(x)
		queue.append((h - 1) * w + x)
	for y in h:
		queue.append(y * w)
		queue.append(y * w + (w - 1))
	var head: int = 0
	while head < queue.size():
		var idx: int = queue[head]
		head += 1
		if idx < 0 or idx >= total or visited[idx] == 1:
			continue
		visited[idx] = 1
		var x2: int = idx % w
		var y2: int = int(float(idx) / float(w))
		var c: Color = img.get_pixel(x2, y2)
		if c.a <= 0.05:
			continue
		var mn: float = minf(c.r, minf(c.g, c.b))
		var mx: float = maxf(c.r, maxf(c.g, c.b))
		var is_bg: bool = false
		if remove_white:
			if mn > 0.80 and (mx - mn) < 0.14:
				is_bg = true
		else:
			if mx < 0.095 and (mx - mn) < 0.02:
				is_bg = true
		if is_bg:
			img.set_pixel(x2, y2, Color(c.r, c.g, c.b, 0.0))
			if x2 > 0:
				queue.append(idx - 1)
			if x2 < w - 1:
				queue.append(idx + 1)
			if y2 > 0:
				queue.append(idx - w)
			if y2 < h - 1:
				queue.append(idx + w)

func _round_corners(img: Image) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w <= 0 or h <= 0:
		return
	var cx: float = float(w) * 0.5
	var cy: float = float(h) * 0.5
	var rx: float = maxf(1.0, float(w) * 0.49)
	var ry: float = maxf(1.0, float(h) * 0.49)
	for y in h:
		for x in w:
			var c: Color = img.get_pixel(x, y)
			var nx: float = absf((float(x) - cx) / rx)
			var ny: float = absf((float(y) - cy) / ry)
			if pow(nx, 4.0) + pow(ny, 4.0) > 1.0:
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))

func _crop_transparent(img: Image, pad: int) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var min_x: int = w
	var min_y: int = h
	var max_x: int = -1
	var max_y: int = -1
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.08:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x >= min_x and max_y >= min_y:
		min_x = maxi(0, min_x - pad)
		min_y = maxi(0, min_y - pad)
		max_x = mini(w - 1, max_x + pad)
		max_y = mini(h - 1, max_y + pad)
		return img.get_region(Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1))
	return img

# ================= ЗВУК =================
func _setup_audio() -> void:
	for i in 24:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		sfx_players.append(p)
	sfx_cache["ak"] = _make_gunshot(0.085, 580.0, 105.0, 0.46, 0.58)
	sfx_cache["shotgun"] = _make_gunshot(0.24, 260.0, 42.0, 0.6, 0.86)
	sfx_cache["minigun"] = _make_gunshot(0.06, 720.0, 150.0, 0.42, 0.52)
	sfx_cache["axe"] = _make_tone(320.0, 90.0, 0.18, "saw", 0.45, 0.45)
	sfx_cache["hit"] = _make_tone(195.0, 68.0, 0.14, "saw", 0.4, 0.58)
	sfx_cache["coin"] = _make_tone(880.0, 1420.0, 0.14, "square", 0.34, 0.0)
	sfx_cache["buy"] = _make_tone(620.0, 1020.0, 0.2, "triangle", 0.42, 0.0)
	sfx_cache["deny"] = _make_tone(170.0, 105.0, 0.2, "square", 0.3, 0.1)
	sfx_cache["explosion"] = _make_tone(115.0, 28.0, 0.52, "saw", 0.55, 0.88)
	sfx_cache["empty"] = _make_tone(260.0, 175.0, 0.06, "square", 0.25, 0.25)
	sfx_cache["heal"] = _make_tone(440.0, 880.0, 0.25, "triangle", 0.45, 0.0)
	sfx_cache["cheat"] = _make_tone(520.0, 1560.0, 0.3, "square", 0.45, 0.1)

func _make_tone(f1: float, f2: float, dur: float, wave: String, vol: float, noise_amt: float) -> AudioStreamWAV:
	var rate: int = 22050
	var n: int = int(float(rate) * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	var phase: float = 0.0
	for i in n:
		var k: float = float(i) / float(n)
		var freq: float = lerpf(f1, f2, k)
		phase += TAU * freq / float(rate)
		var val: float = 0.0
		if wave == "square":
			val = 1.0 if sin(phase) >= 0.0 else -1.0
		elif wave == "saw":
			val = fmod(phase / PI, 2.0) - 1.0
		elif wave == "triangle":
			val = 2.0 * absf(2.0 * (phase / TAU - floor(phase / TAU + 0.5))) - 1.0
		else:
			val = sin(phase)
		if noise_amt > 0.0:
			val = lerpf(val, randf_range(-1.0, 1.0), noise_amt)
		var env: float = minf(1.0, float(i) / (float(rate) * 0.003)) * pow(1.0 - k, 1.5)
		var s: float = clampf(val * env * vol, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav

func _make_gunshot(dur: float, f_start: float, f_end: float, vol: float, noise_amt: float) -> AudioStreamWAV:
	var rate: int = 22050
	var n: int = int(float(rate) * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	var phase: float = 0.0
	for i in n:
		var k: float = float(i) / float(n)
		var freq: float = lerpf(f_start, f_end, k)
		phase += TAU * freq / float(rate)
		var body: float = sin(phase) * 0.55 + (1.0 if sin(phase) >= 0.0 else -1.0) * 0.35
		var crack: float = randf_range(-1.0, 1.0)
		var val: float = lerpf(body, crack, noise_amt)
		var env: float = minf(1.0, float(i) / (float(rate) * 0.0015)) * pow(1.0 - k, 2.3)
		var s: float = clampf(val * env * vol, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav

func play_sfx(sname: String, vol_db: float = 0.0) -> void:
	var wav: AudioStreamWAV = sfx_cache.get(sname) as AudioStreamWAV
	if wav == null:
		return
	for p in sfx_players:
		if not p.playing:
			p.stream = wav
			p.volume_db = vol_db
			p.play()
			return
	sfx_players[0].stream = wav
	sfx_players[0].volume_db = vol_db
	sfx_players[0].play()

func play_stream_overlap(stream: AudioStream, vol_db: float = 0.0) -> void:
	if stream == null:
		return
	for p in sfx_players:
		if not p.playing:
			p.stream = stream
			p.volume_db = vol_db
			p.play()
			return
	sfx_players[0].stream = stream
	sfx_players[0].volume_db = vol_db
	sfx_players[0].play()

func _play_menu_music() -> void:
	if bg_player == null:
		return
	bg_player.stop()
	bg_player.stream = menu_music
	bg_player.volume_db = -6.0
	if menu_music != null:
		bg_player.play()

func _play_victory_music() -> void:
	if bg_player == null:
		return
	bg_player.stop()
	bg_player.stream = victory_music
	bg_player.volume_db = -3.0
	if victory_music != null:
		bg_player.play()

func _play_epidemic_music() -> void:
	if bg_player == null:
		return
	bg_player.stop()
	bg_player.stream = epidemic_music
	bg_player.volume_db = -4.0
	if epidemic_music != null:
		bg_player.play()

func _stop_music() -> void:
	if bg_player != null:
		bg_player.stop()

func play_pupsen_voice() -> void:
	voice_bubble = 1.2
	if voice_stream != null:
		play_stream_overlap(voice_stream, 1.0)

# ================= ЛОГИКА =================
func start_game() -> void:
	state = State.GAME
	cheat_pin_open = false
	cheat_pin_input = ""
	cheat_pin_error = ""
	eating_marmalade = false
	_stop_music()
	player_hp = 100.0
	player_max_hp = 100.0
	leaves = 0
	ammo = 200
	tank_shells = 999
	tank_reload_cd = 0.0
	medkits = 1
	weapon_level = 0
	has_shotgun = false
	has_minigun = false
	has_axe = false
	kills = 0
	shoot_cd = 0.0
	recoil = 0.0
	axe_swing = 0.0
	shake = 0.0
	damage_flash = 0.0
	invuln_timer = 0.0
	eat_timer = 0.0
	game_time = 0.0
	cheat_unlocked = false
	god_mode = false
	glitched_ui = false
	helper_count = 0
	tank_count = 0
	boss_spawned = false
	boss_timer = -1.0
	boss_respawn_timer = -1.0
	epidemic_timer = 0.0
	pot_timer = 0.0
	epidemic_used = false
	bullets.clear()
	enemies.clear()
	helpers.clear()
	tanks.clear()
	pickups.clear()
	particles.clear()
	decals.clear()
	casings.clear()
	floats.clear()
	boss_tiles.clear()
	molotovs.clear()
	tank_shots.clear()
	voice_bubble = 0.0
	touch_id = -1
	stick_active = false
	shooting_hold = false
	run_held = false
	move_vec = Vector2.ZERO
	player_pos = world_size * 0.5
	enemy_timer = 0.9
	pickup_timer = 1.0
	for i in 8:
		spawn_pickup()
	for i in 4:
		spawn_luntik()

func start_eating() -> void:
	state = State.GAME
	eating_marmalade = true
	eat_timer = 2.6
	shooting_hold = false
	stick_active = false
	play_sfx("buy")

func start_clear_scene() -> void:
	enemies.clear()
	bullets.clear()
	molotovs.clear()
	tank_shots.clear()
	boss_tiles.clear()
	eating_marmalade = false
	shooting_hold = false
	stick_active = false
	state = State.CLEAR_SCENE
	play_sfx("cheat")

func use_medkit() -> void:
	if medkits <= 0 or player_hp >= player_max_hp:
		play_sfx("deny")
		return
	medkits -= 1
	player_hp = player_max_hp
	play_sfx("heal")
	add_float(player_pos, "ПОЛНОЕ HP", Color(0.4, 1.0, 0.5))

func open_cheat_pin() -> void:
	cheat_pin_open = true
	cheat_pin_input = ""
	cheat_pin_error = ""
	shooting_hold = false
	stick_active = false
	play_sfx("coin", -4.0)

func _submit_cheat_pin() -> void:
	if cheat_pin_input == "1111":
		cheat_pin_open = false
		cheat_pin_input = ""
		cheat_pin_error = ""
		cheat_unlocked = true
		state = State.CHEAT
		play_sfx("cheat")
	else:
		cheat_pin_input = ""
		cheat_pin_error = "НЕВЕРНЫЙ ПАРОЛЬ"
		play_sfx("deny")

func open_cheat() -> void:
	state = State.CHEAT
	play_sfx("cheat")

func apply_cheat(idx: int) -> void:
	if idx == 0:
		leaves += 5000
		add_float(player_pos, "+5000 ЛИСТИКОВ", Color(0.75, 1.0, 0.4))
	elif idx == 1:
		leaves += 5000000
		add_float(player_pos, "+5000000 ЛИСТИКОВ", Color(1.0, 0.9, 0.2))
	elif idx == 2:
		god_mode = not god_mode
		if god_mode:
			player_hp = player_max_hp
		add_float(player_pos, "БЕССМЕРТИЕ: ВКЛ" if god_mode else "БЕССМЕРТИЕ: ВЫКЛ", Color.CYAN)
	elif idx == 3:
		glitched_ui = not glitched_ui
		shake = 6.0
		add_float(player_pos, "КРУГОВОРОТ: ВКЛ" if glitched_ui else "КРУГОВОРОТ: ВЫКЛ", Color(1.0, 0.2, 0.7))
	elif idx == 4:
		start_clear_scene()
		return
	play_sfx("cheat")

func spawn_luntik() -> void:
	if state == State.POT_ANIM or state == State.VICTORY or state == State.CLEAR_SCENE:
		return
	var ang: float = randf() * TAU
	var dist: float = randf_range(380.0, 720.0)
	var pos: Vector2 = player_pos + Vector2(cos(ang), sin(ang)) * dist
	pos.x = clampf(pos.x, 50.0, world_size.x - 50.0)
	pos.y = clampf(pos.y, 50.0, world_size.y - 50.0)
	var variant: int = 0
	if kills >= 4 and randf() < 0.25:
		variant = 1
	var max_hp: float = 34.0 + float(kills) * 1.6
	var speed: float = randf_range(58.0, 74.0)
	var scale_f: float = 1.0
	var dmg: float = 12.0
	var reward: int = 20
	if variant == 1:
		max_hp = 95.0 + float(kills) * 3.0
		speed = randf_range(46.0, 58.0)
		scale_f = 1.35
		dmg = 20.0
		reward = 35
	enemies.append({
		"pos": pos, "hp": max_hp, "max_hp": max_hp, "speed": speed,
		"attack_cd": randf_range(0.0, 0.5), "wobble": randf() * TAU,
		"hurt_flash": 0.0, "variant": variant, "scale": scale_f,
		"dmg": dmg, "reward": reward, "boss": 0, "molotov_cd": 0.0,
		"retreat": false
	})

func spawn_boss() -> void:
	boss_spawned = true
	boss_timer = -1.0
	var fat_hp: float = 95.0 + float(kills) * 3.0
	var boss_hp: float = fat_hp * 5.0
	var pos: Vector2 = player_pos + Vector2(randf_range(-450.0, 450.0), randf_range(-450.0, 450.0))
	pos.x = clampf(pos.x, 80.0, world_size.x - 80.0)
	pos.y = clampf(pos.y, 80.0, world_size.y - 80.0)
	enemies.append({
		"pos": pos, "hp": boss_hp, "max_hp": boss_hp, "speed": 42.0,
		"attack_cd": 0.0, "wobble": 0.0, "hurt_flash": 0.0,
		"variant": 2, "scale": 1.7, "dmg": 30.0, "reward": 500,
		"boss": 1, "molotov_cd": 2.2, "retreat": true
	})
	var kuzya_hp: float = 34.0 * 2.5
	enemies.append({
		"pos": pos + Vector2(80.0, 40.0), "hp": kuzya_hp, "max_hp": kuzya_hp, "speed": 64.0,
		"attack_cd": 0.0, "wobble": 0.0, "hurt_flash": 0.0,
		"variant": 3, "scale": 1.05, "dmg": 16.0, "reward": 60,
		"boss": 2, "molotov_cd": 0.0, "retreat": false
	})
	add_float(pos, "БОСС ЛУНТИК!", Color(1.0, 0.3, 0.3))

func spawn_helper() -> void:
	helper_count += 1
	helpers.append({
		"pos": player_pos + Vector2(randf_range(-120.0, 120.0), randf_range(-120.0, 120.0)),
		"cd": 0.35,
		"life": 7.0,
		"wobble": randf() * TAU
	})
	if not boss_spawned and boss_timer < 0.0 and boss_respawn_timer < 0.0:
		if randf() < 0.1:
			spawn_boss()
		else:
			boss_timer = 100.0

func spawn_tank() -> void:
	tank_count += 1
	weapon_level = 4
	tank_reload_cd = 0.0
	if tank_count > 1:
		tanks.append({
			"pos": player_pos + Vector2(randf_range(-200.0, 200.0), randf_range(-200.0, 200.0)),
			"cd": 0.0
		})

func start_epidemic() -> void:
	state = State.EPIDEMIC
	epidemic_timer = 8.0
	epidemic_spawn_timer = 0.0
	epidemic_used = true
	shooting_hold = false
	stick_active = false
	_play_epidemic_music()

func spawn_pickup() -> void:
	var amounts: Array[int] = [5, 10, 20]
	var amt: int = amounts[randi() % amounts.size()]
	var pos: Vector2 = Vector2(randf_range(70.0, world_size.x - 70.0), randf_range(70.0, world_size.y - 70.0))
	if pos.distance_to(player_pos) < 120.0:
		pos.x = clampf(pos.x + 220.0, 70.0, world_size.x - 70.0)
	pickups.append({"pos": pos, "amount": amt, "wobble": randf() * TAU})

func add_float(world_pos: Vector2, text: String, col: Color = Color.WHITE) -> void:
	floats.append({"pos": world_pos, "text": text, "life": 1.15, "col": col})

func spawn_particles(world_pos: Vector2, col: Color, count: int, spd_max: float, decal: bool = false) -> void:
	for i in count:
		var ang: float = randf() * TAU
		var spd: float = randf_range(30.0, spd_max)
		particles.append({
			"pos": world_pos, "vel": Vector2(cos(ang), sin(ang)) * spd,
			"life": randf_range(0.25, 0.68), "max_life": 0.68,
			"size": randf_range(2.5, 6.2), "col": col
		})
	if decal:
		decals.append({
			"pos": world_pos + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0)),
			"r": randf_range(10.0, 24.0),
			"col": Color(col.r * 0.55, col.g * 0.15, col.b * 0.15, 0.68)
		})
		if decals.size() > 90:
			decals.remove_at(0)

func kill_enemy(j: int) -> void:
	if j < 0 or j >= enemies.size():
		return
	var e: Dictionary = enemies[j]
	var e_pos: Vector2 = e["pos"] as Vector2
	var boss_type: int = int(e["boss"])
	enemies.remove_at(j)
	if boss_type == 0:
		kills += 1
		var rew: int = int(e["reward"])
		leaves += rew
		shake = minf(shake + 5.5, 10.0)
		spawn_particles(e_pos, Color(0.82, 0.03, 0.12), 14, 230.0, true)
		add_float(e_pos, "+" + str(rew), Color(0.75, 1.0, 0.4))
		play_stream_overlap(kill_sound, -1.0)
		play_pupsen_voice()
	else:
		leaves += int(e["reward"])
		spawn_particles(e_pos, Color(0.9, 0.1, 0.2), 30, 300.0, true)
		add_float(e_pos, "+" + str(int(e["reward"])), Color(1.0, 0.8, 0.2))
		if boss_type == 1:
			boss_respawn_timer = 100.0

func _snap_grass_tile(pos: Vector2) -> Vector2:
	return Vector2(floor(pos.x / 128.0) * 128.0 + 64.0, floor(pos.y / 128.0) * 128.0 + 64.0)

func _detonate_tank_shell(tile_center: Vector2) -> void:
	shake = minf(shake + 8.5, 12.0)
	play_sfx("explosion", -1.0)
	spawn_particles(tile_center, Color(1.0, 0.55, 0.15), 24, 260.0, true)
	for j in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[j]
		var ep: Vector2 = e["pos"] as Vector2
		if absf(ep.x - tile_center.x) <= 78.0 and absf(ep.y - tile_center.y) <= 78.0:
			var new_hp: float = float(e["hp"]) - 180.0
			e["hp"] = new_hp
			e["hurt_flash"] = 0.22
			if new_hp <= 0.0:
				kill_enemy(j)

func shoot_at(world_target: Vector2) -> void:
	if eating_marmalade:
		return
	var dir: Vector2 = world_target - player_pos
	if dir.length() < 4.0:
		dir = aim_dir
	else:
		dir = dir.normalized()
	aim_dir = dir

	if weapon_level == 4 and tank_count > 0:
		if tank_reload_cd > 0.0:
			return
		if tank_shells <= 0:
			play_sfx("empty")
			return
		tank_shells -= 1
		tank_reload_cd = 7.0
		recoil = 1.0
		var target_tile: Vector2 = _snap_grass_tile(world_target)
		var start_pos: Vector2 = player_pos + dir * 48.0
		tank_shots.append({
			"pos": start_pos,
			"target": target_tile,
			"speed": 780.0
		})
		play_sfx("shotgun", -1.0)
		return

	if shoot_cd > 0.0:
		return

	if weapon_level == 3:
		if not has_axe:
			return
		shoot_cd = 0.42
		recoil = 1.0
		axe_swing = 0.28
		shake = minf(shake + 4.0, 8.0)
		play_sfx("axe", -1.0)
		for j in range(enemies.size() - 1, -1, -1):
			var e: Dictionary = enemies[j]
			var e_pos: Vector2 = e["pos"] as Vector2
			var e_scale: float = float(e["scale"])
			var to_e: Vector2 = e_pos - player_pos
			var dist: float = to_e.length()
			if dist < 140.0 * e_scale:
				var dot: float = 1.0
				if dist > 1.0:
					dot = to_e.normalized().dot(aim_dir)
				if dot > -0.3:
					var max_hp: float = float(e["max_hp"])
					var dmg: float = max_hp
					var boss_type: int = int(e["boss"])
					var variant: int = int(e["variant"])
					if boss_type == 1:
						dmg = max_hp / 30.0
					elif variant == 1:
						dmg = max_hp / 4.0
					var new_hp: float = float(e["hp"]) - dmg
					e["hp"] = new_hp
					e["hurt_flash"] = 0.18
					if dist > 1.0:
						e["pos"] = e_pos + to_e.normalized() * 35.0
					spawn_particles(e_pos, Color(0.88, 0.05, 0.15), 8, 190.0, false)
					play_sfx("hit", -4.0)
					if new_hp <= 0.0:
						kill_enemy(j)
		return

	if ammo <= 0:
		play_sfx("empty")
		return
	ammo -= 1
	var spd: float = 940.0
	var dmg: float = 24.0
	var spread: float = 0.03
	var count: int = 1
	var sfx_name: String = "ak"
	if weapon_level == 0:
		spd = 940.0
		dmg = 24.0
		shoot_cd = 0.115
		count = 1
		spread = 0.032
		sfx_name = "ak"
	elif weapon_level == 1:
		spd = 780.0
		dmg = 17.0
		shoot_cd = 0.48
		count = 6
		spread = 0.19
		sfx_name = "shotgun"
	else:
		spd = 1040.0
		dmg = 16.0
		shoot_cd = 0.04
		count = 1
		spread = 0.075
		sfx_name = "minigun"
	for i in count:
		var a: float = dir.angle() + randf_range(-spread, spread)
		var v: Vector2 = Vector2(cos(a), sin(a)) * spd
		var muzzle: Vector2 = player_pos + Vector2(cos(a), sin(a)) * 42.0
		bullets.append({"pos": muzzle, "prev": muzzle, "vel": v, "dmg": dmg, "life": 1.1})
		var shell_ang: float = a + PI * 0.5 + randf_range(-0.5, 0.5)
		casings.append({
			"pos": player_pos + Vector2(cos(a), sin(a)) * 22.0,
			"vel": Vector2(cos(shell_ang), sin(shell_ang)) * randf_range(90.0, 175.0),
			"life": 0.5, "max_life": 0.5
		})
	recoil = minf(recoil + (0.3 if weapon_level == 2 else 0.42), 1.0)
	shake = minf(shake + (2.4 if weapon_level == 2 else 3.6), 8.0)
	play_sfx(sfx_name, -2.0)

func try_buy(idx: int) -> void:
	if idx == 0:
		if weapon_level == 2:
			if leaves < 400:
				play_sfx("deny")
				return
			leaves -= 400
			ammo += 400
			play_sfx("buy")
		else:
			if leaves < 50:
				play_sfx("deny")
				return
			leaves -= 50
			ammo += 50
			play_sfx("buy")
	elif idx == 1:
		if leaves < 400:
			play_sfx("deny")
			return
		leaves -= 400
		ammo += 400
		play_sfx("buy")
	elif idx == 2:
		if leaves < 125 or medkits >= 9:
			play_sfx("deny")
			return
		leaves -= 125
		medkits += 1
		play_sfx("buy")
	elif idx == 3:
		if has_shotgun or leaves < 700:
			play_sfx("deny")
			return
		leaves -= 700
		has_shotgun = true
		weapon_level = 1
		play_sfx("buy")
	elif idx == 4:
		if has_minigun or leaves < 1200:
			play_sfx("deny")
			return
		leaves -= 1200
		has_minigun = true
		ammo += 800
		weapon_level = 2
		play_sfx("buy")
	elif idx == 5:
		if has_axe or leaves < 10000:
			play_sfx("deny")
			return
		leaves -= 10000
		has_axe = true
		play_sfx("buy")
	elif idx == 6:
		if leaves < 15000:
			play_sfx("deny")
			return
		leaves -= 15000
		start_eating()
	elif idx == 7:
		if leaves < 10000 or helper_count >= 10:
			play_sfx("deny")
			return
		leaves -= 10000
		spawn_helper()
		play_sfx("buy")
	elif idx == 8:
		if leaves < 50000 or tank_count >= 11:
			play_sfx("deny")
			return
		leaves -= 50000
		spawn_tank()
		play_sfx("buy")
	elif idx == 9:
		if cheat_unlocked or leaves < 300000:
			play_sfx("deny")
			return
		leaves -= 300000
		cheat_unlocked = true
		open_cheat()
	elif idx == 10:
		if leaves < 5000000 or epidemic_used:
			play_sfx("deny")
			return
		leaves -= 5000000
		start_epidemic()

func _cycle_weapon() -> void:
	var available: Array[int] = [0]
	if has_shotgun:
		available.append(1)
	if has_minigun:
		available.append(2)
	if has_axe:
		available.append(3)
	if tank_count > 0:
		available.append(4)
	if available.size() <= 1:
		return
	var cur_idx: int = available.find(weapon_level)
	if cur_idx == -1:
		weapon_level = available[0]
	else:
		weapon_level = available[(cur_idx + 1) % available.size()]
	play_sfx("coin", -6.0)

# ================= ВВОД (ОДИНОЧНЫЙ КЛИК) =================
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if cheat_pin_open:
			if event.keycode in [KEY_1, KEY_KP_1] and cheat_pin_input.length() < 4:
				cheat_pin_input += "1"
				return
			elif event.keycode in [KEY_2, KEY_KP_2] and cheat_pin_input.length() < 4:
				cheat_pin_input += "2"
				return
			elif event.keycode in [KEY_3, KEY_KP_3] and cheat_pin_input.length() < 4:
				cheat_pin_input += "3"
				return
			elif event.keycode in [KEY_4, KEY_KP_4] and cheat_pin_input.length() < 4:
				cheat_pin_input += "4"
				return
			elif event.keycode == KEY_BACKSPACE and cheat_pin_input.length() > 0:
				cheat_pin_input = cheat_pin_input.left(cheat_pin_input.length() - 1)
				return
			elif event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
				_submit_cheat_pin()
				return
			elif event.keycode == KEY_ESCAPE:
				cheat_pin_open = false
				return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			_on_pointer_down(st.position, st.index)
		else:
			_on_pointer_up(st.position, st.index)
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		_on_pointer_move(sd.position, sd.index)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var now: float = float(Time.get_ticks_msec()) * 0.001
			if now - last_mouse_time < 0.04:
				return
			last_mouse_time = now
			if mb.pressed:
				_on_pointer_down(mb.position, -2)
			else:
				_on_pointer_up(mb.position, -2)
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if touch_id == -2:
			_on_pointer_move(mm.position, -2)

func _on_pointer_down(pos: Vector2, idx: int) -> void:
	press_start_pos = pos
	press_target_id = _hit_button_id(pos)
	if press_target_id != "":
		return
	if cheat_pin_open:
		return
	if state != State.GAME or eating_marmalade:
		return
	var is_stick_zone: bool = (pos.x < screen_size.x * 0.46 and pos.y > screen_size.y * 0.42)
	if is_stick_zone:
		touch_id = idx
		touch_moved = false
		stick_active = true
		stick_origin = pos
		move_vec = Vector2.ZERO
	else:
		shooting_hold = true
		shoot_target = pos + cam_offset
		shoot_at(shoot_target)
		if touch_id == -1:
			touch_id = idx

func _on_pointer_up(pos: Vector2, idx: int) -> void:
	var released_id: String = _hit_button_id(pos)
	if press_target_id != "" and press_target_id == released_id and press_start_pos.distance_to(pos) < 36.0:
		_trigger_button_id(press_target_id)
		press_target_id = ""
		return
	press_target_id = ""
	if state == State.GAME and idx == touch_id:
		if stick_active and not touch_moved and stick_origin.x < screen_size.x * 0.46 and stick_origin.y > screen_size.y * 0.42:
			shoot_at(pos + cam_offset)
		touch_id = -1
		stick_active = false
		shooting_hold = false
		move_vec = Vector2.ZERO

func _on_pointer_move(pos: Vector2, idx: int) -> void:
	if state == State.GAME and not eating_marmalade:
		if shooting_hold and idx == touch_id and not stick_active:
			shoot_target = pos + cam_offset
		elif stick_active and idx == touch_id:
			var d: Vector2 = pos - stick_origin
			if d.length() > 18.0:
				touch_moved = true
			move_vec = d.limit_length(120.0) / 120.0

func _hit_button_id(pos: Vector2) -> String:
	if cheat_pin_open:
		if _pin_close_rect().has_point(pos):
			return "pin_close"
		for i in 4:
			if _pin_digit_rect(i).has_point(pos):
				return "pin_d" + str(i + 1)
		if _pin_clear_rect().has_point(pos):
			return "pin_clear"
		if _pin_ok_rect().has_point(pos):
			return "pin_ok"
		return "pin_block"
	if state == State.CLEAR_SCENE:
		if _clear_scene_menu_rect().has_point(pos):
			return "to_menu"
		return ""
	if state == State.GAME and _cheat_corner_btn_rect().has_point(pos):
		return "cheat_corner"
	if state == State.MENU:
		if _menu_play_rect().has_point(pos):
			return "menu_play"
		if _menu_exit_rect().has_point(pos):
			return "menu_exit"
	elif state == State.GAME:
		if _shop_btn_rect().has_point(pos):
			return "open_shop"
		if _inv_btn_rect().has_point(pos):
			return "open_inv"
		if _run_btn_rect().has_point(pos):
			return "toggle_run"
		if _medkit_btn_rect().has_point(pos):
			return "use_medkit"
		if _weapon_hud_rect().has_point(pos):
			return "cycle_weapon"
	elif state == State.SHOP:
		if _shop_close_rect().has_point(pos):
			return "shop_close"
		var cards: Array[Rect2] = _shop_cards()
		for i in cards.size():
			if i < SHOP_NAMES.size() and cards[i].has_point(pos):
				return "shop_buy_" + str(i)
	elif state == State.INVENTORY:
		if _inv_close_rect().has_point(pos):
			return "inv_close"
		var wcards: Array[Rect2] = _inv_weapon_cards()
		for i in wcards.size():
			if wcards[i].has_point(pos):
				return "inv_w_" + str(i)
		if _inv_medkit_rect().has_point(pos):
			return "use_medkit"
	elif state == State.CHEAT:
		if _cheat_close_rect().has_point(pos):
			return "cheat_close"
		for i in 5:
			if _cheat_btn_rect(i).has_point(pos):
				return "cheat_act_" + str(i)
	elif state == State.VICTORY:
		if _victory_btn_rect().has_point(pos):
			return "to_menu"
	elif state == State.GAMEOVER:
		if _gameover_restart_rect().has_point(pos):
			return "restart"
		if _gameover_menu_rect().has_point(pos):
			return "to_menu"
	return ""

func _trigger_button_id(id: String) -> void:
	if id == "pin_close":
		cheat_pin_open = false
		play_sfx("coin", -4.0)
	elif id.begins_with("pin_d") and cheat_pin_input.length() < 4:
		cheat_pin_input += id.substr(5, 1)
		cheat_pin_error = ""
		play_sfx("coin", -6.0)
	elif id == "pin_clear":
		cheat_pin_input = ""
		cheat_pin_error = ""
		play_sfx("coin", -6.0)
	elif id == "pin_ok":
		_submit_cheat_pin()
	elif id == "cheat_corner":
		if cheat_unlocked:
			open_cheat()
		else:
			open_cheat_pin()
	elif id == "menu_play":
		_stop_music()
		start_game()
	elif id == "menu_exit":
		get_tree().quit()
	elif id == "open_shop":
		state = State.SHOP
		shooting_hold = false
		stick_active = false
		play_sfx("coin", -4.0)
	elif id == "open_inv":
		state = State.INVENTORY
		shooting_hold = false
		stick_active = false
		play_sfx("coin", -4.0)
	elif id == "toggle_run":
		run_held = not run_held
		play_sfx("coin", -8.0)
	elif id == "use_medkit":
		use_medkit()
	elif id == "cycle_weapon":
		_cycle_weapon()
	elif id == "shop_close":
		state = State.GAME
		play_sfx("coin", -4.0)
	elif id.begins_with("shop_buy_"):
		try_buy(int(id.substr(9)))
	elif id == "inv_close":
		state = State.GAME
		play_sfx("coin", -4.0)
	elif id.begins_with("inv_w_"):
		var wi: int = int(id.substr(6))
		if wi == 0:
			weapon_level = 0
			play_sfx("coin", -4.0)
		elif wi == 1 and has_shotgun:
			weapon_level = 1
			play_sfx("coin", -4.0)
		elif wi == 2 and has_minigun:
			weapon_level = 2
			play_sfx("coin", -4.0)
		elif wi == 3 and has_axe:
			weapon_level = 3
			play_sfx("coin", -4.0)
		elif wi == 4 and tank_count > 0:
			weapon_level = 4
			play_sfx("coin", -4.0)
		else:
			play_sfx("deny")
	elif id == "cheat_close":
		state = State.GAME if leaves > 0 or kills > 0 or player_hp < player_max_hp else State.MENU
		play_sfx("coin", -4.0)
	elif id.begins_with("cheat_act_"):
		apply_cheat(int(id.substr(10)))
	elif id == "to_menu":
		eating_marmalade = false
		_stop_music()
		_play_menu_music()
		state = State.MENU
	elif id == "restart":
		_stop_music()
		start_game()

# ================= ОБНОВЛЕНИЕ =================
func _process(delta: float) -> void:
	game_time += delta
	if god_mode:
		player_hp = player_max_hp
	if damage_flash > 0.0:
		damage_flash -= delta
	if invuln_timer > 0.0:
		invuln_timer -= delta
	if recoil > 0.0:
		recoil = maxf(0.0, recoil - delta * 6.0)
	if axe_swing > 0.0:
		axe_swing = maxf(0.0, axe_swing - delta)
	if shake > 0.0:
		shake = maxf(0.0, shake - delta * 19.0)
	if voice_bubble > 0.0:
		voice_bubble -= delta

	if eating_marmalade:
		eat_timer -= delta
		if eat_timer <= 0.0:
			eating_marmalade = false
			state = State.VICTORY
			_play_victory_music()

	if state == State.EPIDEMIC:
		epidemic_timer -= delta
		epidemic_spawn_timer -= delta
		if epidemic_spawn_timer <= 0.0:
			epidemic_spawn_timer = maxf(0.06, 0.4 - (8.0 - epidemic_timer) * 0.04)
			for i in 4:
				spawn_luntik()
		if epidemic_timer <= 0.0:
			state = State.POT_ANIM
			pot_timer = 2.2
			_play_epidemic_music()

	if state == State.POT_ANIM:
		pot_timer -= delta
		if pot_timer <= 0.0:
			state = State.GAMEOVER

	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]
		var pp: Vector2 = pt["pos"] as Vector2
		var pv: Vector2 = pt["vel"] as Vector2
		pp += pv * delta
		pv *= 0.92
		pt["pos"] = pp
		pt["vel"] = pv
		pt["life"] = float(pt["life"]) - delta
		if float(pt["life"]) <= 0.0:
			particles.remove_at(i)

	for i in range(casings.size() - 1, -1, -1):
		var c: Dictionary = casings[i]
		var cp: Vector2 = c["pos"] as Vector2
		var cv: Vector2 = c["vel"] as Vector2
		cp += cv * delta
		cv *= 0.89
		c["pos"] = cp
		c["vel"] = cv
		c["life"] = float(c["life"]) - delta
		if float(c["life"]) <= 0.0:
			casings.remove_at(i)

	for i in range(floats.size() - 1, -1, -1):
		var f: Dictionary = floats[i]
		var fp: Vector2 = f["pos"] as Vector2
		fp.y -= 32.0 * delta
		f["pos"] = fp
		f["life"] = float(f["life"]) - delta
		if float(f["life"]) <= 0.0:
			floats.remove_at(i)

	if state == State.GAME:
		_update_game(delta)
	queue_redraw()

func _update_game(delta: float) -> void:
	var max_cam: Vector2 = Vector2(maxf(0.0, world_size.x - screen_size.x), maxf(0.0, world_size.y - screen_size.y))
	cam_offset = (player_pos - screen_size * 0.5).clamp(Vector2.ZERO, max_cam)
	if shoot_cd > 0.0:
		shoot_cd -= delta
	if tank_reload_cd > 0.0:
		tank_reload_cd -= delta
	if shooting_hold and not eating_marmalade and weapon_level != 4:
		shoot_at(shoot_target)

	if boss_timer > 0.0 and not boss_spawned:
		boss_timer -= delta
		if boss_timer <= 0.0:
			spawn_boss()
	if boss_respawn_timer > 0.0:
		boss_respawn_timer -= delta
		if boss_respawn_timer <= 0.0:
			spawn_boss()

	var dir: Vector2 = move_vec
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0

	var spd: float = player_speed * (1.55 if run_held else 1.0)
	if dir.length() > 0.05:
		var norm_dir: Vector2 = dir.limit_length(1.0)
		player_pos += norm_dir * spd * delta
		is_moving = true
		walk_phase += delta * 11.0
		if not shooting_hold and stick_active:
			aim_dir = aim_dir.slerp(norm_dir, clampf(delta * 8.0, 0.0, 1.0))
	else:
		is_moving = false
	player_pos.x = clampf(player_pos.x, 30.0, world_size.x - 30.0)
	player_pos.y = clampf(player_pos.y, 30.0, world_size.y - 30.0)

	for i in range(tank_shots.size() - 1, -1, -1):
		var ts: Dictionary = tank_shots[i]
		var sp: Vector2 = ts["pos"] as Vector2
		var tgt: Vector2 = ts["target"] as Vector2
		var step: float = float(ts["speed"]) * delta
		var to_t: Vector2 = tgt - sp
		if to_t.length() <= step:
			_detonate_tank_shell(tgt)
			tank_shots.remove_at(i)
		else:
			ts["pos"] = sp + to_t.normalized() * step

	for i in range(helpers.size() - 1, -1, -1):
		var h: Dictionary = helpers[i]
		h["life"] = float(h["life"]) - delta
		if float(h["life"]) <= 0.0:
			helpers.remove_at(i)
			continue
		h["wobble"] = float(h["wobble"]) + delta * 4.0
		h["cd"] = float(h["cd"]) - delta
		var h_pos: Vector2 = h["pos"] as Vector2
		var target_idx: int = _nearest_enemy_index(h_pos)
		if target_idx != -1:
			var e_pos: Vector2 = enemies[target_idx]["pos"] as Vector2
			var to_e: Vector2 = e_pos - h_pos
			if to_e.length() > 180.0:
				h_pos += to_e.normalized() * 180.0 * delta
				h["pos"] = h_pos
			if float(h["cd"]) <= 0.0:
				if tank_count > 0:
					h["cd"] = 7.0
					var tile_tgt: Vector2 = _snap_grass_tile(e_pos)
					tank_shots.append({"pos": h_pos, "target": tile_tgt, "speed": 780.0})
					play_sfx("shotgun", -7.0)
				else:
					h["cd"] = 0.45
					var a: float = to_e.angle()
					bullets.append({
						"pos": h_pos + Vector2(cos(a), sin(a)) * 30.0,
						"prev": h_pos,
						"vel": Vector2(cos(a), sin(a)) * 900.0,
						"dmg": 18.0,
						"life": 1.0
					})
					play_sfx("ak", -10.0)

	for t in tanks:
		t["cd"] = maxf(0.0, float(t["cd"]) - delta)
		var t_pos: Vector2 = t["pos"] as Vector2
		var ti: int = _nearest_enemy_index(t_pos)
		if ti != -1:
			var te_pos: Vector2 = enemies[ti]["pos"] as Vector2
			var to_t: Vector2 = te_pos - t_pos
			if to_t.length() > 150.0:
				t_pos += to_t.normalized() * 120.0 * delta
				t["pos"] = t_pos
			if float(t["cd"]) <= 0.0:
				t["cd"] = 7.0
				tank_shots.append({"pos": t_pos, "target": _snap_grass_tile(te_pos), "speed": 780.0})

	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		var b_pos: Vector2 = b["pos"] as Vector2
		var b_vel: Vector2 = b["vel"] as Vector2
		b["prev"] = b_pos
		b_pos += b_vel * delta
		b["pos"] = b_pos
		b["life"] = float(b["life"]) - delta
		if float(b["life"]) <= 0.0 or b_pos.x < 0.0 or b_pos.y < 0.0 or b_pos.x > world_size.x or b_pos.y > world_size.y:
			bullets.remove_at(i)
			continue
		var hit: bool = false
		var b_dmg: float = float(b["dmg"])
		for j in range(enemies.size() - 1, -1, -1):
			var e: Dictionary = enemies[j]
			var e_pos: Vector2 = e["pos"] as Vector2
			var e_scale: float = float(e["scale"])
			if b_pos.distance_to(e_pos) < 32.0 * e_scale:
				var new_hp: float = float(e["hp"]) - b_dmg
				e["hp"] = new_hp
				e["hurt_flash"] = 0.14
				spawn_particles(b_pos, Color(0.88, 0.05, 0.15), 4, 155.0, false)
				play_sfx("hit", -8.0)
				hit = true
				if new_hp <= 0.0:
					kill_enemy(j)
				break
		if hit:
			bullets.remove_at(i)

	if enemies.size() < 14:
		enemy_timer -= delta
		if enemy_timer <= 0.0:
			enemy_timer = 1.15
			spawn_luntik()

	for i in range(enemies.size() - 1, -1, -1):
		var e: Dictionary = enemies[i]
		e["wobble"] = float(e["wobble"]) + delta * 6.0
		e["hurt_flash"] = maxf(0.0, float(e["hurt_flash"]) - delta)
		var e_pos: Vector2 = e["pos"] as Vector2
		var e_scale: float = float(e["scale"])
		var boss_type: int = int(e["boss"])
		var to_p: Vector2 = player_pos - e_pos
		var d: float = to_p.length()

		if boss_type == 1:
			if d < 190.0:
				e_pos -= to_p.normalized() * 52.0 * delta
				e["pos"] = e_pos
			elif d > 430.0:
				e_pos += to_p.normalized() * 42.0 * delta
				e["pos"] = e_pos
			e["molotov_cd"] = float(e["molotov_cd"]) - delta
			if float(e["molotov_cd"]) <= 0.0:
				e["molotov_cd"] = 3.0
				var m_dir: Vector2 = to_p.normalized() if d > 1.0 else Vector2.RIGHT
				molotovs.append({
					"pos": e_pos + m_dir * 36.0,
					"vel": m_dir * 340.0,
					"rot": m_dir.angle(),
					"life": 1.15
				})
				play_sfx("explosion", -7.0)
		else:
			if d > 1.0:
				var spd_e: float = float(e["speed"])
				e_pos += (to_p / d) * spd_e * delta
				e["pos"] = e_pos

		e["attack_cd"] = float(e["attack_cd"]) - delta
		if d < 40.0 * e_scale and float(e["attack_cd"]) <= 0.0 and boss_type != 1:
			e["attack_cd"] = 0.75
			if invuln_timer <= 0.0:
				invuln_timer = 0.35
				if not god_mode:
					player_hp -= float(e["dmg"])
				damage_flash = 0.38
				shake = minf(shake + 6.5, 11.0)
				spawn_particles(player_pos, Color(0.9, 0.1, 0.1), 7, 175.0, false)
				play_sfx("hit")
				if not god_mode and player_hp <= 0.0:
					player_hp = 0.0
					shake = 14.0
					play_sfx("explosion")
					state = State.GAMEOVER
					return

	for i in range(molotovs.size() - 1, -1, -1):
		var m: Dictionary = molotovs[i]
		var mp: Vector2 = m["pos"] as Vector2
		var mv: Vector2 = m["vel"] as Vector2
		mp += mv * delta
		m["pos"] = mp
		m["rot"] = float(m["rot"]) + delta * 11.0
		m["life"] = float(m["life"]) - delta
		var hit_player: bool = mp.distance_to(player_pos) < 42.0
		if hit_player or float(m["life"]) <= 0.0:
			var tile: Vector2 = _snap_grass_tile(mp)
			boss_tiles.append({"pos": tile, "life": 1.2})
			spawn_particles(mp, Color(1.0, 0.45, 0.1), 16, 210.0, false)
			play_sfx("explosion", -5.0)
			molotovs.remove_at(i)

	for i in range(boss_tiles.size() - 1, -1, -1):
		var bt: Dictionary = boss_tiles[i]
		bt["life"] = float(bt["life"]) - delta
		var bt_pos: Vector2 = bt["pos"] as Vector2
		if float(bt["life"]) <= 0.0:
			if player_pos.distance_to(bt_pos) < 95.0 and not god_mode:
				player_hp -= 20.0
				damage_flash = 0.4
				play_sfx("hit")
				if player_hp <= 0.0:
					player_hp = 0.0
					state = State.GAMEOVER
					return
			spawn_particles(bt_pos, Color(1.0, 0.3, 0.1), 18, 220.0, false)
			boss_tiles.remove_at(i)

	if pickups.size() < 9:
		pickup_timer -= delta
		if pickup_timer <= 0.0:
			pickup_timer = randf_range(3.5, 6.5)
			spawn_pickup()

	for i in range(pickups.size() - 1, -1, -1):
		var p: Dictionary = pickups[i]
		p["wobble"] = float(p["wobble"]) + delta * 2.6
		var p_pos: Vector2 = p["pos"] as Vector2
		if p_pos.distance_to(player_pos) < 44.0:
			var amt: int = int(p["amount"])
			leaves += amt
			add_float(p_pos, "+" + str(amt), Color(0.95, 1.0, 0.35))
			spawn_particles(p_pos, Color(0.5, 0.95, 0.25), 6, 115.0, false)
			play_sfx("coin", -2.0)
			pickups.remove_at(i)

func _nearest_enemy_index(from: Vector2) -> int:
	var best: int = -1
	var best_d: float = 99999.0
	for i in enemies.size():
		var ep: Vector2 = enemies[i]["pos"] as Vector2
		var d: float = ep.distance_to(from)
		if d < best_d:
			best_d = d
			best = i
	return best

# ================= UI-ПРЯМОУГОЛЬНИКИ =================
func _cheat_corner_btn_rect() -> Rect2:
	return Rect2(14.0, 14.0, 96.0, 38.0)

func _pin_digit_rect(i: int) -> Rect2:
	var w: float = 68.0
	var gap: float = 10.0
	var total: float = w * 4.0 + gap * 3.0
	var x0: float = screen_size.x * 0.5 - total * 0.5
	return Rect2(x0 + float(i) * (w + gap), screen_size.y * 0.45, w, 56.0)

func _pin_clear_rect() -> Rect2:
	return Rect2(screen_size.x * 0.5 - 150.0, screen_size.y * 0.60, 140.0, 48.0)

func _pin_ok_rect() -> Rect2:
	return Rect2(screen_size.x * 0.5 + 10.0, screen_size.y * 0.60, 140.0, 48.0)

func _pin_close_rect() -> Rect2:
	return Rect2(screen_size.x * 0.5 - 110.0, screen_size.y * 0.72, 220.0, 44.0)

func _menu_play_rect() -> Rect2:
	var w: float = minf(screen_size.x * 0.46, 320.0)
	return Rect2(screen_size.x * 0.52, screen_size.y * 0.58, w, 62.0)

func _menu_exit_rect() -> Rect2:
	var w: float = minf(screen_size.x * 0.46, 320.0)
	return Rect2(screen_size.x * 0.52, screen_size.y * 0.58 + 78.0, w, 56.0)

func _shop_btn_rect() -> Rect2:
	return Rect2(screen_size.x - 84.0, 16.0, 68.0, 58.0)

func _inv_btn_rect() -> Rect2:
	return Rect2(screen_size.x - 160.0, 16.0, 68.0, 58.0)

func _run_btn_rect() -> Rect2:
	return Rect2(screen_size.x - 100.0, screen_size.y - 130.0, 82.0, 82.0)

func _medkit_btn_rect() -> Rect2:
	return Rect2(screen_size.x - 196.0, screen_size.y - 130.0, 82.0, 82.0)

func _weapon_hud_rect() -> Rect2:
	return Rect2(14.0, 94.0, 260.0, 42.0)

func _shop_cards() -> Array[Rect2]:
	var pad: float = 20.0
	var gap: float = 8.0
	var top: float = 58.0
	var bottom: float = 34.0
	var cols: int = 3
	var rows: int = 4
	var cw: float = (screen_size.x - pad * 2.0 - gap * (cols - 1)) / float(cols)
	var ch: float = (screen_size.y - top - bottom - gap * (rows - 1)) / float(rows)
	var res: Array[Rect2] = []
	for r in rows:
		for c in cols:
			res.append(Rect2(pad + float(c) * (cw + gap), top + float(r) * (ch + gap), cw, ch))
	return res

func _shop_close_rect() -> Rect2:
	var w: float = minf(screen_size.x * 0.5, 260.0)
	return Rect2(screen_size.x * 0.5 - w * 0.5, screen_size.y - 44.0, w, 36.0)

func _inv_weapon_cards() -> Array[Rect2]:
	var w: float = screen_size.x * 0.48
	var h: float = 52.0
	var x: float = screen_size.x * 0.5 - w * 0.5
	var res: Array[Rect2] = []
	for i in 5:
		res.append(Rect2(x, 76.0 + float(i) * (h + 6.0), w, h))
	return res

func _inv_medkit_rect() -> Rect2:
	var w: float = minf(screen_size.x * 0.44, 320.0)
	return Rect2(screen_size.x * 0.5 - w * 0.5, 76.0 + 5.0 * 58.0 + 14.0, w, 48.0)

func _inv_close_rect() -> Rect2:
	var w: float = minf(screen_size.x * 0.5, 260.0)
	return Rect2(screen_size.x * 0.5 - w * 0.5, screen_size.y - 58.0, w, 44.0)

func _cheat_close_rect() -> Rect2:
	var w: float = minf(screen_size.x * 0.5, 260.0)
	return Rect2(screen_size.x * 0.5 - w * 0.5, screen_size.y - 58.0, w, 44.0)

func _cheat_btn_rect(i: int) -> Rect2:
	var w: float = screen_size.x * 0.74
	var h: float = 50.0
	var x: float = screen_size.x * 0.5 - w * 0.5
	return Rect2(x, 86.0 + float(i) * (h + 10.0), w, h)

func _clear_scene_menu_rect() -> Rect2:
	var w: float = minf(screen_size.x * 0.55, 320.0)
	return Rect2(screen_size.x * 0.5 - w * 0.5, screen_size.y - 84.0, w, 56.0)

func _victory_btn_rect() -> Rect2:
	var w: float = minf(screen_size.x * 0.55, 340.0)
	return Rect2(screen_size.x * 0.5 - w * 0.5, screen_size.y * 0.80, w, 56.0)

func _gameover_restart_rect() -> Rect2:
	var w: float = minf(screen_size.x * 0.62, 320.0)
	return Rect2(screen_size.x * 0.5 - w * 0.5, screen_size.y * 0.56, w, 56.0)

func _gameover_menu_rect() -> Rect2:
	var w: float = minf(screen_size.x * 0.62, 320.0)
	return Rect2(screen_size.x * 0.5 - w * 0.5, screen_size.y * 0.68, w, 54.0)

# ================= РИСОВАНИЕ =================
func _draw_center_text(text: String, rect: Rect2, fsize: int, col: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + float(fsize) * 0.34), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fsize, col)

func _draw_sprite_aspect(tex: Texture2D, center: Vector2, target_h: float, rot: float, tint: Color, flip_x: bool = false, allow_glitch: bool = true) -> void:
	if tex == null:
		return
	var sz: Vector2 = tex.get_size()
	if sz.y <= 0.0:
		return
	var sc: float = target_h / sz.y
	var dsz: Vector2 = Vector2(sz.x * sc, sz.y * sc)
	var draw_center: Vector2 = center
	var draw_rot: float = rot
	if glitched_ui and allow_glitch:
		draw_center += Vector2(sin(game_time * 7.0 + center.x * 0.05) * 34.0, cos(game_time * 6.0 + center.y * 0.05) * 28.0)
		draw_rot += game_time * 2.4
	draw_set_transform(draw_center, draw_rot, Vector2(-1.0 if flip_x else 1.0, 1.0))
	draw_texture_rect(tex, Rect2(-dsz * 0.5, dsz), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_bg_cover(tex: Texture2D) -> void:
	if tex == null:
		return
	var sz: Vector2 = tex.get_size()
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	var sc: float = maxf(screen_size.x / sz.x, screen_size.y / sz.y)
	var dsz: Vector2 = sz * sc
	draw_texture_rect(tex, Rect2((screen_size - dsz) * 0.5, dsz), false)

func _draw() -> void:
	if state == State.MENU:
		_draw_menu()
	elif state == State.VICTORY:
		_draw_victory()
	elif state == State.EATING:
		_draw_eating()
	elif state == State.CLEAR_SCENE:
		_draw_clear_scene()
	elif state == State.EPIDEMIC:
		_draw_epidemic()
	elif state == State.POT_ANIM:
		_draw_pot_anim()
	else:
		_draw_world()
		if state == State.GAME:
			_draw_hud()
		elif state == State.SHOP:
			_draw_shop()
		elif state == State.INVENTORY:
			_draw_inventory()
		elif state == State.CHEAT:
			_draw_cheat()
		elif state == State.GAMEOVER:
			_draw_gameover()
	if cheat_pin_open:
		_draw_cheat_pin()

func _draw_cheat_corner_btn() -> void:
	var cb: Rect2 = _cheat_corner_btn_rect()
	draw_rect(cb, Color(0.18, 0.06, 0.28, 0.92))
	draw_rect(cb, Color(0.3, 0.95, 1.0, 0.85), false, 2.0)
	_draw_center_text("ЧИТ", cb, 14, Color.CYAN)

func _draw_cheat_pin() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.02, 0.02, 0.06, 0.88))
	_draw_center_text("ПАРОЛЬ ЧИТ-МЕНЮ", Rect2(0.0, screen_size.y * 0.22, screen_size.x, 44.0), 26, Color.CYAN)
	var masked: String = ""
	for i in 4:
		masked += "* " if i < cheat_pin_input.length() else "_ "
	_draw_center_text(masked.strip_edges(), Rect2(0.0, screen_size.y * 0.32, screen_size.x, 46.0), 32, Color.WHITE)
	if cheat_pin_error != "":
		_draw_center_text(cheat_pin_error, Rect2(0.0, screen_size.y * 0.39, screen_size.x, 28.0), 17, Color(1.0, 0.3, 0.3))
	var digits: Array[String] = ["1", "2", "3", "4"]
	for i in 4:
		var r: Rect2 = _pin_digit_rect(i)
		draw_rect(r, Color(0.16, 0.22, 0.32, 0.95))
		draw_rect(r, Color.CYAN, false, 2.0)
		_draw_center_text(digits[i], r, 24, Color.WHITE)
	var clr: Rect2 = _pin_clear_rect()
	draw_rect(clr, Color(0.35, 0.16, 0.16, 0.95))
	_draw_center_text("ОЧИСТИТЬ", clr, 16, Color.WHITE)
	var ok: Rect2 = _pin_ok_rect()
	draw_rect(ok, Color(0.16, 0.42, 0.22, 0.95))
	_draw_center_text("ОК", ok, 18, Color.WHITE)
	var cls: Rect2 = _pin_close_rect()
	draw_rect(cls, Color(0.25, 0.25, 0.32, 0.95))
	_draw_center_text("ЗАКРЫТЬ", cls, 16, Color.WHITE)

func _draw_world() -> void:
	var sh_off: Vector2 = Vector2.ZERO
	if shake > 0.2:
		sh_off = Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) * 0.48
	var cam: Vector2 = cam_offset - sh_off

	if tex_grass != null:
		draw_texture_rect(tex_grass, Rect2(-cam, world_size), true)
	else:
		draw_rect(Rect2(-cam, world_size), Color(0.22, 0.40, 0.13))
	for i in 140:
		var gx: float = fmod(float(i) * 197.3, world_size.x) - cam.x
		var gy: float = fmod(float(i) * 113.7, world_size.y) - cam.y
		if gx > -90.0 and gy > -90.0 and gx < screen_size.x + 90.0 and gy < screen_size.y + 90.0:
			draw_circle(Vector2(gx, gy), 38.0 + float(i % 5) * 11.0, Color(0.24 + float(i % 3) * 0.02, 0.45 + float(i % 4) * 0.02, 0.14, 0.45))

	for d in decals:
		var dp: Vector2 = d["pos"] as Vector2 - cam
		if dp.x < -60.0 or dp.y < -60.0 or dp.x > screen_size.x + 60.0 or dp.y > screen_size.y + 60.0:
			continue
		var dr: float = float(d["r"])
		var dcol: Color = d["col"] as Color
		draw_circle(dp, dr, dcol)
		draw_circle(dp + Vector2(dr * 0.35, dr * 0.15), dr * 0.55, dcol)

	for bt in boss_tiles:
		var bp: Vector2 = bt["pos"] as Vector2 - cam
		draw_rect(Rect2(bp.x - 64.0, bp.y - 64.0, 128.0, 128.0), Color(1.0, 0.1, 0.1, 0.45))
		draw_rect(Rect2(bp.x - 64.0, bp.y - 64.0, 128.0, 128.0), Color(1.0, 0.2, 0.2, 0.9), false, 3.0)

	for ts in tank_shots:
		var tgt: Vector2 = ts["target"] as Vector2 - cam
		var sp: Vector2 = ts["pos"] as Vector2 - cam
		draw_rect(Rect2(tgt.x - 64.0, tgt.y - 64.0, 128.0, 128.0), Color(1.0, 0.85, 0.2, 0.25))
		draw_rect(Rect2(tgt.x - 64.0, tgt.y - 64.0, 128.0, 128.0), Color(1.0, 0.95, 0.4, 0.9), false, 2.5)
		draw_circle(sp, 12.0, Color(0.25, 0.28, 0.24))
		draw_circle(sp, 7.0, Color(1.0, 0.75, 0.25))

	for p in pickups:
		_draw_pickup(p, cam)

	for t in tanks:
		var tp: Vector2 = t["pos"] as Vector2 - cam
		_draw_tank(tp, 0.9, true)

	for e in enemies:
		var ep: Vector2 = e["pos"] as Vector2 - cam
		if ep.x < -160.0 or ep.y < -160.0 or ep.x > screen_size.x + 160.0 or ep.y > screen_size.y + 160.0:
			continue
		_draw_enemy(ep, float(e["scale"]), float(e["wobble"]), float(e["hurt_flash"]), float(e["hp"]), float(e["max_hp"]), int(e["variant"]), int(e["boss"]))

	for m in molotovs:
		var mp: Vector2 = m["pos"] as Vector2 - cam
		if tex_molotov != null:
			_draw_sprite_aspect(tex_molotov, mp, 46.0, float(m["rot"]), Color.WHITE, false, false)
		else:
			draw_circle(mp, 14.0, Color(1.0, 0.45, 0.1))

	for h in helpers:
		var hp: Vector2 = h["pos"] as Vector2 - cam
		_draw_pupsen(hp, 0.85, 0.0, false, true, 0)

	for c in casings:
		var cp: Vector2 = c["pos"] as Vector2 - cam
		var lf: float = clampf(float(c["life"]) / float(c["max_life"]), 0.0, 1.0)
		draw_rect(Rect2(cp.x - 3.0, cp.y - 1.5, 6.0, 3.0), Color(1.0, 0.82, 0.25, lf))

	for b in bullets:
		var bp2: Vector2 = b["pos"] as Vector2 - cam
		var bprev: Vector2 = b["prev"] as Vector2 - cam
		draw_line(bprev, bp2, Color(1.0, 0.85, 0.25, 0.85), 3.5)
		draw_circle(bp2, 5.0, Color(1.0, 0.98, 0.75))

	for pt in particles:
		var pp: Vector2 = pt["pos"] as Vector2 - cam
		var life_f: float = clampf(float(pt["life"]) / float(pt["max_life"]), 0.0, 1.0)
		var pc: Color = pt["col"] as Color
		draw_circle(pp, float(pt["size"]) * life_f, Color(pc.r, pc.g, pc.b, life_f))

	if tank_count > 0:
		var t_pos: Vector2 = player_pos - cam
		_draw_tank(t_pos, 1.0, weapon_level == 4)
		if weapon_level != 4:
			_draw_hand_weapon(t_pos + Vector2(0.0, -18.0), 0.85, aim_dir.angle(), weapon_level)
	else:
		_draw_pupsen(player_pos - cam, 1.0, aim_dir.angle(), damage_flash > 0.0, true, weapon_level)

	for mt in motes:
		var mp: Vector2 = mt["pos"] as Vector2 - cam
		var p_glow: Vector2 = mp + Vector2(sin(game_time * 0.8 + float(mt["phase"])) * 18.0, cos(game_time * 0.6 + float(mt["phase"])) * 14.0)
		if p_glow.x < -10.0 or p_glow.y < -10.0 or p_glow.x > screen_size.x + 10.0 or p_glow.y > screen_size.y + 10.0:
			continue
		var alpha: float = 0.3 + 0.3 * sin(game_time * 3.0 + float(mt["phase"]))
		draw_circle(p_glow, float(mt["r"]) * 2.2, Color(0.85, 1.0, 0.45, alpha * 0.25))
		draw_circle(p_glow, float(mt["r"]), Color(1.0, 1.0, 0.7, alpha))

	for f in floats:
		var a: float = clampf(float(f["life"]), 0.0, 1.0)
		var fp: Vector2 = f["pos"] as Vector2 - cam
		var fc: Color = f["col"] as Color
		_draw_center_text(str(f["text"]), Rect2(fp.x - 110.0, fp.y, 220.0, 26.0), 18, Color(fc.r, fc.g, fc.b, a))

	if voice_bubble > 0.0:
		var bpos: Vector2 = player_pos - cam + Vector2(-110.0, -108.0)
		var brect: Rect2 = Rect2(bpos, Vector2(220.0, 38.0))
		draw_rect(brect, Color(0.08, 0.08, 0.08, 0.9))
		draw_rect(brect, Color(1.0, 0.3, 0.5, 0.95), false, 2.0)
		_draw_center_text("ХОЧУ МАРМЕЛАД!", brect, 17, Color(1.0, 0.88, 0.95))

	var dmg_a: float = clampf(damage_flash * 1.45, 0.0, 0.5)
	if dmg_a > 0.01:
		draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.85, 0.03, 0.03, dmg_a))

func _draw_pickup(p: Dictionary, cam: Vector2) -> void:
	var sp: Vector2 = p["pos"] as Vector2 - cam
	if sp.x < -80.0 or sp.y < -80.0 or sp.x > screen_size.x + 80.0 or sp.y > screen_size.y + 80.0:
		return
	var p_amt: int = int(p["amount"])
	var sf: float = 0.85
	if p_amt >= 20:
		sf = 1.45
	elif p_amt >= 10:
		sf = 1.15
	draw_circle(sp, 36.0 * sf, Color(0.65, 1.0, 0.25, 0.18))
	draw_circle(sp + Vector2(0.0, 14.0), 25.0 * sf, Color(0.06, 0.14, 0.04, 0.52))
	for k in 8:
		var ang: float = float(p["wobble"]) + float(k) * TAU / 8.0
		var off: Vector2 = Vector2(cos(ang), sin(ang)) * 14.5 * sf
		draw_circle(sp + off, 9.5 * sf, Color(0.38, 0.8, 0.16))
		draw_circle(sp + off + Vector2(-2.0, -2.0), 4.6 * sf, Color(0.75, 1.0, 0.38))
	_draw_center_text(str(p_amt), Rect2(sp.x - 30.0, sp.y + 17.0, 60.0, 22.0), 17, Color.WHITE)

func _draw_tank(pos: Vector2, sc: float, show_barrel: bool) -> void:
	draw_circle(pos + Vector2(0.0, 24.0 * sc), 34.0 * sc, Color(0.0, 0.0, 0.0, 0.35))
	if tex_tank != null:
		_draw_sprite_aspect(tex_tank, pos + Vector2(0.0, 4.0 * sc), 78.0 * sc, 0.0, Color.WHITE, false, false)
	else:
		draw_rect(Rect2(pos.x - 38.0 * sc, pos.y - 6.0 * sc, 76.0 * sc, 24.0 * sc), Color(0.25, 0.32, 0.22))
		draw_rect(Rect2(pos.x - 30.0 * sc, pos.y - 26.0 * sc, 44.0 * sc, 20.0 * sc), Color(0.32, 0.4, 0.28))
		draw_circle(pos + Vector2(-24.0 * sc, 18.0 * sc), 10.0 * sc, Color(0.1, 0.1, 0.1))
		draw_circle(pos + Vector2(0.0, 18.0 * sc), 10.0 * sc, Color(0.1, 0.1, 0.1))
		draw_circle(pos + Vector2(24.0 * sc, 18.0 * sc), 10.0 * sc, Color(0.1, 0.1, 0.1))
	if show_barrel:
		draw_rect(Rect2(pos.x + 12.0 * sc, pos.y - 22.0 * sc, 46.0 * sc, 6.0 * sc), Color(0.18, 0.2, 0.18))
	_draw_pupsen(pos + Vector2(0.0, -18.0 * sc), 0.68 * sc, 0.0, false, false, 0)

func _draw_hand_weapon(center: Vector2, sc: float, rot: float, w_level: int) -> void:
	if w_level == 4:
		return
	var kick: float = -recoil * 5.0
	var wtex: Texture2D = tex_ak47
	if w_level == 1:
		wtex = tex_shotgun
	elif w_level == 2:
		wtex = tex_minigun
	if w_level == 3:
		var ax: Vector2 = center + Vector2(34.0, 0.0).rotated(rot + (axe_swing / 0.28) * 1.2)
		draw_line(center, ax, Color(0.45, 0.25, 0.1), 5.0)
		draw_colored_polygon(PackedVector2Array([
			ax + Vector2(-8.0, -14.0).rotated(rot),
			ax + Vector2(14.0, -6.0).rotated(rot),
			ax + Vector2(14.0, 10.0).rotated(rot),
			ax + Vector2(-8.0, 18.0).rotated(rot)
		]), Color(0.7, 0.7, 0.75))
	else:
		if wtex != null:
			var gun_center: Vector2 = center + Vector2(38.0 + kick, 6.0).rotated(rot)
			var flip_y: bool = (w_level != 2 and cos(rot) < 0.0)
			draw_set_transform(gun_center, rot, Vector2(1.0, -1.0 if flip_y else 1.0))
			var gsz: Vector2 = wtex.get_size()
			if gsz.y > 0.0:
				var gsc: float = (34.0 * sc) / gsz.y
				var gdsz: Vector2 = Vector2(gsz.x * gsc, gsz.y * gsc)
				draw_texture_rect(wtex, Rect2(-gdsz * 0.5, gdsz), false, Color.WHITE)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if recoil > 0.35 and w_level != 3:
		var rf: float = (recoil - 0.35) / 0.65
		var fp: Vector2 = center + Vector2(64.0 + kick, 6.0).rotated(rot)
		draw_circle(fp, 40.0 * rf + 8.0, Color(1.0, 0.75, 0.2, 0.18))
		draw_circle(fp, 12.0 * rf + 3.0, Color(1.0, 0.85, 0.3, 0.85))

func _draw_pupsen(pos: Vector2, sc: float, rot: float, hurt: bool, weapon: bool, w_level: int) -> void:
	var bob: float = sin(walk_phase) * 2.0 if is_moving else 0.0
	draw_circle(pos + Vector2(0.0, 28.0), 30.0 * sc, Color(0.0, 0.0, 0.0, 0.36))
	var center: Vector2 = pos + Vector2(0.0, bob)
	var tint: Color = Color(1.0, 0.55, 0.55) if hurt else Color.WHITE
	var facing_left: bool = cos(rot) < 0.0
	if tex_pupsen != null:
		_draw_sprite_aspect(tex_pupsen, center, 82.0 * sc, 0.0, tint, facing_left)
	else:
		draw_circle(center, 26.0 * sc, Color(0.45, 0.86, 0.24))
		draw_rect(Rect2(center.x - 18.0 * sc, center.y - 32.0 * sc, 36.0 * sc, 10.0 * sc), Color(0.84, 0.14, 0.16))
		draw_rect(Rect2(center.x - 15.0 * sc, center.y - 14.0 * sc, 28.0 * sc, 7.0 * sc), Color(0.03, 0.03, 0.03))
	if eating_marmalade and weapon:
		var prog: float = clampf(1.0 - eat_timer / 2.6, 0.0, 1.0)
		var eat_bob: float = sin(game_time * 16.0) * 14.0
		var mh: float = lerpf(58.0, 16.0, prog)
		var mpos: Vector2 = center + Vector2(22.0 if not facing_left else -22.0, -4.0 + eat_bob)
		if tex_marmalade != null:
			_draw_sprite_aspect(tex_marmalade, mpos, mh, sin(game_time * 10.0) * 0.25, Color.WHITE, false, false)
		else:
			draw_circle(mpos, mh * 0.4, Color(1.0, 0.45, 0.7))
		return
	if not weapon or w_level == 4:
		return
	_draw_hand_weapon(center, sc, rot, w_level)

func _draw_enemy(pos: Vector2, sc: float, wob: float, hurt_flash: float, hp: float, max_hp: float, variant: int, boss: int) -> void:
	draw_circle(pos + Vector2(0.0, 24.0 * sc), 26.0 * sc, Color(0.0, 0.0, 0.0, 0.38))
	var aura_col: Color = Color(0.4, 0.02, 0.08, 0.3)
	if boss == 1:
		aura_col = Color(0.7, 0.05, 0.15, 0.35)
	draw_circle(pos, (30.0 + sin(wob) * 2.5) * sc, aura_col)
	var tint: Color = Color(1.0, 0.55, 0.55) if hurt_flash > 0.0 else Color.WHITE
	if variant == 1:
		tint = Color(1.0, 0.35, 0.35) if hurt_flash <= 0.0 else Color(1.0, 0.8, 0.8)
	var tex: Texture2D = tex_luntik
	if boss == 1:
		tex = tex_boss
	elif boss == 2:
		tex = tex_kuzya
	if tex != null:
		_draw_sprite_aspect(tex, pos, (92.0 if boss == 1 else 68.0) * sc, 0.0, tint, false)
	else:
		draw_circle(pos, 23.5 * sc, Color(0.76, 0.08, 0.18))
	if hp < max_hp - 0.5:
		var bw: float = 46.0 * (2.0 if boss == 1 else 1.0)
		var bx: float = pos.x - bw * 0.5
		var by: float = pos.y - 42.0 * sc
		draw_rect(Rect2(bx, by, bw, 6.0), Color(0.08, 0.08, 0.08, 0.88))
		draw_rect(Rect2(bx, by, bw * clampf(hp / max_hp, 0.0, 1.0), 6.0), Color(0.96, 0.14, 0.2))

func _draw_hud() -> void:
	_draw_cheat_corner_btn()
	var shift: Vector2 = Vector2(sin(game_time * 9.0) * 65.0, cos(game_time * 7.0) * 45.0) if glitched_ui else Vector2.ZERO
	_draw_center_text("Листики: " + str(leaves), Rect2(120.0 + shift.x, 12.0 + shift.y, 230.0, 30.0), 20, Color(0.85, 1.0, 0.45))
	var ammo_txt: String = ""
	if weapon_level == 4:
		ammo_txt = ("Перезарядка: " + str(ceil(tank_reload_cd)) + "с") if tank_reload_cd > 0.0 else ("Снаряды: " + str(tank_shells))
	else:
		ammo_txt = "Патроны: " + str(ammo)
	_draw_center_text(ammo_txt, Rect2(120.0 - shift.x * 0.5, 42.0, 230.0, 24.0), 16, Color(1.0, 0.92, 0.4))
	var wnames: Array[String] = ["АК-47", "Дробовик", "Миниган", "Топор", "Снаряд танка"]
	var wh: Rect2 = _weapon_hud_rect()
	if glitched_ui:
		wh.position += Vector2(cos(game_time * 5.0) * 120.0, sin(game_time * 6.0) * 90.0)
	draw_rect(wh, Color(0.08, 0.12, 0.08, 0.45))
	_draw_center_text(("Мармелад" if eating_marmalade else wnames[weapon_level]) + " [сменить]", wh, 13, Color(0.85, 0.92, 1.0))

	var sb: Rect2 = _shop_btn_rect()
	if glitched_ui:
		sb.position = Vector2(260.0, screen_size.y * 0.55) + shift * 0.6
	draw_rect(sb, Color(0.13, 0.16, 0.17, 0.9))
	draw_rect(sb, Color(0.85, 0.95, 0.75, 0.75), false, 2.0)
	_draw_center_text("МАГ", sb, 13, Color.WHITE)

	var ib: Rect2 = _inv_btn_rect()
	if glitched_ui:
		ib.position = Vector2(screen_size.x * 0.42, screen_size.y - 110.0) - shift * 0.5
	draw_rect(ib, Color(0.15, 0.15, 0.22, 0.9))
	draw_rect(ib, Color(0.75, 0.85, 1.0, 0.75), false, 2.0)
	_draw_center_text("ИНВ", ib, 13, Color.WHITE)

	var hb: Rect2 = Rect2(screen_size.x - 260.0, screen_size.y - 34.0, 240.0, 20.0)
	draw_rect(hb, Color(0.07, 0.07, 0.07, 0.88))
	draw_rect(Rect2(hb.position, Vector2(hb.size.x * clampf(player_hp / player_max_hp, 0.0, 1.0), hb.size.y)), Color(0.15, 0.95, 0.2))
	draw_rect(hb, Color(1.0, 1.0, 1.0, 0.4), false, 1.5)

	var rb: Rect2 = _run_btn_rect()
	draw_rect(rb, Color(0.35, 0.6, 0.2, 0.92) if run_held else Color(0.2, 0.35, 0.2, 0.85))
	draw_rect(rb, Color(1, 1, 1, 0.4), false, 2.0)
	_draw_center_text("БЕГ", rb, 14, Color.WHITE)

	var mb: Rect2 = _medkit_btn_rect()
	draw_rect(mb, Color(0.35, 0.15, 0.15, 0.85))
	draw_rect(mb, Color(1, 1, 1, 0.4), false, 2.0)
	_draw_center_text("АПТ " + str(medkits), mb, 13, Color.WHITE)

	if stick_active and touch_moved:
		draw_circle(stick_origin, 52.0, Color(1.0, 1.0, 1.0, 0.14))
		draw_arc(stick_origin, 52.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.35), 2.0)
		draw_circle(stick_origin + move_vec * 44.0, 22.0, Color(0.8, 1.0, 0.6, 0.45))

func _draw_shop() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.05, 0.12, 0.06, 0.8))
	_draw_center_text("МАГАЗИН | Листики: " + str(leaves), Rect2(0.0, 14.0, screen_size.x, 34.0), 19, Color(0.9, 1.0, 0.55))
	var cards: Array[Rect2] = _shop_cards()
	for i in cards.size():
		if i >= SHOP_NAMES.size():
			continue
		var c: Rect2 = cards[i]
		draw_rect(c, Color(0.12, 0.18, 0.1, 0.85))
		draw_rect(c, Color(0.55, 0.75, 0.45, 0.45), false, 2.0)
		_draw_center_text(SHOP_NAMES[i], Rect2(c.position.x, c.position.y + 4.0, c.size.x, 20.0), 12, Color.WHITE)
		_draw_center_text(SHOP_PRICES[i] + " л.", Rect2(c.position.x, c.position.y + 24.0, c.size.x, 18.0), 12, Color(1.0, 0.92, 0.4))
		var owned: bool = false
		if i == 3 and has_shotgun:
			owned = true
		elif i == 4 and has_minigun:
			owned = true
		elif i == 5 and has_axe:
			owned = true
		elif i == 9 and cheat_unlocked:
			owned = true
		var can_buy: bool = (not owned) and leaves >= SHOP_COSTS[i]
		var b: Rect2 = Rect2(c.position.x + 10.0, c.position.y + c.size.y - 24.0, c.size.x - 20.0, 20.0)
		if owned:
			draw_rect(b, Color(0.18, 0.22, 0.28, 0.9))
			_draw_center_text("КУПЛЕНО", b, 11, Color(0.75, 0.85, 0.95))
		else:
			draw_rect(b, Color(0.18, 0.28, 0.18, 0.92) if can_buy else Color(0.2, 0.2, 0.2, 0.85))
			_draw_center_text("КУПИТЬ", b, 11, Color.WHITE)
	var cb: Rect2 = _shop_close_rect()
	draw_rect(cb, Color(0.45, 0.14, 0.14, 0.92))
	_draw_center_text("ЗАКРЫТЬ", cb, 14, Color.WHITE)

func _draw_inventory() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.05, 0.08, 0.12, 0.85))
	_draw_center_text("ИНВЕНТАРЬ", Rect2(0.0, 20.0, screen_size.x, 40.0), 24, Color.WHITE)
	var names: Array[String] = ["АК-47", "Дробовик", "Миниган", "Топор", "Снаряд танка"]
	var wcards: Array[Rect2] = _inv_weapon_cards()
	for i in wcards.size():
		var c: Rect2 = wcards[i]
		var active: bool = (weapon_level == i)
		draw_rect(c, Color(0.22, 0.36, 0.22, 0.95) if active else Color(0.15, 0.22, 0.15, 0.9))
		_draw_center_text(names[i] + (" [АКТИВНО]" if active else ""), c, 17, Color.WHITE)
		if i == 1 and not has_shotgun:
			_draw_center_text("НЕТ", c, 17, Color(0.8, 0.2, 0.2))
		if i == 2 and not has_minigun:
			_draw_center_text("НЕТ", c, 17, Color(0.8, 0.2, 0.2))
		if i == 3 and not has_axe:
			_draw_center_text("НЕТ", c, 17, Color(0.8, 0.2, 0.2))
		if i == 4 and tank_count <= 0:
			_draw_center_text("НУЖЕН ТАНК", c, 16, Color(0.85, 0.65, 0.2))
	var mb: Rect2 = _inv_medkit_rect()
	draw_rect(mb, Color(0.3, 0.15, 0.15, 0.9))
	_draw_center_text("АПТЕЧКА x" + str(medkits) + " (ЛЕЧИТЬ)", mb, 16, Color.WHITE)
	var cb: Rect2 = _inv_close_rect()
	draw_rect(cb, Color(0.2, 0.2, 0.3, 0.95))
	_draw_center_text("ЗАКРЫТЬ", cb, 16, Color.WHITE)

func _draw_cheat() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.1, 0.02, 0.12, 0.92))
	_draw_center_text("ЧИТ МЕНЮ", Rect2(0.0, 22.0, screen_size.x, 40.0), 24, Color.CYAN)
	var labels: Array[String] = [
		"ДАТЬ 5000 ЛИСТИКОВ",
		"ДАТЬ 5000000 ЛИСТИКОВ",
		"БЕССМЕРТИЕ: " + ("ВКЛ" if god_mode else "ВЫКЛ"),
		"КРУГОВОРОТ: " + ("ВКЛ" if glitched_ui else "ВЫКЛ"),
		"УБИТЬ ВСЕХ ЛУНТИКОВ"
	]
	for i in 5:
		var b: Rect2 = _cheat_btn_rect(i)
		draw_rect(b, Color(0.2, 0.3, 0.35, 0.92))
		draw_rect(b, Color.CYAN if (i == 2 and god_mode) or (i == 3 and glitched_ui) else Color(1, 1, 1, 0.35), false, 2.0)
		_draw_center_text(labels[i], b, 17, Color.WHITE)
	var cb: Rect2 = _cheat_close_rect()
	draw_rect(cb, Color(0.4, 0.15, 0.15, 0.95))
	_draw_center_text("ЗАКРЫТЬ", cb, 16, Color.WHITE)

func _draw_clear_scene() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.08, 0.36, 0.12, 1.0))
	var cx: float = screen_size.x * 0.5
	var cy: float = screen_size.y * 0.52
	_draw_pupsen(Vector2(cx, cy), 2.2, 0.0, false, false, 0)
	var mb: Rect2 = _clear_scene_menu_rect()
	draw_rect(mb, Color(0.14, 0.22, 0.14, 0.95))
	draw_rect(mb, Color(1.0, 1.0, 1.0, 0.7), false, 2.0)
	_draw_center_text("В МЕНЮ", mb, 20, Color.WHITE)

func _draw_eating() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.08, 0.36, 0.12, 1.0))
	_draw_center_text("ПУПСЕНЬ ЕСТ МАРМЕЛАД...", Rect2(0.0, screen_size.y * 0.12, screen_size.x, 50.0), 26, Color(1.0, 0.95, 0.45))
	var cx: float = screen_size.x * 0.5
	var cy: float = screen_size.y * 0.52
	_draw_pupsen(Vector2(cx, cy), 2.2, 0.0, false, false, 0)
	var prog: float = clampf(1.0 - eat_timer / 2.6, 0.0, 1.0)
	var bob: float = sin(game_time * 14.0) * 14.0
	var mpos: Vector2 = Vector2(cx + 58.0, cy - 18.0 + bob)
	var mh: float = lerpf(96.0, 26.0, prog)
	if tex_marmalade != null:
		_draw_sprite_aspect(tex_marmalade, mpos, mh, sin(game_time * 9.0) * 0.25, Color.WHITE, false, false)

func _draw_victory() -> void:
	if tex_victory_bg != null:
		_draw_bg_cover(tex_victory_bg)
	else:
		draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.08, 0.25, 0.12))
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.0, 0.0, 0.0, 0.25))
	_draw_center_text("ПОБЕДА!", Rect2(0.0, screen_size.y * 0.12, screen_size.x, 64.0), 42, Color(1.0, 0.95, 0.4))
	_draw_center_text("ПУПСЕНЬ СЪЕЛ МАРМЕЛАД!", Rect2(0.0, screen_size.y * 0.22, screen_size.x, 40.0), 22, Color.WHITE)
	var vb: Rect2 = _victory_btn_rect()
	draw_rect(vb, Color(0.2, 0.52, 0.2, 0.95))
	draw_rect(vb, Color(1.0, 1.0, 1.0, 0.55), false, 2.0)
	_draw_center_text("В МЕНЮ", vb, 22, Color.WHITE)

func _draw_gameover() -> void:
	if tex_epidemic_bg != null:
		_draw_bg_cover(tex_epidemic_bg)
		draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.0, 0.0, 0.0, 0.35))
	else:
		draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.02, 0.0, 0.0, 0.75))
	_draw_center_text("ПУПСЕНЬ ПАЛ", Rect2(0.0, screen_size.y * 0.26, screen_size.x, 52.0), 34, Color(1.0, 0.25, 0.25))
	_draw_center_text("Листиков: " + str(leaves) + " | Лунтиков: " + str(kills), Rect2(0.0, screen_size.y * 0.37, screen_size.x, 32.0), 19, Color.WHITE)
	var rb: Rect2 = _gameover_restart_rect()
	draw_rect(rb, Color(0.2, 0.5, 0.2, 0.95))
	_draw_center_text("ИГРАТЬ СНОВА", rb, 20, Color.WHITE)
	var mb: Rect2 = _gameover_menu_rect()
	draw_rect(mb, Color(0.25, 0.25, 0.3, 0.95))
	_draw_center_text("В МЕНЮ", mb, 18, Color.WHITE)

func _draw_epidemic() -> void:
	if tex_epidemic_bg != null:
		_draw_bg_cover(tex_epidemic_bg)
	else:
		draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.15, 0.05, 0.12))
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.0, 0.0, 0.0, 0.25))
	_draw_center_text("ЭПИДЕМИЯ ЛУНТИКОВ!", Rect2(0.0, 24.0, screen_size.x, 50.0), 28, Color(1.0, 0.3, 0.3))
	for i in 24:
		var x: float = fmod(float(i) * 173.0 + game_time * 90.0, screen_size.x)
		var y: float = fmod(float(i) * 97.0 + game_time * 160.0, screen_size.y)
		_draw_enemy(Vector2(x, y), 1.15, game_time * 5.0, 0.0, 10.0, 10.0, 0, 0)

func _draw_pot_anim() -> void:
	if tex_epidemic_bg != null:
		_draw_bg_cover(tex_epidemic_bg)
	else:
		draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.12, 0.04, 0.1))
	draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.0, 0.0, 0.0, 0.35))
	var cx: float = screen_size.x * 0.5
	var cy: float = screen_size.y * 0.55
	if tex_pot != null:
		_draw_sprite_aspect(tex_pot, Vector2(cx, cy), 220.0, 0.0, Color.WHITE, false)
	_draw_pupsen(Vector2(cx, cy - 30.0), 1.2, 0.0, false, false, 0)
	for i in 12:
		var ang: float = float(i) * TAU / 12.0 + game_time
		var p: Vector2 = Vector2(cx, cy) + Vector2(cos(ang), sin(ang)) * 150.0
		_draw_enemy(p, 0.9, game_time * 6.0, 0.0, 10.0, 10.0, 0, 0)
	_draw_center_text("ЛУНТИКИ СВАРИЛИ ТЕБЯ В КОТЛЕ...", Rect2(0.0, screen_size.y * 0.86, screen_size.x, 40.0), 20, Color(1.0, 0.7, 0.7))

func _draw_menu() -> void:
	if tex_menu_bg != null:
		_draw_bg_cover(tex_menu_bg)
	else:
		draw_rect(Rect2(Vector2.ZERO, screen_size), Color(0.06, 0.24, 0.11))
	_draw_center_text("ПУПСЕНЬ ХОЧЕТ МАРМЕЛАД", Rect2(0.0, screen_size.y * 0.08, screen_size.x, 54.0), 24, Color(0.95, 1.0, 0.55))
	var pr: Rect2 = _menu_play_rect()
	draw_rect(pr, Color(0.16, 0.22, 0.12, 0.88))
	draw_rect(pr, Color(0.85, 0.95, 0.7, 0.6), false, 2.0)
	_draw_center_text("ИГРАТЬ", pr, 23, Color(0.95, 1.0, 0.85))
	var er: Rect2 = _menu_exit_rect()
	draw_rect(er, Color(0.22, 0.14, 0.1, 0.88))
	draw_rect(er, Color(0.9, 0.7, 0.6, 0.5), false, 2.0)
	_draw_center_text("ВЫХОД", er, 19, Color(0.95, 0.88, 0.8))
