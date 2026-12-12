extends SceneTree
## Builds two skinned survivors of the outbreak.
## Run with: godot --headless --script res://tools/build_zombie_rig.gd

const MAT_PATH := "res://resources/materials/mat_zombie_shared.tres"
const MALE_MESH_PATH := "res://resources/enemies/zombie_male_mesh.tres"
const FEMALE_MESH_PATH := "res://resources/enemies/zombie_female_mesh.tres"
const LIB_PATH := "res://resources/enemies/zombie_anim_lib.tres"
const RIG_SCENE_PATH := "res://scenes/enemies/zombie_rig.tscn"
const MALE_RES_PATH := "res://resources/enemies/variant_male.tres"
const FEMALE_RES_PATH := "res://resources/enemies/variant_female.tres"

enum Bone {
	HIPS = 0,
	SPINE = 1,
	CHEST = 2,
	HEAD = 3,
	UPPER_ARM_L = 4,
	FOREARM_L = 5,
	UPPER_ARM_R = 6,
	FOREARM_R = 7,
	THIGH_L = 8,
	SHIN_L = 9,
	THIGH_R = 10,
	SHIN_R = 11,
	BELLY = 12,
	HAIR = 13,
	HANDBAG = 14,
}

const BONE_NAMES := [
	"Hips", "Spine", "Chest", "Head",
	"UpperArm_L", "Forearm_L", "UpperArm_R", "Forearm_R",
	"Thigh_L", "Shin_L", "Thigh_R", "Shin_R",
	"Belly", "Hair", "Handbag",
]

const BONE_PARENTS := [
	-1,               # Hips
	Bone.HIPS,        # Spine
	Bone.SPINE,       # Chest
	Bone.CHEST,       # Head
	Bone.CHEST,       # UpperArm_L
	Bone.UPPER_ARM_L, # Forearm_L
	Bone.CHEST,       # UpperArm_R
	Bone.UPPER_ARM_R, # Forearm_R
	Bone.HIPS,        # Thigh_L
	Bone.THIGH_L,     # Shin_L
	Bone.HIPS,        # Thigh_R
	Bone.THIGH_R,     # Shin_R
	Bone.SPINE,       # Belly (secondary bounce)
	Bone.HEAD,        # Hair (beehive sway)
	Bone.FOREARM_R,   # Handbag (swing)
]

