extends Node3D
## Finger-first 3D drawing workspace.
## Android: one finger draws; two fingers pan and zoom the camera.
## Desktop: left mouse draws, right mouse orbits, middle mouse pans.

const GRID_EXTENT := 20.0
const GRID_STEP := 1.0
const STROKE_RADIUS := 0.018
const MIN_TOUCH_ZOOM_DISTANCE := 2.0
const MAX_TOUCH_ZOOM_DISTANCE := 60.0

var camera: Camera3D
var grid_root: Node3D
var stroke_root: Node3D
var drawing := false
var active_points: Array[Vector3] = []
var active_mesh_instance: MeshInstance3D
var orbiting := false
var panning := false
var last_pointer := Vector2.ZERO
var touch_points: Dictionary = {}
var previous_touch_centroid := Vector2.ZERO
var previous_touch_distance := 0.0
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
    camera_distance = clamp(camera_distance, MIN_TOUCH_ZOOM_DISTANCE, MAX_TOUCH_ZOOM_DISTANCE)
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
        _handle_screen_touch(event)
    elif event is InputEventScreenDrag:
        _handle_screen_drag(event)
    elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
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


func _handle_screen_touch(event: InputEventScreenTouch) -> void:
    if event.pressed:
        touch_points[event.index] = event.position
        if touch_points.size() == 1:
            _begin_stroke(event.position)
        elif touch_points.size() == 2:
            # A second finger changes the gesture from drawing to navigation.
            _finish_stroke()
            _reset_two_finger_gesture()
        else:
            _finish_stroke()
    else:
        touch_points.erase(event.index)
        _finish_stroke()
        if touch_points.size() == 2:
            _reset_two_finger_gesture()


func _handle_screen_drag(event: InputEventScreenDrag) -> void:
    if not touch_points.has(event.index):
        return

    if touch_points.size() == 1:
        touch_points[event.index] = event.position
        if drawing:
            _append_stroke_point(event.position)
    elif touch_points.size() == 2:
        var old_centroid := _touch_centroid()
        var old_distance := _touch_distance()
        touch_points[event.index] = event.position
        var new_centroid := _touch_centroid()
        var new_distance := _touch_distance()

        _pan_camera(new_centroid - old_centroid)
        if old_distance > 0.0 and new_distance > 0.0:
            camera_distance *= old_distance / new_distance
            _update_camera()
        previous_touch_centroid = new_centroid
        previous_touch_distance = new_distance
    else:
        touch_points[event.index] = event.position


func _reset_two_finger_gesture() -> void:
    if touch_points.size() == 2:
        previous_touch_centroid = _touch_centroid()
        previous_touch_distance = _touch_distance()


func _touch_centroid() -> Vector2:
    var points: Array = touch_points.values()
    if points.size() < 2:
        return Vector2.ZERO
    return (points[0] + points[1]) * 0.5


func _touch_distance() -> float:
    var points: Array = touch_points.values()
    if points.size() < 2:
        return 0.0
    return points[0].distance_to(points[1])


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
