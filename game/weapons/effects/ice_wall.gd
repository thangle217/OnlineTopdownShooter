extends StaticBody2D
## Same layer as permanent cover. Movement and shots both stop here. Do not scale the physical shape for the FX.
var _size: Vector2
var _elapsed := 0.0
var _duration: float


func setup(spell: SpellCardDefinition) -> void:
	collision_layer = 1
	collision_mask = 0
	z_index = 4
	_size = spell.half_extents() * 2.0
	_duration = spell.wall_duration
	var shape := RectangleShape2D.new()
	shape.size = _size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)
	add_to_group(&"ice_walls")
	if DisplayServer.get_name() != "headless":
		_chime.call_deferred()


func seconds_left() -> float:
	return maxf(0.0, _duration - _elapsed)


func overlaps_circle(point: Vector2, radius: float) -> bool:
	return (to_local(point).abs() - _size * 0.5).max(Vector2.ZERO).length() <= radius


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	if _elapsed < 0.65 or seconds_left() < 0.55 or Engine.get_physics_frames() % 4 == 0:
		queue_redraw()


# Freeze from the middle. The footprint stays solid and readable for the entire cast.
func _draw() -> void:
	var h := _size.y
	var count := clampi(roundi(_size.x / h * 1.23), 3, 21)
	var w := _size.x / count
	var end := 1.0 - smoothstep(0.0,0.53,seconds_left())
	var rim := minf(w,h)*.045
	draw_set_transform(-_size*.5)
	draw_rect(Rect2(Vector2.ZERO,_size),Color("#0c3151"))
	draw_rect(Rect2(Vector2.ZERO,_size),Color("#a3f9ff"),false,rim)
	# Shared seam endpoints keep the slabs aligned at any rotation.
	var a := Vector2(rim, rim)
	var d := Vector2(rim, h-rim)
	for i in count:
		var u := (i+.5)/count
		var shift := w * sin(i*4.35+1.8)*.135
		var b := Vector2(w*(i+1)+shift,rim)
		var c := Vector2(w*(i+1)-shift,h-rim)
		if i==count-1:
			b.x = _size.x-rim
			c.x = b.x
		var birth := _elapsed-absf(u-.5)*.32
		var rise := smoothstep(0,.21,birth)
		var pulse := sin(rise*PI)
		var mid := (a+b+c+d)*.25
		var center := mid + Vector2(w*.12*sin(7.8*i), h*(.07*cos(2.7*i)-.085))
		var inset := .22+.40*(1.-rise)+end*.08
		var aa := a.lerp(center,inset)
		var bb := b.lerp(center,inset+.03)
		var cc := c.lerp(center,inset+.22)
		var dd := d.lerp(center,inset+.22)
		var top := aa.lerp(bb,.42+.16*sin(i))
		var bottom := dd.lerp(cc,.49+.17*cos(i*5.))
		var dark := Color("#154b97").lerp(Color("#2999cd"),rise*.5)
		var pale := Color("#e0ffff")
		var ice := Color("#44b5e9").lerp(Color("#71ecf7"),.43+.42*cos(i*3.5))
		draw_polygon([a,b,bb,aa],[pale,pale,ice,ice])
		draw_polygon([a,aa,dd,d],[ice,pale,ice,dark])
		draw_polygon([c,cc,bb,b],[Color("#153777"),ice,pale,dark])
		draw_polygon([d,dd,cc,c],[Color("#081d52"),dark,ice,Color("#082860")])
		draw_colored_polygon([dd,dd.lerp(d,.84),bottom.lerp(c,.3),bottom],Color("#508edf99"))
		draw_polygon([aa,top,center,dd],[pale,ice,Color("#3f88d7"),ice])
		draw_polygon([top,bb,cc,center],[pale,Color("#99faff"),ice,pale])
		draw_polygon([dd,center,cc],[Color("#3271c9"),pale,ice])
		draw_polyline([dd,aa,bb],pale,rim*.86,true)
		draw_polyline([dd,cc],Color("#a6fbff"),rim*.72,true)
		if pulse>0:
			draw_colored_polygon([a,b,c,d],Color(pale,pulse*.82))
		var crack := cc.lerp(bb,.4)
		var fork := center.lerp(crack,.52)
		draw_polyline([crack,fork,fork.lerp(cc,.28),center],Color(pale,.5+.5*end),rim*.48,true)
		if end>0:
			draw_polyline([center,top.lerp(aa,.5),a],Color(pale,end),rim*.68,true)
			draw_polyline([fork,bottom.lerp(fork,.25),dd],Color(pale,end),rim*.6,true)
		var shine := pow(maxf(0.,cos(_elapsed*3.-u*5.)),7)
		var gem := top.lerp(dd,.25)
		for axis in [Vector2.UP,Vector2.RIGHT]:
			draw_line(gem-axis*rim*3.,gem+axis*rim*3.,Color(Color.WHITE,shine),rim*.8)
		draw_polyline([d,a,b,c,d],Color("#124d92"),rim*.55,true)
		if birth>0 and birth<.46 or end>0:
			var phase := end if end>0 else birth/.46
			for s: int in [-1,1]:
				var offset := Vector2(sin(i*4.2+s)*w*.43,s*h*(.28+.53*phase))
				var peak := mid+offset
				var v := offset.normalized()*sin(PI*phase)*h*.145
				if v.length()>0.1:
					draw_polygon([peak+v,peak+v.orthogonal()*.4,peak-v,peak-v.orthogonal()*.4],[pale,ice,dark,pale])
		a=b
		d=c
	draw_set_transform(Vector2.ZERO)

# One short cached sample shared by all ice casts.
static var _sample: AudioStreamWAV

func _chime() -> void:
	if _sample == null:
		_sample = AudioStreamWAV.new()
		_sample.format = AudioStreamWAV.FORMAT_16_BITS
		_sample.mix_rate = 22050
		var data := PackedByteArray()
		data.resize(22050)
		for i in 11025:
			var t := i/22050.0
			var wave := 0.0
			for k in 4:
				var dt := maxf(0.,t-.044*k)
				wave += sin(TAU*(870.+k*263.)*dt)*exp(-16.*dt)*minf(dt*480.,1.)
			data.encode_s16(2*i,roundi(wave*3550.))
		_sample.data = data
	var audio := AudioStreamPlayer2D.new()
	audio.stream = _sample
	audio.bus = "OutpostFX"
	audio.max_distance = 1800.
	add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()
