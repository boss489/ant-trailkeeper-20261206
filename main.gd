extends Control
const Model = preload("res://model.gd")
const FONT = preload("res://assets/GowunDodum-Regular.ttf")
const BG := Color("#151c26")
const PANEL := Color("#24323e")
const PANEL2 := Color("#2e414c")
const CREAM := Color("#f9ead2")
const MUTED := Color("#a9b5ae")
const MINT := Color("#86d7b2")
const GOLD := Color("#f6c77e")
const ROSE := Color("#f08c85")
var model = Model.new()
var screen := "start"
var choice := 0
var unlocked := 0
var best := [0, 0, 0]
var selected := Vector2i(3, 2)
var mobile := false
var vw := 1080.0
var vh := 900.0
var zoom := 1.0
var origin := Vector2.ZERO
var board := Rect2()
var hotspots: Dictionary = {}
var animation := 0.0
var previous_ant_positions: Array = []
var reduce_motion := false
var audio_on := true
var sound: AudioStreamPlayer
var hint := "두 칸을 찍고, 턴을 넘겨보세요."

func _ready() -> void:
	set_process(true)
	set_process_input(true)
	load_progress()
	model.reset(0)
	sound = AudioStreamPlayer.new()
	add_child(sound)
	get_viewport().size_changed.connect(queue_redraw)
	queue_redraw()

func load_progress() -> void:
	var config := ConfigFile.new()
	if config.load("user://ant_progress.cfg") == OK:
		unlocked = clampi(int(config.get_value("game", "unlocked", 0)), 0, 2)
		for i in range(3): best[i] = int(config.get_value("game", "best_%d" % i, 0))

func save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("game", "unlocked", unlocked)
	for i in range(3): config.set_value("game", "best_%d" % i, best[i])
	config.save("user://ant_progress.cfg")

func start_game() -> void:
	model.reset(choice)
	selected = model.guide_cells()[0]
	screen = "playing"
	hint = "연두빛 흔적을 따라가요. 귀환할 때는 본능으로!"
	queue_redraw()

func restart() -> void:
	model.reset(choice)
	screen = "playing"
	hint = "다시 시작! 먼저 먹이 쪽 길목을 골라요."
	queue_redraw()

func turn_forward() -> void:
	if screen != "playing": return
	previous_ant_positions = []
	for ant in model.ants: previous_ant_positions.append(ant["pos"])
	model.step()
	animation = 0.32 if not reduce_motion else 0.0
	if model.last_deliveries > 0:
		hint = "식량 +%d · 둥지로 잘 돌아왔어요!" % model.last_deliveries
		beep(680.0)
	elif model.turn % 3 == 0:
		hint = "잉크 +2 · 새 길목을 보강할 시간이에요."
	else:
		hint = "희미한 흔적은 사라져요. 다음 두 칸을 골라요."
	best[choice] = maxi(best[choice], model.delivered)
	if model.state == "won":
		screen = "won"
		unlocked = maxi(unlocked, mini(2, choice + 1))
		save_progress()
	elif model.state == "lost":
		screen = "lost"
		save_progress()
	queue_redraw()

func paint_selected(p: Vector2i) -> void:
	selected = p
	if model.paint(p):
		hint = "흔적 보강 · 이 턴 남은 선택 %d" % (2 - model.paints)
		beep(400.0)
	else:
		hint = "둥지·먹이·바위에는 칠할 수 없어요." if p == model.nest or model.blocked.has(p) or food_here(p) else "이번 턴 선택/잉크를 확인하세요."
	queue_redraw()

func food_here(p: Vector2i) -> bool:
	for f in model.food:
		if f["pos"] == p: return true
	return false

func _process(delta: float) -> void:
	if animation > 0:
		animation = maxf(0, animation - delta)
		queue_redraw()

