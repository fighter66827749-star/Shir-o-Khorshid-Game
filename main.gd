extends Node3D

var player
var status_label: Label
var objective_label: Label
var dialog_panel: Panel
var completed := false
var near_safe := false

func _ready():
    _build_world()
    _build_player()
    _build_ui()
    _set_status("به سمت نقطه امن برو. با دکمه تعامل می‌توانی محیط را بررسی کنی.")

func _mat(color: Color, roughness := 1.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, name := "Block"):
    var mesh := MeshInstance3D.new()
    var shape := BoxMesh.new()
    shape.size = size
    mesh.mesh = shape
    mesh.material_override = _mat(color)
    mesh.position = pos
    mesh.name = name
    parent.add_child(mesh)
    var body := StaticBody3D.new()
    body.position = pos
    var col := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    col.shape = box
    body.add_child(col)
    parent.add_child(body)
    return mesh

func _build_world():
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    e.sky.sky_material = ProceduralSkyMaterial.new()
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.48, 0.52, 0.62)
    e.ambient_light_energy = 0.65
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.environment = e
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_color = Color(1.0, 0.77, 0.57)
    sun.light_energy = 1.25
    add_child(sun)

    _box(self, Vector3(48, 0.4, 48), Vector3(0, -0.25, 0), Color(0.25,0.29,0.31), "Ground")
    # City blocks flanking a central street
    for side in [-1, 1]:
        for i in range(5):
            var z := -17.0 + float(i) * 8.0
            var h := 5.0 + float((i * 3 + (side + 1)) % 4) * 1.1
            var x := float(side) * 10.5
            var b := _box(self, Vector3(8.0, h, 6.2), Vector3(x, h/2.0, z), 
                [Color(0.58,0.48,0.38), Color(0.43,0.48,0.52), Color(0.62,0.57,0.46)][i%3],
                "LowPolyBuilding")
            # Facade windows
            for wx in [-2.0, 0.0, 2.0]:
                for wy in [1.5, 3.4]:
                    if wy < h:
                        var win := MeshInstance3D.new()
                        var wm := BoxMesh.new()
                        wm.size = Vector3(0.85,0.85,0.12)
                        win.mesh = wm
                        win.material_override = _mat(Color(0.13,0.22,0.30))
                        win.position = Vector3(x+wx, wy, z-3.12)
                        add_child(win)
            # Rooftop silhouette
            _box(self, Vector3(8.2,0.35,6.4), Vector3(x,h+0.17,z), Color(0.31,0.34,0.37), "Roof")

    # street markings and lamps
    for z in range(-20, 22, 5):
        _box(self, Vector3(0.18,0.03,2.2), Vector3(0,0.0,float(z)), Color(0.78,0.72,0.55), "RoadMark")
    for z in [-14,-2,10]:
        for x in [-5.8,5.8]:
            _box(self, Vector3(0.18,3.4,0.18), Vector3(x,1.7,z), Color(0.16,0.19,0.22), "LampPost")
            _box(self, Vector3(0.8,0.18,0.4), Vector3(x,3.45,z), Color(0.96,0.72,0.38), "Lamp")

    # Safe point: glowing gold marker
    var marker := MeshInstance3D.new()
    var cyl := CylinderMesh.new()
    cyl.top_radius = 0.9
    cyl.bottom_radius = 1.1
    cyl.height = 0.12
    marker.mesh = cyl
    marker.material_override = _mat(Color(0.92,0.66,0.22))
    marker.position = Vector3(0,0.12,-19)
    marker.name = "SafeMarker"
    add_child(marker)
    var light := OmniLight3D.new()
    light.position = Vector3(0,1.6,-19)
    light.light_color = Color(1,0.68,0.25)
    light.light_energy = 1.7
    light.omni_range = 7
    add_child(light)

    # Simple Persian street signs / slogans as 3D placards
    _sign(Vector3(-6,2.4,-8), "زن، زندگی، آزادی")
    _sign(Vector3(6,2.4,7), "جاوید شاه")
    _sign(Vector3(-6,2.4,14), "مرگ بر دیکتاتور")