const BONE_LOCAL_POS := [
	Vector3(0.0, 0.88, 0.0),    # Hips
	Vector3(0.0, 0.14, 0.0),    # Spine
	Vector3(0.0, 0.26, 0.0),    # Chest
	Vector3(0.0, 0.28, -0.02),  # Head
	Vector3(-0.27, 0.16, 0.0),  # UpperArm_L
	Vector3(0.0, -0.28, 0.0),   # Forearm_L
	Vector3(0.27, 0.16, 0.0),   # UpperArm_R
	Vector3(0.0, -0.28, 0.0),   # Forearm_R
	Vector3(-0.12, -0.04, 0.0), # Thigh_L
	Vector3(0.0, -0.42, 0.0),   # Shin_L
	Vector3(0.12, -0.04, 0.0),  # Thigh_R
	Vector3(0.0, -0.42, 0.0),   # Shin_R
	Vector3(0.0, 0.05, -0.14),  # Belly
	Vector3(0.0, 0.26, 0.02),   # Hair
	Vector3(0.0, -0.32, -0.04), # Handbag
]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://resources/enemies"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://resources/materials"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/enemies"))

	var mat := ShaderMaterial.new()
	mat.shader = preload("res://resources/materials/infected.gdshader")
	ResourceSaver.save(mat, MAT_PATH)

	var skel := Skeleton3D.new()
	skel.name = "Skeleton3D"
	var world_pos: Array[Vector3] = []
	world_pos.resize(BONE_NAMES.size())
	for i: int in range(BONE_NAMES.size()):
		skel.add_bone(BONE_NAMES[i])
		skel.set_bone_parent(i, BONE_PARENTS[i])
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, BONE_LOCAL_POS[i]))
		skel.set_bone_pose_position(i, BONE_LOCAL_POS[i])
		var p_idx: int = BONE_PARENTS[i]
		world_pos[i] = BONE_LOCAL_POS[i] if p_idx < 0 else (world_pos[p_idx] + BONE_LOCAL_POS[i])

	var skin := Skin.new()
	for i: int in range(BONE_NAMES.size()):
		skin.add_named_bind(BONE_NAMES[i], Transform3D(Basis.IDENTITY, -world_pos[i]))

	var male_mesh: ArrayMesh = _build_male_mesh(world_pos)
	var female_mesh: ArrayMesh = _build_female_mesh(world_pos)
	ResourceSaver.save(male_mesh, MALE_MESH_PATH)
	ResourceSaver.save(female_mesh, FEMALE_MESH_PATH)

	var anim_lib: AnimationLibrary = _build_animation_library()
	ResourceSaver.save(anim_lib, LIB_PATH)

	# Save ZombieVariantData resources
	var var_script: Script = load("res://scripts/enemies/zombie_variant_data.gd")
	var v_male: Resource = var_script.new()
	v_male.set("variant_id", "male")
	v_male.set("weight", 1.0)
	v_male.set("mesh", load(MALE_MESH_PATH))
	v_male.set("idle_quirk_anim", &"idle_male_pat")
	v_male.set("attack_anim", &"attack_male_shove")
	v_male.set("death_anim", &"death_male_collapse")
	ResourceSaver.save(v_male, MALE_RES_PATH)

	var v_female: Resource = var_script.new()
	v_female.set("variant_id", "female")
	v_female.set("weight", 1.0)
	v_female.set("mesh", load(FEMALE_MESH_PATH))
	v_female.set("idle_quirk_anim", &"idle_female_nails")
	v_female.set("attack_anim", &"attack_female_handbag")
	v_female.set("death_anim", &"death_female_faint")
	ResourceSaver.save(v_female, FEMALE_RES_PATH)

	# Build shared ZombieRig scene (1 Skeleton3D + 1 MeshInstance3D + AnimationPlayer)
	var rig_root := Node3D.new()
	rig_root.name = "ZombieRig"
	rig_root.add_child(skel)
	skel.owner = rig_root

	var mi := MeshInstance3D.new()
	mi.name = "ZombieMesh"
	mi.mesh = load(MALE_MESH_PATH)
	mi.skin = skin
	mi.skeleton = NodePath("..")
	mi.material_override = load(MAT_PATH)
	skel.add_child(mi)
	mi.owner = rig_root

	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	ap.add_animation_library("", load(LIB_PATH))
	rig_root.add_child(ap)
	ap.owner = rig_root

	var packed := PackedScene.new()
	packed.pack(rig_root)
	ResourceSaver.save(packed, RIG_SCENE_PATH)
	rig_root.free()

	print("[build_zombie_rig] Built male+female variants, shared material, and anim lib.")
	quit(0)


func _build_male_mesh(wp: Array[Vector3]) -> ArrayMesh:
	return _infected(wp, false)


func _build_female_mesh(wp: Array[Vector3]) -> ArrayMesh:
	return _infected(wp, true)


