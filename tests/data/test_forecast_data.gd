extends GutTest

# Issue #367 (D-208): the [harness] values of the forecast in data/, read only through Params, and the guardrails
# around them — ParameterRanges, the knobs that must stay derived, the [FACT] parts of the Registrar General, the
# loader's validation and the no-literals scan of criterio 11. The missing classes fail guards: red by behaviour.

const CALENDAR_PATH: String = "res://src/sim/chapter_calendar.gd"
const FORECAST_PATH: String = "res://src/sim/cholera_forecast.gd"
const EVENTS_PATH: String = "economy/events.json"
const FORECAST_FILE: String = "economy/forecast.json"
const UNVERIFIED: String = "[A VERIFICAR]"
# D-208 §5: the floor the error never crosses, and the reduction (base - floor) / max_level that follows from it.
const ERROR_FLOOR: float = 0.14
const REDUCTION: float = 0.45
# One D-207 week, the update_interval of D-208 §6.
const WEEK_MIN: float = 1.8958333
# The [FACT] weeks the parts series requires (criterio 8): the London series minus the three weeks the timeline
# marks [A VERIFICAR], eleven parts in all. The loader must accept exactly this series (criterio 10).
const VALID_PARTS: Array[Array] = [
	["1866-06-23", 1, 43], ["1866-06-30", 6, 67], ["1866-07-07", 14, 102], ["1866-07-14", 32, 150],
	["1866-07-21", 346, 221], ["1866-07-28", 904, 349], ["1866-08-04", 1053, 354],
	["1866-08-11", 781, 264], ["1866-08-18", 455, 194],
	["1866-09-08", 157, 132], ["1866-09-22", 150, 98],
]
# Criterio 11: none of the decided numbers, nor an anchor date, may live in src/ as a literal (D-207 §6, D-208 §7).
const FORBIDDEN_LITERALS: Array[String] = ["0.59", "0.14", "0.45", "150", "1.8958", "33.5", "240.4",
	"1866-06-23", "1866-06-27", "1866-07-21"]
# "150" inside "D-150" is the number of a decision, not the price: a forbidden literal must stand alone.
const STICKY: String = "_-.0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

var _documents: Dictionary[String, Dictionary] = {}


func before_each() -> void:
	_documents.clear()
	for folder: String in ["economy", "sim", "roles", "maps", "eras/victorian", "eras/victorian/missions",
			"scenarios", "services", "difficulty"]:
		var directory: DirAccess = DirAccess.open("res://data/" + folder)
		if directory == null:
			continue
		for name: String in directory.get_files():
			if name.ends_with(".json"):
				var path: String = folder.path_join(name)
				_documents[path] = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + path))


func _params() -> Params:
	var loaded: DataLoadResult = DataLoader.new().load_all()
	assert_true(loaded.is_ok(), str(loaded.errors))
	return Params.new(loaded.catalog, loaded.catalog.roles[&"neutral_administrator"])


func _script(path: String) -> Variant:
	# Red by behaviour: the classes of #367 do not exist yet, so the guard fails the test, not the parse.
	var script: Variant = load(path)
	if script == null:
		fail_test("#367: missing %s (the behaviour under test is not implemented yet)" % path)
	return script


func _knob(params: Params, key: StringName) -> Variant:
	if not params.has_value(key):
		fail_test("#367: data ships no %s (D-208)" % key)
		return null
	return params.get_value(key)


func test_the_harness_values_ship_in_data() -> void:
	var params: Params = _params()
	var base_error: Variant = _knob(params, &"forecast.base_error")
	var cost: Variant = _knob(params, &"forecast.investment_cost")
	var max_level: Variant = _knob(params, &"forecast.max_level")
	var floor: Variant = _knob(params, &"forecast.min_error")
	if base_error == null or cost == null or max_level == null or floor == null:
		return
	assert_almost_eq(float(base_error), 0.59, 0.0001,
		"D-208 §2: the median error of a week like this one")
	assert_eq(cost, 150, "D-208 §3: knowing costs what preparing costs (int pence)")
	assert_eq(max_level, 1, "D-208 §4: one action, like the house-to-house visits of 14/7")
	assert_almost_eq(float(floor), ERROR_FLOOR, 0.0001,
		"D-208 §5: the floor of the error, the best case of the series (904 -> 1053)")


