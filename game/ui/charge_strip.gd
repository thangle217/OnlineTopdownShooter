extends Control
const COLORS := [Color("#657387"),Color("#c4efff"),Color("#5edaff"),Color("#c98bff"),Color("#ffb53b"),Color("#ff4852")]
const FONT := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Bold.ttf")
const Keys := preload("res://game/ui/bindings.gd")
var _mat := ShaderMaterial.new()
var cells := 0.0
var target := 0
var _from := 0.0
var _duration := 0.0
var _elapsed := 0.0
var _clock := 0.0
var draining := false
var reduce_motion := false:
	set(value):
		if reduce_motion == value:
			return
		reduce_motion = value
		if is_node_ready():
			_refresh()
var _flash := 0.0
var _life := -1

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var strip := ColorRect.new()
	strip.mouse_filter = MOUSE_FILTER_IGNORE
	strip.size = Vector2(256,32)
	strip.position = Vector2(-128,-16)
	_mat.shader = preload("res://game/ui/charge_strip.gdshader")
	strip.material = _mat
	add_child(strip)
	_refresh()

func observe(pawn: DemoPawn) -> void:
	if _life != pawn.life_serial or (not pawn.alive and (target>0 or draining or cells>0)):
		_life = pawn.life_serial
		draining = false
		_duration = 0.0
		cells = 0
		target = 0
		_flash = 0.0
		_clock = 0
		_refresh()
	if target != pawn.reward_charge:
		target = pawn.reward_charge
		if not draining:
			_begin(0.24)

func spend() -> void:
	target = 0
	cells = 5
	draining = true
	_begin(0.72)

func _begin(seconds: float) -> void:
	_from = cells
	_duration = seconds
	_elapsed = 0
	_flash = 0
	_refresh()

func _process(delta: float) -> void:
	if get_tree().paused or not visible:
		return
	if _duration == 0 and _flash <= 0 and (cells < 4 or reduce_motion):
		return
	_clock = fmod(_clock + delta, 1000.0)
	_flash = maxf(0,_flash - delta * 6)
	if _duration > 0:
		_elapsed += delta
		cells = lerpf(_from,0.0 if draining else float(target),smoothstep(0.0,_duration,_elapsed))
		if _elapsed >= _duration:
			_duration = 0
			if draining:
				draining = false
				if target > 0:
					_begin(0.24)
			elif not reduce_motion:
				_flash = 0.8
	_refresh()

func _refresh() -> void:
	_mat.set_shader_parameter("cells",cells)
	_mat.set_shader_parameter("tone",COLORS[target])
	_mat.set_shader_parameter("clock",0.0 if reduce_motion else _clock)
	_mat.set_shader_parameter("heat",clampf(cells - 3,0,2)*0.5)
	_mat.set_shader_parameter("flash",0.0 if reduce_motion else _flash)
	queue_redraw()

func _draw() -> void:
	if target < 5 or cells < 4.999 or draining:
		return
	var phase := 0.0 if reduce_motion else _clock
	var pulse := 0.8 + 0.2*cos(phase*6)
	var letter := Keys.label("claim_reward")
	var at := Vector2(122,6)
	for i in 13:
		var progress := fmod(phase*1.4 + i*0.61,1.)
		var dot := Vector2(130+sin(i*3.+progress*2.)*9,9-18*progress)
		draw_rect(Rect2(dot.round(), Vector2(2,3)),Color(1,0.34,0.03,(1-progress)*pulse))
	draw_string_outline(FONT,at,letter,HORIZONTAL_ALIGNMENT_LEFT,-1,17,8,Color(1,0.12,0.03,0.32*pulse))
	draw_string_outline(FONT,at,letter,HORIZONTAL_ALIGNMENT_LEFT,-1,17,3,Color(1,0.49,0.02,pulse))
	draw_string(FONT,at,letter,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color(1,1,.83,pulse))
