extends Node
## Authoritative WebSocket room. Only this node exchanges RPCs, always at the same path.
const OUTPOST := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const Snapshot := preload("res://game/network/outpost_snapshot.gd")
const FIRE := 1
const TRIGGER := 2
const USE := 4
const TAKE := 8
const RELEASE_FLAG := 16
const RELOAD := 32
const REWARD := 64
const CANCEL := 128
const DISABLED := 256
const SWAP := 512
const PREVIOUS := 1024
const EDGES := TRIGGER | SWAP | PREVIOUS | TAKE | RELEASE_FLAG | RELOAD | REWARD
const TEAMS := ["Xanh", "Đỏ"]
const Prediction := preload("res://game/network/movement_prediction.gd")
var _prediction := Prediction.new()
var _acks := PackedInt32Array()
var _last_seen := {}
var _ping_at := 0
var _last_frame_ms := 0
var _last_telemetry := 0
var _latency_ms := 0
var _frame_gap_ms := 0
var _closing := false
var _queued_peak := 0
const SAMPLE_INTERVAL := 1.0 / 30.0

var game: DemoMatch
var snapshot := Snapshot.new()
var server := false
var port := 9086
var seat := -1
var peers: Array[int] = [0, 0]
var commands: Array[Dictionary] = [{}, {}]
var connection := WebSocketMultiplayerPeer.new()
var _elapsed := 0.0
var _selection := -1
var _status: Label
var _generation := 0
var _serial := 0
var _finished := false
var _last_input: Array = []
var _sent_aspect := 0.0
var _sent_ago := 0.0
var _start_timeout := 0.0
var _close_empty := false
var _empty_since := -1
var _capture_preview := false
var _glide := {}
var _glide_age := 0.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--preview" and OS.is_debug_build():
			_capture_preview = true
		if arg == "--close-empty":
			_close_empty = true
			_empty_since = Time.get_ticks_msec()
		if arg.begins_with("--tile=") and DisplayServer.get_name() != "headless":
			var usable := DisplayServer.screen_get_usable_rect()
			var width := floori(usable.size.x * 0.5) - 20
			var height := mini(usable.size.y - 80, roundi(width * 0.59))
			get_window().size = Vector2i(width, height)
			get_window().position = usable.position + Vector2i(10 + (width + 20) * arg.trim_prefix("--tile=").to_int(), maxi(35, (usable.size.y - height) / 2))
		if arg == "--server":
			server = true
		if arg.begins_with("--port="):
			port = arg.trim_prefix("--port=").to_int()
	if OS.has_feature("web"):
		var page = JavaScriptBridge.get_interface("window").OutpostPage
		if page != null and str(page.ticket).length() == 36:
			entry_token = str(page.ticket)
			endpoint = str(page.endpoint)
	elif server:
		manifest = OS.get_environment("OUTPOST_MANIFEST")
	else:
		entry_token = OS.get_environment("OUTPOST_TICKET")
		endpoint = OS.get_environment("OUTPOST_ENDPOINT")
		_probe = OS.is_debug_build() and OS.get_environment("OUTPOST_PROBE")=="1"
	managed = not manifest.is_empty() or not entry_token.is_empty()
	if managed and server:
		get_tree().physics_frame.connect(func(): _tick_begin = Time.get_ticks_usec())
		peers.resize(10)
		peers.fill(0)
	if managed and not server:
		multiplayer.connected_to_server.connect(func(): identify.rpc_id(1,entry_token))
	process_physics_priority = 10
	connection.inbound_buffer_size = 1048576
	connection.outbound_buffer_size = 1048576
	var err: Error
	if server:
		# Both clients talk only to the host. Do not forward peer join/leave
		# notices to the other socket while both players are disconnecting.
		(multiplayer as SceneMultiplayer).server_relay = false
		multiplayer.peer_connected.connect(_join)
		multiplayer.peer_disconnected.connect(_leave)
		err = connection.create_server(port, "127.0.0.1")
	else:
		var layer := CanvasLayer.new()
		layer.layer = 120
		add_child(layer)
		_status = Label.new()
		_status.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_status.add_theme_font_size_override("font_size", 28)
		_status.add_theme_color_override("font_outline_color", Color.BLACK)
		_status.add_theme_constant_override("outline_size", 7)
		_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_status)
		_status.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_status.text = ArenaText.t("Đang kết nối Outpost…")
		multiplayer.connection_failed.connect(_disconnected)
		multiplayer.server_disconnected.connect(_disconnected)
		err = connection.create_client(endpoint if managed else "ws://127.0.0.1:%d" % port)
	if err != OK:
		push_error("WebSocket %s" % error_string(err))
		get_tree().quit(1)
		return
	multiplayer.multiplayer_peer = connection
	if server:
		print("LISTEN ws://127.0.0.1:", port)
		_new_round()