func test_the_reduction_is_derived_and_never_reaches_zero() -> void:
	var helper: Variant = _script(FORECAST_PATH)
	if helper == null:
		return
	var params: Params = _params()
	var base_error: Variant = _knob(params, &"forecast.base_error")
	var min_error: Variant = _knob(params, &"forecast.min_error")
	var max_level: Variant = _knob(params, &"forecast.max_level")
	if base_error == null or min_error == null or max_level == null:
		return
	var reduction: float = float(helper.reduction_per_level(params))
	assert_almost_eq(reduction, REDUCTION, 0.005,
		"D-208 §5: (base_error - floor) / max_level, a count, never a number read alone")
	assert_almost_eq(reduction, (float(base_error) - float(min_error)) / int(max_level), 0.0005,
		"the derivation of D-208 §5, read from the knobs themselves")
	var at_max: float = float(base_error) - int(max_level) * reduction
	assert_almost_eq(at_max, float(min_error), 0.005,
		"the error at the maximum level is the floor itself")
	assert_gt(at_max, 0.0, "never 0: the exact countdown is what D-184 discarded")


func test_moving_the_base_error_in_data_moves_the_reduction() -> void:
	# Criterio 3: the reduction is (base - floor) / max_level, so the base moves it up by its own shift over
	# max_level. D-208's own discarded alternative (0,91) must fit the range envelope.
	var helper: Variant = _script(FORECAST_PATH)
	if helper == null:
		return
	var loaded: DataLoadResult = DataLoader.new().load_all()
	assert_true(loaded.is_ok(), str(loaded.errors))
	var role: RoleDef = RoleDef.new()
	role.modifiers.append(Modifier.new(&"forecast.base_error", &"set", 0.91))
	var moved: Params = Params.new(loaded.catalog, role)
	if not moved.has_value(&"forecast.base_error"):
		fail_test("#367: data ships no forecast.base_error (D-208 §2)")
		return
	# A value the range refuses comes back null: fail with the reason, not with a cast error.
	var value: Variant = moved.get_value(&"forecast.base_error")
	if value == null:
		fail_test("D-208's discarded alternative (0,91) must stay a valid knob, not be refused by the range")
		return
	assert_eq(float(value), 0.91, "the modifier took effect")
	var plain: Params = _params()
	var base: Variant = _knob(plain, &"forecast.base_error")
	var max_level: Variant = _knob(plain, &"forecast.max_level")
	if base == null or max_level == null:
		return
	var shift: float = (0.91 - float(base)) / int(max_level)
	assert_almost_eq(float(helper.reduction_per_level(moved)),
		float(helper.reduction_per_level(plain)) + shift, 0.005,
		"(base - floor) / max_level: moving the base moves the reduction by its shift over max_level")


func test_moving_the_floor_in_data_moves_the_reduction_too() -> void:
	# Criterio 3, the other knob of the count: the floor moves the reduction down by its own shift over
	# max_level, the opposite way of the base. A floor of 0,2 stays inside the envelope and keeps the error
	# above 0 at the maximum level.
	var helper: Variant = _script(FORECAST_PATH)
	if helper == null:
		return
	var loaded: DataLoadResult = DataLoader.new().load_all()
	assert_true(loaded.is_ok(), str(loaded.errors))
	var role: RoleDef = RoleDef.new()
	role.modifiers.append(Modifier.new(&"forecast.min_error", &"set", 0.2))
	var moved: Params = Params.new(loaded.catalog, role)
	if not moved.has_value(&"forecast.min_error"):
		fail_test("#367: data ships no forecast.min_error (D-208 §5)")
		return
	# A value the range refuses comes back null: fail with the reason, not with a cast error.
	var value: Variant = moved.get_value(&"forecast.min_error")
	if value == null:
		fail_test("a floor of 0,2 must stay a valid knob, not be refused by the range")
		return
	assert_eq(float(value), 0.2, "the modifier took effect")
	var plain: Params = _params()
	var floor: Variant = _knob(plain, &"forecast.min_error")
	var max_level: Variant = _knob(plain, &"forecast.max_level")
	if floor == null or max_level == null:
		return
	var shift: float = -(0.2 - float(floor)) / int(max_level)
	assert_almost_eq(float(helper.reduction_per_level(moved)),
		float(helper.reduction_per_level(plain)) + shift, 0.005,
		"(base - floor) / max_level: a higher floor lowers the reduction")


