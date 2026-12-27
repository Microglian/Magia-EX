class_name RunMap
extends RefCounted
## The branching route through one area. The player goes from step to step until the boss.

enum Place {
	BATTLE, ELITE, RESCUE, BOSS,
	EVENT, CAMP, SHOP,
	## Soldiers offer to join.
	JOIN,
}

const LANES: int = 4
const ROUTES: int = 4
const FIGHTS: Array[Place] = [Place.BATTLE, Place.ELITE, Place.RESCUE, Place.BOSS]
## Never two of these in a row.
const NOT_TWICE: Array[Place] = [Place.ELITE, Place.RESCUE, Place.CAMP, Place.SHOP, Place.JOIN]
## How often each kind appears, compared to the others.
const WEIGHTS: Dictionary[Place, int] = {
	Place.BATTLE: 34, Place.EVENT: 28, Place.ELITE: 12, Place.SHOP: 10,
	Place.RESCUE: 9, Place.JOIN: 7, Place.CAMP: 5,
}
## Elites and camps wait until this step.
const LATE_STEP: int = 2
## Every route has at least this many fights before the boss, and at most this many.
const FEWEST_FIGHTS: int = 2
const MOST_FIGHTS: int = 4
const MOST_ELITES: int = 2


class Stop:
	extends RefCounted
	var step: int
	var lane: int
	var place: Place
	## Indices of the nodes it leads to.
	var next: PackedInt32Array = []


var nodes: Array[Stop] = []


static func generate(random: RandomNumberGenerator, steps: int) -> RunMap:
	var map: RunMap
	# Most tries succeed within a few. The limit only guards against a rule that cannot be met.
	for attempt: int in 1000:
		map = _try(random, steps)
		if map.problems(steps).is_empty():
			return map
	push_error("No fair route found")
	return map


static func _try(random: RandomNumberGenerator, steps: int) -> RunMap:
	var map := RunMap.new()
	var by_place: Dictionary[Vector2i, int] = {}
	var camp_step: int = steps - 2
	# Routes start in different lanes, and move at most one lane aside at each step.
	var lanes: PackedInt32Array = []
	for route: int in ROUTES:
		lanes.append(route)
	var before: PackedInt32Array = []
	for step: int in camp_step:
		if step > 0:
			before = lanes.duplicate()
			for route: int in ROUTES:
				var lowest: int = lanes[route - 1] if route > 0 else 0
				# Keeping the routes in order means that their lines never cross.
				lanes[route] = clampi(before[route] + random.randi_range(-1, 1), lowest, LANES - 1)
		for route: int in ROUTES:
			var at := Vector2i(step, lanes[route])
			if not by_place.has(at):
				by_place[at] = map.add(step, lanes[route], Place.BATTLE)
			if step > 0:
				map.connect_nodes(by_place[Vector2i(step - 1, before[route])], by_place[at])
	@warning_ignore("integer_division")
	var middle: int = LANES / 2
	var camp: int = map.add(camp_step, middle, Place.CAMP)
	for i: int in map.nodes.size() - 1:
		if map.nodes[i].step == camp_step - 1:
			map.connect_nodes(i, camp)
	map.connect_nodes(camp, map.add(camp_step + 1, middle, Place.BOSS))
	for node: Stop in map.nodes:
		if node.step > 0 and node.step < camp_step:
			node.place = map._pick(random, node, camp_step)
	return map


func add(step: int, lane: int, place: Place) -> int:
	var node := Stop.new()
	node.step = step
	node.lane = lane
	node.place = place
	nodes.append(node)
	return nodes.size() - 1


func connect_nodes(from: int, to: int) -> void:
	if to not in nodes[from].next:
		nodes[from].next.append(to)


func _pick(random: RandomNumberGenerator, node: Stop, camp_step: int) -> Place:
	var index: int = nodes.find(node)
	var allowed: Dictionary[Place, int] = {}
	var total: int = 0
	for place: Place in WEIGHTS:
		if place in [Place.ELITE, Place.CAMP] and node.step < LATE_STEP:
			continue
		if place == Place.CAMP and node.step == camp_step - 1:
			continue
		if place in NOT_TWICE and nodes.any(func(other: Stop) -> bool:
			return index in other.next and other.place == place):
			continue
		allowed[place] = WEIGHTS[place]
		total += WEIGHTS[place]
	var roll: int = random.randi_range(1, total)
	for place: Place in allowed:
		roll -= allowed[place]
		if roll <= 0:
			return place
	return Place.BATTLE


## How many steps the route has.
func step_count() -> int:
	var most: int = 0
	for node: Stop in nodes:
		most = maxi(most, node.step + 1)
	return most


## True if every way leads through this node.
func is_only_way(node: int) -> bool:
	return nodes.filter(func(other: Stop) -> bool: return other.step == nodes[node].step).size() == 1


## Where the player can start.
func first_nodes() -> PackedInt32Array:
	var result: PackedInt32Array = []
	for i: int in nodes.size():
		if nodes[i].step == 0:
			result.append(i)
	return result


## Every way from the first step to the boss, as lists of nodes.
func routes() -> Array[PackedInt32Array]:
	var open: Array[PackedInt32Array] = []
	for start: int in first_nodes():
		open.append(PackedInt32Array([start]))
	var done: Array[PackedInt32Array] = []
	while not open.is_empty():
		var route: PackedInt32Array = open.pop_back()
		var last: Stop = nodes[route[-1]]
		if last.next.is_empty():
			done.append(route)
		for next: int in last.next:
			var longer: PackedInt32Array = route.duplicate()
			longer.append(next)
			open.append(longer)
	return done


## Which rules of fairness the map breaks. Empty for every generated map.
func problems(steps: int) -> PackedStringArray:
	var found: PackedStringArray = []
	var reached: Dictionary[int, bool] = {}
	for route: PackedInt32Array in routes():
		var fights: int = 0
		var elites: int = 0
		var before: int = -1
		for i: int in route:
			reached[i] = true
			var place: Place = nodes[i].place
			fights += int(place in FIGHTS and place != Place.BOSS)
			elites += int(place == Place.ELITE)
			if place == before and place in NOT_TWICE:
				found.append("two in a row")
			before = place
		if route.size() != steps:
			found.append("a route has %d steps" % route.size())
		if nodes[route[-1]].place != Place.BOSS or nodes[route[-2]].place != Place.CAMP:
			found.append("a route does not end with a camp and a boss")
		if fights < FEWEST_FIGHTS or fights > MOST_FIGHTS:
			found.append("a route has %d fights" % fights)
		if elites > MOST_ELITES:
			found.append("a route has %d elites" % elites)
	if reached.size() != nodes.size():
		found.append("a place cannot be reached")
	for place: Place in [Place.SHOP, Place.EVENT, Place.ELITE]:
		if not nodes.any(func(node: Stop) -> bool: return node.place == place):
			found.append("something is missing")
	return found


func to_dict() -> Dictionary:
	return {"nodes": nodes.map(func(node: Stop) -> Dictionary:
		return {"step": node.step, "lane": node.lane, "place": node.place, "next": node.next.duplicate()})}


static func from_dict(source: Dictionary) -> RunMap:
	var map := RunMap.new()
	for saved: Dictionary in source["nodes"]:
		var step: int = saved["step"]
		var lane: int = saved["lane"]
		var place: Place = saved["place"]
		map.nodes[map.add(step, lane, place)].next = saved["next"]
	return map
