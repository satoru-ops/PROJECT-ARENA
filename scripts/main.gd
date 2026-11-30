extends Node3D

const ARENA_SIZE := 44.0
const PLAYER_SPEED := 8.0
const BOT_SPEED := 4.0
const MAX_HP := 1000.0

var player: CharacterBody3D
var player_hp := MAX_HP
var player_gold := 500
var player_level := 1
var player_xp := 0
var attack_cooldown := 0.0
var skill_cooldown := 0.0
var skill2_cooldown := 0.0
var enemies: Array[Dictionary] = []
var allies: Array[Dictionary] = []
var minions: Array[Dictionary] = []
var towers: Array[Dictionary] = []
var game_time := 0.0
var wave_timer := 5.0
var move_vector := Vector2.ZERO
var hud: Label
var status_label: Label
var hp_bar: ProgressBar
var gold_label: Label
var skill_button: Button
var skill2_button: Button
var attack_button: Button
var held_dirs := {"up": false, "down": false, "left": false, "right": false}

func _ready() -> void:
	_setup_world()
	_setup_player()
	_setup_units()
	_setup_hud()
	_update_hud()

func _setup_world() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.88)
	environment.ambient_light_energy = 0.8
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.1
	add_child(sun)

	_make_box("Arena", Vector3(0, -0.6, 0), Vector3(ARENA_SIZE, 1, ARENA_SIZE), Color(0.20, 0.43, 0.25))
	# Three lanes and jungle paths are visually marked on the battlefield.
	_make_box("Mid lane", Vector3(0, -0.04, 0), Vector3(ARENA_SIZE, 0.08, 5.0), Color(0.48, 0.43, 0.34))
	_make_box("Top lane", Vector3(0, -0.03, -13), Vector3(5.0, 0.08, 18.0), Color(0.48, 0.43, 0.34))
	_make_box("Bottom lane", Vector3(0, -0.03, 13), Vector3(5.0, 0.08, 18.0), Color(0.48, 0.43, 0.34))
	for x in [-12.0, 12.0]:
		for z in [-9.0, 9.0]:
			_make_box("Jungle clearing", Vector3(x, 0.0, z), Vector3(5, 0.12, 5), Color(0.30, 0.48, 0.27))
	for i in range(14):
		var x := randf_range(-19, 19)
		var z := randf_range(-19, 19)
		if abs(x) > 5 or abs(z) > 5:
			_make_tree(Vector3(x, 0, z))

	var camera := Camera3D.new()
	camera.position = Vector3(0, 31, 24)
	camera.rotation_degrees = Vector3(-52, 0, 0)
	camera.current = true
	add_child(camera)

func _setup_player() -> void:
	player = _make_character("Player", Vector3(0, 0.8, 14), Color(0.15, 0.55, 1.0), true)
	player_hp = MAX_HP

func _setup_units() -> void:
	# Five enemy heroes and four allied bots support a first offline 5v5 test.
	for i in range(5):
		var e := _make_character("Enemy %d" % (i + 1), Vector3(-10 + i * 5, 0.8, -13), Color(0.85, 0.18, 0.18), false)
		enemies.append({"node": e, "hp": 850.0, "cooldown": randf_range(0.2, 1.5), "home": e.position})
	for i in range(4):
		var a := _make_character("Ally %d" % (i + 1), Vector3(-12 + i * 8, 0.8, 12), Color(0.2, 0.75, 0.95), false)
		allies.append({"node": a, "hp": 850.0, "cooldown": 0.0, "home": a.position})
	_make_tower(Vector3(0, 1.3, -19), false)
	_make_tower(Vector3(0, 1.3, 19), true)

func _make_character(label_text: String, pos: Vector3, tint: Color, is_player: bool) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.name = label_text.replace(" ", "")
	body.position = pos
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.65
	capsule.height = 1.8
	mesh.mesh = capsule
	mesh.material_override = _material(tint)
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.65
	shape.height = 1.8
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	return body

func _make_box(label_text: String, pos: Vector3, size: Vector3, tint: Color) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = label_text
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = pos
	mesh.material_override = _material(tint)
	add_child(mesh)

