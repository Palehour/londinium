extends GutTest

# Issue #367 (D-184 option C, D-208): the weekly parts of the Registrar General and the forecast whose error
# improves by investing in information. Everything the player sees arrives through
# snapshot()["cholera_forecast"] and the invest_forecast command. None of this exists yet, so the tests load the
# classes by path and fail on guards: red by behaviour, never by compilation.
#
# The bounds of the forecast, as this file pins them (D-208 §1 and §6): the window is centered on the true minute
# of the outbreak with a margin of error x time left, and it refreshes once per calendar week — together with the
# arrival of each part, never on every tick (criterio 7). A margin that tracked the current tick instead of the
# weekly update falls outside the band the tests allow.

const CALENDAR_PATH: String = "res://src/sim/chapter_calendar.gd"
const FORECAST_PATH: String = "res://src/sim/cholera_forecast.gd"
const COMMAND_PATH: String = "res://src/sim/commands/invest_forecast_command.gd"
const MODS_ROOT: String = "res://tests/mods"
const MAP: StringName = &"whitechapel_1850s"
const SEED: int = 7
const MONEY: int = 100000
# Minutes the tests stand on: between the parts of 30/6 (min ~34,3) and 7/7 (min ~36,2), then one past the part
# of 7/7. Both sit before the outbreak (min 40).
const EARLY_MIN: float = 35.0
const LATE_MIN: float = 36.5
# D-208 §5: the error never drops under the floor, so the window never collapses into the countdown D-184 discarded.
const ERROR_FLOOR: float = 0.14
# The band around the weekly margin: wide enough for the phase of the update inside the week of 30/6, narrow
# enough to refuse a margin that moves on every tick.
const MARGIN_BAND: float = 0.35
# The [FACT] weeks of the Registrar's series for London (docs/history/cholera_1866_timeline.md §3). Required: the
# whole series minus the three weeks the timeline marks [A VERIFICAR], eleven parts in all — the weeks D-208 §2
# measures the error on (23/6 to 4/8), 11/8 and 18/8 ([FACT] on p.118), and the two post-peak weeks with a page of
# their own (p.130 and p.137).
const REQUIRED_PARTS: Array[Array] = [
	["1866-06-23", 1, 43], ["1866-06-30", 6, 67], ["1866-07-07", 14, 102], ["1866-07-14", 32, 150],
	["1866-07-21", 346, 221], ["1866-07-28", 904, 349], ["1866-08-04", 1053, 354],
	["1866-08-11", 781, 264], ["1866-08-18", 455, 194],
	["1866-09-08", 157, 132], ["1866-09-22", 150, 98],
]
# The weeks the timeline marks [A VERIFICAR]: issue #367 keeps them out until Chronicler confirms them.
const UNVERIFIED_DATES: Array[String] = ["1866-08-25", "1866-09-01", "1866-09-15"]
# The whole London series of the doc: whatever week a shown part names, its numbers are the doc's own.
const DOC_COUNTS: Dictionary = {
	"1866-06-23": [1, 43], "1866-06-30": [6, 67], "1866-07-07": [14, 102], "1866-07-14": [32, 150],
	"1866-07-21": [346, 221], "1866-07-28": [904, 349], "1866-08-04": [1053, 354],
	"1866-08-11": [781, 264], "1866-08-18": [455, 194], "1866-08-25": [265, 129],
	"1866-09-01": [198, 128], "1866-09-08": [157, 132], "1866-09-15": [182, 110], "1866-09-22": [150, 98],
}

var _catalog: DataCatalog
var _context: EconomyContext
var _mod_catalog: DataCatalog


func before_all() -> void:
	var loaded: DataLoadResult = DataLoader.new().load_all()
	assert_true(loaded.is_ok(), str(loaded.errors))
	_catalog = loaded.catalog
	_context = EconomyContext.new(_catalog, _catalog.maps[MAP])
	var modded: DataLoadResult = DataLoader.new().load_all("res://data", DataLoader.DEFAULT_ERA, MODS_ROOT)
	assert_true(modded.is_ok(), str(modded.errors))
	_mod_catalog = modded.catalog