func _disconnected() -> void:
	if managed and OS.has_feature("web"):
		JavaScriptBridge.get_interface("window").OutpostPage.disconnected()
	_status.show()
	_status.text = ArenaText.t("Mất kết nối máy chủ local")
	if is_instance_valid(game):
		game.get_node("HUD").network_waiting = true
	set_physics_process(false)


func _new_round() -> void:
	_generation += 1
	_finished = false
	_serial = 0
	_acks.resize(peers.size())
	_acks.fill(0)
	commands.clear()
	for i in peers.size(): commands.append({})
	_create_world()
	game.remote_driver = _drive
	game.match_event.connect(_broadcast_event)
	for i in peers.size():
		if _can_send(peers[i]):
			welcome.rpc_id(peers[i], i, _generation)
	game.set_physics_process(not peers.has(0))


func _create_world() -> void:
	_glide.clear()
	if is_instance_valid(game):
		game.free()
	snapshot = Snapshot.new()
	game = OUTPOST.instantiate()
	game.replica = not server
	game.get_node("HUD").network_waiting = not server
	if server:
		game.get_node("HUD").process_mode = Node.PROCESS_MODE_DISABLED
		game.get_node("HUD").hide()
	add_child(game)
	if server and DisplayServer.get_name() == "headless":
		for actor in game.combat.pawns:
			actor.server_only = true
	game.set_physics_process(false)
	if managed:
		game.human_slots.clear()
		game.player.callsign = game.fresh_tag()
		game.bot_brains.append(DemoBot.new())
		game._bot_fire_in.append(0.0)
	else:
		game.human_slots[1] = true
		game.player.callsign = "Blue 01"
		game.bots[0].callsign = "Red 01"
	if not server:
		if seat > 0:
			var red := game.bots[seat-1]
			game.bots[seat-1] = game.player
			game.player.get_node("PreviewCamera").reparent(red, false)
			game.player = red
		game.stack_chosen.connect(func(index: int): _selection = index)
		game.rematch_requested.connect(_request_rematch)
		for child in game.combat.get_children():
			if child is PlaytestDummy:
				child.set_physics_process(false)
	snapshot.setup(game)


func _can_send(peer: int) -> bool:
	if peer == 0 or connection.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return false
	var socket := connection.get_peer(peer)
	return socket != null and socket.get_ready_state() == WebSocketPeer.STATE_OPEN


func _join(peer: int) -> void:
	if managed:
		_waiting_auth[peer] = Time.get_ticks_msec()+5000
		return
	var slot := peers.find(0)
	if slot == -1:
		connection.disconnect_peer(peer)
		return
	_assign(peer,slot)

func _assign(peer: int, slot: int) -> void:
	peers[slot] = peer
	_acks[slot] = 0
	_last_seen[peer] = Time.get_ticks_msec()
	snapshot.reset_peer(game.combat.pawns[slot].team_id)
	_empty_since = -1
	print("JOIN ", peer, " seat=", slot, " room=", _generation)
	welcome.rpc_id(peer, slot, _generation)
	_publish_roster()
	if managed: return
	if _finished:
		receive.rpc_id(peer, _generation, _serial, false, snapshot.for_team(snapshot.capture(), slot))
	elif not peers.has(0):
		game.set_physics_process(true)


func _leave(peer: int) -> void:
	_last_seen.erase(peer)
	_waiting_auth.erase(peer)
	var i := peers.find(peer)
	if i < 0:
		return
	peers[i] = 0
	commands[i].clear()
	print("LEFT ", peer, " seat=", i)
	if managed:
		game.combat.pawns[i].set_controls_enabled(false)
		game._reset_capture(game.combat.pawns[i].team_id,game.combat.pawns[i])
		if participants.has(i): print("DISCONNECTED ",participants[i])
		return
	if peers == [0, 0]:
		_empty_since = Time.get_ticks_msec()
		_new_round()


