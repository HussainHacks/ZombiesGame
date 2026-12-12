extends Node3D

var legs: Array[Node3D] = []
var stride := 0.0

func _ready() -> void:
	var hide_mat := StandardMaterial3D.new()
	hide_mat.albedo_color = Color("372d2d")
	hide_mat.roughness = .88
	var ember := StandardMaterial3D.new()
	ember.emission_enabled = true
	ember.emission = Color(1,.21,.03)
	ember.emission_energy_multiplier = 4
	_part(self,Vector3(0,.64,0),Vector3(.43,.51,1.25),hide_mat)
	_part(self,Vector3(0,.75,-.39),Vector3(.48,.61,.59),hide_mat)
	_part(self,Vector3(0,1,-.62),Vector3(.39,.43,.4),hide_mat)
	_part(self,Vector3(0,.94,-.82),Vector3(.24,.18,.39),hide_mat)
	_part(self,Vector3(0,.8,.64),Vector3(.075,.12,.62),hide_mat).rotation.x = -.55
	for side: int in [-1,1]:
		_part(self,Vector3(side*.102,1.05,-.786),Vector3(.067,.046,.06),ember)
		_part(self,Vector3(side*.12,1.2,-.59),Vector3(.1,.29,.09),hide_mat).rotation.z = -side*.25
		for i in 3:
			_part(self,Vector3(side*.222,.76,-.47+i*.09),Vector3(.04,.29,.043),ember).rotation.x = -.4
		for end: int in [-1,1]:
			var joint := Node3D.new()
			add_child(joint)
			legs.append(joint)
			joint.position = Vector3(side*.155,.6,end*.37)
			_part(joint,Vector3(0,-.09,0),Vector3(.18,.45,.24),hide_mat)
			_part(joint,Vector3(0,-.39,0),Vector3(.104,.41,.1),hide_mat)
			_part(joint,Vector3(0,-.54,-.043),Vector3(.13,.106,.21),hide_mat)

func _part(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radial_segments = 10
	shape.rings = 6
	shape.material = mat
	mi.mesh = shape
	mi.position = pos
	mi.scale = size
	parent.add_child(mi)
	return mi

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var actor := get_parent() as ZombieAI
	if actor.health_component.is_dead:
		rotation.z = lerpf(rotation.z,1.43,minf(1,delta*9))
		return
	var pace := minf(1,actor.velocity.length()*.5)
	stride += delta*(3+pace*11)
	position.y = absf(sin(stride))*.1*pace
	for i in legs.size():
		legs[i].rotation.x = sin(stride)*pace*(.79 if i==0 or i==3 else -.79)