# Events on, defeats off, and nothing else that moves people or money, so each test sees only the clock of 1866.
func _params(extra: Array[Modifier] = []) -> Params:
	var role: RoleDef = RoleDef.new()
	role.modifiers.append(Modifier.new(&"events.enabled", &"set", 1.0))
	role.modifiers.append(Modifier.new(&"defeat.enabled", &"set", 0.0))
	role.modifiers.append_array(extra)
	return SimTestParams.isolated_params(_catalog, role)


func _mod_params() -> Params:
	# The mod colera_1866 turns the events on and brings the outbreak to min 25 (criterio 6a).
	var role: RoleDef = RoleDef.new()
	role.modifiers.append(Modifier.new(&"defeat.enabled", &"set", 0.0))
	return SimTestParams.isolated_params(_mod_catalog, role)


func _city(money: int) -> EconomyState:
	var state: EconomyState = EconomyState.new()
	state.money = money
	state.population = 0
	return state


func _sim(params: Params, money: int = MONEY) -> Simulation:
	return Simulation.new(params, _city(money), SEED, _context)


func _script(path: String) -> Variant:
	# Red by behaviour: the classes of #367 do not exist yet, so the guard fails the test, not the parse.
	var script: Variant = load(path)
	if script == null:
		fail_test("#367: missing %s (the behaviour under test is not implemented yet)" % path)
	return script


func _calendar() -> Variant:
	return _script(CALENDAR_PATH)


func _ticks(sim: Simulation, count: int) -> void:
	for index: int in range(count):
		sim.tick()


func _tick_to(sim: Simulation, minute: float) -> void:
	_ticks(sim, SimTime.minutes_to_ticks(minute) - int(sim.snapshot()["tick_count"]))


# The section of the contract, or null (the test already failed) when the feature is missing.
func _view(sim: Simulation) -> Variant:
	var section: Variant = sim.snapshot().get("cholera_forecast", null)
	if typeof(section) != TYPE_DICTIONARY:
		fail_test("#367: snapshot.cholera_forecast is missing (the contract of the issue)")
		return null
	return section


func _forecast_of(view: Variant) -> Variant:
	if view == null:
		return null
	var forecast: Variant = (view as Dictionary).get("forecast", null)
	if typeof(forecast) != TYPE_DICTIONARY:
		fail_test("#367: snapshot.cholera_forecast.forecast is missing")
		return null
	return forecast


func _report_of(view: Variant) -> Variant:
	if view == null:
		return null
	var report: Variant = (view as Dictionary).get("report", null)
	if typeof(report) != TYPE_DICTIONARY:
		fail_test("#367: snapshot.cholera_forecast.report is missing")
		return null
	return report


func _invest_and_tick(sim: Simulation) -> Variant:
	var script: Variant = _script(COMMAND_PATH)
	if script == null:
		return null
	var command: Variant = script.new()
	sim.apply_command(command)
	sim.tick()
	return command


func _invest_ok(sim: Simulation) -> bool:
	var command: Variant = _invest_and_tick(sim)
	if command == null:
		return false
	if not bool(command.accepted):
		fail_test("#367: invest_forecast refused (%s)" % command.reason)
		return false
	return true


func _minute_of(calendar: Variant, params: Params, date: String) -> float:
	return float(calendar.date_to_minutes(date, params))


func _trigger(params: Params) -> float:
	return float(params.get_value(&"events.cholera.trigger_min"))


# A part that shows always carries the doc's own numbers for its date.
func _assert_doc_numbers(report: Variant, where: String) -> void:
	var date: String = str(report["date"])
	assert_true(DOC_COUNTS.has(date), "%s: %s is not a week of the London series" % [where, date])
	if not DOC_COUNTS.has(date):
		return
	assert_eq(int(report["cholera"]), DOC_COUNTS[date][0], "%s: cholera of %s" % [where, date])
	assert_eq(int(report["diarrhoea"]), DOC_COUNTS[date][1], "%s: diarrhoea of %s" % [where, date])


func test_with_the_events_off_the_section_is_present_and_empty() -> void:
	var params: Params = SimTestParams.isolated_params(_catalog)
	var sim: Simulation = _sim(params)
	# Well past the outbreak minute: nothing of the forecast ever appears (criterio 9).
	_ticks(sim, SimTime.minutes_to_ticks(60.0))
	var view: Variant = _view(sim)
	if view == null:
		return
	assert_eq(view, {}, "with the historic events off the contract section is {}")


