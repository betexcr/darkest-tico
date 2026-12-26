extends RefCounted

## Which control the d-pad goes to (P9-81). `roots` are the parts of the screen that can take the focus
## now. Besides buttons, sliders and fields, a pad also stops on whatever has a card on hover but takes no
## focus (an item of the loot, a chip, a counter): there is no mouse to hover it with.

## How far a control may be off the line of travel, against how far it is along it.
const OFF_LINE := 2.5  # structural


static func usable(c: Control) -> bool:
	return is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree() and not c.is_queued_for_deletion() \
		and c.focus_mode == Control.FOCUS_ALL and c.size.x > 0.0


static func within(c: Node, roots: Array) -> bool:
	return roots.any(func(r): return is_instance_valid(r) and (r == c or r.is_ancestor_of(c)))


## Every control the pad can stop on under `roots`. `cards` = also the ones with only a hover card.
static func stops(roots: Array, cards: bool = true) -> Array:
	var out: Array = []
	for r in roots:
		if is_instance_valid(r):
			_collect(r, out, cards)
	return out


## Returns whether something under `n` (or itself) takes the focus.
static func _collect(n: Node, out: Array, cards: bool) -> bool:
	if n is Window or n.is_queued_for_deletion():
		return false
	var c := n as Control
	if c == null and n is CanvasLayer and not (n as CanvasLayer).visible:
		return false
	if c != null:
		if not c.visible or (c.is_inside_tree() and not c.is_visible_in_tree()):
			return false
		if usable(c) and not c.has_meta("pad_card"):
			out.append(c)
			return true
		if c is BaseButton:
			return false
	var at: int = out.size()
	var inside: bool = false
	for ch in n.get_children():
		inside = _collect(ch, out, cards) or inside
	if c != null and cards and not inside and _has_card(c):
		# The outermost one with a card stands for what is inside it.
		out.resize(at)
		out.append(c)
	return inside


static func _has_card(c: Control) -> bool:
	return c.tooltip_text.strip_edges() != "" and c.mouse_filter != Control.MOUSE_FILTER_IGNORE \
		and not c is TextureRect and not c is ScrollBar and c.size.x > 0.0


static func scroll_of(c: Node) -> ScrollContainer:
	var n: Node = c.get_parent()
	while n != null and not n is Window:
		if n is ScrollContainer:
			return n
		n = n.get_parent()
	return null


## The control's place on the screen, cut to what its scroll box shows ("" size = out of sight).
static func shown_rect(c: Control) -> Rect2:
	var r: Rect2 = c.get_global_rect()
	var s: ScrollContainer = scroll_of(c)
	while s != null:
		r = r.intersection(s.get_global_rect())
		s = scroll_of(s)
	return r


## The best stop from `cur` toward `dir`, or null. Up and down stay in a scroll box while it has a
## stop that way, even one off to the side: what is below its edge must not lose to a button under it.
static func next(cur: Control, dir: Vector2i, roots: Array) -> Control:
	var from: Rect2 = cur.get_global_rect()
	var box: ScrollContainer = scroll_of(cur)
	var best: Control = null
	var best_score: float = INF
	var in_box: Control = null
	var in_box_score: float = INF
	var list: Array = stops(roots)
	var lit: Dictionary = {}  # scroll boxes with a stop in sight
	for c in list:
		if shown_rect(c).size.y >= 4.0:
			lit[scroll_of(c)] = true
	for c in list:
		if c == cur or c.is_ancestor_of(cur) or cur.is_ancestor_of(c):
			continue
		# Inside the same scroll box what is out of sight counts too (it scrolls there).
		var to: Rect2 = c.get_global_rect() if box != null and box.is_ancestor_of(c) else shown_rect(c)
		if to.size.x < 4.0 or to.size.y < 4.0:
			# A long text whose buttons are all further down: the first one stands for the whole box.
			var its: ScrollContainer = scroll_of(c)
			if its == null or its == box or lit.has(its):
				continue
			lit[its] = true
			to = shown_rect(its)
			if to.size.x < 4.0 or to.size.y < 4.0:
				continue
		var s: float = score(from, to, dir)
		if s < best_score:
			best_score = s
			best = c
		if dir.y != 0 and box != null and box.is_ancestor_of(c) and s < in_box_score:
			in_box_score = s
			in_box = c
	return in_box if in_box != null else best


static func score(from: Rect2, to: Rect2, dir: Vector2i) -> float:
	var ax: int = 0 if dir.x != 0 else 1
	var off: int = 1 - ax
	var sign: float = float(dir[ax])
	var ahead: float = (to.get_center()[ax] - from.get_center()[ax]) * sign
	if ahead <= 2.0:
		return INF
	var gap: float = (to.position[ax] - from.end[ax]) if sign > 0.0 else (from.position[ax] - to.end[ax])
	# Something beside it is not ahead of it (a wide row over a narrow one still is).
	if gap < -0.6 * minf(from.size[ax], to.size[ax]):
		return INF
	var side: float = maxf(0.0, maxf(to.position[off] - from.end[off], from.position[off] - to.end[off]))
	return maxf(gap, 0.0) + ahead * 0.3 + side * OFF_LINE + absf(to.get_center()[off] - from.get_center()[off]) * 0.3


## The closest stop to `at` (where the focus was before its control went away); one with the same
## `text` or script wins over a slightly nearer one.
static func nearest(at: Vector2, text: String, script: Variant, roots: Array) -> Control:
	var best: Control = null
	var best_score: float = INF
	for c in stops(roots, false):
		var r: Rect2 = shown_rect(c)
		if r.size.x < 4.0 or r.size.y < 4.0:
			continue
		var s: float = r.get_center().distance_to(at)
		if c.get_script() != script:
			s += 120.0
		if text != "" and str(c.get("text")) == text:
			s -= 60.0
		if c is BaseButton and c.disabled:
			s += 30.0
		if s < best_score:
			best_score = s
			best = c
	return best