@rpc("authority", "call_remote", "reliable")
func welcome(slot: int, generation: int) -> void:
	seat = slot
	_generation = generation
	_serial = 0
	_selection = -1
	_prediction = Prediction.new()
	_last_frame_ms = Time.get_ticks_msec()
	_last_input.clear()
	if _probe:
		print("PROBE ",seat)
		return
	_create_world()
	get_window().title = "Outpost  ·  %s  |  Local 127.0.0.1:%d" % [ArenaText.t(TEAMS[game.player.team_id]), port]
	_status.text = ArenaText.t("Đội %s   ·   Đang chờ người chơi còn lại…") % ArenaText.t(TEAMS[game.player.team_id])
	if managed:
		_status.text = ArenaText.t("Đang chờ đối thủ…")
		get_window().title = "Outpost · 5v5"
	_status.show()
	print("WELCOME peer=", multiplayer.get_unique_id(), " seat=", seat, " room=", generation)


func _request_rematch() -> void:
	if _can_send(1):
		rematch.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func rematch() -> void:
	if server and not managed and peers.has(multiplayer.get_remote_sender_id()) and game.state == DemoMatch.State.RESULTS:
		_new_round()


func _physics_process(delta: float) -> void:
	if server:
		if managed:
			_room_tick(delta)
			_measure_tick.call_deferred(_tick_begin)
		if _close_empty and _empty_since >= 0 and Time.get_ticks_msec() - _empty_since > (30000 if _generation == 1 else 5000):
			get_tree().quit()
			return
		_elapsed += delta
		if _elapsed < SAMPLE_INTERVAL or _finished or peers.count(0) == peers.size():
			return
		_elapsed = fmod(_elapsed, SAMPLE_INTERVAL)
		_serial += 1
		var waiting := not game.is_physics_processing()
		if waiting and _serial % 10 != 1:
			return
		var start := Time.get_ticks_usec()
		var state := snapshot.capture()
		var encoded_at := Time.get_ticks_usec()
		_snapshot_usec += encoded_at-start
		var packets := snapshot.packets_for_room(state, _serial % 30 == 1)
		var packed := PackedByteArray()
		var raw_size := 0
		for team in 2:
			var recipients: Array[int] = []
			for i in peers.size():
				if game.combat.pawns[i].team_id == team and _can_send(peers[i]):
					recipients.append(peers[i])
			if recipients.is_empty(): continue
			var packet: Array = packets[team]
			if raw_size == 0 or not is_same(packet, packets[0]):
				var raw := var_to_bytes(packet)
				raw_size = raw.size()
				packed = raw.compress(FileAccess.COMPRESSION_FASTLZ)
			for id in recipients:
				var queued := connection.get_peer(id).get_current_outbound_buffered_amount()
				_queued_peak = maxi(_queued_peak,queued)
				if queued > 262144 and game.state != DemoMatch.State.RESULTS:
					# Recover skipped deltas with a full baseline when the backlog clears.
					snapshot.reset_peer(team)
					continue
				if rpc_id(id,&"frame",_generation,_serial,waiting,raw_size,packed,_acks[peers.find(id)]) != OK:
					snapshot.reset_peer(team)
				else:
					_bytes += packed.size()
		_packet_usec += Time.get_ticks_usec()-encoded_at
		if game.state == DemoMatch.State.RESULTS:
			_finished = true
		return
	var now := Time.get_ticks_msec()
	if seat >= 0 and _can_send(1) and now >= _ping_at:
		_ping_at = now + 2000
		ping_server.rpc_id(1,now)
	if _probe: return
	if managed and seat >= 0 and now - _last_frame_ms > 15000:
		connection.close()
		_disconnected()
		return
	if seat < 0 or game == null:
		_start_timeout += delta
		if _start_timeout > 10 and _status.visible:
			_status.text = ArenaText.t("Chưa vào được phòng local")
		return
	if game.state != DemoMatch.State.PLAYING or not _can_send(1):
		return
	var data := _read_input()
	_prediction.step(game.player,data[0],delta)
	if game.player.alive and game.player._strike_time < 0 and (int(data[2]) & DISABLED) == 0:
		if not game.player.equipped_gun or not is_instance_valid(game.player.equipped_gun._sustained_beam):
			game.player.aim_at(data[1],delta)
	_sent_ago += delta
	if not Vector2(data[0]).is_zero_approx() or data[3] >= 0 or data != _last_input or _sent_ago > 0.1 or (int(data[2]) & EDGES) or not is_equal_approx(_sent_aspect, get_viewport().get_visible_rect().size.aspect()):
		_sent_aspect = get_viewport().get_visible_rect().size.aspect()
		submit.rpc_id(1, _generation, data[0], data[1], data[2], data[3], data[4], data[5], data[6], _sent_aspect, _prediction.sequence)
		_last_input = data
		_sent_ago = 0.0


