extends Control
## GTA-style Loading Screen: builds 4GB/8GB swap cache with in-game warning,
## streams MainWorld.tscn, and transitions smoothly.

const MAIN_SCENE := "res://MainWorld.tscn"

@onready var progress_bar: ProgressBar = $Panel/VBox/ProgressBar
@onready var status_label: Label = $Panel/VBox/StatusLabel
@onready var warning_label: Label = $Panel/VBox/WarningBox/WarningLabel
@onready var tip_label: Label = $Panel/VBox/TipLabel

var _loading_world := false
var _tips := [
	"TIP: Tap the Top-Left Minimap anytime to open the full island map and drop a GPS pin.",
	"TIP: On 4 GB RAM devices, enabling Swap unlocks high-detail reflections & lighting.",
	"TIP: Use the Military Jet's Bomb button (B) to scatter traffic below.",
	"TIP: Drag & resize any HUD button inside Settings -> Customize Layout."
]

func _ready() -> void:
	tip_label.text = _tips[randi() % _tips.size()]
	if DeviceTier.is_low_ram_tier and DeviceTier.swap_enabled:
		warning_label.text = "NOTICE: Creating %d GB Virtual Swap Cache for smooth 30 FPS playback. It will auto-delete when you close the game." % DeviceTier.swap_budget_gb
	else:
		warning_label.text = "6/8 GB RAM Tier active: 1080p, 30 FPS cap, Swap disabled."

	await DeviceTier.create_swap_cache(_on_swap_progress)
	ResourceLoader.load_threaded_request(MAIN_SCENE)
	_loading_world = true

func _on_swap_progress(ratio: float, msg: String) -> void:
	progress_bar.value = ratio * 50.0
	status_label.text = msg

func _process(_delta: float) -> void:
	if not _loading_world:
		return
	var prog := []
	var st := ResourceLoader.load_threaded_get_status(MAIN_SCENE, prog)
	if prog.size() > 0:
		progress_bar.value = 50.0 + float(prog[0]) * 50.0
	status_label.text = "Loading Ocean Drive & Airport..."
	if st == ResourceLoader.THREAD_LOAD_LOADED:
		_loading_world = false
		var packed: PackedScene = ResourceLoader.load_threaded_get(MAIN_SCENE)
		get_tree().change_scene_to_packed(packed)
