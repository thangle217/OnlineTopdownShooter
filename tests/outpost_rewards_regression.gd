extends SceneTree
const MATCH := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const Keys := preload("res://game/ui/bindings.gd")
var failures := 0
var checked := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		print("FAIL ",label)
		failures += 1

func key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	return ev

func run() -> void:
	var game := MATCH.instantiate() as DemoMatch
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.start_round()
	await process_frame
	var layer := game.get_node("HUD")
	var hud := layer.get_node("MatchHUD") as MatchHud
	var p := game.player
	var ally := game.bots[5]
	var foe := game.bots[0]
	check(layer.allies.size()==2 and ally in layer.allies and not foe in layer.allies,"names on both allies only")
	check(ally.callsign=="Bot xanh 1" and game.bots[6].callsign=="Bot xanh 2","number by team")
	p.position = Vector2(4700,2500)
	ally.position = p.position+Vector2(180,0)
	foe.position = p.position+Vector2(450,0)
	check(not HitDamage.apply(ally,HitDamage.origin(p,&"gun"),800,ally.position),"no friendly damage")
	var old_shot := HitDamage.origin(p,&"gun")
	p.kills = 10
	for i in 5:
		if i>0:
			foe.spawn_at(foe.position,game.respawn_guns[0],0.)
		HitDamage.apply(foe,old_shot,900,foe.position)
		await process_frame
	check(p.kills==15 and p.reward_charge==5 and p.kill_streak==5,"life, total and charge")
	check(hud.reports.medal.main=="PENTA KILL" and hud.reports.medal.sub.begins_with("GODLIKE"),"badge totals")
	check(hud.reports.entries.filter(func(e):return e.tier>0).size()==2,"dual milestones")
	game.wheel_open = true
	check(not game.claim_reward() and p.reward_charge==5,"wheel blocks E")
	game.wheel_open = false
	var point := p.position
	p.position = Vector2(-1000,-1000)
	check(not game.claim_reward() and p.reward_charge==5,"no valid ground keeps energy")
	p.position = point
	var before := game.world_drops.get_child_count()
	Input.action_press("claim_reward")
	game._tick_player(.016)
	Input.action_release("claim_reward")
	check(game.world_drops.get_child_count()==before+1 and p.reward_charge==0,"E produces exactly one")
	var drop := game.world_drops.get_child(-1) as ItemDrop
	check(drop.has_meta("streak_reward") and drop.quantity==1 and drop.definition.drop_rank in [4,5],"rank 4 or 5 from catalog")
	check(not game.claim_reward() and p.kill_streak==5,"no double claim, chain survives")
	hud.strip._process(.34)
	check(hud.strip.cells>0 and hud.strip.cells<5 and hud.strip.draining,"smooth drain")
	foe.spawn_at(foe.position,game.respawn_guns[0],0.)
	HitDamage.apply(foe,old_shot,900,foe.position)
	hud.strip.observe(p)
	hud.strip._process(.5)
	hud.strip._process(.26)
	check(p.reward_charge==1 and is_equal_approx(hud.strip.cells,1.),"new charge after draining")
	foe.spawn_at(foe.position,game.respawn_guns[0],0.)
	HitDamage.apply(p,HitDamage.origin(foe,&"gun"),950,p.position)
	await process_frame
	await process_frame
	check(not p.alive and p.reward_charge==0 and p.kill_streak==0 and p.kills==16,"death clears life counters only")
	var tip := hud.respawn.tip.text
	check(hud.screen==MatchHud.Screen.RESPAWN and tip!="","respawn tip")
	layer._input(key(KEY_TAB))
	layer._input(key(KEY_ESCAPE))
	check(hud.screen==MatchHud.Screen.RESPAWN and hud.respawn.tip.text==tip,"same tip after tab")
	game._tick_life(p,12.)
	await process_frame
	HitDamage.apply(foe,old_shot,900,foe.position)
	check(p.reward_charge==0 and p.kills==17 and p.kill_streak==0,"old projectile counts for total only")
	layer._input(key(KEY_ESCAPE))
	var prefs = layer.preferences
	check(paused and hud.screen==MatchHud.Screen.PAUSE,"pause")
	for page in 5:prefs._select(page)
	prefs._select(3)
	prefs._capture("claim_reward",0)
	prefs.listen(key(KEY_G))
	check(prefs.swap=="drop_flag","detect conflict")
	prefs._accept_swap()
	check(prefs.draft.keys.claim_reward[0]==KEY_G and prefs.draft.keys.drop_flag[0]==KEY_E,"swap actions")
	prefs._capture("claim_reward",1)
	prefs.listen(key(KEY_Q))
	check(prefs.draft.keys.claim_reward[1]==KEY_Q,"secondary shortcut")
	prefs._capture("claim_reward",1)
	prefs.listen(key(KEY_ESCAPE))
	check(prefs.capture=="" and paused,"escape capture without leaving menu")
	prefs.cancel()
	check(prefs.draft.keys==prefs.applied.keys,"cancel restores applied keys")
	layer._input(key(KEY_ESCAPE))
	check(not paused and p._controls_enabled,"resume")
	game.queue_free()
	await process_frame
	print("Rewards & menu: ",checked," checks, failures ",failures)
	quit(1 if failures else 0)