func _read_input() -> Array:
	var user := game.player
	var move := Vector2.ZERO
	var flags := 0
	var equip := -1
	var aim := game.get_global_mouse_position()
	var drop := Vector2i(-1, 0)
	if not get_window().has_focus() or not user._controls_enabled or not user.alive:
		flags = DISABLED
	else:
		move = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		var equipment := game.equipment_input()
		equip = equipment.x
		if equipment.y: flags |= RELOAD
		if not Input.is_action_pressed(&"fire"):
			user._fire_blocked_until_release = false
		if game.wheel_open or user._fire_blocked_until_release:
			flags |= CANCEL
		else:
			if Input.is_action_pressed(&"fire"): flags |= FIRE
			if Input.is_action_just_pressed(&"fire"): flags |= TRIGGER
		if Input.is_action_pressed(&"interact"): flags |= USE
		if Input.is_action_just_pressed(&"swap_guns"): flags |= SWAP
		if Input.is_action_just_pressed(&"previous_item"): flags |= PREVIOUS
		if Input.is_action_just_pressed(&"interact"): flags |= TAKE
		if Input.is_action_just_pressed(&"drop_flag"): flags |= RELEASE_FLAG
		if Input.is_action_just_pressed(&"claim_reward"): flags |= REWARD
		if game._pending_drop_slot == user.equipped_slot:
			drop = game._pending_drop
	var packet := [move, aim, flags, equip, _selection, drop, user.ice_angle]
	_selection = -1
	game._pending_drop.x = -1
	return packet


@rpc("any_peer", "call_remote", "reliable")
func submit(round_id: int, move: Vector2, aim: Vector2, flags: int, equip: int, selected: int, drop: Vector2i, angle: float, aspect := 16.0 / 9.0, sequence := 0) -> void:
	if not server or _generation != round_id or game.state != DemoMatch.State.PLAYING:
		return
	var i := peers.find(multiplayer.get_remote_sender_id())
	if i < 0 or not move.is_finite() or not aim.is_finite() or not is_finite(angle) or not is_finite(aspect):
		return
	var cmd := commands[i]
	var actor := game.combat.pawns[i]
	actor.view_aspect = clampf(aspect, 0.45, 3.6)
	cmd.seq = clampi(sequence,0,2147483647)
	_last_seen[peers[i]] = Time.get_ticks_msec()
	cmd.move = move.limit_length()
	cmd.aim = aim.clamp(Vector2(-5000, -5000), Vector2(24000, 13000))
	# A delayed trigger edge must not migrate to a new weapon in a later packet.
	var pending := int(cmd.get("flags", 0)) & EDGES & ~RELOAD
	if equip in [0,1,2,3,4,5,6] or (flags & (PREVIOUS | CANCEL | DISABLED)) != 0:
		pending &= ~TRIGGER
	cmd.flags = flags | pending
	cmd.time = Time.get_ticks_msec()
	cmd.angle = fposmod(angle, PI)
	# Several reliable input packets can arrive before a physics tick.
	if equip in [0,1,2,3,4,5,6] or flags & RELOAD:
		if not cmd.has("equipment"):
			cmd.equipment = []
		if cmd.equipment.size() < 8:
			cmd.equipment.append(Vector2i(equip if equip in [0,1,2,3,4,5,6] else -1, int((flags & RELOAD) != 0)))
	if selected >= 0 and selected < 5: cmd.selected = selected
	if drop.x >= 0 and drop.x < 5: cmd.drop = drop


