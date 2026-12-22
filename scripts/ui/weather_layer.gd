extends Control

## Weather over a picture (P9-72): rain, drizzle, ash, sparks, motes. The layers are data
## (data/atmosphere.json, `weather`); this node keeps their particles going and spreads them
## over its own size. It never takes the mouse, and with "Reducir movimiento" it is empty.
##   var w = WeatherLayer.new(); parent.add_child(w); w.set_layers(layers)

const FxParticles := preload("res://scripts/ui/fx_particles.gd")
## Pixels past both sides where things are born, so slanted rain also reaches the corners.
const SIDE := 120.0

## Share of the height, from the bottom, that counts as ground.
var ground: float = 0.2
var _layers: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _ready() -> void:
	resized.connect(_place)
	Settings.changed.connect(func(k: String, _v): if k == "reduced_motion": _build())


func set_layers(layers: Array) -> void:
	_layers = layers
	_build()


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if Settings.reduced_motion():
		return
	for k in _layers.size():
		var l: Dictionary = _layers[k]
		var row: Dictionary = l.duplicate()
		row["burst"] = 0.0
		var p: CPUParticles2D = FxParticles.make(row, Color.WHITE, "weather/%s" % str(l.hash()))
		p.seed = k + 1
		p.set_meta("place", str(l.get("place", "full")))
		# Already raining when the picture opens.
		p.preprocess = p.lifetime
		add_child(p)
	_place()


func _place() -> void:
	for p in get_children():
		var wide: float = size.x / 2.0 + SIDE
		p.position = Vector2(size.x / 2.0, 0.0)
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		match str(p.get_meta("place")):
			"top":
				# Born above the picture; long-lived ones also start inside it.
				p.position.y = -30.0
				p.emission_rect_extents = Vector2(wide, 24.0)
			"floor":
				p.position.y = size.y * (1.0 - ground / 2.0)
				p.emission_rect_extents = Vector2(wide, size.y * ground / 2.0)
			_:
				p.position.y = size.y / 2.0
				p.emission_rect_extents = Vector2(wide, size.y / 2.0)