func _infected(wp: Array[Vector3], lean: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skin := Color("99998a") if lean else Color("888f88")
	var coat := Color("55403c") if lean else Color("39474b")
	var pants := Color("27292f")
	var wound := Color("541918")
	var width := 0.86 if lean else 1.0
	_form(st, 0, wp[0], Vector3(.235,.16,.15), pants)
	_form(st, 1, wp[1], Vector3(.208*width,.24,.14), coat.darkened(.22))
	_form(st, 2, wp[2], Vector3(.265*width,.245,.166), coat)
	for i in 9:
		_form(st,1,wp[1]+Vector3((i-4)*.04,-.08,-.114+.003*pow(i-4,2)),Vector3(.029,.09+.03*sin(i*5),.022),coat)
	for i in 5:
		_form(st,2,wp[2]+Vector3(-.08+i*.02,.12-i*.035,-.137-i*.007),Vector3(.065-i*.009,.039,.017),wound)
	_form(st,2,wp[2]+Vector3(0,.205,0),Vector3(.087,.15,.09),skin)
	var face := wp[3]+Vector3(0,.078,-.06)
	_form(st,3,face,Vector3(.116*width,.157,.125),skin)
	_form(st,3,face+Vector3(0,.083,.018),Vector3(.119*width,.095,.134),pants)
	_form(st,3,face+Vector3(0,-.092,-.04),Vector3(.085,.081,.083),skin.darkened(.18))
	_form(st,3,face+Vector3(0,-.035,-.124),Vector3(.019,.038,.025),skin)
	_form(st,3,face+Vector3(0,-.09,-.117),Vector3(.055,.033,.018),wound.darkened(.6))
	for i in 6:
		_form(st,3,face+Vector3((i-2.5)*.014,-.074,-.133),Vector3(.006,.012,.006),Color("bcad89"))
	for side: int in [-1,1]:
		var eye := face+Vector3(side*.044,.006,-.11)
		_form(st,3,eye,Vector3(.044,.033,.021),Color("241b1c"))
		_form(st,3,eye+Vector3(0,0,-.019),Vector3(.023,.013,.011),Color(1,.42,.04))
		_form(st,3,face+Vector3(side*.106,0,.01),Vector3(.025,.042,.02),skin)
		if lean:
			_form(st,3,face+Vector3(side*.097,-.043,.052),Vector3(.034,.191,.085),pants)
		var arm := 4 if side<0 else 6
		var leg := arm+4
		_form(st,arm,wp[arm]+Vector3(0,-.112,0),Vector3(.091,.2,.092),coat)
		_form(st,arm+1,wp[arm+1]+Vector3(0,-.122,0),Vector3(.058,.177,.063),skin)
		_form(st,arm+1,wp[arm+1]+Vector3(0,-.025,0),Vector3(.069,.08,.069),wound if side<0 else coat)
		_form(st,arm+1,wp[arm+1]+Vector3(0,-.295,0),Vector3(.042,.083,.055),skin)
		for i in 4:
			_form(st,arm+1,wp[arm+1]+Vector3(-side*.019,-.374,(i-1.5)*.023),Vector3(.012,.051,.012),skin.darkened(.25))
		_form(st,leg,wp[leg]+Vector3(0,-.17,0),Vector3(.111*width,.284,.123),pants)
		_form(st,leg+1,wp[leg+1]+Vector3(0,-.154,0),Vector3(.086,.231,.091),pants.lightened(.06))
		_form(st,leg+1,wp[leg+1]+Vector3(0,-.36,-.051),Vector3(.094,.071,.157),Color("211d1c"))
	return st.commit()


func _form(st: SurfaceTool, bone: int, center: Vector3, radius: Vector3, tint: Color) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1
	sphere.height = 2
	sphere.radial_segments = 10
	sphere.rings = 6
	var arrays := sphere.get_mesh_arrays()
	for id: int in arrays[Mesh.ARRAY_INDEX]:
		var n: Vector3 = arrays[Mesh.ARRAY_VERTEX][id]
		st.set_normal((n/radius).normalized())
		st.set_color(tint.darkened(.09+.085*sin(id*13.0)))
		st.set_bones(PackedInt32Array([bone,0,0,0]))
		st.set_weights(PackedFloat32Array([1,0,0,0]))
		st.add_vertex(center+n*radius)


func _build_animation_library() -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _make_idle())
	lib.add_animation("idle_male_pat", _make_idle_male_pat())
	lib.add_animation("idle_female_nails", _make_idle_female_nails())
	lib.add_animation("walk", _make_walk())
	lib.add_animation("attack_male_shove", _make_attack_male_shove())
	lib.add_animation("attack_female_handbag", _make_attack_female_handbag())
	lib.add_animation("hit_react", _make_hit_react())
	lib.add_animation("death_male_collapse", _make_death_male_collapse())
	lib.add_animation("death_female_faint", _make_death_female_faint())
	return lib


func _rot(a: Animation, bone: String, keys: Array) -> void:
	var idx: int = a.add_track(Animation.TYPE_ROTATION_3D)
	a.track_set_path(idx, NodePath("Skeleton3D:" + bone))
	for k: Array in keys:
		var d: Vector3 = k[1]
		a.rotation_track_insert_key(idx, float(k[0]), Quaternion.from_euler(Vector3(deg_to_rad(d.x), deg_to_rad(d.y), deg_to_rad(d.z))))


func _pos(a: Animation, bone: String, keys: Array) -> void:
	var idx: int = a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(idx, NodePath("Skeleton3D:" + bone))
	for k: Array in keys:
		a.position_track_insert_key(idx, float(k[0]), k[1])


