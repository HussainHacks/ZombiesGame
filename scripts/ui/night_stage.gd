extends Node3D
## Isolated menu set. Only the scenery runs here, never the survival loop.

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var night := env.environment
	night.background_mode = Environment.BG_COLOR
	night.background_color = Color("19313a")
	night.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	night.ambient_light_color = Color("516477")
	night.ambient_light_energy = .55
	night.fog_enabled = true
	night.fog_density = .078
	night.fog_light_color = Color("284750")
	add_child(env)
	var camera := Camera3D.new()
	camera.position = Vector3(0,1.35,4)
	camera.fov = 53
	add_child(camera)
	var figure := preload("res://scenes/enemies/zombie_rig.tscn").instantiate() as Node3D
	figure.position = Vector3(-1.5,.05,1.16)
	figure.rotation.y = 3.56
	add_child(figure)
	figure.get_node("AnimationPlayer").play("idle")
	var brick := preload("res://resources/materials/mat_brick.tres")
	var metal := preload("res://resources/materials/mat_rusted_metal.tres")
	_block(Vector3(0,-.15,0),Vector3(32,.3,32),preload("res://resources/materials/mat_concrete.tres"))
	for x: float in [-5.0,5.0]:
		_block(Vector3(x,2,-4),Vector3(6,4,.6),brick)
		for i in 5:
			_block(Vector3(x*.58+i*.62*signf(x),2,-3.62),Vector3(.08,4,.12),metal)
	_block(Vector3(0,3.4,-4),Vector3(5,.24,.46),metal)
	var signpost := Label3D.new()
	signpost.position = Vector3(0,3.9,-3.75)
	signpost.text = "E A S T   •   C O M P O U N D"
	signpost.modulate = Color("efb28b")
	add_child(signpost)
	for i in 11:
		_block(Vector3(-8+i*1.57,2,-9-sin(i)*2),Vector3(.35,8,.35),metal)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-2.5,2,.35)
	rim.light_color = Color("ff642d")
	rim.light_energy = 6
	add_child(rim)
	var key := OmniLight3D.new()
	key.position = Vector3(.4,2.4,2.7)
	key.light_color = Color("64c6da")
	key.light_energy = 3
	add_child(key)
	var drift := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	drift.tween_property(camera,"position:x",.22,8)
	drift.tween_property(camera,"position:x",0,8)

func _block(pos: Vector3, dimensions: Vector3, mat: Material) -> void:
	var part := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = dimensions
	shape.material = mat
	part.mesh = shape
	part.position = pos
	add_child(part)
