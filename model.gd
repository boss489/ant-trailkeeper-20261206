extends RefCounted
class_name AntModel

const N := 7
const LIMIT := 24
const GOAL := 8
const DIRECTIONS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const MAPS := [
	{"nest": Vector2i(3, 3), "food": [Vector2i(1, 2), Vector2i(5, 4)], "blocked": [Vector2i(0, 0), Vector2i(6, 0), Vector2i(0, 6), Vector2i(6, 6)]},
	{"nest": Vector2i(3, 3), "food": [Vector2i(1, 3), Vector2i(5, 2)], "blocked": [Vector2i(0, 1), Vector2i(6, 1), Vector2i(0, 5), Vector2i(6, 5)]},
	{"nest": Vector2i(3, 3), "food": [Vector2i(2, 1), Vector2i(4, 5)], "blocked": [Vector2i(0, 2), Vector2i(6, 2), Vector2i(0, 4), Vector2i(6, 4)]}
]
var scenario := 0
var nest := Vector2i(3, 3)
var food: Array = []
var blocked: Array = []
var ants: Array = []
var trail: Dictionary = {}
var turn := 0
var ink := 12
var paints := 0
var delivered := 0
var state := "playing"
var last_deliveries := 0

func reset(index: int) -> void:
	scenario = clampi(index, 0, 2)
	var map: Dictionary = MAPS[scenario]
	nest = map["nest"]
	blocked = map["blocked"].duplicate()
	food = []
	for p in map["food"]: food.append({"pos": p, "stock": 6})
	ants = []
	for i in range(3): ants.append({"pos": nest, "carrying": false})
	trail = {}
	turn = 0
	ink = 12
	paints = 0
	delivered = 0
	last_deliveries = 0
	state = "playing"

func valid(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < N and p.y < N and not blocked.has(p)

func paint(p: Vector2i) -> bool:
	if state != "playing" or not valid(p) or p == nest or paints >= 2 or ink <= 0:
		return false
	for source in food:
		if source["pos"] == p: return false
	trail[p] = mini(3, int(trail.get(p, 0)) + 2)
	paints += 1
	ink -= 1
	return true

func _distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

func _target(p: Vector2i) -> Vector2i:
	var best := nest
	var value := 999
	for source in food:
		if source["stock"] > 0 and _distance(p, source["pos"]) < value:
			value = _distance(p, source["pos"])
			best = source["pos"]
	return best

func _next(p: Vector2i, carrying: bool) -> Vector2i:
	var goal := nest if carrying else _target(p)
	var best := p
	var best_score := -99999
	for dir in DIRECTIONS:
		var candidate: Vector2i = p + dir
		if not valid(candidate): continue
		var distance := _distance(candidate, goal)
		var strength := int(trail.get(candidate, 0))
		# Returners navigate home by instinct; foragers follow scent, then distance.
		var score := -distance * (9 if carrying else 3) + strength * (1 if carrying else 4)
		if candidate == goal: score += 40
		if score > best_score:
			best_score = score
			best = candidate
	return best

func step() -> void:
	if state != "playing": return
	last_deliveries = 0
	for ant in ants:
		var p: Vector2i = ant["pos"]
		# Without scent foragers hesitate on alternate turns; returning uses home instinct.
		var destination := _next(p, ant["carrying"])
		if ant["carrying"] or int(trail.get(destination, 0)) > 0 or turn % 2 == 1:
			ant["pos"] = destination
		if ant["carrying"] and ant["pos"] == nest:
			ant["carrying"] = false
			delivered += 1
			last_deliveries += 1
		elif not ant["carrying"]:
			for source in food:
				if ant["pos"] == source["pos"] and source["stock"] > 0:
					source["stock"] -= 1
					ant["carrying"] = true
					break
	# Fade after all movement and pickups, never before the ants read the trail.
	for cell in trail.keys():
		trail[cell] -= 1
		if trail[cell] <= 0: trail.erase(cell)
	turn += 1
	paints = 0
	if turn % 3 == 0: ink = mini(12, ink + 2)
	if delivered >= GOAL: state = "won"
	elif turn >= LIMIT: state = "lost"

func guide_cells() -> Array:
	# Deterministic suggested strategy: refresh two useful stepping stones
	# near the stocked source, avoiding waste on nest and food.
	var goal := _target(nest)
	var route: Array = []
	var p := nest
	while _distance(p, goal) > 1:
		var q := p
		if p.x != goal.x: q.x += signi(goal.x - p.x)
		else: q.y += signi(goal.y - p.y)
		if not valid(q):
			q = p + Vector2i(0, signi(goal.y - p.y))
		if q == p or not valid(q): break
		p = q
		route.append(p)
	return route.slice(0, 2)