func test_with_the_events_on_the_section_carries_the_contract() -> void:
	var params: Params = _params()
	for key: StringName in [&"forecast.base_error", &"forecast.investment_cost", &"forecast.max_level"]:
		if not params.has_value(key):
			fail_test("#367: data ships no %s (D-208)" % key)
			return
	var sim: Simulation = _sim(params)
	var view: Variant = _view(sim)
	if view == null:
		return
	var section: Dictionary = view
	for field: String in ["report", "level", "cost_pence", "max_level", "forecast"]:
		assert_true(section.has(field), "the section carries %s" % field)
	assert_eq(section.get("report", null), {}, "minute 0: no part has arrived yet")
	assert_eq(section.get("level", -1), 0, "nothing was bought")
	assert_eq(section.get("cost_pence", -1), int(params.get_value(&"forecast.investment_cost")),
		"the price the command will charge")
	assert_eq(section.get("max_level", -1), int(params.get_value(&"forecast.max_level")))
	var forecast: Variant = _forecast_of(view)
	if forecast == null:
		return
	for field: String in ["error", "earliest_min", "latest_min"]:
		assert_true((forecast as Dictionary).has(field), "the forecast carries %s" % field)
	assert_almost_eq(float((forecast as Dictionary).get("error", 0.0)),
		float(params.get_value(&"forecast.base_error")), 0.0001,
		"criterio 1: without buying anything the error is the base one")
	var trigger: float = _trigger(params)
	assert_lte(float((forecast as Dictionary).get("earliest_min", -1.0)), trigger,
		"the window holds the true minute")
	assert_gte(float((forecast as Dictionary).get("latest_min", -1.0)), trigger,
		"the window holds the true minute")


func test_the_first_part_arrives_at_its_calendar_minute() -> void:
	var calendar: Variant = _calendar()
	if calendar == null:
		return
	var params: Params = _params()
	var sim: Simulation = _sim(params)
	var arrival: int = SimTime.minutes_to_ticks(_minute_of(calendar, params, "1866-06-23"))
	_ticks(sim, arrival - 1)
	var view: Variant = _view(sim)
	if view == null:
		return
	assert_eq((view as Dictionary).get("report", null), {}, "the week to 23/6 has not ended yet")
	sim.tick()
	view = _view(sim)
	if view == null:
		return
	var report: Variant = _report_of(view)
	if report == null:
		return
	assert_eq(report, {"date": "1866-06-23", "cholera": 1, "diarrhoea": 43},
		"the part of the week to 23/6/1866 (Farr p.110, [FACT])")


func test_the_parts_walk_the_fact_series_and_the_unverified_weeks_never_show() -> void:
	var calendar: Variant = _calendar()
	if calendar == null:
		return
	var params: Params = _params()
	var sim: Simulation = _sim(params)
	# One ascending walk over the Saturdays (criterio 8): every required [FACT] week is there with the doc's
	# numbers, and no week the timeline marks [A VERIFICAR] ever shows. Whatever shows is always a past week of
	# the series carrying the doc's own counts.
	var checkpoints: Array = []
	for part: Array in REQUIRED_PARTS:
		checkpoints.append([part[0], "required"])
	for date: String in UNVERIFIED_DATES:
		checkpoints.append([date, "unverified"])
	checkpoints.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]) < String(b[0]))
	for checkpoint: Array in checkpoints:
		_tick_to(sim, _minute_of(calendar, params, checkpoint[0]))
		var view: Variant = _view(sim)
		if view == null:
			return
		var report: Variant = _report_of(view)
		if report == null:
			return
		var where: String = "at the minute of %s" % checkpoint[0]
		_assert_doc_numbers(report, where)
		var shown: String = str(report["date"])
		assert_true(DOC_COUNTS.has(shown) and shown <= String(checkpoint[0]),
			"%s: the part shown is a past week of the series" % where)
		if checkpoint[1] == "required":
			assert_eq(shown, checkpoint[0], "%s: the part of the week to %s arrived" % [where, checkpoint[0]])
		elif checkpoint[1] == "unverified":
			assert_ne(shown, checkpoint[0],
				"%s: the week the timeline marks [A VERIFICAR] never shows" % where)
	# Past the last required part nothing new fires: the report keeps the week to 22/9, the data's own end.
	_ticks(sim, 2 * SimTime.minutes_to_ticks(float(calendar.interval_minutes(params))))
	var tail: Variant = _report_of(_view(sim))
	if tail == null:
		return
	assert_eq(tail, {"date": "1866-09-22", "cholera": 150, "diarrhoea": 98},
		"two weeks on, the last [FACT] part is still the one shown")


