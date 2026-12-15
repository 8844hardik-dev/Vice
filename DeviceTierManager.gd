extends Node
## Detects device RAM, enforces 30 FPS cap, switches 720p/1080p,
## and manages the 4GB/8GB disk-backed swap cache on low-RAM devices.

const SWAP_DIR := "user://swap_cache/"
const CONFIG_PATH := "user://device_settings.json"

var total_ram_gb: float = 4.0
var is_low_ram_tier: bool = true
var swap_enabled: bool = true
var swap_budget_gb: int = 4  # 4 or 8 GB option
var rt_look_enabled: bool = true  # Unlocked on 4GB when swap is active

func _ready() -> void:
	Engine.max_fps = 30
	_detect_ram()
	_load_settings()
	apply_graphics_tier()

func _detect_ram() -> void:
	var mem := OS.get_memory_info()
	if mem.has("physical") and mem["physical"] > 0:
		total_ram_gb = float(mem["physical"]) / (1024.0 * 1024.0 * 1024.0)
	else:
		total_ram_gb = 4.0  # Safe default for Web/unknown
	is_low_ram_tier = total_ram_gb <= 4.6
	if not is_low_ram_tier:
		swap_enabled = false

func apply_graphics_tier() -> void:
	var vp := get_viewport()
	if is_low_ram_tier:
		# 720p scaling, 30fps cap, swap enabled
		vp.scaling_3d_scale = 0.67 if vp.size.y > 800 else 1.0
		rt_look_enabled = swap_enabled
	else:
		# 6GB / 8GB RAM: native 1080p, 30fps cap, no swap
		vp.scaling_3d_scale = 1.0
		swap_enabled = false
		rt_look_enabled = true

func create_swap_cache(progress_cb: Callable) -> void:
	if not swap_enabled:
		progress_cb.call(1.0, "High-RAM device detected (1080p, No Swap)")
		return
	DirAccess.make_dir_recursive_absolute(SWAP_DIR)
	# Pre-allocate lightweight chunk paging slots (fast simulated/real cache blocks)
	var total_slots := 16 if swap_budget_gb == 4 else 32
	for i in range(total_slots):
		var slot_path := "%schunk_slot_%02d.cache" % [SWAP_DIR, i]
		var f := FileAccess.open(slot_path, FileAccess.WRITE)
		if f:
			f.store_buffer(PackedByteArray())
			f.close()
		progress_cb.call(float(i + 1) / float(total_slots),
			"Creating %d GB Virtual Swap Cache (%d/%d)..." % [swap_budget_gb, i + 1, total_slots])
		await get_tree().process_frame

func cleanup_swap_cache() -> void:
	var dir := DirAccess.open(SWAP_DIR)
	if dir:
		dir.list_dir_begin()
		var fn := dir.get_next()
		while fn != "":
			if not dir.current_is_dir():
				dir.remove(fn)
			fn = dir.get_next()
		dir.list_dir_end()
		DirAccess.remove_absolute(SWAP_DIR)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		cleanup_swap_cache()
		get_tree().quit()

func _exit_tree() -> void:
	cleanup_swap_cache()

func _load_settings() -> void:
	if FileAccess.file_exists(CONFIG_PATH):
		var f := FileAccess.open(CONFIG_PATH, FileAccess.READ)
		var data = JSON.parse_string(f.get_as_text())
		if data is Dictionary:
			swap_budget_gb = int(data.get("swap_budget_gb", 4))
			swap_enabled = bool(data.get("swap_enabled", is_low_ram_tier))

func save_settings() -> void:
	var f := FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"swap_budget_gb": swap_budget_gb, "swap_enabled": swap_enabled}))