func beep(freq: float) -> void:
	if not audio_on: return
	var data := PackedByteArray()
	var rate := 22050
	for i in range(1800):
		var fade := pow(1.0 - float(i) / 1800.0, 2.0)
		var v := int(sin(TAU * freq * float(i) / rate) * fade * 9000)
		data.append(v & 255)
		data.append((v >> 8) & 255)
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = rate
	wave.data = data
	sound.stream = wave
	sound.play()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			restart()
			return
		if event.keycode >= KEY_1 and event.keycode <= KEY_3 and screen == "start":
			var candidate: int = event.keycode - KEY_1
			if candidate <= unlocked: choice = candidate
			queue_redraw()
			return
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if screen == "start": screen = "tutorial"
			elif screen == "tutorial": start_game()
			elif screen == "playing": turn_forward()
			else: restart()
			queue_redraw()
			return
		if screen == "playing":
			var dir := Vector2i.ZERO
			match event.keycode:
				KEY_UP, KEY_W: dir = Vector2i.UP
				KEY_DOWN, KEY_S: dir = Vector2i.DOWN
				KEY_LEFT, KEY_A: dir = Vector2i.LEFT
				KEY_RIGHT, KEY_D: dir = Vector2i.RIGHT
				KEY_SPACE: paint_selected(selected)
			if dir != Vector2i.ZERO:
				selected = Vector2i(clampi(selected.x + dir.x, 0, 6), clampi(selected.y + dir.y, 0, 6))
				queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var point := Vector2(-999, -999)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed: point = event.position
	if event is InputEventScreenTouch and event.pressed: point = event.position
	if point.x < 0: return
	var p := (point - origin) / zoom
	if screen == "playing" and board.has_point(p):
		var cell := Vector2i(int((p.x - board.position.x) / (board.size.x / 7)), int((p.y - board.position.y) / (board.size.y / 7)))
		paint_selected(cell)
		return
	for key in hotspots:
		if (hotspots[key] as Rect2).has_point(p):
			activate(key)
			return

func activate(key: String) -> void:
	match key:
		"begin": screen = "tutorial"
		"play": start_game()
		"turn": turn_forward()
		"restart": restart()
		"home": screen = "start"
		"next":
			choice = mini(choice + 1, unlocked)
			start_game()
		"sound": audio_on = not audio_on
		"motion": reduce_motion = not reduce_motion
		"scenario0", "scenario1", "scenario2":
			var idx := int(key.right(1))
			if idx <= unlocked: choice = idx
	queue_redraw()

func box(rect: Rect2, color: Color, radius := 16) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style, rect)

