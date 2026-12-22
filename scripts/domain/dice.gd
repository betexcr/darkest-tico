extends RefCounted
class_name Dice

## Every roll the rules make (P9-13). During an expedition the numbers come from the expedition's own
## generator, whose state is in the save: a fight that starts over after closing the game rolls the same,
## and a curio, a trap or a camp can't be tried again for a better result. Outside one (the town, the
## sims, a test that builds its own fight) they come from Godot's global generator, as always, so
## `seed(N)` works there. Same generator either way: the odds don't change.
## In scripts/domain/, the expedition and the fights write `Dice.randi()` and never `randi()`: the
## global one also moves with every sound played (validator: check_dice). What is only for show (sparks,
## a unit's breathing, the heroes' lines) keeps its own dice.

## The running expedition's dice; null = the global generator.
static var run: RandomNumberGenerator = null


## An expedition begins with this seed (GameState._start_with).
static func start(run_seed: int) -> void:
	run = RandomNumberGenerator.new()
	run.seed = run_seed


static func stop() -> void:
	run = null


## [seed, state] for the save ([] = no expedition).
static func save() -> Array:
	return [run.seed, run.state] if run != null else []


static func restore(saved: Array) -> void:
	start(int(saved[0]))
	run.state = int(saved[1])


static func randi() -> int:
	return run.randi() if run != null else Everyday.i()


static func randf() -> float:
	return run.randf() if run != null else Everyday.f()


static func randi_range(from: int, to: int) -> int:
	return run.randi_range(from, to) if run != null else Everyday.i_range(from, to)


static func randf_range(from: float, to: float) -> float:
	return run.randf_range(from, to) if run != null else Everyday.f_range(from, to)


## Array.shuffle() with these dice (in place).
static func shuffle(list: Array) -> void:
	if run == null:
		list.shuffle()
		return
	for k in range(list.size() - 1, 0, -1):
		var j: int = run.randi_range(0, k)
		var x: Variant = list[k]
		list[k] = list[j]
		list[j] = x


## The global generator, under names of its own: in Dice, `randi()` is Dice's.
class Everyday:
	static func i() -> int:
		return randi()

	static func f() -> float:
		return randf()

	static func i_range(from: int, to: int) -> int:
		return randi_range(from, to)

	static func f_range(from: float, to: float) -> float:
		return randf_range(from, to)