func _drive(pawn: DemoPawn, i: int, delta: float) -> void:
	if not game.human_slots.has(i):
		var start := Time.get_ticks_usec()
		game._tick_bot(posmod(i-1,10),delta)
		_bot_usec += Time.get_ticks_usec()-start
		return
	var cmd := commands[i]
	_acks[i] = int(cmd.get("seq",_acks[i]))
	if not game._tick_life(pawn, delta):
		cmd.clear()
		return
	if cmd.is_empty() or Time.get_ticks_msec() - int(cmd.time) > 450 or int(cmd.flags) & DISABLED:
		pawn.set_controls_enabled(false)
		game._tick_pawn(pawn, Vector2.ZERO, pawn.global_position + pawn.visual.transform.y, false, false, null, delta)
		cmd.clear()
		return
	if not pawn._controls_enabled:
		pawn.set_controls_enabled(true)
	var flags := int(cmd.flags)
	cmd.flags = flags & ~EDGES
	if cmd.has("equipment"):
		for edge: Vector2i in cmd.equipment:
			pawn.handle_equipment_input(edge.x, edge.y == 1)
		cmd.erase("equipment")
	if flags & SWAP: pawn.swap_guns()
	if flags & PREVIOUS: pawn.equip_previous()
	if cmd.has("selected"):
		pawn.select_stack(cmd.selected)
		cmd.erase("selected")
	if cmd.has("drop"):
		pawn.drop_stack(cmd.drop.x, cmd.drop.y == 1, game)
		cmd.erase("drop")
	if flags & RELEASE_FLAG: game.drop_carried_flag(pawn)
	if flags & REWARD: game.claim_reward_for(pawn)
	pawn.ice_angle = cmd.angle
	var loot := game.nearby_drop(pawn) if flags & TAKE else null
	game._tick_pawn(pawn, cmd.move, cmd.aim, flags & USE != 0, flags & TAKE != 0, loot, delta)
	if flags & CANCEL:
		pawn.cancel_throw()
		pawn.cancel_cast()
		if pawn.equipped_gun != null:
			pawn.equipped_gun.cancel_trigger()
		return
	if (flags & FIRE) == 0:
		pawn._fire_blocked_until_release = false
	if not pawn._fire_blocked_until_release:
		pawn.attack(cmd.aim, flags & TRIGGER != 0, flags & FIRE != 0, game.combat)


func _broadcast_event(event: Dictionary) -> void:
	var data := event.duplicate()
	if data.has("item"):
		data.item = snapshot.item_id(data.item)
	for id in peers:
		if _can_send(id): report.rpc_id(id, _generation, data)


@rpc("authority", "call_remote", "reliable")
func report(round_id: int, event: Dictionary) -> void:
	if _probe or round_id != _generation:
		return
	event.local = event.get("actor_slot",-1) == seat and not bool(event.get("self", false))
	if event.has("victim"):
		event.local_victim = event.get("victim_slot",-1) == seat
	if event.has("item"):
		event.item = snapshot.item(event.item)
	game.match_event.emit(event)


@rpc("authority", "call_remote", "reliable")
func receive(round_id: int, serial: int, waiting: bool, state: Array) -> void:
	if round_id != _generation or serial <= _serial:
		return
	_serial = serial
	if _probe:
		_probe_frame(state,serial)
		return
	_status.visible = waiting
	game.get_node("HUD").network_waiting = waiting
	if not waiting and DisplayServer.get_name() != "headless":
		_prepare_glide(state[9])
	var displayed := _prediction.restore(game.player)
	snapshot.apply(state)
	_prediction.reconcile(game.player,_received_ack,displayed,game.state == DemoMatch.State.PLAYING)
	if _capture_preview and game.state == DemoMatch.State.PLAYING and game.time_left < game.match_seconds - 1:
		_capture_preview = false
		_capture.call_deferred()


# Smooth only remote art between 30 Hz snapshots. Authoritative positions,
# aim, camera, the local player and physics never depend on interpolation.
func _prepare_glide(rows: Array) -> void:
	_glide_age = 0.0
	_glide.clear()
	for i in rows.size():
		var unit := game.combat.pawns[i]
		if unit == game.player:
			continue
		var row: Array = rows[i]
		var offset := Vector2.ZERO
		if unit.alive and row[4] and unit.life_serial == row[23] and not unit.is_stealthed() and (row[25] <= 0.0 or (row.size() > 38 and row[38])) and unit.shot_serial == row[29]:
			offset = -unit.to_local(row[0]) + unit.visual.position
			if offset.length() > unit.move_speed * SAMPLE_INTERVAL * 3.0:
				offset = Vector2.ZERO
		unit.visual.position = offset
		unit.get_node("FootShadow").position = offset
		if not offset.is_zero_approx():
			_glide[unit] = offset