func text(content: String, x: float, y: float, size: int, color := CREAM) -> void:
	draw_string(FONT, Vector2(x, y), content, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func button(key: String, rect: Rect2, label: String, primary := false) -> void:
	hotspots[key] = rect
	box(rect, GOLD if primary else PANEL2, 15)
	text(label, rect.position.x + 18, rect.position.y + rect.size.y * 0.67, 23 if mobile else 25, BG if primary else CREAM)

func setup_canvas() -> void:
	var size := get_viewport_rect().size
	mobile = size.x / size.y < 0.85
	vw = 600.0 if mobile else 1080.0
	vh = 1000.0 if mobile else 900.0
	zoom = minf(size.x / vw, size.y / vh)
	origin = (size - Vector2(vw, vh) * zoom) / 2.0
	board = Rect2(54, 287, 492, 492) if mobile else Rect2(55, 185, 560, 560)
	hotspots.clear()

func _draw() -> void:
	setup_canvas()
	draw_set_transform(origin, 0, Vector2(zoom, zoom))
	draw_rect(Rect2(-origin / zoom, get_viewport_rect().size / zoom), BG)
	# Hand-engraved field-guide pinstripes and soft lantern glow.
	for i in range(32):
		var y := float(i * 39 + 7)
		draw_line(Vector2(0, y), Vector2(vw, y - 18), Color("#ffffff", 0.018), 1)
	draw_circle(Vector2(vw - 65, 75), 125, Color("#f6c77e", 0.025))
	if screen == "start": draw_start()
	elif screen == "tutorial": draw_tutorial()
	else: draw_game()
	draw_set_transform(Vector2.ZERO)

func draw_start() -> void:
	var x := 48.0 if mobile else 92.0
	text("THE LITTLE COLONY  /  13", x, 95, 18, MINT)
	text("개미 길잡이", x, 180, 58 if mobile else 74)
	text("희미한 길을 지키는 24번의 선택", x, 225, 23, MUTED)
	var card := Rect2(35, 270, 530, 325) if mobile else Rect2(85, 278, 910, 320)
	box(card, PANEL, 25)
	# Decorative miniature route is an original vector drawing.
	for i in range(6):
		var start := card.position + Vector2(80 + i * (73 if mobile else 125), 164 + sin(i * 1.5) * 40)
		draw_circle(start, 15, MINT if i % 2 == 0 else GOLD)
		if i > 0:
			var prior := card.position + Vector2(80 + (i - 1) * (73 if mobile else 125), 164 + sin((i - 1) * 1.5) * 40)
			draw_line(prior, start, Color(MINT, 0.55), 5, true)
	text("둥지  →  길목  →  먹이  →  귀환", card.position.x + 28, card.position.y + 75, 26, CREAM)
	text("세 마리의 발걸음에 흔적을 남겨주세요.", card.position.x + 28, card.position.y + 277, 21, MUTED)
	text("탐사 지도", x, 657 if mobile else 650, 27, CREAM)
	for i in range(3):
		var rect := Rect2(40 + i * 175, 688, 164, 78) if mobile else Rect2(92 + i * 305, 680, 280, 76)
		button("scenario%d" % i, rect, "%02d  %s" % [i + 1, "열림" if i <= unlocked else "잠김"], i == choice)
	var rect := Rect2(40, 811, 520, 85) if mobile else Rect2(91, 780, 895, 84)
	button("begin", rect, "탐사 시작  →", true)
	if mobile: text("1–3 지도 선택  ·  Enter 시작", x, vh - 30, 17, MUTED)

func draw_tutorial() -> void:
	var x := 45.0 if mobile else 130.0
	text("FIELD NOTES  /  탐사 안내", x, 90, 20, MINT)
	text("길은 남기고, 식량은 거두고", x, 150, 38 if mobile else 54)
	var lines := [
		["01   두 칸에 흔적 남기기", "한 턴에 최대 두 칸을 탭하세요. 한 칸에 두 번도 가능!"],
		["02   개미는 스스로 움직여요", "먹이를 찾을 때 흔적을 따르고, 운반할 때 둥지로 와요."],
		["03   24턴 안에 식량 8개", "흔적은 매 턴 1씩 흐려져요. 잉크는 3턴마다 +2."]
	]
	for i in range(3):
		var y := 205.0 + i * (170 if mobile else 167)
		box(Rect2(x, y, 510 if mobile else 820, 146), PANEL, 18)
		text(lines[i][0], x + 23, y + 52, 28, GOLD)
		text(lines[i][1], x + 23, y + 101, 22 if mobile else 23, CREAM)
	text("← ↑ ↓ → 선택  ·  Space 칠하기  ·  Enter 다음 턴  ·  R 다시", x, 770 if mobile else 752, 17 if mobile else 21, MUTED)
	button("play", Rect2(x, 821 if mobile else 785, 510 if mobile else 820, 86), "이해했어요  ·  시작하기", true)

func draw_game() -> void:
	var hx := 52.0
	text("ANT TRAILKEEPER    /    %02d" % (choice + 1), hx, 56 if mobile else 68, 18, MINT)
	text("개미 길잡이", hx, 114 if mobile else 132, 46 if mobile else 55)
	text("턴 %02d / 24" % model.turn, hx, 169 if mobile else 162, 26, CREAM)
	text("식량 %02d / 08" % model.delivered, hx + (275 if mobile else 290), 169 if mobile else 162, 26, GOLD)
	if mobile:
		text("잉크 %02d / 12     ·     남은 표시 %d / 2" % [model.ink, 2 - model.paints], hx, 232, 22, MUTED)
		text("에메랄드 숫자 = 남은 흔적의 세기", hx, 268, 21, MINT)
	else:
		text("24번 안에 먹이 8개를 둥지로", 652, 215, 26, MUTED)
		text("잉크 %02d / 12" % model.ink, 652, 295, 32, MINT)
		text("이번 턴 남은 표시  %d / 2" % (2 - model.paints), 652, 344, 26)
		text("흔적 숫자 3 → 2 → 1 → 0", 652, 390, 23, MUTED)
		text("탭: 칸 강화", 652, 460, 25)
		text("Enter: 다음 턴", 652, 500, 25)
		text("방향키 + Space / R: 재시작", 652, 540, 21, MUTED)
	draw_board()
	if mobile:
		text(hint, 52, 827, 21, CREAM)
		button("turn", Rect2(52, 851, 496, 70), "다음 턴  →", true)
		button("restart", Rect2(52, 930, 228, 68), "다시", false)
		button("home", Rect2(297, 930, 250, 68), "지도", false)
		button("sound", Rect2(418, 50, 58, 70), "음")
		button("motion", Rect2(483, 50, 58, 70), "동")
	else:
		text(hint, 652, 600, 21, CREAM)
		button("turn", Rect2(650, 631, 362, 80), "다음 턴  →", true)
		button("restart", Rect2(650, 727, 174, 61), "다시")
		button("home", Rect2(838, 727, 174, 61), "지도")
		button("sound", Rect2(650, 803, 174, 56), "소리 %s" % ("켬" if audio_on else "끔"))
		button("motion", Rect2(838, 803, 174, 56), "모션 %s" % ("켬" if not reduce_motion else "끔"))
		text("MINT = 흔적    /    AMBER = 먹이", 55, 798, 20, MUTED)
	if screen == "won" or screen == "lost": draw_result()

func draw_board() -> void:
	box(board.grow(12), Color("#344b51"), 22)
	var tile := board.size.x / 7.0
	for y in range(7):
		for x in range(7):
			var p := Vector2i(x, y)
			var rect := Rect2(board.position + Vector2(x, y) * tile + Vector2(2, 2), Vector2.ONE * (tile - 4))
			var shade := Color("#2b3c43") if (x + y) % 2 == 0 else Color("#30424a")
			box(rect, shade, 6)
			var center := rect.get_center()
			# fine soil specks, deterministic visual texture
			for s in range(3):
				var dot := rect.position + Vector2(12 + fmod(float(x * 13 + y * 17 + s * 19), tile - 22), 12 + fmod(float(x * 9 + y * 21 + s * 31), tile - 22))
				draw_circle(dot, 1.2, Color("#91a8a1", 0.13))
			if model.blocked.has(p):
				draw_colored_polygon(PackedVector2Array([center + Vector2(-19, 13), center + Vector2(-12, -14), center + Vector2(11, -20), center + Vector2(21, 8), center + Vector2(9, 19)]), Color("#6b7775"))
				continue
			if p == model.nest:
				draw_circle(center, tile * 0.35, Color("#9d6e62"))
				draw_circle(center, tile * 0.26, Color("#412f34"))
				draw_arc(center, tile * 0.37, 0.1, 5.8, 24, GOLD, 2)
				text("집", center.x - 13, center.y + 8, 23, CREAM)
			for f in model.food:
				if f["pos"] == p:
					for k in range(3):
						draw_circle(center + Vector2((k - 1) * 15, sin(k * 2.0) * 8), 9, GOLD if f["stock"] > 0 else MUTED)
					text(str(f["stock"]), center.x + 15, center.y + 25, 19, BG)
			var strength := int(model.trail.get(p, 0))
			if strength > 0:
				draw_circle(center, 17 + strength * 4, Color(MINT, 0.10 + strength * 0.09))
				draw_arc(center, 19 + strength * 4, 0, TAU, 24, Color(MINT, 0.5), 2)
				text(str(strength), center.x - 6, center.y + 8, 23, MINT)
			if p == selected and screen == "playing":
				draw_arc(center, tile * 0.46, 0, TAU, 28, GOLD, 3)
	for i in range(model.ants.size()):
		var ant: Dictionary = model.ants[i]
		var p: Vector2i = ant["pos"]
		var place := Vector2(p)
		if animation > 0 and previous_ant_positions.size() == model.ants.size():
			var progress := 1.0 - animation / 0.32
			var eased := progress * progress * (3.0 - 2.0 * progress)
			place = Vector2(previous_ant_positions[i]).lerp(Vector2(p), eased)
		var c := board.position + (place + Vector2(0.5, 0.5)) * tile + Vector2((i - 1) * 14, (i % 2) * 13 - 6)
		draw_circle(c + Vector2(0, 2), 9, Color("#111b20"))
		draw_circle(c + Vector2(0, -5), 6, Color("#d6e0cf"))
		draw_line(c + Vector2(-3, -9), c + Vector2(-9, -16), CREAM, 1.4)
		draw_line(c + Vector2(3, -9), c + Vector2(9, -16), CREAM, 1.4)
		if ant["carrying"]: draw_circle(c + Vector2(0, -16), 6, GOLD)

func draw_result() -> void:
	var rect := Rect2(42, 316, 516, 402) if mobile else Rect2(305, 185, 490, 510)
	box(rect, Color("#192731"), 26)
	box(Rect2(rect.position + Vector2(12, 12), rect.size - Vector2(24, 24)), PANEL, 21)
	text("COLONY REPORT / %02d" % (choice + 1), rect.position.x + 35, rect.position.y + 67, 20, MINT)
	text("둥지에 봄이 왔어요" if screen == "won" else "흔적이 사라졌어요", rect.position.x + 35, rect.position.y + 137, 35, GOLD if screen == "won" else ROSE)
	text("식량 %d개  ·  %d턴" % [model.delivered, model.turn], rect.position.x + 35, rect.position.y + 192, 28)
	text("다음 지도가 열렸어요!" if screen == "won" else "두 길목을 자주 보강해보세요.", rect.position.x + 35, rect.position.y + 248, 21, MUTED)
	button("restart", Rect2(rect.position + Vector2(32, 288), Vector2(rect.size.x - 64, 62)), "다시 탐사하기", true)
	if screen == "won" and choice < 2:
		button("next", Rect2(rect.position + Vector2(32, 357), Vector2(rect.size.x - 64, 58)), "다음 지도  →")
	elif not mobile:
		button("home", Rect2(rect.position + Vector2(32, 361), Vector2(rect.size.x - 64, 58)), "지도 선택")
