extends GutTest

const CLOCK_PATH: String = "sim/clock.json"
var _documents: Dictionary[String, Dictionary] = {}


func before_each() -> void:
	_documents.clear()
	for folder: String in ["economy", "sim", "roles", "maps", "eras/victorian", "services", "difficulty"]:
		for file: String in DirAccess.get_files_at("res://data/" + folder):
			if file.ends_with(".json"):
				var path: String = folder.path_join(file)
				_documents[path] = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + path))
	# Explicit fixture, independent of the production placeholders.
	_documents[CLOCK_PATH] = {
		"enabled": false, "cycle_seconds": 120, "night_fraction": 0.5, "start_offset_seconds": 0,
	}


func test_production_placeholders_are_documented_and_clock_is_disabled_on_every_difficulty() -> void:
	assert_true(FileAccess.file_exists("res://data/" + CLOCK_PATH))
	if not FileAccess.file_exists("res://data/" + CLOCK_PATH):
		return
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + CLOCK_PATH))
	assert_string_contains(String(raw.get("documentation", "")), "sin dato, a ajustar por harness")
	assert_string_contains(String(raw.get("documentation", "")), "D-066")
	assert_eq(raw.get("enabled"), false)
	var loaded: DataLoadResult = DataLoader.new().load_all()
	assert_true(loaded.is_ok(), str(loaded.errors))
	for preset: StringName in loaded.catalog.difficulties:
		var layers: DataLayers = DataLayers.resolve(loaded.catalog, preset)
		var params: Params = Params.new(loaded.catalog, loaded.catalog.roles[&"neutral_administrator"], layers.modifiers)
		assert_eq(params.get_value(&"clock.enabled"), false, String(preset))


func test_clock_schema_registers_typed_params() -> void:
	var loaded: DataLoadResult = DataLoader.new().load_documents(_documents)
	assert_true(loaded.is_ok(), str(loaded.errors))
	if not loaded.is_ok():
		return
	var params: Params = Params.new(loaded.catalog, RoleDef.new())
	assert_eq(params.get_value(&"clock.enabled"), false)
	assert_eq(params.get_value(&"clock.cycle_seconds"), 120)
	assert_has(loaded.catalog.integer_keys, &"clock.cycle_seconds")
	assert_eq(params.get_value(&"clock.night_fraction"), 0.5)
	assert_eq(params.get_value(&"clock.start_offset_seconds"), 0.0)


func test_loader_rejects_invalid_clock_fields_and_cross_range() -> void:
	for case: Array in [
		["enabled", 1], ["cycle_seconds", 0], ["cycle_seconds", 1.5], ["cycle_seconds", INF],
		["night_fraction", -0.1], ["night_fraction", 1.1], ["night_fraction", NAN],
		["start_offset_seconds", -1], ["start_offset_seconds", 120], ["start_offset_seconds", INF],
	]:
		before_each()
		_documents[CLOCK_PATH][case[0]] = case[1]
		var loaded: DataLoadResult = DataLoader.new().load_documents(_documents)
		assert_false(loaded.is_ok(), str(case))
		assert_string_contains(str(loaded.errors), CLOCK_PATH)


func test_valid_boundaries_and_fractional_offset_load() -> void:
	for fraction: float in [0.0, 1.0]:
		_documents[CLOCK_PATH] = {
			"enabled": true, "cycle_seconds": 1, "night_fraction": fraction, "start_offset_seconds": 0.5,
		}
		var loaded: DataLoadResult = DataLoader.new().load_documents(_documents)
		assert_true(loaded.is_ok(), str(loaded.errors))


func test_role_modifiers_cannot_break_ranges_or_offset_cycle_relationship() -> void:
	var loaded: DataLoadResult = DataLoader.new().load_all()
	assert_true(loaded.is_ok(), str(loaded.errors))
	for case: Array in [
		[&"clock.enabled", 2.0], [&"clock.cycle_seconds", 0.0], [&"clock.cycle_seconds", 1.5],
		[&"clock.night_fraction", -0.1], [&"clock.night_fraction", 1.1],
		[&"clock.start_offset_seconds", -1.0], [&"clock.start_offset_seconds", 120.0],
	]:
		var role: RoleDef = RoleDef.new()
		role.modifiers.assign([
			Modifier.new(&"clock.cycle_seconds", &"set", 120),
			Modifier.new(&"clock.start_offset_seconds", &"set", 0),
			Modifier.new(case[0], &"set", case[1]),
		])
		assert_false(Params.new(loaded.catalog, role).validation_errors().is_empty(), str(case))
	var shorter: RoleDef = RoleDef.new()
	shorter.modifiers.assign([
		Modifier.new(&"clock.start_offset_seconds", &"set", 90),
		Modifier.new(&"clock.cycle_seconds", &"set", 60),
	])
	assert_string_contains(str(Params.new(loaded.catalog, shorter).validation_errors()), "clock.start_offset_seconds")
