extends CharacterBody3D

@export var speed := 4.2
@export var mouse_sensitivity := 0.0022
@export var touch_sensitivity := 0.004
var gravity := 18.0
var camera: Camera3D
var pitch := 0.0
var touch_look_id := -1
var last_touch := Vector2.ZERO

func _ready():
    camera = get_node("Camera3D")
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not OS.has_feature("android") else Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event):
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative, mouse_sensitivity)
    elif event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_LEFT and not OS.has_feature("android"):
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    elif event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
                touch_look_id = event.index
                last_touch = event.position
        elif event.index == touch_look_id:
            touch_look_id = -1
    elif event is InputEventScreenDrag and event.index == touch_look_id:
        var delta := event.position - last_touch
        last_touch = event.position
        _look(delta, touch_sensitivity)

func _look(delta: Vector2, sensitivity: float):
    rotate_y(-delta.x * sensitivity)
    pitch = clamp(pitch - delta.y * sensitivity, deg_to_rad(-72), deg_to_rad(72))
    camera.rotation.x = pitch

func _physics_process(delta):
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = -0.2
    var input_dir := Vector2(
        Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
        Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    )
    var dir := (transform.basis * Vector3(input_dir.x,0,input_dir.y)).normalized()
    if dir:
        velocity.x = dir.x * speed
        velocity.z = dir.z * speed
    else:
        velocity.x = move_toward(velocity.x,0,speed*5*delta)
        velocity.z = move_toward(velocity.z,0,speed*5*delta)
    move_and_slide()