func test_the_derived_knobs_are_never_numbers_in_data() -> void:
	var params: Params = _params()
	assert_false(params.has_value(&"forecast.error_reduction_per_level"),
		"D-208 §5: the reduction is derived, never read as a standalone number")
	assert_false(params.has_value(&"forecast.update_interval"),
		"D-208 §6: the interval is a week of the calendar, never fixed in data")
	var calendar: Variant = _script(CALENDAR_PATH)
	if calendar == null:
		return
	assert_almost_eq(float(calendar.interval_minutes(params)), WEEK_MIN, 0.01,
		"and the week is reachable through the calendar")


func test_out_of_range_knobs_are_refused() -> void:
	# Criterio 10: the forecast knobs validate their ranges. A base error of 0 is the exact countdown D-184
	# discarded, and so is a floor of 0, which would land the error at 0 on the maximum level; a level is a whole
	# number of at least one action; a price never goes below zero.
	var loaded: DataLoadResult = DataLoader.new().load_all()
	assert_true(loaded.is_ok(), str(loaded.errors))
	for case: Array in [
		[&"forecast.base_error", 0.0], [&"forecast.base_error", -0.5],
		[&"forecast.investment_cost", -10.0],
		[&"forecast.max_level", 0.0], [&"forecast.max_level", 1.5],
		[&"forecast.min_error", 0.0], [&"forecast.min_error", -0.5],
	]:
		var role: RoleDef = RoleDef.new()
		role.modifiers.append(Modifier.new(case[0], &"set", case[1]))
		var errors: Array[String] = Params.new(loaded.catalog, role).validation_errors()
		assert_false(errors.is_empty(), str(case))
		assert_true(",".join(errors).contains(String(case[0])), str(case))


func test_the_production_forecast_file_documents_its_harness_status() -> void:
	var path: String = "res://data/" + FORECAST_FILE
	if not FileAccess.file_exists(path):
		fail_test("#367: %s does not ship (D-208)" % path)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		fail_test("#367: %s does not parse as an object" % path)
		return
	var raw: Dictionary = parsed
	assert_string_contains(String(raw.get("documentation", "")), "[harness]")
	assert_string_contains(String(raw.get("documentation", "")), "D-208")


func test_no_unverified_text_enters_the_event_data() -> void:
	# Issue #367: only [FACT] rows; everything marked [A VERIFICAR] stays out until Chronicler confirms it.
	assert_false(FileAccess.get_file_as_string("res://data/" + EVENTS_PATH).contains(UNVERIFIED))


func test_the_calendar_anchor_dates_live_in_data_not_in_code() -> void:
	# D-207 §1: the scenario block `calendar` carries the two [FACT] anchors; §6: no date hardcoded in src/.
	var found: Array[String] = []
	var searched: Array[String] = _json_files("res://data")
	for path: String in searched:
		var text: String = FileAccess.get_file_as_string(path)
		if text.contains("\"1866-06-27\"") and text.contains("\"1866-07-21\""):
			found.append(path)
	assert_false(found.is_empty(),
		"no data file declares both anchors of the 1866 calendar (D-207); searched %d files" % searched.size())


func test_none_of_the_decided_numbers_lives_in_src_as_a_literal() -> void:
	# Criterio 11: the values travel in data/ and the derived ones come out of counts; no literal of them in src/.
	# The scan is green today and must stay green: a hit names the file and the line.
	var offenders: Array[String] = []
	for path: String in _scripts_of("res://src"):
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for index: int in lines.size():
			for literal: String in FORBIDDEN_LITERALS:
				if _has_whole_literal(lines[index], literal):
					offenders.append("%s:%d (%s)" % [path, index + 1, literal])
	assert_true(offenders.is_empty(), "hardcoded: %s" % ", ".join(offenders))


func _parts_array() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for part: Array in VALID_PARTS:
		parts.append({"date": part[0], "cholera": part[1], "diarrhoea": part[2]})
	return parts


func test_a_well_formed_parts_list_loads() -> void:
	# Where the parts live: the cholera block of economy/events.json, the event's own data (D-182's series is the
	# cholera's). This control stays red until the loader accepts the block; the refusals below only mean
	# something once it does.
	_documents[EVENTS_PATH]["cholera"]["reports"] = _parts_array()
	var loaded: DataLoadResult = DataLoader.new().load_documents(_documents)
	assert_true(loaded.is_ok(), str(loaded.errors))