func _sign(pos: Vector3, words: String):
    _box(self, Vector3(0.12,1.15,4.2), pos, Color(0.18,0.20,0.23), "WallSign")
    var label3d := Label3D.new()
    label3d.text = words
    label3d.font_size = 48
    label3d.pixel_size = 0.012
    label3d.modulate = Color(1.0,0.82,0.48)
    label3d.position = pos + Vector3(0.09,0,0)
    label3d.rotation.y = PI/2
    add_child(label3d)

func _build_player():
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0,1.0,17)
    add_child(player)
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.8
    collision.shape = capsule
    player.add_child(collision)
    var camera := Camera3D.new()
    camera.position = Vector3(0,0.62,0)
    camera.current = true
    camera.fov = 78
    player.add_child(camera)
    player.set_script(load("res://scripts/player.gd"))

func _build_ui():
    var layer := CanvasLayer.new()
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(root)

    objective_label = Label.new()
    objective_label.text = "مأموریت: به نشان طلایی در انتهای خیابان برس."
    objective_label.position = Vector2(18,16)
    objective_label.add_theme_font_size_override("font_size", 20)
    objective_label.add_theme_color_override("font_color", Color(1,0.88,0.62))
    root.add_child(objective_label)

    status_label = Label.new()
    status_label.position = Vector2(18,52)
    status_label.size = Vector2(650,60)
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_font_size_override("font_size", 16)
    status_label.add_theme_color_override("font_color", Color(0.92,0.94,0.98))
    root.add_child(status_label)

    var hint := Label.new()
    hint.text = "PC: WASD + ماوس | موبایل: دکمه‌های پایین چپ + کشیدن سمت راست"
    hint.anchor_left = 0.5
    hint.anchor_top = 1.0
    hint.anchor_right = 0.5
    hint.anchor_bottom = 1.0
    hint.position = Vector2(-260,-36)
    hint.size = Vector2(520,28)
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_font_size_override("font_size", 13)
    hint.add_theme_color_override("font_color", Color(0.8,0.84,0.9))
    root.add_child(hint)

    _make_touch_button(root, "▲", Vector2(88,-145), "move_forward")
    _make_touch_button(root, "▼", Vector2(88,-70), "move_back")
    _make_touch_button(root, "◀", Vector2(18,-70), "move_left")
    _make_touch_button(root, "▶", Vector2(158,-70), "move_right")
    var interact := Button.new()
    interact.text = "تعامل"
    interact.position = Vector2(-132,-94)
    interact.size = Vector2(112,54)
    interact.anchor_left = 1
    interact.anchor_right = 1
    interact.anchor_top = 1
    interact.anchor_bottom = 1
    interact.add_theme_font_size_override("font_size", 18)
    interact.button_down.connect(func(): Input.action_press("interact"))
    interact.button_up.connect(func(): Input.action_release("interact"))
    root.add_child(interact)

func _make_touch_button(root: Control, caption: String, offset: Vector2, action: String):
    var b := Button.new()
    b.text = caption
    b.position = offset
    b.size = Vector2(62,58)
    b.anchor_top = 1
    b.anchor_bottom = 1
    b.add_theme_font_size_override("font_size", 22)
    b.button_down.connect(func(): Input.action_press(action))
    b.button_up.connect(func(): Input.action_release(action))
    root.add_child(b)

func _set_status(t: String):
    if is_instance_valid(status_label):
        status_label.text = t

func _process(_delta):
    if player:
        var p: Vector3 = player.global_position
        near_safe = Vector2(p.x,p.z).distance_to(Vector2(0,-19)) < 2.2
        if near_safe and not completed:
            completed = true
            objective_label.text = "مأموریت کامل شد!"
            _set_status("به نقطه امن رسیدی. این پایان نمونه سه‌بعدی آزمایشی است.")
        elif Input.is_action_just_pressed("interact"):
            if near_safe:
                _set_status("نقطه امن؛ مأموریت با موفقیت تمام شد.")
            else:
                _set_status("خیابان را بررسی کن و به نشان طلایی انتهای مسیر برس.")
