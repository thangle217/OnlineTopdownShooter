extends CanvasLayer

enum Preview { OFF, MATCH, RESPAWN, RECONNECT, RESULTS }

const BLUE_ROWS := [["B1", 12, 6, 1, 28], ["B2", 10, 7, 0, 32], ["B3", 8, 5, 0, 37], ["B4", 7, 8, 1, 41], ["B5", 4, 6, 0, 36]]
const RED_ROWS := [["R1", 11, 8, 1, 33], ["R2", 9, 7, 0, 39], ["R3", 8, 9, 0, 37], ["R4", 6, 9, 0, 42], ["R5", 5, 8, 0, 38]]

@export var player: PlayerPawn
@export var dummy: PlaytestDummy
@export var arena: Node2D

@onready var hud: MatchHud = $MatchHUD

var _preview := Preview.OFF
var _preview_elapsed := 0.0
var _preview_second := -1
var _reloading := false
var _spectate_index := 1
var _owns_pause := false
var _guns: Array[Gun] = [null, null]
var _pickup_target: GunDrop


func _ready() -> void:
	hud.overlay_changed.connect(_on_overlay_changed)
	hud.reconnect_requested.connect(_set_preview.bind(Preview.RESPAWN))
	hud.spectate_requested.connect(_on_spectate)
	hud.rematch_requested.connect(_set_preview.bind(Preview.MATCH))
	hud.results_back_requested.connect(_set_preview.bind(Preview.OFF))
	hud.start_requested.connect(_restart)
	if arena != null:
		hud.minimap.bind_arena(arena)
	if player != null:
		player.equipped_gun_changed.connect(_on_equip)
		player.pickup_target_changed.connect(_on_pickup_target)
		_on_equip(player.equipped_gun)
	if dummy != null:
		dummy.health_changed.connect(hud.set_target)
		hud.set_target(dummy.health, dummy.max_health)
	_set_preview(Preview.OFF)


func _process(delta: float) -> void:
	if is_instance_valid(player):
		hud.minimap.set_player_pose(player.global_position, player.visual.global_rotation + PI / 2.0)
		var gun := player.equipped_gun
		if is_instance_valid(gun) and gun.is_reloading():
			_reloading = true
			hud.set_reload(gun.reload_timer.time_left, gun.reload_timer.wait_time)
		elif _reloading:
			_reloading = false
			hud.set_reload(0.0, 0.0)
	if _preview != Preview.OFF and not get_tree().paused:
		_preview_elapsed += delta
		_update_preview_clock()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ESCAPE:
			match hud.screen:
				MatchHud.Screen.GAME:
					hud.show_screen(MatchHud.Screen.PAUSE)
				MatchHud.Screen.PAUSE, MatchHud.Screen.SCOREBOARD:
					hud.show_screen(MatchHud.Screen.GAME)
				MatchHud.Screen.LEAVE_CONFIRM:
					hud.show_screen(MatchHud.Screen.PAUSE)
				MatchHud.Screen.RESPAWN, MatchHud.Screen.RESULTS:
					_set_preview(Preview.MATCH)
				_:
					return
		KEY_TAB:
			match hud.screen:
				MatchHud.Screen.GAME:
					hud.show_screen(MatchHud.Screen.SCOREBOARD)
				MatchHud.Screen.SCOREBOARD:
					hud.show_screen(MatchHud.Screen.GAME)
				_:
					return
		KEY_F3:
			if hud.screen in [MatchHud.Screen.PAUSE, MatchHud.Screen.LEAVE_CONFIRM, MatchHud.Screen.LOBBY]:
				return
			var next := (_preview + 1) % Preview.size()
			_set_preview(next as Preview)
		_:
			return
	get_viewport().set_input_as_handled()


func _on_equip(gun: Gun) -> void:
	hud.set_equipped_slot(player.equipped_slot, gun.definition.display_name if gun != null else "")
	for index in _guns.size():
		var previous := _guns[index]
		var slot_gun := player.get_gun_in_slot(index)
		if previous != slot_gun:
			if is_instance_valid(previous):
				previous.ammo_changed.disconnect(_update_ammo)
			_guns[index] = slot_gun
			if slot_gun != null:
				slot_gun.ammo_changed.connect(_update_ammo)
		var definition := slot_gun.definition if is_instance_valid(slot_gun) else null
		hud.set_gun_icon(index, definition.inventory_icon if definition != null else null)
	_update_ammo()
	_on_pickup_target(_pickup_target if is_instance_valid(_pickup_target) else null)


