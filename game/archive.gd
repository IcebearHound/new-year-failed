extends RefCounted

var file_path := "user://tape_0317.dat"
const VERSION := 3
const MILESTONES := [
	&"tv_used", &"heard_voicemail", &"photo_back", &"clock_ok", &"duplicate", &"mirror_ok",
	&"tv_ok", &"tape_ejected", &"tape_secured", &"call_answered", &"call_ok", &"power_restored",
]
var checkpoint: Dictionary = {}
var endings := {}
var best_time := 0.0
var attempts := 0
var standalone := false
var enabled := true


func open() -> void:
	# QA scripts can exercise saves in memory without touching the player's tape.
	enabled = not OS.get_cmdline_args().has("--script") and not OS.get_cmdline_args().has("-s")
	if enabled:
		read_disk()


func read_disk() -> void:
	if not FileAccess.file_exists(file_path):
		return
	var source := FileAccess.open(file_path, FileAccess.READ)
	if not source:
		return
	var data: Variant = source.get_var(false)
	if not data is Dictionary or data.get("version") != VERSION:
		return
	endings = data.get("endings", {})
	attempts = data.get("attempts", 0)
	best_time = data.get("best", 0.0)
	checkpoint = data.get("run", {})


func save() -> void:
	if not enabled:
		return
	var file := FileAccess.open(file_path + ".tmp", FileAccess.WRITE)
	if not file:
		push_warning("无法写入录像")
		return
	file.store_var({"version": VERSION, "run": checkpoint, "endings": endings, "best": best_time, "attempts": attempts})
	file.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(file_path + ".tmp"), ProjectSettings.globalize_path(file_path)) != OK:
		push_warning("无法更新录像")


func capture(run: RefCounted) -> void:
	if standalone:
		return
	checkpoint = {}
	for field in run.get_property_list():
		if field.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var key: String = field.name
			checkpoint[key] = run.get(key)
	checkpoint = checkpoint.duplicate(true)
	checkpoint["stamp"] = run.clock_text(false)
	save()


func capture_progress(run: RefCounted) -> void:
	if standalone or run.timed or run.hiding or run.entity == run.Entity.CHASE or run.ending != &"" \
			or run.has(&"window_ok") or run.threat >= 1.0 or checkpoint.is_empty():
		return
	var saved: Dictionary = checkpoint.flags
	if (run.clock_sample_count() == 2 and checkpoint.tv_evidence.is_empty()) \
			or (run.locked and run.knock_time >= 0 and (not checkpoint.locked or checkpoint.knock_time < 0)):
		capture(run)
		return
	for key in MILESTONES:
		if run.has(key) and not saved.get(key, false):
			capture(run)
			return


func restore(run: RefCounted) -> void:
	var snapshot := checkpoint.duplicate(true)
	for field in run.get_property_list():
		var key: String = field.name
		if field.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and snapshot.has(key):
			var value: Variant = snapshot[key]
			if value is Array:
				run.get(key).assign(value)
			elif typeof(value) == typeof(run.get(key)):
				run.set(key, value)
	run.gaze = &""
	run.gaze_time = 0.0


func record(id: StringName) -> void:
	endings[id] = int(endings.get(id, 0)) + 1
	save()