func _process(delta: float) -> void:
	if _glide.is_empty():
		return
	_glide_age += delta
	var weight := maxf(0.0, 1.0 - _glide_age / SAMPLE_INTERVAL)
	for unit: DemoPawn in _glide:
		var offset: Vector2 = _glide[unit] * weight
		unit.visual.position = offset
		unit.get_node("FootShadow").position = offset
	if weight == 0.0:
		_glide.clear()


func _capture() -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image != null:
		image.save_png("user://outpost-seat-%d.png" % seat)
		print("VIEW ", ProjectSettings.globalize_path("user://outpost-seat-%d.png" % seat))


func _exit_tree() -> void:
	connection.close()


# The coordinator is the only writer. The manifest never enters a Web export.
var manifest := ""
var entry_token := ""
var endpoint := ""
var managed := false
var participants := {}
var roster := {}
var _waiting_auth := {}
var _used := {}
var _poll_in := 0.0
var _probe := false
var _sent_result := false
var _meter := PackedFloat32Array()
var _bytes := 0
var _tick_begin := 0
var _bot_usec := 0
var _snapshot_usec := 0
var _packet_usec := 0

func _manifest() -> Dictionary:
	var file := FileAccess.open(manifest, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}


func _room_tick(delta: float) -> void:
	if not _closing and game.state == DemoMatch.State.PLAYING and (game.time_left <= 60 or maxi(game.scores[0],game.scores[1]) >= 4):
		_closing = true
		print("CLOSING")
	if game.state == DemoMatch.State.RESULTS and not _sent_result:
		_sent_result = true
		print("RESULT ",JSON.stringify({"rows":game.result_rows(),"owners":participants,"scores":game.scores,"elapsed":roundi(game.match_seconds-game.time_left)}))
	_poll_in -= delta
	if _poll_in > 0 or _sent_result: return
	_poll_in = 0.2
	for peer in _last_seen.keys():
		if Time.get_ticks_msec()-_last_seen[peer] > 20000:
			_last_seen.erase(peer)
			connection.disconnect_peer(peer)
	for peer in _waiting_auth.keys():
		if Time.get_ticks_msec() > _waiting_auth[peer]:
			_waiting_auth.erase(peer)
			connection.disconnect_peer(peer)
	var data := _manifest()
	if data.is_empty(): return
	for i in participants.keys():
		var reservation: Dictionary = data.seats[i]
		if reservation.get("id","") != participants[i]:
			_vacate(i)
	if game.state == DemoMatch.State.COUNTDOWN:
		var counts := [0,0]
		for i in peers.size():
			if peers[i]: counts[game.combat.pawns[i].team_id] += 1
		var enough: bool = counts.min() >= int(data.minimum)
		if not enough: game.countdown = game.countdown_seconds
		game.set_physics_process(enough)
	elif not roster.has(-1):
		roster[-1] = true
		print("PLAYING")


func _vacate(i: int) -> void:
	var p := game.combat.pawns[i]
	if peers[i]:
		connection.disconnect_peer(peers[i])
		peers[i] = 0
	print("DEPART ", JSON.stringify([participants[i],game.result_rows()[i]]))
	participants.erase(i)
	game.human_slots.erase(i)
	_replace(i,game.fresh_tag())
	_publish_roster()


func _replace(i: int, tag: String) -> void:
	var pawn := game.combat.pawns[i]
	commands[i].clear()
	game._reset_capture(pawn.team_id,pawn)
	game.drop_carried_flag(pawn,true)
	if game._last_scorer == pawn:
		game._last_scorer = null
		game._capture_chain = 0
	if game.state == DemoMatch.State.PLAYING and pawn.alive:
		pawn.release_loadout(game)
	pawn.callsign = tag
	pawn.kills = 0
	pawn.deaths = 0
	pawn.captures = 0
	pawn.set_controls_enabled(true)
	game.bot_brains[posmod(i-1,10)] = DemoBot.new()
	if game.state == DemoMatch.State.PLAYING:
		game._spawn(pawn,5.0)