func _make_idle() -> Animation:
	var a := Animation.new()
	a.length = 1.6
	a.loop_mode = Animation.LOOP_LINEAR
	_pos(a, "Hips", [[0.0, Vector3(0, 0.88, 0)], [0.8, Vector3(0, 0.85, 0)], [1.6, Vector3(0, 0.88, 0)]])
	_rot(a, "Spine", [[0.0, Vector3(10, 0, 0)], [0.8, Vector3(14, 2, 0)], [1.6, Vector3(10, 0, 0)]])
	_rot(a, "Head", [[0.0, Vector3(-10, -4, 3)], [0.8, Vector3(-8, 5, -4)], [1.6, Vector3(-10, -4, 3)]])
	_rot(a, "UpperArm_L", [[0.0, Vector3(45, 0, 8)], [0.8, Vector3(50, 0, 10)], [1.6, Vector3(45, 0, 8)]])
	_rot(a, "UpperArm_R", [[0.0, Vector3(45, 0, -8)], [0.8, Vector3(50, 0, -10)], [1.6, Vector3(45, 0, -8)]])
	_rot(a, "Hair", [[0.0, Vector3(0, 0, -2)], [0.8, Vector3(2, 0, 2)], [1.6, Vector3(0, 0, -2)]])
	return a


func _make_idle_male_pat() -> Animation:
	# He pats his belly and looks confused
	var a := Animation.new()
	a.length = 1.8
	a.loop_mode = Animation.LOOP_NONE
	_rot(a, "Head", [[0.0, Vector3(-8, 0, 0)], [0.45, Vector3(-12, -16, 12)], [1.2, Vector3(-10, 14, -10)], [1.8, Vector3(-8, 0, 0)]])
	_rot(a, "UpperArm_R", [[0.0, Vector3(45, 0, -8)], [0.35, Vector3(42, 24, 18)], [0.9, Vector3(42, 24, 18)], [1.8, Vector3(45, 0, -8)]])
	_rot(a, "Forearm_R", [[0.0, Vector3(15, 0, 0)], [0.35, Vector3(72, 28, 0)], [0.6, Vector3(56, 28, 0)], [0.85, Vector3(74, 28, 0)], [1.8, Vector3(15, 0, 0)]])
	_pos(a, "Belly", [[0.0, Vector3(0, 0.05, -0.14)], [0.5, Vector3(0, 0.03, -0.12)], [0.75, Vector3(0, 0.06, -0.16)], [1.8, Vector3(0, 0.05, -0.14)]])
	return a


func _make_idle_female_nails() -> Animation:
	# She checks her nails casually
	var a := Animation.new()
	a.length = 1.8
	a.loop_mode = Animation.LOOP_NONE
	_rot(a, "Head", [[0.0, Vector3(-6, 0, 0)], [0.4, Vector3(16, -18, 6)], [1.3, Vector3(14, -14, -4)], [1.8, Vector3(-6, 0, 0)]])
	_rot(a, "UpperArm_L", [[0.0, Vector3(45, 0, 8)], [0.4, Vector3(88, -24, -10)], [1.3, Vector3(84, -20, -10)], [1.8, Vector3(45, 0, 8)]])
	_rot(a, "Forearm_L", [[0.0, Vector3(15, 0, 0)], [0.4, Vector3(68, 0, 0)], [1.3, Vector3(62, 0, 0)], [1.8, Vector3(15, 0, 0)]])
	_rot(a, "Hair", [[0.0, Vector3(0, 0, 0)], [0.6, Vector3(6, 0, -8)], [1.2, Vector3(4, 0, 6)], [1.8, Vector3(0, 0, 0)]])
	return a


