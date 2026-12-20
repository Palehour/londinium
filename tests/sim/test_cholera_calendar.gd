extends GutTest

# Issue #367 (D-207): the calendar of the chapter, the pure conversion from a historical date to the minutes of
# the scenario. Its two anchors are the start of the Old Ford mission (events.cholera.trigger_min -
# mission.oldford.duration_min = min 33,5 = 27/6/1866) and the outbreak itself (events.cholera.trigger_min = min 40
# = the week to 21/7/1866). None of this exists yet, so every test loads the script by path and fails on a guard:
# red by behaviour, never by compilation.

const CALENDAR_PATH: String = "res://src/sim/chapter_calendar.gd"
const MODS_ROOT: String = "res://tests/mods"
# D-207 §6 rounds its reference table to a tenth, and allows ±0,1 for the 1868 date.
const REFERENCE: float = 0.05
const DATE_1868_TOLERANCE: float = 0.1
# One D-207 week: 7 days of the anchors' scale (6,5 min over 24 days), ~114 ticks. D-208 §6 makes it the
# forecast.update_interval, always derived from the calendar and never a number fixed in data.
const WEEK_MIN: float = 1.8958333

var _catalog: DataCatalog
var _mod_catalog: DataCatalog


func before_all() -> void:
	var loaded: DataLoadResult = DataLoader.new().load_all()
	assert_true(loaded.is_ok(), str(loaded.errors))
	_catalog = loaded.catalog
	# The mod of the manual check (#202) brings the outbreak to min 25: #367 reuses it as the -15 min case (6a).
	var modded: DataLoadResult = DataLoader.new().load_all("res://data", DataLoader.DEFAULT_ERA, MODS_ROOT)
	assert_true(modded.is_ok(), str(modded.errors))
	_mod_catalog = modded.catalog


func _params(extra: Array[Modifier] = []) -> Params:
	var role: RoleDef = RoleDef.new()
	role.modifiers.append_array(extra)
	return SimTestParams.isolated_params(_catalog, role)


func _mod_params() -> Params:
	return SimTestParams.isolated_params(_mod_catalog, RoleDef.new())


func _script() -> Variant:
	# Red by behaviour: while ChapterCalendar does not exist the guard fails the test, not the parse of the suite.
	var script: Variant = load(CALENDAR_PATH)
	if script == null:
		fail_test("#367: missing %s (the calendar of D-207 is not implemented yet)" % CALENDAR_PATH)
	return script


func _minutes(script: Variant, date: String, params: Params) -> float:
	return float(script.date_to_minutes(date, params))


func test_the_two_anchors_convert_to_their_exact_minutes() -> void:
	var calendar: Variant = _script()
	if calendar == null:
		return
	var params: Params = _params()
	assert_almost_eq(_minutes(calendar, "1866-06-27", params), 33.5, 0.001,
		"anchor 1: the mission of Old Ford starts at trigger_min - duration_min (D-207 §2)")
	assert_almost_eq(_minutes(calendar, "1866-07-21", params), 40.0, 0.001,
		"anchor 2: the week to 21/7/1866 falls on events.cholera.trigger_min")


func test_the_dates_the_decisions_quote_convert_as_quoted() -> void:
	var calendar: Variant = _script()
	if calendar == null:
		return
	var params: Params = _params()
	# D-207 §6's own reference table; 24/8 is also the step of D-176's sewer.
	for case: Array in [["1866-06-23", 32.4], ["1866-08-04", 43.8], ["1866-08-24", 49.2], ["1866-09-22", 57.1]]:
		assert_almost_eq(_minutes(calendar, case[0], params), case[1], REFERENCE, String(case[0]))


func test_a_date_of_1868_converts_for_the_chapters_that_reach_it() -> void:
	var calendar: Variant = _script()
	if calendar == null:
		return
	var params: Params = _params()
	assert_almost_eq(_minutes(calendar, "1868-07-30", params), 240.4, DATE_1868_TOLERANCE,
		"D-207 §6: 30/7/1868 lands at min 240,4 (the relief of D-203; a chapter that never reaches it fires nothing)")


func test_a_date_before_the_first_anchor_gives_an_earlier_minute() -> void:
	var calendar: Variant = _script()
	if calendar == null:
		return
	var params: Params = _params()
	var week_before: float = _minutes(calendar, "1866-06-20", params)
	assert_almost_eq(week_before, 31.6, REFERENCE, "20/6/1866 is a week before anchor 1")
	assert_lt(week_before, _minutes(calendar, "1866-06-27", params),
		"D-207 §4: an earlier date, an earlier minute")
	assert_lt(_minutes(calendar, "1860-06-27", params), 0.0,
		"a date no chapter reaches converts below zero, and nothing fires on it")


func test_moving_trigger_min_in_data_moves_the_whole_calendar() -> void:
	var calendar: Variant = _script()
	if calendar == null:
		return
	var params: Params = _mod_params()
	# Criterio 6a: with the mod colera_1866 (trigger_min 25) both anchors move 15 minutes earlier, 1868 included.
	assert_almost_eq(_minutes(calendar, "1866-06-27", params), 18.5, 0.001, "anchor 1 at 25 - 6,5")
	assert_almost_eq(_minutes(calendar, "1866-07-21", params), 25.0, 0.001, "anchor 2 at the mod's trigger")
	assert_almost_eq(_minutes(calendar, "1866-06-23", params), 17.4, REFERENCE)
	assert_almost_eq(_minutes(calendar, "1868-07-30", params), 225.4, DATE_1868_TOLERANCE)


func test_the_week_of_the_parts_is_the_update_interval() -> void:
	var calendar: Variant = _script()
	if calendar == null:
		return
	var params: Params = _params()
	var week: float = float(calendar.interval_minutes(params))
	assert_almost_eq(week, WEEK_MIN, 0.01, "7 days of the anchors' scale (D-208 §6)")
	assert_eq(SimTime.minutes_to_ticks(week), 114, "D-207's ~114 ticks")


func test_the_mod_keeps_the_week_because_the_anchors_move_together() -> void:
	var calendar: Variant = _script()
	if calendar == null:
		return
	var params: Params = _mod_params()
	var week: float = float(calendar.interval_minutes(params))
	assert_almost_eq(week, WEEK_MIN, 0.01, "criterio 6a: the mod moves both anchors, so the week stays")
	assert_eq(SimTime.minutes_to_ticks(week), 114)


func test_changing_the_missions_duration_recalculates_the_week() -> void:
	var calendar: Variant = _script()
	if calendar == null:
		return
	# Criterio 6b: duration_min moves anchor 1 alone (trigger_min - duration_min), so the week follows the new
	# separation of the anchors. The modifier lives only in this test: no balance and no data touched (D-207 §3).
	var long_mission: Params = _params([Modifier.new(&"mission.oldford.duration_min", &"set", 13.0)])
	assert_almost_eq(_minutes(calendar, "1866-06-27", long_mission), 27.0, 0.001,
		"anchor 1 follows the duration")
	assert_almost_eq(_minutes(calendar, "1866-07-21", long_mission), 40.0, 0.001,
		"anchor 2 stays on trigger_min")
	assert_almost_eq(float(calendar.interval_minutes(long_mission)), 7.0 * 13.0 / 24.0, 0.01,
		"the week grows with the separation")
	var short_mission: Params = _params([Modifier.new(&"mission.oldford.duration_min", &"set", 4.0)])
	assert_almost_eq(float(calendar.interval_minutes(short_mission)), 7.0 * 4.0 / 24.0, 0.01,
		"and shrinks with a shorter mission")