func _publish_roster() -> void:
	var names := PackedStringArray()
	for actor in game.combat.pawns:
		names.append(actor.callsign)
	for id in peers:
		if _can_send(id): names_changed.rpc_id(id,names)


@rpc("authority","call_remote","reliable")
func names_changed(names: PackedStringArray) -> void:
	if _probe:
		print("ROSTER ", JSON.stringify(names))
		return
	if game == null: return
	var layer = game.get_node("HUD")
	for i in names.size():
		var unit := game.combat.pawns[i]
		unit.callsign = names[i]
		if layer.allies.has(unit):
			layer.allies[unit].text = names[i]


@rpc("any_peer","call_remote","reliable")
func identify(token: String) -> void:
	var peer := multiplayer.get_remote_sender_id()
	if not server or not managed or not _waiting_auth.has(peer): return
	_waiting_auth.erase(peer)
	var data := _manifest()
	if not _finished and token.length()==36 and not _used.has(token):
		for i in data.get("seats",[]).size():
			var row: Dictionary = data.seats[i]
			if row.get("ticket","") != token: continue
			_used[token] = true
			if participants.has(i) and participants[i] != row.id: _vacate(i)
			if peers[i]: connection.disconnect_peer(peers[i])
			if not participants.has(i):
				_replace(i, row.name)
				participants[i] = row.id
				game.human_slots[i] = true
			commands[i].clear()
			_assign(peer,i)
			print("CONNECTED ",row.id)
			return
	connection.disconnect_peer(peer)


var _received_ack := 0

@rpc("any_peer","call_remote","reliable")
func ping_server(sent: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if server and peers.has(id) and _can_send(id):
		_last_seen[id] = Time.get_ticks_msec()
		pong.rpc_id(id,sent)

@rpc("authority","call_remote","reliable")
func pong(sent: int) -> void:
	var now := Time.get_ticks_msec()
	_latency_ms = now-sent
	if not _probe and OS.has_feature("web") and now-_last_telemetry >= 4000:
		_last_telemetry = now
		var page = JavaScriptBridge.get_interface("window").OutpostPage
		if page != null:
			page.network(_latency_ms,_frame_gap_ms,roundi(_prediction.last_error))
		_frame_gap_ms = 0

@rpc("authority","call_remote","reliable")
func frame(round_id: int, serial: int, waiting: bool, size: int, payload: PackedByteArray, ack := 0) -> void:
	_received_ack = ack
	var now := Time.get_ticks_msec()
	if not waiting: _frame_gap_ms = maxi(_frame_gap_ms,now-_last_frame_ms)
	_last_frame_ms = now
	if size <= 0 or size > 8388608: return
	var state: Variant = bytes_to_var(payload.decompress(size,FileAccess.COMPRESSION_FASTLZ))
	if state is Array:
		receive(round_id,serial,waiting,state)


func _probe_frame(state: Array, serial: int) -> void:
	if serial % 120 == 1: print("SAMPLE ",serial," ",seat," ",state[0]," ",state[9][seat][0])
	if state[0] != DemoMatch.State.PLAYING: return
	var v := Vector2.RIGHT.rotated(float(serial)/45.0 + seat)
	var move := Vector2(1 if state[9][seat][0].x < 10000 else -1, v.y)
	var flags := FIRE|TRIGGER if serial%5==0 else (RELOAD if serial%90==1 else 0)
	submit.rpc_id(1,_generation,move,state[9][seat][0]+v*450,flags,-1,-1,Vector2i(-1,0),0.0,1.778)

func _measure_tick(start: int) -> void:
	if start <= 0: return
	_meter.append((Time.get_ticks_usec()-start)/1000.0)
	if _meter.size() == 600:
		_meter.sort()
		print("METRICS ",JSON.stringify([_meter[299],_meter[569],_meter[593],_bytes,OS.get_static_memory_usage(),Time.get_ticks_msec(),_meter.bsearch(16.667),_queued_peak,_bot_usec,_snapshot_usec,_packet_usec]))
		_bot_usec = 0
		_snapshot_usec = 0
		_packet_usec = 0
		_queued_peak = 0
		_meter.clear()
		_bytes = 0
