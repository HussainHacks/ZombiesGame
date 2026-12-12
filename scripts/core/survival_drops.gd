extends Node

const TYPES := ["MAX AMMO","DOUBLE POINTS","INSTA KILL","CARPENTER","NUKE"]
var player: PlayerController
var points: PointsManager
var pickups: Array[Node3D] = []
var countdown := 6
var double_time := 0.0
var instant_time := 0.0
var notice_time := 0.0
var notice := ""
var status := Label.new()
var clearing := false

func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(status)
	status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	status.grow_horizontal = Control.GROW_DIRECTION_BOTH
	status.position.y = 115
	status.add_theme_color_override("font_color",Color("ffe39d"))
	status.add_theme_constant_override("outline_size",5)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE

func reset() -> void:
	for item in pickups:
		item.queue_free()
	pickups.clear()
	countdown = 6
	double_time = 0
	instant_time = 0
	notice_time = 0
	status.text = ""
	if points:
		points.combat_multiplier = 1
	if player:
		player.instant_kill = false

func killed(zombie: ZombieAI) -> void:
	if clearing or not player:
		return
	countdown -= 1
	if countdown>0:
		return
	countdown = randi_range(7,13)
	var item := Node3D.new()
	add_child(item)
	item.global_position = zombie.global_position+Vector3.UP*.85
	var kind := randi_range(0,TYPES.size()-1)
	item.set_meta("kind",kind)
	item.set_meta("life",24.0)
	var gem := MeshInstance3D.new()
	gem.mesh = PrismMesh.new()
	gem.scale = Vector3(.34,.46,.34)
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission = Color.from_hsv(.09+kind*.16,.88,1)
	mat.emission_energy_multiplier = 2
	gem.material_override = mat
	item.add_child(gem)
	var title := Label3D.new()
	title.text = TYPES[kind]
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.position.y = .45
	title.font_size = 28
	item.add_child(title)
	pickups.append(item)

func _process(delta: float) -> void:
	if not player or not get_node("/root/GameState").call("is_playing"):
		return
	double_time = maxf(0,double_time-delta)
	instant_time = maxf(0,instant_time-delta)
	notice_time -= delta
	for i in range(pickups.size()-1,-1,-1):
		var item := pickups[i]
		var life := float(item.get_meta("life"))-delta
		item.set_meta("life",life)
		item.rotate_y(delta*2)
		item.visible = life>4 or sin(life*15)>0
		var near := item.global_position.distance_to(player.global_position+Vector3.UP)<1.55
		if near or life<=0:
			pickups.remove_at(i)
			item.queue_free()
			if near:
				activate(item.get_meta("kind"))
	points.combat_multiplier = 2 if double_time>0 else 1
	player.instant_kill = instant_time>0
	var labels: Array[String] = []
	if notice_time>0:
		labels.append(notice)
	if double_time>0:
		labels.append("×2  %ds"%ceili(double_time))
	if instant_time>0:
		labels.append("☠  %ds"%ceili(instant_time))
	status.text = "    ".join(labels)

func activate(kind: int) -> void:
	notice = TYPES[kind]
	notice_time = 2.2
	if DisplayServer.get_name() != "headless" and DisplayServer.tts_get_voices().size()>0:
		DisplayServer.tts_speak(notice,"",85,.6,.85)
	match kind:
		0:
			player.weapon_manager.refill_all_reserve_ammo()
		1:
			double_time = 30
		2:
			instant_time = 30
		3:
			get_tree().call_group("barricade","restore_boards")
		4:
			clearing = true
			for z in get_tree().get_nodes_in_group("zombies"):
				if z is ZombieAI and z.is_visible_in_tree() and not z.health_component.is_dead:
					z.health_component.take_damage(z.health_component.max_health,false,player)
			clearing = false