func _on_pickup_target(drop: GunDrop) -> void:
	_pickup_target = drop
	var weapon_name := ""
	if is_instance_valid(drop) and is_instance_valid(drop.gun):
		weapon_name = drop.gun.definition.display_name
	hud.set_pickup_prompt(weapon_name, player.equipped_slot + 1)


func _update_ammo() -> void:
	for index in _guns.size():
		var gun := _guns[index]
		if is_instance_valid(gun):
			hud.set_gun_ammo(index, gun.magazine_ammo, gun.reserve_ammo)
		else:
			hud.set_gun_ammo(index, -1, -1)


func _on_overlay_changed(screen: int) -> void:
	if is_instance_valid(player):
		player.set_controls_enabled(screen == MatchHud.Screen.GAME)
	var needs_pause := screen in [MatchHud.Screen.PAUSE, MatchHud.Screen.LEAVE_CONFIRM, MatchHud.Screen.LOBBY]
	if needs_pause and not get_tree().paused:
		_owns_pause = true
		get_tree().paused = true
	elif not needs_pause and _owns_pause:
		_owns_pause = false
		get_tree().paused = false


func _restart() -> void:
	if _owns_pause:
		_owns_pause = false
		get_tree().paused = false
	get_tree().reload_current_scene()


func _set_preview(mode: Preview) -> void:
	_preview = mode
	_preview_elapsed = 0.0
	_preview_second = -1
	var is_sample := mode != Preview.OFF
	hud.set_demo_label(is_sample)
	hud.set_health(100 if is_sample else -1, 100 if is_sample else 0, "RESIST 20%" if is_sample else "")
	hud.set_capture(0.56 if mode == Preview.MATCH else -1.0)
	hud.set_flag_direction(0, Vector2.RIGHT if is_sample else Vector2.INF)
	hud.set_flag_direction(1, Vector2.LEFT if is_sample else Vector2.INF)
	hud.set_kill_feed(PackedStringArray(["B4  ×  R2", "R5  ×  B1"]) if is_sample else [])
	hud.set_scoreboard(BLUE_ROWS if is_sample else [["Player", "—", "—", "—", "—"]], RED_ROWS if is_sample else [])
	if is_sample:
		_update_preview_clock()
	else:
		hud.set_match(-1, -1, -1.0)
		hud.set_objectives("", "", "", "")
	match mode:
		Preview.RESPAWN, Preview.RECONNECT:
			hud.show_screen(MatchHud.Screen.RESPAWN)
			_update_respawn()
		Preview.RESULTS:
			hud.set_results("Victory", 5, 3, ["B1", "B2", "B3", "B4", "B5"], ["R1", "R2", "R3", "R4", "R5"])
			hud.show_screen(MatchHud.Screen.RESULTS)
		_:
			hud.show_screen(MatchHud.Screen.GAME)


func _update_preview_clock() -> void:
	var second := floori(_preview_elapsed)
	if second == _preview_second:
		return
	_preview_second = second
	hud.set_match(2, 1, maxf(0.0, 468.0 - _preview_elapsed))
	hud.set_objectives("RED FLAG AWAY", "BOSS RETURNS  %s" % MatchHud.format_seconds(maxf(0.0, 92.0 - _preview_elapsed)), "TANK READY", "LOOT PHASE  1B")
	if _preview == Preview.RESPAWN or _preview == Preview.RECONNECT:
		_update_respawn()


func _update_respawn() -> void:
	var remaining := 10.0 - fposmod(_preview_elapsed, 10.0)
	hud.set_respawn(remaining, _preview == Preview.RECONNECT, "Spectate B%d" % _spectate_index)


func _on_spectate(direction: int) -> void:
	_spectate_index = posmod(_spectate_index - 1 + direction, 5) + 1
	_update_respawn()
