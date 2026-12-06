extends SceneTree
const Model = preload("res://model.gd")
var failures := 0
func _initialize() -> void:
	check_model()
	if failures == 0:
		print("PASS: all deterministic model checks")
	quit(1 if failures else 0)
func assert_true(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func check_model() -> void:
	for scenario in range(3):
		var m = Model.new()
		m.reset(scenario)
		assert_true(m.ants.size() == 3 and m.food.size() == 2 and m.blocked.size() == 4, "scenario contents")
		assert_true(m.ink == 12 and m.turn == 0, "initial resources")
		assert_true(not m.paint(m.nest), "nest cannot be painted")
		assert_true(not m.paint(m.blocked[0]), "blocked cell cannot be painted")
		assert_true(m.paint(Vector2i(3, 2)), "first paint")
		assert_true(m.paint(Vector2i(3, 2)), "second paint")
		assert_true(not m.paint(Vector2i(3, 2)), "two paints maximum per turn")
		assert_true(m.ink == 10 and m.trail[Vector2i(3, 2)] == 3, "ink and trail cap")
		m.step()
		assert_true(m.turn == 1 and m.trail[Vector2i(3, 2)] == 2, "fade after movement")
		for t in range(2): m.step()
		assert_true(m.ink == 12, "two ink restored on third turn")
		assert_true(m.trail.get(Vector2i(3, 2), 0) == 0, "trail expires")
		assert_true(m.ink >= 0, "ink nonnegative")
		var replay = Model.new()
		replay.reset(scenario)
		replay.paint(Vector2i(3, 2))
		replay.paint(Vector2i(3, 2))
		for t in range(3): replay.step()
		assert_true(m.ants == replay.ants and m.delivered == replay.delivered, "deterministic replay")
		var total = m.delivered
		for f in m.food: total += f["stock"]
		for a in m.ants: total += int(a["carrying"])
		assert_true(total == 12, "food conservation")
		# A simple, repeatable route-marking policy must win each authored map.
		var guided = Model.new()
		guided.reset(scenario)
		while guided.turn < 24 and guided.state == "playing":
			for point in guided.guide_cells(): guided.paint(point)
			guided.step()
		assert_true(guided.state == "won", "scenario %d has a guided win: delivered=%d" % [scenario, guided.delivered])
		print("scenario ", scenario, " guided deliveries=", guided.delivered, " turns=", guided.turn)
	var loss = Model.new()
	loss.reset(0)
	for t in range(24): loss.step()
	assert_true(loss.state == "lost", "unassisted play loses by turn 24")
	assert_true(loss.turn <= 24 and loss.delivered <= 12, "turn and stock bounds")
	print("unassisted deliveries=", loss.delivered, " state=", loss.state)