func _make_walk() -> Animation:
	# Shared comedy locomotion with hip sway, stiff-legged belly-lead + secondary hair/handbag bounce
	var a := Animation.new()
	a.length = 1.0
	a.loop_mode = Animation.LOOP_LINEAR
	_pos(a, "Hips", [
		[0.0, Vector3(-0.04, 0.88, 0)], [0.25, Vector3(0.0, 0.83, 0)],
		[0.5, Vector3(0.04, 0.86, 0)], [0.75, Vector3(0.0, 0.82, 0)], [1.0, Vector3(-0.04, 0.88, 0)]
	])
	_rot(a, "Hips", [[0.0, Vector3(0, 6, -5)], [0.5, Vector3(0, -6, 7)], [1.0, Vector3(0, 6, -5)]])
	_rot(a, "Spine", [[0.0, Vector3(-6, 6, 4)], [0.5, Vector3(-4, -6, -4)], [1.0, Vector3(-6, 6, 4)]]) # belly-leading lean
	_rot(a, "Chest", [[0.0, Vector3(10, 8, -4)], [0.5, Vector3(10, -8, 4)], [1.0, Vector3(10, 8, -4)]])
	_rot(a, "Head", [[0.0, Vector3(-12, -6, 6)], [0.5, Vector3(-12, 6, -6)], [1.0, Vector3(-12, -6, 6)]])
	_rot(a, "UpperArm_L", [[0.0, Vector3(64, 0, 10)], [0.5, Vector3(80, 0, 6)], [1.0, Vector3(64, 0, 10)]])
	_rot(a, "UpperArm_R", [[0.0, Vector3(78, 0, -8)], [0.5, Vector3(60, 0, -12)], [1.0, Vector3(78, 0, -8)]])
	_rot(a, "Thigh_L", [[0.0, Vector3(28, 0, 0)], [0.5, Vector3(-24, 0, 0)], [1.0, Vector3(28, 0, 0)]])
	_rot(a, "Shin_L", [[0.0, Vector3(-10, 0, 0)], [0.75, Vector3(-38, 0, 0)], [1.0, Vector3(-10, 0, 0)]])
	_rot(a, "Thigh_R", [[0.0, Vector3(-24, 0, 0)], [0.5, Vector3(28, 0, 0)], [1.0, Vector3(-24, 0, 0)]])
	_rot(a, "Shin_R", [[0.0, Vector3(-16, 0, 0)], [0.25, Vector3(-34, 0, 0)], [1.0, Vector3(-16, 0, 0)]])
	_pos(a, "Belly", [[0.0, Vector3(0, 0.06, -0.14)], [0.25, Vector3(0, 0.02, -0.17)], [0.5, Vector3(0, 0.06, -0.14)], [0.75, Vector3(0, 0.02, -0.17)], [1.0, Vector3(0, 0.06, -0.14)]])
	_rot(a, "Hair", [[0.0, Vector3(4, 0, -7)], [0.5, Vector3(-4, 0, 7)], [1.0, Vector3(4, 0, -7)]])
	_rot(a, "Handbag", [[0.0, Vector3(14, 0, -12)], [0.5, Vector3(-16, 0, 12)], [1.0, Vector3(14, 0, -12)]])
	return a


func _make_attack_male_shove() -> Animation:
	# Offended double-handed shove
	var a := Animation.new()
	a.length = 0.62
	a.loop_mode = Animation.LOOP_NONE
	_pos(a, "Hips", [[0.0, Vector3(0, 0.88, 0)], [0.25, Vector3(0, 0.90, 0.08)], [0.44, Vector3(0, 0.85, -0.14)], [0.62, Vector3(0, 0.88, 0)]])
	_rot(a, "Spine", [[0.0, Vector3(6, 0, 0)], [0.25, Vector3(-16, 0, 0)], [0.44, Vector3(26, 0, 0)], [0.62, Vector3(10, 0, 0)]])
	_rot(a, "UpperArm_L", [[0.0, Vector3(60, 0, 10)], [0.25, Vector3(40, 18, 22)], [0.44, Vector3(108, -10, 4)], [0.62, Vector3(60, 0, 10)]])
	_rot(a, "Forearm_L", [[0.0, Vector3(25, 0, 0)], [0.25, Vector3(85, 0, 0)], [0.44, Vector3(5, 0, 0)], [0.62, Vector3(20, 0, 0)]])
	_rot(a, "UpperArm_R", [[0.0, Vector3(60, 0, -10)], [0.25, Vector3(40, -18, -22)], [0.44, Vector3(108, 10, -4)], [0.62, Vector3(60, 0, -10)]])
	_rot(a, "Forearm_R", [[0.0, Vector3(25, 0, 0)], [0.25, Vector3(85, 0, 0)], [0.44, Vector3(5, 0, 0)], [0.62, Vector3(20, 0, 0)]])
	return a


