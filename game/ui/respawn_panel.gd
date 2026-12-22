extends RefCounted
const TIPS := [
	"Đứng yên trong vòng tròn của đội mình để nộp cờ.",
	"Bạn vẫn có thể ghi điểm khi cờ nhà bị lấy.",
	"Cờ rơi nằm lại trên sân cho đến khi có người nhặt.",
	"Cầm cờ nhà giúp bạn chạy nhanh hơn.",
	"Khói che người, nhưng không giấu được dấu cờ.",
	"Hãy để ý hướng cờ trên bản đồ nhỏ.",
	"Nếu cầu bị chặn, hãy thử đường qua đảo giữa.",
	"Bạn có thể bắn trong lúc nộp cờ.",
	"Căn cứ nhà giúp bạn chịu ít sát thương hơn.",
	"Đừng quên nạp đạn trước khi quay lại giao tranh.",
	"Xoay tường băng để chắn vừa một lối đi.",
	"Tường băng có thể che đạn cho cả đội.",
	"Thử ném lựu đạn nảy vào tường ở góc khuất.",
	"Giữ lựu đạn quá lâu sẽ khiến nó nổ trên tay.",
	"Kéo vật phẩm ra khỏi vòng chọn để thả cho đồng đội.",
	"Giữ Shift khi kéo để thả một món trong chồng.",
	"Bắn súng sẽ làm lộ vị trí trong chốc lát.",
	"Thu thập đủ năm nấc để nhận một món đồ mạnh.",
	"Hãy chọn đường về trước khi nhặt cờ địch.",
	"Nếu hai ô súng đã đầy, hãy chọn ô muốn đổi."
]
var gauge := ProgressBar.new()
var tip := Label.new()
var last_life := -1
var last_tip := -1
var rng := RandomNumberGenerator.new()

func setup(panel: PanelContainer) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#071625ec")
	style.border_color = Color("#64dfff")
	style.border_width_top = 2
	style.set_corner_radius_all(9)
	style.set_content_margin_all(18)
	style.shadow_size = 12
	style.shadow_color = Color("#030a1555")
	panel.add_theme_stylebox_override("panel",style)
	var rows := panel.get_node("Rows") as VBoxContainer
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.get_node("Title").text = "TRỞ LẠI TRẬN ĐẤU SAU"
	rows.get_node("Title").add_theme_color_override("font_color",Color("#9fdfff"))
	rows.get_node("Title").add_theme_font_size_override("font_size",13)
	rows.get_node("Spectate").hide()
	rows.get_node("Time/RightRule").color = Color("#54dcff")
	gauge.custom_minimum_size.y = 4
	gauge.show_percentage = false
	gauge.max_value = 1
	gauge.step = 0.001
	rows.add_child(gauge)
	var subtitle := Label.new()
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.text = "MẸO NHỎ"
	subtitle.add_theme_color_override("font_color",Color("#ffda8b"))
	subtitle.add_theme_font_size_override("font_size",12)
	rows.add_child(subtitle)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size",14)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(448,38)
	rows.add_child(tip)

func update(pawn: DemoPawn, duration: float) -> void:
	gauge.value = 1.0 - pawn.respawn_remaining/maxf(.01,duration)
	if last_life != pawn.life_serial:
		last_life = pawn.life_serial
		last_tip = (last_tip + rng.randi_range(1,TIPS.size()-1)) % TIPS.size()
		tip.text = TIPS[last_tip]
