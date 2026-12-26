extends Node3D
# GLOCKPIX Player: builds the world in code, loads level.json, and handles
# touch (mobile) or WASD + Space (PC) controls.

const SPEED := 8.0
const JUMP_VELOCITY := 7.0
const GRAVITY := 20.0

var player: CharacterBody3D
var cam: Camera3D
var hud: Label
var is_mobile := false

# Touch state
var stick := Vector2.ZERO
var stick_origin := Vector2.ZERO
var touch_index := -1
var jump_requested := false

func _ready() -> void:
	is_mobile = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	build_world()
	build_hud()
	load_level("res://level.json")

func build_world() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, 30, 0)
	add_child(light)

	cam = Camera3D.new()
	add_child(cam)

	# Player
	player = CharacterBody3D.new()
	player.position = Vector3(0, 2, 0)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.height = 2.0
	cap.radius = 0.5
	col.shape = cap
	player.add_child(col)
	var mesh := MeshInstance3D.new()
	var cap_mesh := CapsuleMesh.new()
	cap_mesh.height = 2.0
	cap_mesh.radius = 0.5
	mesh.mesh = cap_mesh
	player.add_child(mesh)
	add_child(player)

func build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(20, 20)
	hud.add_theme_font_size_override("font_size", 22)
	if is_mobile:
		hud.text = "Left side: move  ·  Right side: jump"
	else:
		hud.text = "W A S D: move  ·  Space: jump"
	layer.add_child(hud)

# Loads boxes from level.json: [{ "pos":[x,y,z], "size":[x,y,z], "color":"#rrggbb" }]
func load_level(path: String) -> void:
	if not FileAccess.file_exists(path):
		push_warning("level.json not found")
		return
	var text := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_ARRAY:
		push_warning("level.json must be a list of parts")
		return
	for part in data:
		add_box(Vector3(part.pos[0], part.pos[1], part.pos[2]),
				Vector3(part.size[0], part.size[1], part.size[2]),
				Color(part.color))

func add_box(pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	body.add_child(mesh)
	add_child(body)

func _input(event: InputEvent) -> void:
	if not is_mobile:
		return
	var half := get_viewport().get_visible_rect().size.x / 2.0
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < half and touch_index == -1:
				touch_index = event.index
				stick_origin = event.position
				stick = Vector2.ZERO
			else:
				jump_requested = true
		elif event.index == touch_index:
			touch_index = -1
			stick = Vector2.ZERO
	elif event is InputEventScreenDrag:
		if event.index == touch_index:
			stick = ((event.position - stick_origin) / 80.0).limit_length(1.0)

func _physics_process(delta: float) -> void:
	var dir := Vector3.ZERO
	var want_jump := false
	if is_mobile:
		dir = Vector3(stick.x, 0, stick.y)
		want_jump = jump_requested
		jump_requested = false
	else:
		if Input.is_key_pressed(KEY_W): dir.z -= 1
		if Input.is_key_pressed(KEY_S): dir.z += 1
		if Input.is_key_pressed(KEY_A): dir.x -= 1
		if Input.is_key_pressed(KEY_D): dir.x += 1
		want_jump = Input.is_key_pressed(KEY_SPACE)
	dir = dir.normalized() if dir.length() > 1.0 else dir

	player.velocity.x = dir.x * SPEED
	player.velocity.z = dir.z * SPEED
	if player.is_on_floor():
		if want_jump:
			player.velocity.y = JUMP_VELOCITY
	else:
		player.velocity.y -= GRAVITY * delta
	player.move_and_slide()

	cam.position = player.position + Vector3(0, 6, 10)
	cam.look_at(player.position + Vector3(0, 1, 0))
