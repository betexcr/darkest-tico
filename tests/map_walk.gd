extends RefCounted

## Helper for tests that walk the expedition map to a fight. Going to "any unvisited neighbour,
## else the first one" bounces between two rooms at a dead end and never gets there on some
## random maps (P8-17). Not a test itself.

const Loader := preload("res://scripts/domain/expedition_loader.gd")


## The next room on the shortest way to an uncleared room of one of `types`; "" when none can be reached.
static func next_room(gs, types: Array = ["combat"]) -> String:
	var from: String = gs.current_node_id
	var first: Dictionary = {from: ""}  # room -> the first step toward it
	var queue: Array = [from]
	while not queue.is_empty():
		var id: String = queue.pop_front()
		if id != from and types.has(str(gs.mission_nodes_index.get(id, {}).get("type", ""))) and not gs.is_node_cleared(id):
			return first[id]
		for n in Loader.neighbors(gs.mission_region_data, id):
			if not first.has(str(n)):
				first[str(n)] = str(n) if id == from else first[id]
				queue.append(str(n))
	return ""
