extends Node3D
## Early cross-platform 3D drawing workspace.
## Mouse input is used on desktop; touch input is supported on Android.

const GRID_EXTENT := 20.0
const GRID_STEP := 1.0
const STROKE_RADIUS := 0.018

var camera: Camera3D
var grid_root: Node3D
var stroke_root: Node3D
var drawing := false
var active_points: Array[Vector3] = []
var active_mesh_instance: MeshInstance3D
var orbiting := false
var panning := false
var last_pointer := Vector2.ZERO
var orbit_yaw := 0.65
var orbit_pitch := -0.55
var camera_distance := 15.0
var camera_target := Vector3.ZERO


func _ready() -> void:
    _create_camera()
    _create_lighting()
    _create_grid()
    stroke_root = Node3D.new()
    stroke_root.name = "Strokes"
    add_child(stroke_root)
    _update_camera()


func _create_camera() -> void:
    camera = Camera3D.new()
    camera.name = "WorkspaceCamera"
    camera.current = true
    camera.fov = 50.0
    add_child(camera)


func _create_lighting() -> void:
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
    light.light_energy = 1.2
    add_child(light)


func _create_grid() -> void:
    grid_root = Node3D.new()
    grid_root.name = "Guides"
    add_child(grid_root)

    var mesh := ImmediateMesh.new()
    mesh.surface_begin(Mesh.PRIMITIVE_LINES)
    for i in range(-int(GRID_EXTENT), int(GRID_EXTENT) + 1):
        var major := i == 0
        var shade := 0.28 if major else (0.13 if i % 5 == 0 else 0.075)
        var color := Color(shade, shade * 1.15, shade * 1.35, 1.0)
        mesh.surface_set_color(color)
        mesh.surface_add_vertex(Vector3(float(i), 0.0, -GRID_EXTENT))
        mesh.surface_add_vertex(Vector3(float(i), 0.0, GRID_EXTENT))
        mesh.surface_add_vertex(Vector3(-GRID_EXTENT, 0.0, float(i)))
        mesh.surface_add_vertex(Vector3(GRID_EXTENT, 0.0, float(i)))
    mesh.surface_end()

    var grid_instance := MeshInstance3D.new()
    grid_instance.mesh = mesh
    grid_root.add_child(grid_instance)

    _add_axis(Vector3(1, 0, 0), Color(0.9, 0.25, 0.22))
    _add_axis(Vector3(0, 1, 0), Color(0.25, 0.85, 0.42))
    _add_axis(Vector3(0, 0, 1), Color(0.25, 0.55, 1.0))


func _add_axis(direction: Vector3, color: Color) -> void:
    var mesh := ImmediateMesh.new()
    mesh.surface_begin(Mesh.PRIMITIVE_LINES)
    mesh.surface_set_color(color)
    mesh.surface_add_vertex(-direction * GRID_EXTENT)
    mesh.surface_add_vertex(direction * GRID_EXTENT)
    mesh.surface_end()
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    grid_root.add_child(instance)


func _update_camera() -> void:
    orbit_pitch = clamp(orbit_pitch, -1.45, -0.08)
    camera_distance = clamp(camera_distance, 2.0, 60.0)
    var offset := Vector3(
        sin(orbit_yaw) * cos(orbit_pitch),
        -sin(orbit_pitch),
        cos(orbit_yaw) * cos(orbit_pitch)
    ) * camera_distance
    camera.position = camera_target + offset
    camera.look_at(camera_target, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        _handle_mouse_button(event)
    elif event is InputEventMouseMotion:
        _handle_pointer_motion(event.position, event.relative)
    elif event is InputEventScreenTouch:
        if event.pressed:
            last_pointer = event.position
            _begin_stroke(event.position)
        else:
            _finish_stroke()
    elif event is InputEventScreenDrag:
        _handle_touch_drag(event.position, event.relative)
    elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        drawing = false
        _finish_stroke()


func _handle_mouse_button(event: InputEventMouseButton) -> void:
    if event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            _begin_stroke(event.position)
        else:
            _finish_stroke()
    elif event.button_index == MOUSE_BUTTON_RIGHT:
        orbiting = event.pressed
        last_pointer = event.position
    elif event.button_index == MOUSE_BUTTON_MIDDLE:
        panning = event.pressed
        last_pointer = event.position
    elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
        camera_distance *= 0.9
        _update_camera()
    elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
        camera_distance *= 1.1
        _update_camera()


func _handle_pointer_motion(position: Vector2, relative: Vector2) -> void:
    if orbiting:
        orbit_yaw -= relative.x * 0.008
        orbit_pitch -= relative.y * 0.008
        _update_camera()
    elif panning:
        _pan_camera(relative)
    elif drawing:
        _append_stroke_point(position)
    last_pointer = position


func _handle_touch_drag(position: Vector2, relative: Vector2) -> void:
    # One-finger touch draws. Multi-touch gesture navigation will be added
    # in the dedicated gesture controller milestone.
    if drawing:
        _append_stroke_point(position)
    last_pointer = position


func _pan_camera(relative: Vector2) -> void:
    var right := camera.global_transform.basis.x
    var up := camera.global_transform.basis.y
    var scale := camera_distance * 0.0018
    camera_target -= right * relative.x * scale
    camera_target += up * relative.y * scale
    _update_camera()


func _screen_to_ground(screen_position: Vector2) -> Variant:
    var origin := camera.project_ray_origin(screen_position)
    var direction := camera.project_ray_normal(screen_position)
    var plane := Plane(Vector3.UP, 0.0)
    return plane.intersects_ray(origin, direction)


func _begin_stroke(screen_position: Vector2) -> void:
    var hit = _screen_to_ground(screen_position)
    if hit == null:
        return
    drawing = true
    active_points.clear()
    active_points.append(hit)
    active_mesh_instance = MeshInstance3D.new()
    stroke_root.add_child(active_mesh_instance)
    _rebuild_active_stroke()


func _append_stroke_point(screen_position: Vector2) -> void:
    if not drawing:
        return
    var hit = _screen_to_ground(screen_position)
    if hit == null:
        return
    if active_points.is_empty() or active_points[-1].distance_to(hit) > 0.035:
        active_points.append(hit)
        _rebuild_active_stroke()


func _finish_stroke() -> void:
    drawing = false
    active_mesh_instance = null
    active_points.clear()


func _rebuild_active_stroke() -> void:
    if active_mesh_instance == null or active_points.size() < 2:
        return
    var mesh := ImmediateMesh.new()
    mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
    mesh.surface_set_color(Color(0.22, 0.82, 1.0, 1.0))
    for point in active_points:
        mesh.surface_add_vertex(point + Vector3.UP * 0.025)
    mesh.surface_end()
    active_mesh_instance.mesh = mesh
