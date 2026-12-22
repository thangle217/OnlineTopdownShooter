extends SceneTree

const MATCH := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const BLAST := preload("res://game/weapons/shared/explosion_card_t1.tres")
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)


func run() -> void:
	var game := MATCH.instantiate() as DemoMatch
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.start_round()
	var pawn := game.player
	var combat := game.combat
	var hud := game.get_node("HUD")
	var preview := hud.get_node("SpellPreview")
	var card := BLAST.duplicate() as SpellCardDefinition
	pawn.cards.add(card, 2)
	pawn.equip(3)
	pawn.spawn_protection = 5
	await physics_frame
	await physics_frame
	check(preview.visible, "equipping a card shows the preview")
	var target := pawn.global_position + Vector2.DOWN * card.cast_range
	preview.update_aim(pawn, combat, target + Vector2.DOWN)
	check(preview.status == SpellCardDefinition.Aim.TOO_FAR, "invalid preview beyond the cast boundary")
	pawn.attack(target + Vector2.DOWN, true, false, combat)
	check(pawn._spell == null and pawn.spawn_protection == 5 and pawn.cards.total() == 2, "range rejection costs nothing")
	var wall := StaticBody2D.new()
	var collider := CollisionShape2D.new()
	collider.shape = RectangleShape2D.new()
	wall.add_child(collider)
	game.add_child(wall)
	wall.global_position = pawn.global_position + Vector2.LEFT * 60
	await physics_frame
	var blocked := pawn.global_position + Vector2.LEFT * 120
	preview.update_aim(pawn, combat, blocked)
	check(preview.status == SpellCardDefinition.Aim.BLOCKED, "wall warning")
	pawn.attack(blocked, true, false, combat)
	check(pawn._spell == null and pawn.cards.total() == 2, "wall rejection")
	card.hitbox_scale = 1.25
	preview.update_aim(pawn, combat, target)
	check(preview.status == SpellCardDefinition.Aim.READY, "cast range includes the boundary")
	pawn.attack(target, true, false, combat)
	check(pawn._spell == card and pawn._spell_target == target, "click locks the preview point")
	check(pawn._telegraph != null and pawn._telegraph.extents.x == card.effective_radius(), "windup and gameplay radius match")
	pawn.equip(1)
	check(pawn._spell == null and pawn.cards.total() == 2, "switch cancels the cast")
	await physics_frame
	check(not preview.visible, "hidden when switching")
	pawn.equip(3)
	card.footprint = SpellCardDefinition.Footprint.RECTANGLE
	card.rectangle_size = Vector2(240, 80)
	check(card.covers(Vector2(150, 50), 0) and not card.covers(Vector2(0, 51), 0), "rectangle uses scaled half-extents")
	pawn.attack(target, true, false, combat)
	check(pawn._telegraph.rectangular and pawn._telegraph.extents == Vector2(150, 50), "rectangle warning")
	pawn.tick(card.cast_time + 0.01, combat)
	check(pawn.cards.total() == 1, "one card consumed on success")
	pawn.tick(card.cooldown + 0.01, combat)
	var heal := SpellCardDefinition.new()
	heal.effect = SpellCardDefinition.Effect.SELF_HEAL
	pawn.cards.add(heal, 2)
	pawn.select_stack(1)
	pawn.health = pawn.max_health - 10.0
	var far := target * 10.0
	preview.update_aim(pawn, combat, far)
	check(preview.status == SpellCardDefinition.Aim.READY and heal.hint() == "Hồi 40 HP", "self cast ignores cursor range")
	pawn.attack(far, true, false, combat)
	check(pawn._telegraph == null, "no blast for a self cast")
	pawn.tick(heal.cast_time + 0.01, combat)
	check(pawn.health == pawn.max_health and pawn.cards.count_at(1) == 1, "healing capped and paid once")
	pawn.tick(heal.cooldown + 0.01, combat)
	pawn.attack(far, true, false, combat)
	check(pawn._spell == null and pawn.cards.count_at(1) == 1, "full HP does not waste a card")
	hud.wheel.open(pawn.cards)
	await physics_frame
	await physics_frame
	check(not preview.visible, "wheel suppresses cast UI")
	game.queue_free()
	await process_frame
	print("Spell preview failures: ", failures)
	quit(int(failures > 0))