func test_the_window_refreshes_once_a_week_not_every_tick() -> void:
	var calendar: Variant = _calendar()
	if calendar == null:
		return
	var params: Params = _params()
	var sim: Simulation = _sim(params)
	# Minutes 35 and 35,5 both sit between the parts of 30/6 and 7/7: the same week. The window holds
	# (criterio 7); only the next part's arrival refreshes it.
	_tick_to(sim, EARLY_MIN)
	var mid_week: Variant = _forecast_of(_view(sim))
	if mid_week == null:
		return
	_ticks(sim, 30)
	var held: Variant = _forecast_of(_view(sim))
	if held == null:
		return
	assert_eq(held, mid_week, "inside one update_interval the window does not move")
	# Minute 36,5 sits after the part of 7/7: the refresh happened, and the window is a narrower one.
	_tick_to(sim, LATE_MIN)
	var next_week: Variant = _forecast_of(_view(sim))
	if next_week == null:
		return
	assert_ne(next_week, mid_week, "a new week brings a new window")
	assert_lt(float(next_week["latest_min"]) - float(next_week["earliest_min"]),
		float(mid_week["latest_min"]) - float(mid_week["earliest_min"]),
		"closer to the outbreak, the window is narrower")


func test_the_margin_is_the_error_of_the_time_left_at_the_weekly_update() -> void:
	var calendar: Variant = _calendar()
	if calendar == null:
		return
	var params: Params = _params()
	if not params.has_value(&"forecast.base_error"):
		fail_test("#367: data ships no forecast.base_error (D-208 §2)")
		return
	var base_error: float = float(params.get_value(&"forecast.base_error"))
	var trigger: float = _trigger(params)
	var sim: Simulation = _sim(params)
	# D-208 §1: a margin relative to the time that is missing, read at the weekly update. The band covers the
	# phase of the update inside the week of 30/6; a margin that moved with every tick falls below it.
	_tick_to(sim, EARLY_MIN)
	var after_june: Variant = _forecast_of(_view(sim))
	if after_june == null:
		return
	assert_almost_eq(float(after_june["error"]), base_error, 0.0001, "level 0 keeps the base error")
	var held_since: float = _minute_of(calendar, params, "1866-06-30")
	var width: float = float(after_june["latest_min"]) - float(after_june["earliest_min"])
	assert_between(width, 2.0 * base_error * (trigger - held_since) - MARGIN_BAND,
		2.0 * base_error * (trigger - held_since) + MARGIN_BAND, "the window of the week of 30/6")
	assert_lte(float(after_june["earliest_min"]), trigger, "centered on the true minute")
	assert_gte(float(after_june["latest_min"]), trigger, "centered on the true minute")


func test_investing_buys_a_narrower_window_down_to_the_floor() -> void:
	var calendar: Variant = _calendar()
	var helper: Variant = _script(FORECAST_PATH)
	if calendar == null or helper == null:
		return
	var params: Params = _params()
	for key: StringName in [&"forecast.base_error", &"forecast.investment_cost", &"forecast.max_level"]:
		if not params.has_value(key):
			fail_test("#367: data ships no %s (D-208)" % key)
			return
	var sim: Simulation = _sim(params)
	_tick_to(sim, EARLY_MIN)
	var before: Variant = _forecast_of(_view(sim))
	if before == null:
		return
	if not _invest_ok(sim):
		return
	var view: Variant = _view(sim)
	if view == null:
		return
	var section: Dictionary = view
	assert_eq(section.get("level", -1), int(params.get_value(&"forecast.max_level")),
		"one action, one level (D-208 §4)")
	assert_eq(sim.treasury(), MONEY - int(params.get_value(&"forecast.investment_cost")),
		"paid once, in full")
	var after: Variant = _forecast_of(view)
	if after == null:
		return
	var reduction: float = float(helper.reduction_per_level(params))
	assert_almost_eq(float(after["error"]), float(before["error"]) - reduction, 0.0001,
		"each level takes off CholeraForecast.reduction_per_level")
	assert_almost_eq(float(after["error"]), ERROR_FLOOR, 0.0005,
		"criterio 2: at the maximum level the error is the floor (D-208 §5)")
	assert_gt(float(after["error"]), 0.0, "and never 0: no exact countdown (D-184)")
	assert_lt(float(after["latest_min"]) - float(after["earliest_min"]),
		float(before["latest_min"]) - float(before["earliest_min"]),
		"buying information narrows the window at once")
	var trigger: float = _trigger(params)
	assert_lte(float(after["earliest_min"]), trigger, "still centered on the true minute")
	assert_gte(float(after["latest_min"]), trigger)


