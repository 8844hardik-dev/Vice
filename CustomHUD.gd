extends CanvasLayer
## Top-Left Minimap + Health + Police Stars, Clickable Full Map with GPS Pin,
## and Drag/Resize Customizable Glassmorphic Action Buttons.

const HUD_SAVE_PATH := "user://hud_layout.json"

@onready var minimap_btn: Button = $TopLeftCluster/MinimapButton
@onready var health_bar: ProgressBar = $TopLeftCluster/HealthBar
@onready var stars_label: Label = $TopLeftCluster/StarsLabel
@onready var full_map_overlay: Control = $FullMapOverlay
@onready var pin_marker: ColorRect = $FullMapOverlay/MapCanvas/WaypointPin
@onready var customizer_bar: HBoxContainer = $CustomizerBar
@onready var action_buttons_root: Control = $ActionButtons

var edit_mode: bool = false
var selected_btn: Control = null
var _drag_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	if full_map_overlay:
		full_map_overlay.visible = false
	if customizer_bar:
		customizer_bar.visible = false
	_load_layout()

func set_health(val: float) -> void:
	if health_bar:
		health_bar.value = clamp(val, 0.0, 100.0)

func set_wanted_stars(stars: int) -> void:
	if stars_label:
		stars_label.text = "* ".repeat(clamp(stars, 0, 5))

func _on_minimap_pressed() -> void:
	if full_map_overlay:
		full_map_overlay.visible = not full_map_overlay.visible

func _on_map_canvas_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if pin_marker:
			pin_marker.position = event.position - pin_marker.size * 0.5
			pin_marker.visible = true

func toggle_edit_mode() -> void:
	edit_mode = not edit_mode
	if customizer_bar:
		customizer_bar.visible = edit_mode
	if not edit_mode:
		_save_layout()

func on_button_gui_input(event: InputEvent, btn: Control) -> void:
	if not edit_mode:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			selected_btn = btn
			_drag_offset = btn.global_position - event.global_position
		else:
			selected_btn = null
	elif event is InputEventMouseMotion and selected_btn == btn:
		btn.global_position = event.global_position + _drag_offset

func set_selected_scale(s: float) -> void:
	if selected_btn:
		selected_btn.scale = Vector2(s, s)

func _save_layout() -> void:
	if not action_buttons_root:
		return
	var data := {}
	for child in action_buttons_root.get_children():
		if child is Control:
			data[child.name] = {
				"x": child.position.x, "y": child.position.y,
				"s": child.scale.x, "a": child.modulate.a
			}
	var f := FileAccess.open(HUD_SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func _load_layout() -> void:
	if not FileAccess.file_exists(HUD_SAVE_PATH) or not action_buttons_root:
		return
	var f := FileAccess.open(HUD_SAVE_PATH, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		for k in data.keys():
			var node := action_buttons_root.get_node_or_null(str(k))
			if node is Control:
				node.position = Vector2(data[k]["x"], data[k]["y"])
				var s := float(data[k].get("s", 1.0))
				node.scale = Vector2(s, s)
				node.modulate.a = float(data[k].get("a", 0.85))
