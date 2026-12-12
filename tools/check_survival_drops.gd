extends SceneTree

func _initialize() -> void:
	call_deferred("check")

func check() -> void:
	var arena := preload("res://scenes/environment/greybox_compound.tscn").instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	var ac := arena.get_node("ArenaController") as ArenaController
	var player := arena.get_node("Player") as PlayerController
	var pm := arena.get_node("PointsManager") as PointsManager
	var board := get_first_node_in_group("barricade") as Barricade
	var enemy := preload("res://scenes/enemies/zombie_standard.tscn").instantiate() as ZombieAI
	arena.add_child(enemy)
	enemy.global_position = player.global_position
	enemy.set_hound(true)
	assert(enemy.hound.visible and not enemy.visual.visible)
	enemy.reset_for_pool(player.global_position)
	assert(not enemy.hound.visible and enemy.visual.visible and enemy.head_hitbox.position==Vector3.ZERO)
	var drops := ac.drops
	var gun := player.weapon_manager.active_weapon
	gun.reserve_ammo = 0
	ac._on_round_end(5)
	assert(gun.reserve_ammo>0)
	gun.reserve_ammo = 0
	drops.activate(0)
	assert(gun.reserve_ammo>0)
	drops.activate(1)
	drops.activate(2)
	drops._process(.1)
	assert(pm.reward_zombie_hit(enemy)==20 and player.instant_kill)
	drops._process(30)
	assert(pm.reward_zombie_hit(enemy)==10 and not player.instant_kill)
	board.damage_board()
	board.rewards_granted_this_round = 3
	drops.activate(3)
	assert(board.intact_boards==board.max_boards and board.rewards_granted_this_round==3)
	drops.countdown = 1
	drops.killed(enemy)
	assert(drops.pickups.size()==1)
	drops._process(.1)
	assert(drops.pickups.is_empty())
	drops.activate(4)
	assert(enemy.health_component.is_dead)
	drops.activate(1)
	drops.activate(2)
	drops._process(.1)
	ac.restart_run()
	assert(not player.instant_kill and pm.combat_multiplier==1 and drops.status.text=="")
	var panel := arena.get_node("PowerPanel")
	panel.interact(player)
	assert(panel.powered and player.revive_ready)
	pm.balance = 1000
	panel.interact(player)
	assert(pm.balance==250 and panel.fence.visible)
	player.player_health.take_damage(5000)
	assert(player.downed and not player.is_dead)
	Input.action_press("interact")
	player._update_revive(2.6)
	Input.action_release("interact")
	assert(not player.downed and player.grace>0 and not player.revive_ready)
	ac.restart_run()
	assert(not panel.powered and not panel.fence.visible and player.grace==0)
	print("PASS: five drops, expiry, cap, power, trap, revive and restart")
	arena.queue_free()
	await process_frame
	quit()