func test_investing_without_the_money_or_twice_is_refused() -> void:
	var params: Params = _params()
	if not params.has_value(&"forecast.investment_cost"):
		fail_test("#367: data ships no forecast.investment_cost (D-208 §3)")
		return
	var cost: int = int(params.get_value(&"forecast.investment_cost"))
	# A treasury one pence short: refused with the reason every other command gives, and no debt left behind
	# (criterio 4).
	var poor: Simulation = _sim(params, cost - 1)
	var refused: Variant = _invest_and_tick(poor)
	if refused == null:
		return
	assert_false(bool(refused.accepted), "refused without the money")
	assert_eq(refused.reason, &"insufficient_money", "the reason the rest of the commands give")
	assert_eq(poor.treasury(), cost - 1, "no debt: knowing waits like disinfecting does")
	# Exactly the price is enough (the precedent of the wharf's repair), and a second invest at the maximum
	# level neither runs nor charges again.
	var once: Simulation = _sim(params, cost)
	var paid: Variant = _invest_and_tick(once)
	if paid == null:
		return
	assert_true(bool(paid.accepted), "exactly the price is enough")
	assert_eq(once.treasury(), 0)
	var again: Variant = _invest_and_tick(once)
	if again == null:
		return
	assert_false(bool(again.accepted), "the forecast is already at its maximum level")
	assert_ne(again.reason, &"", "a refusal says why")
	assert_eq(once.treasury(), 0, "the maximum level is never paid twice")


func test_invest_is_refused_with_the_events_off_and_after_the_outbreak() -> void:
	var off: Simulation = _sim(SimTestParams.isolated_params(_catalog))
	var refused: Variant = _invest_and_tick(off)
	if refused == null:
		return
	assert_false(bool(refused.accepted), "without the historic events there is nothing to invest in")
	assert_eq(off.treasury(), MONEY, "the refusal costs nothing")
	var params: Params = _params()
	var past: Simulation = _sim(params)
	_tick_to(past, _trigger(params) + 1.0)
	var late: Variant = _invest_and_tick(past)
	if late == null:
		return
	assert_false(bool(late.accepted), "the outbreak already came: no arrival left to forecast")
	assert_ne(late.reason, &"", "a refusal says why")
	assert_eq(past.treasury(), MONEY, "and it charges nothing")


func test_after_the_outbreak_the_forecast_is_empty_but_the_parts_go_on() -> void:
	var calendar: Variant = _calendar()
	if calendar == null:
		return
	var params: Params = _params()
	var sim: Simulation = _sim(params)
	# The tick of the outbreak itself (criterio 9: from the trigger on there is no forecast left).
	_tick_to(sim, _trigger(params))
	var at_outbreak: Variant = _view(sim)
	if at_outbreak == null:
		return
	assert_true((at_outbreak as Dictionary).has("forecast"), "the field stays in the section")
	assert_eq((at_outbreak as Dictionary).get("forecast", null), {},
		"the outbreak arrived: nothing to forecast")
	# A week later the Registrar's parts keep telling the epidemic ([FACT] p.112).
	_tick_to(sim, _minute_of(calendar, params, "1866-07-28"))
	var later: Variant = _view(sim)
	if later == null:
		return
	assert_eq((later as Dictionary).get("forecast", null), {}, "still nothing to forecast")
	var report: Variant = _report_of(later)
	if report == null:
		return
	assert_eq(report, {"date": "1866-07-28", "cholera": 904, "diarrhoea": 349},
		"the parts go on past the outbreak")