func test_a_broken_parts_list_is_refused() -> void:
	var parts: Array[Dictionary] = _parts_array()
	var swapped: Array[Dictionary] = parts.duplicate(true)
	var hold: Dictionary = swapped[0]
	swapped[0] = swapped[2]
	swapped[2] = hold
	var twice: Array[Dictionary] = parts.duplicate(true)
	twice[1] = twice[0].duplicate()
	var odd_date: Array[Dictionary] = parts.duplicate(true)
	odd_date[0]["date"] = "21-07-1866"
	var negative: Array[Dictionary] = parts.duplicate(true)
	negative[0]["cholera"] = -5
	var fractional: Array[Dictionary] = parts.duplicate(true)
	fractional[0]["diarrhoea"] = 2.5
	var missing: Array[Dictionary] = parts.duplicate(true)
	missing[0].erase("diarrhoea")
	for case: Array in [
		["not ascending", swapped], ["a date twice", twice], ["a date that is not ISO", odd_date],
		["a negative count", negative], ["a fractional count", fractional], ["a missing field", missing],
		["not a list of objects", {"date": "1866-06-23", "cholera": 1, "diarrhoea": 43}],
	]:
		before_each()
		_documents[EVENTS_PATH]["cholera"]["reports"] = case[1]
		var loaded: DataLoadResult = DataLoader.new().load_documents(_documents)
		assert_false(loaded.is_ok(), case[0])
		assert_true(",".join(loaded.errors).contains(EVENTS_PATH), case[0])


func test_a_well_formed_forecast_file_loads() -> void:
	# The forecast knobs live in their own file, like every section of data/economy: D-184 names the keys, the
	# file follows the repo's rule that the section is the prefix of its keys. The floor of D-208 §5 ships as
	# forecast.min_error and, like the other knobs, is a required field of the schema.
	_documents[FORECAST_FILE] = {
		"documentation": "[harness] values of D-208, pending the playtest of #385.",
		"base_error": 0.59, "investment_cost": 150, "max_level": 1, "min_error": 0.14,
	}
	var loaded: DataLoadResult = DataLoader.new().load_documents(_documents)
	assert_true(loaded.is_ok(), str(loaded.errors))


func test_a_forecast_file_with_bad_fields_is_refused() -> void:
	# Every case is otherwise a complete, valid file, so each one fails for its own reason alone: the unknown
	# knob fails only for being unknown, and the missing floor only for being missing. The fragment each case
	# names is the field its error must point at.
	for case: Array in [
		["base_error as text",
			{"base_error": "0.59", "investment_cost": 150, "max_level": 1, "min_error": 0.14}, "base_error"],
		["a negative price",
			{"base_error": 0.59, "investment_cost": -1, "max_level": 1, "min_error": 0.14}, "investment_cost"],
		["a fractional level",
			{"base_error": 0.59, "investment_cost": 150, "max_level": 1.5, "min_error": 0.14}, "max_level"],
		["a missing knob", {"base_error": 0.59, "investment_cost": 150, "min_error": 0.14}, "max_level"],
		["a missing floor", {"base_error": 0.59, "investment_cost": 150, "max_level": 1}, "min_error"],
		["an unknown knob",
			{"base_error": 0.59, "investment_cost": 150, "max_level": 1, "min_error": 0.14, "ghost": 1}, "ghost"],
	]:
		before_each()
		_documents[FORECAST_FILE] = case[1]
		var loaded: DataLoadResult = DataLoader.new().load_documents(_documents)
		assert_false(loaded.is_ok(), case[0])
		assert_true(",".join(loaded.errors).contains(String(case[2])), case[0])


func _json_files(root: String) -> Array[String]:
	var found: Array[String] = []
	for name: String in DirAccess.get_files_at(root):
		if name.ends_with(".json"):
			found.append(root.path_join(name))
	for folder: String in DirAccess.get_directories_at(root):
		found.append_array(_json_files(root.path_join(folder)))
	return found


func _scripts_of(root: String) -> Array[String]:
	var found: Array[String] = []
	for name: String in DirAccess.get_files_at(root):
		if name.ends_with(".gd"):
			found.append(root.path_join(name))
	for folder: String in DirAccess.get_directories_at(root):
		found.append_array(_scripts_of(root.path_join(folder)))
	return found


# True when `literal` stands alone in the line, not glued to a longer number or identifier.
func _has_whole_literal(line: String, literal: String) -> bool:
	var from: int = line.find(literal)
	while from != -1:
		var before: int = from - 1
		var after: int = from + literal.length()
		var clean: bool = (before < 0 or not STICKY.contains(line[before])) \
				and (after >= line.length() or not STICKY.contains(line[after]))
		if clean:
			return true
		from = line.find(literal, from + 1)
	return false