func _make_attack_female_handbag() -> Animation:
	# Dramatic oversized handbag swing
	var a := Animation.new()
	a.length = 0.62
	a.loop_mode = Animation.LOOP_NONE
	_rot(a, "Spine", [[0.0, Vector3(8, 0, 0)], [0.26, Vector3(4, -28, 0)], [0.46, Vector3(20, 32, 0)], [0.62, Vector3(8, 0, 0)]])
	_rot(a, "UpperArm_R", [[0.0, Vector3(55, 0, -10)], [0.26, Vector3(120, -45, -45)], [0.46, Vector3(95, 45, 10)], [0.62, Vector3(55, 0, -10)]])
	_rot(a, "Forearm_R", [[0.0, Vector3(20, 0, 0)], [0.26, Vector3(10, 0, 0)], [0.46, Vector3(25, 0, 0)], [0.62, Vector3(20, 0, 0)]])
	_rot(a, "Handbag", [[0.0, Vector3(0, 0, 0)], [0.26, Vector3(-35, 0, -45)], [0.46, Vector3(55, 0, 20)], [0.62, Vector3(0, 0, 0)]])
	_rot(a, "Hair", [[0.0, Vector3(0, 0, 0)], [0.26, Vector3(0, 0, 12)], [0.46, Vector3(0, 0, -16)], [0.62, Vector3(0, 0, 0)]])
	return a


func _make_hit_react() -> Animation:
	var a := Animation.new()
	a.length = 0.28
	a.loop_mode = Animation.LOOP_NONE
	_rot(a, "Spine", [[0.0, Vector3(10, 0, 0)], [0.10, Vector3(-22, 8, -6)], [0.28, Vector3(10, 0, 0)]])
	_rot(a, "Head", [[0.0, Vector3(-10, 0, 0)], [0.10, Vector3(-34, 14, 0)], [0.28, Vector3(-10, 0, 0)]])
	_rot(a, "Hair", [[0.0, Vector3(0, 0, 0)], [0.10, Vector3(-18, 0, 12)], [0.28, Vector3(0, 0, 0)]])
	return a


func _make_death_male_collapse() -> Animation:
	# Theatrical slow collapse, one arm flung over his face
	var a := Animation.new()
	a.length = 1.05
	a.loop_mode = Animation.LOOP_NONE
	_pos(a, "Hips", [[0.0, Vector3(0, 0.88, 0)], [0.4, Vector3(0, 0.56, 0.14)], [0.8, Vector3(0, 0.22, 0.36)], [1.05, Vector3(0, 0.15, 0.44)]])
	_rot(a, "Hips", [[0.0, Vector3(0, 0, 0)], [0.4, Vector3(-24, 6, 0)], [0.8, Vector3(-78, 10, 4)], [1.05, Vector3(-88, 10, 4)]])
	_rot(a, "UpperArm_R", [[0.0, Vector3(50, 0, -8)], [0.35, Vector3(135, 18, 18)], [1.05, Vector3(128, 22, 22)]])
	_rot(a, "Forearm_R", [[0.0, Vector3(20, 0, 0)], [0.35, Vector3(105, 35, 0)], [1.05, Vector3(105, 35, 0)]]) # flung over face!
	_rot(a, "UpperArm_L", [[0.0, Vector3(50, 0, 8)], [0.7, Vector3(16, 0, 52)], [1.05, Vector3(8, 0, 64)]])
	return a


func _make_death_female_faint() -> Animation:
	# Dramatic faint, hand to the forehead on the way down
	var a := Animation.new()
	a.length = 1.05
	a.loop_mode = Animation.LOOP_NONE
	_pos(a, "Hips", [[0.0, Vector3(0, 0.88, 0)], [0.4, Vector3(0, 0.62, 0.12)], [0.8, Vector3(0, 0.22, 0.36)], [1.05, Vector3(0, 0.14, 0.45)]])
	_rot(a, "Hips", [[0.0, Vector3(0, 0, 0)], [0.4, Vector3(-18, -14, -10)], [0.8, Vector3(-76, -16, -12)], [1.05, Vector3(-88, -16, -12)]])
	_rot(a, "UpperArm_L", [[0.0, Vector3(50, 0, 8)], [0.25, Vector3(145, -18, -16)], [1.05, Vector3(138, -18, -16)]])
	_rot(a, "Forearm_L", [[0.0, Vector3(20, 0, 0)], [0.25, Vector3(112, -25, 0)], [1.05, Vector3(112, -25, 0)]]) # hand to forehead!
	_rot(a, "UpperArm_R", [[0.0, Vector3(50, 0, -8)], [0.7, Vector3(12, 0, -56)], [1.05, Vector3(6, 0, -68)]])
	_rot(a, "Handbag", [[0.0, Vector3(0, 0, 0)], [0.8, Vector3(28, 0, -35)], [1.05, Vector3(36, 0, -45)]])
	return a
