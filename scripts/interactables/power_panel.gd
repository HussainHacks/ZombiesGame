extends Purchasable

var powered := false
var remaining := 0.0
var signpost := Label3D.new()
var fence := Node3D.new()

func _ready() -> void:
	super._ready()
	item_name = "Hall electric fence"
	cost = 750
	add_to_group("power_panel")
	var shape := BoxShape3D.new()
	shape.size = Vector3(.84,1,.24)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	var casing := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = shape.size
	box.material = preload("res://resources/materials/mat_rusted_metal.tres")
	casing.mesh = box
	add_child(casing)
	add_child(signpost)
	signpost.position.z = .14
	signpost.font_size = 34
	add_child(fence)
	fence.position = Vector3(3,-1.35,.52)
	var plasma := StandardMaterial3D.new()
	plasma.emission_enabled = true
	plasma.emission = Color(.12,.68,1)
	plasma.emission_energy_multiplier = 6
	for i in 5:
		var wire := MeshInstance3D.new()
		var line := BoxMesh.new()
		line.size = Vector3(2.3,.012,.018)
		line.material = plasma
		wire.mesh = line
		wire.position.y = .28+i*.29
		fence.add_child(wire)
	reset_panel()

func reset_panel() -> void:
	powered = false
	remaining = 0
	fence.hide()
	signpost.text = "POWER\n[ OFF ]"
	signpost.modulate = Color("ff653c")
	get_tree().call_group("perk_cabinets","set_power",false)

func get_effective_cost(_player: Node) -> int:
	return cost if powered else 0

func get_prompt_text(_player: Node = null) -> String:
	if not powered:
		return "Press E - Restore power and charge solo revive"
	if remaining>0:
		return "Fence active • %ds"%ceili(remaining)
	return "Press E - Hall electric fence [750]"

func interact(player: Node) -> void:
	if not player is PlayerController or player.is_dead or player.downed:
		return
	if not powered:
		powered = true
		player.revive_ready = true
		signpost.text = "POWER ON\nFENCE • 750"
		signpost.modulate = Color("63ffdd")
		get_tree().call_group("perk_cabinets","set_power",true)
	elif remaining<=0:
		super.interact(player)

func _apply_purchase(_player: Node) -> void:
	remaining = 20
	fence.show()

func _physics_process(delta: float) -> void:
	if remaining<=0:
		return
	remaining -= delta
	fence.visible = remaining>0
	for wire in fence.get_children():
		wire.rotation.z = randf_range(-.09,.09)
	for z in get_tree().get_nodes_in_group("zombies"):
		if z is ZombieAI and z.is_visible_in_tree() and not z.health_component.is_dead:
			var local := fence.to_local(z.global_position)
			if absf(local.x)<1.3 and absf(local.z)<.45 and absf(local.y)<1:
				z.health_component.take_damage(z.health_component.max_health,false,self)