func _make_tree(pos: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.18
	cylinder.bottom_radius = 0.28
	cylinder.height = 1.8
	trunk.mesh = cylinder
	trunk.position = pos + Vector3(0, 0.9, 0)
	trunk.material_override = _material(Color(0.30, 0.18, 0.08))
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	crown.mesh = sphere
	crown.position = pos + Vector3(0, 2.1, 0)
	crown.material_override = _material(Color(0.10, 0.32, 0.13))
	add_child(crown)

func _make_tower(pos: Vector3, friendly: bool) -> void:
	var tower := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.65
	cylinder.bottom_radius = 0.9
	cylinder.height = 2.6
	tower.mesh = cylinder
	tower.position = pos
	tower.material_override = _material(Color(0.15, 0.65, 1.0) if friendly else Color(0.95, 0.25, 0.18))
	add_child(tower)
	towers.append({"node": tower, "hp": 2200.0, "friendly": friendly, "cooldown": 0.0})

func _material(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.82
	return mat

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 14)
	panel.custom_minimum_size = Vector2(350, 108)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	hud = Label.new()
	hud.text = "PROJECT ARENA"
	column.add_child(hud)
	hp_bar = ProgressBar.new()
	hp_bar.max_value = MAX_HP
	hp_bar.value = player_hp
	hp_bar.custom_minimum_size = Vector2(320, 18)
	column.add_child(hp_bar)
	gold_label = Label.new()
	column.add_child(gold_label)
	status_label = Label.new()
	status_label.position = Vector2(0, 125)
	status_label.text = "WASD / ok tuşları: hareket  •  Space: saldırı  •  Q/E: yetenek"
	column.add_child(status_label)

	var controls := HBoxContainer.new()
	controls.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	controls.position = Vector2(-440, -105)
	controls.add_theme_constant_override("separation", 12)
	layer.add_child(controls)
	_add_dir_button(controls, "↑", "up")
	_add_dir_button(controls, "↓", "down")
	_add_dir_button(controls, "←", "left")
	_add_dir_button(controls, "→", "right")
	attack_button = _add_action_button(controls, "SALDIR", _attack)
	skill_button = _add_action_button(controls, "Q • YETENEK", _skill_one)
	skill2_button = _add_action_button(controls, "E • ALAN", _skill_two)

func _add_dir_button(parent: Control, caption: String, direction: String) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(54, 54)
	parent.add_child(button)
	button.button_down.connect(func(): held_dirs[direction] = true)
	button.button_up.connect(func(): held_dirs[direction] = false)

func _add_action_button(parent: Control, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(90, 62)
	parent.add_child(button)
	button.pressed.connect(callback)
	return button

func _physics_process(delta: float) -> void:
	game_time += delta
	attack_cooldown = maxf(0, attack_cooldown - delta)
	skill_cooldown = maxf(0, skill_cooldown - delta)
	skill2_cooldown = maxf(0, skill2_cooldown - delta)
	var direction := Vector2.ZERO
	direction.x = float(held_dirs["right"]) - float(held_dirs["left"])
	direction.y = float(held_dirs["down"]) - float(held_dirs["up"])
	if Input.is_action_pressed("ui_right"): direction.x += 1
	if Input.is_action_pressed("ui_left"): direction.x -= 1
	if Input.is_action_pressed("ui_down"): direction.y += 1
	if Input.is_action_pressed("ui_up"): direction.y -= 1
	if direction.length() > 1: direction = direction.normalized()
	player.velocity = Vector3(direction.x * PLAYER_SPEED, 0, direction.y * PLAYER_SPEED)
	player.move_and_slide()
	player.position.x = clampf(player.position.x, -21, 21)
	player.position.z = clampf(player.position.z, -21, 21)
	if Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_SPACE):
		_attack()
	if Input.is_key_pressed(KEY_Q) and skill_cooldown <= 0:
		_skill_one()
	if Input.is_key_pressed(KEY_E) and skill2_cooldown <= 0:
		_skill_two()
	_update_bots(delta)
	_update_minions(delta)
	_update_towers(delta)
	wave_timer -= delta
	if wave_timer <= 0:
		_spawn_wave()
		wave_timer = 22.0
	_update_hud()

func _attack() -> void:
	if attack_cooldown > 0: return
	attack_cooldown = 0.55
	var target_index := _nearest_enemy(4.2)
	if target_index >= 0:
		enemies[target_index]["hp"] -= 125.0
		if enemies[target_index]["hp"] <= 0:
			var dead: Node3D = enemies[target_index]["node"]
			dead.queue_free()
			enemies.remove_at(target_index)
			player_gold += 180
			player_xp += 120
			_check_level()

func _skill_one() -> void:
	if skill_cooldown > 0: return
	skill_cooldown = 5.0
	var target_index := _nearest_enemy(7.0)
	if target_index >= 0:
		enemies[target_index]["hp"] -= 260.0
		if enemies[target_index]["hp"] <= 0:
			var dead: Node3D = enemies[target_index]["node"]
			dead.queue_free()
			enemies.remove_at(target_index)
			player_gold += 180
			player_xp += 120
			_check_level()
	status_label.text = "Q yeteneği kullanıldı! Bekleme: 5 sn"

func _skill_two() -> void:
	if skill2_cooldown > 0: return
	skill2_cooldown = 9.0
	for i in range(enemies.size() - 1, -1, -1):
		var data: Dictionary = enemies[i]
		var node: Node3D = data["node"]
		if player.global_position.distance_to(node.global_position) <= 5.5:
			data["hp"] -= 170.0
			enemies[i] = data
			if data["hp"] <= 0:
				node.queue_free()
				enemies.remove_at(i)
				player_gold += 180
				player_xp += 120
				_check_level()
	status_label.text = "E alan yeteneği kullanıldı! Bekleme: 9 sn"

func _nearest_enemy(max_distance: float) -> int:
	var best := -1
	var best_distance := max_distance
	for i in range(enemies.size()):
		var node: Node3D = enemies[i]["node"]
		var distance := player.global_position.distance_to(node.global_position)
		if distance < best_distance:
			best_distance = distance
			best = i
	return best

func _update_bots(delta: float) -> void:
	for i in range(enemies.size()):
		var data: Dictionary = enemies[i]
		var node: CharacterBody3D = data["node"]
		var to_player := player.global_position - node.global_position
		if to_player.length() > 2.4:
			node.velocity = to_player.normalized() * BOT_SPEED
			node.move_and_slide()
		else:
			data["cooldown"] -= delta
			if data["cooldown"] <= 0:
				player_hp = maxf(0, player_hp - 22)
				data["cooldown"] = 1.4
		enemies[i] = data
	for i in range(allies.size()):
		var ally: CharacterBody3D = allies[i]["node"]
		var target := _nearest_enemy_for(ally.global_position, 8.0)
		if target >= 0:
			var foe: Node3D = enemies[target]["node"]
			var diff := foe.global_position - ally.global_position
			if diff.length() > 2.8:
				ally.velocity = diff.normalized() * BOT_SPEED
				ally.move_and_slide()

func _nearest_enemy_for(origin: Vector3, distance_limit: float) -> int:
	var best := -1
	var best_distance := distance_limit
	for i in range(enemies.size()):
		var node: Node3D = enemies[i]["node"]
		var d := origin.distance_to(node.global_position)
		if d < best_distance:
			best_distance = d
			best = i
	return best

func _spawn_wave() -> void:
	for side in [-1, 1]:
		for lane_offset in [-1.0, 0.0, 1.0]:
			var z: float = lane_offset * 13.0
			var x := -18.0 if side == -1 else 18.0
			var tint := Color(0.2, 0.65, 1.0) if side == -1 else Color(1.0, 0.55, 0.18)
			var body := _make_character("Minion", Vector3(x, 0.7, z), tint, false)
			minions.append({"node": body, "hp": 220.0, "direction": 1.0 if side == -1 else -1.0, "lane_z": z})

func _update_minions(delta: float) -> void:
	for i in range(minions.size() - 1, -1, -1):
		var data: Dictionary = minions[i]
		var node: CharacterBody3D = data["node"]
		node.position.x += data["direction"] * 2.4 * delta
		if absf(node.position.x) > 22:
			node.queue_free()
			minions.remove_at(i)

func _update_towers(delta: float) -> void:
	for i in range(towers.size()):
		var data: Dictionary = towers[i]
		data["cooldown"] -= delta
		# Towers fire only at opposing minions or heroes inside their short range.
		if data["cooldown"] <= 0:
			var tower: Node3D = data["node"]
			var target_found := false
			for m in minions:
				var minion: Node3D = m["node"]
				if tower.global_position.distance_to(minion.global_position) < 7.0:
					target_found = true
					break
			if target_found:
				data["cooldown"] = 1.1
		towers[i] = data

func _check_level() -> void:
	var needed := player_level * 250
	if player_xp >= needed:
		player_xp -= needed
		player_level += 1
		player_hp = minf(MAX_HP, player_hp + 180)
		status_label.text = "Seviye yükseldi: %d" % player_level

func _update_hud() -> void:
	hp_bar.value = player_hp
	gold_label.text = "Can: %d / %d    Altın: %d    Seviye: %d    Rakip: %d" % [int(player_hp), int(MAX_HP), player_gold, player_level, enemies.size()]
	if player_hp <= 0:
		status_label.text = "Yenildin! Prototip maçını yeniden başlatmak için oyunu çalıştır."
	if skill_button:
		skill_button.text = "Q • %d sn" % ceili(skill_cooldown) if skill_cooldown > 0 else "Q • YETENEK"
	if skill2_button:
		skill2_button.text = "E • %d sn" % ceili(skill2_cooldown) if skill2_cooldown > 0 else "E • ALAN"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		get_tree().reload_current_scene()