func test_the_same_seed_forecasts_the_same_window() -> void:
	var params: Params = _params()
	var windows: Array = []
	for index: int in range(2):
		var sim: Simulation = _sim(params)
		_tick_to(sim, EARLY_MIN)
		if not _invest_ok(sim):
			return
		_tick_to(sim, LATE_MIN)
		var window: Variant = _forecast_of(_view(sim))
		if window == null:
			return
		windows.append(window)
	assert_eq(windows[0], windows[1], "criterio 12: same seed, same forecast")


func test_save_and_load_keep_the_level_and_the_window() -> void:
	var params: Params = _params()
	var straight: Simulation = _sim(params)
	_tick_to(straight, EARLY_MIN)
	if not _invest_ok(straight):
		return
	_tick_to(straight, 38.0)
	var saved: Simulation = _sim(params)
	_tick_to(saved, EARLY_MIN)
	if not _invest_ok(saved):
		return
	_tick_to(saved, LATE_MIN)
	var loaded: Simulation = Simulation.from_save(params, _context, [], _through_bytes(saved.to_save()))
	var view: Variant = _view(loaded)
	if view == null:
		return
	assert_eq((view as Dictionary).get("level", -1), 1,
		"criterio 12: the bought level travels in the save")
	_tick_to(loaded, 38.0)
	var from_save: Variant = _view(loaded)
	var uninterrupted: Variant = _view(straight)
	if from_save == null or uninterrupted == null:
		return
	assert_eq(from_save, uninterrupted, "playing on from the save matches the game that never stopped")
	# And a game that never bought anything saves and loads with nothing bought.
	var idle: Simulation = _sim(params)
	_tick_to(idle, LATE_MIN)
	var reloaded: Simulation = Simulation.from_save(params, _context, [], _through_bytes(idle.to_save()))
	var idle_view: Variant = _view(reloaded)
	if idle_view == null:
		return
	assert_eq((idle_view as Dictionary).get("level", -1), 0, "nothing was bought, nothing loads")


func test_the_mod_brings_the_whole_clock_fifteen_minutes_forward() -> void:
	var calendar: Variant = _calendar()
	if calendar == null:
		return
	var params: Params = _mod_params()
	var sim: Simulation = _sim(params)
	# The part of 23/6 arrives at its shifted minute (min ~17,4 instead of ~32,4)...
	_tick_to(sim, _minute_of(calendar, params, "1866-06-23"))
	var report: Variant = _report_of(_view(sim))
	if report == null:
		return
	assert_eq(report, {"date": "1866-06-23", "cholera": 1, "diarrhoea": 43},
		"criterio 6a: the first part came fifteen minutes earlier")
	# ...the window aims at the mod's outbreak (min 25) with the margin of the week of 30/6...
	_tick_to(sim, 20.0)
	var window: Variant = _forecast_of(_view(sim))
	if window == null:
		return
	var trigger: float = _trigger(params)
	assert_eq(trigger, 25.0, "the mod's outbreak")
	var held_since: float = _minute_of(calendar, params, "1866-06-30")
	var width: float = float(window["latest_min"]) - float(window["earliest_min"])
	assert_between(width, 2.0 * float(window["error"]) * (trigger - held_since) - MARGIN_BAND,
		2.0 * float(window["error"]) * (trigger - held_since) + MARGIN_BAND,
		"the margin of the week of 30/6, held since that part")
	assert_lte(float(window["earliest_min"]), trigger, "the window holds the mod's true minute")
	assert_gte(float(window["latest_min"]), trigger)
	# ...and the outbreak clears the forecast at its shifted minute, with its own week's part on time.
	_tick_to(sim, _minute_of(calendar, params, "1866-07-21"))
	var at_outbreak: Variant = _view(sim)
	if at_outbreak == null:
		return
	assert_eq((at_outbreak as Dictionary).get("forecast", null), {},
		"the forecast ends fifteen minutes earlier too")
	var shifted: Variant = _report_of(at_outbreak)
	if shifted == null:
		return
	assert_eq(shifted, {"date": "1866-07-21", "cholera": 346, "diarrhoea": 221},
		"the part of the outbreak week, on the mod's clock")


func _through_bytes(saved: Dictionary) -> Dictionary:
	return bytes_to_var(var_to_bytes(saved))
