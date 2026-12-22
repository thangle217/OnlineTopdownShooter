extends SceneTree

const PAWN := preload("res://game/player/demo_pawn.tscn")
const GUN_FOLDERS := {
	"pistols": GunDefinition.GunType.PISTOL,
	"rifles": GunDefinition.GunType.RIFLE,
	"smgs": GunDefinition.GunType.SMG,
	"snipers": GunDefinition.GunType.SNIPER,
}

var failures := 0
var guns_checked := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var world := Node2D.new()
	root.add_child(world)
	await physics_frame

	for folder: String in GUN_FOLDERS:
		var directory := "res://game/weapons/" + folder
		for file in DirAccess.get_files_at(directory):
			if file.get_extension() != "tres":
				continue
			var definition := load(directory.path_join(file)) as GunDefinition
			if definition == null:
				continue
			guns_checked += 1
			_check(definition.gun_type == GUN_FOLDERS[folder], "%s: selects the correct hold pose" % file)
			_check_muzzle_art(definition)
			for team in DemoPawn.DEFAULT_POSES.size():
				_check_equipped_gun(world, definition, team)

	_check(guns_checked > 0, "found gun definitions")
	print("Checked %d gun definitions on both teams. Failures: %d" % [guns_checked, failures])
	quit(0 if failures == 0 else 1)


func _check_muzzle_art(definition: GunDefinition) -> void:
	if definition.held_texture == null:
		_check(false, "%s: held sprite exists" % definition.display_name)
		return
	var art := definition.held_texture.get_image()
	var bounds := art.get_used_rect()
	var muzzle := definition.muzzle_in_texture
	var column := floori(muzzle.x)
	var row := bounds.end.y - 1
	var tip_matches := (
		bounds.has_point(Vector2i(column, row))
		and art.get_pixel(column, row).a > 0.0
		and absf(muzzle.y - bounds.end.y) <= 1.0
	)
	_check(tip_matches, "%s: muzzle at the visible end of the barrel" % definition.display_name)


func _check_equipped_gun(world: Node2D, definition: GunDefinition, team: int) -> void:
	var pawn := PAWN.instantiate() as DemoPawn
	pawn.team_id = team
	pawn.poses = DemoPawn.DEFAULT_POSES[team]
	pawn.scale = Vector2(4, 4)
	world.add_child(pawn)
	pawn.spawn_at(Vector2(640, 450), definition, 0.0)

	var pose := pawn.poses.for_gun(definition.gun_type)
	var gun := pawn.equipped_gun
	var label := "%s, team %d" % [definition.display_name, team]
	_check(pawn.body.texture == pose.body, label + ": uses the team's body art")
	var expected_shots := 2 if definition.projectile_pattern == GunDefinition.ProjectilePattern.DOUBLE_HELIX else 1

	for direction in [Vector2.DOWN, Vector2(-1, -2).normalized()]:
		pawn.aim_at(pawn.global_position + direction * 400.0)
		var tip := gun.held_art.to_global(definition.muzzle_in_texture)
		_check(gun.muzzle.global_position.is_equal_approx(tip), label + ": marker follows the rotated barrel")
		var child_count := world.get_child_count()
		gun.shot_timer.stop()
		if definition.beam is SustainedBeamDefinition:
			gun.handle_trigger(pawn, true, true)
			var charge := gun.get_child(-1) as SustainedBeam
			_check(charge != null and not charge.is_firing and charge.global_position.is_equal_approx(tip), label + ": charge starts at the rotated barrel")
			gun.cancel_trigger()
			continue
		if definition.charge_shot != null:
			gun.handle_trigger(pawn, true, true)
			_check(gun.is_charging() and world.get_child_count() == child_count, label + ": preview charges without spawning a shot")
			gun.cancel_charge()
			continue
		var fired := gun.try_fire(pawn)
		var spawned := world.get_child_count() - child_count
		if definition.beam != null:
			var beam := world.get_child(child_count) as BeamFlash if spawned == 1 else null
			_check(fired and beam != null and beam.global_position.is_equal_approx(tip), label + ": beam starts at the rotated barrel")
			if beam != null:
				beam.queue_free()
			continue
		_check(fired and spawned == expected_shots, label + ": spawns the expected number of projectiles")
		for index in spawned:
			var shot := world.get_child(child_count + index) as Projectile
			_check(shot != null and shot.global_position.is_equal_approx(tip), label + ": projectile starts at the rotated barrel")
			world.get_child(child_count + index).queue_free()
		gun.holster()
		gun.show()
	pawn.collision_layer = 0
	pawn.queue_free()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
