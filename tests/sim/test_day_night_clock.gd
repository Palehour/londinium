extends GutTest

# D-191 / D-206, #74 phase 1. All clock timings below are fixtures, not production balance.
var _catalog: DataCatalog
var _context: EconomyContext


func before_all() -> void:
	var loaded: DataLoadResult = DataLoader.new().load_all()
	assert_true(loaded.is_ok(), str(loaded.errors))
	_catalog = loaded.catalog
	_context = EconomyContext.new(_catalog, _catalog.maps[&"whitechapel_1850s"])


func _params(enabled: bool = true, fraction: float = 0.5, offset: float = 0.0,
		cycle: int = 120) -> Params:
	var role: RoleDef = RoleDef.new()
	role.modifiers.assign([
		Modifier.new(&"clock.enabled", &"set", 1.0 if enabled else 0.0),
		Modifier.new(&"clock.cycle_seconds", &"set", cycle),
		Modifier.new(&"clock.night_fraction", &"set", fraction),
		Modifier.new(&"clock.start_offset_seconds", &"set", offset),
	])
	return SimTestParams.isolated_params(_catalog, role)


func _sim(params: Params) -> Simulation:
	return Simulation.new(params, EconomyState.new(), 7, _context)


func _clock(sim: Simulation) -> Dictionary:
	return sim.snapshot().get("clock", {})


func test_r1_disabled_snapshot_has_no_phase_or_progress() -> void:
	var sim: Simulation = _sim(_params(false))
	assert_eq(_clock(sim), {"enabled": false})
	for tick: int in range(900):
		sim.tick()
	assert_eq(_clock(sim), {"enabled": false})


func test_r1_existing_scenario_economy_is_unchanged_with_either_flag() -> void:
	var control: ScenarioRunner = ScenarioRunner.create()
	var off: ScenarioRunner = ScenarioRunner.create()
	var on: ScenarioRunner = ScenarioRunner.create()
	off.use_modifiers([Modifier.new(&"clock.enabled", &"set", 0)])
	on.use_modifiers([
		Modifier.new(&"clock.enabled", &"set", 1),
		Modifier.new(&"clock.cycle_seconds", &"set", 120),
		Modifier.new(&"clock.night_fraction", &"set", 0.5),
		Modifier.new(&"clock.start_offset_seconds", &"set", 0),
	])
	var scenario: Dictionary = control.load_file("res://tests/scenarios/both_chains.json")
	var expected: ScenarioResult = control.run(scenario)
	assert_eq(int(expected.final_snapshot["tick_count"]), 900)
	for runner: ScenarioRunner in [off, on]:
		var result: ScenarioResult = runner.run(scenario)
		assert_eq(result.rows, expected.rows, "Population, stocks, satisfaction and all minute metrics")
		assert_eq(result.final_economy, expected.final_economy, "Whole economy, not only aggregates")
		assert_eq(result.final_snapshot["crisis"], expected.final_snapshot["crisis"])
		assert_false(result.final_snapshot.has("fear"))


func test_r2_cycle_uses_seconds_as_ticks_without_times_sixty() -> void:
	var sim: Simulation = _sim(_params())
	for tick: int in range(121):
		var clock: Dictionary = _clock(sim)
		var expected: String = "night" if tick >= 60 and tick < 120 else "day"
		assert_eq(clock.get("phase", ""), expected, "tick %d" % tick)
		assert_eq(float(clock.get("cycle_progress", -1.0)), float(tick % 120) / 120.0)
		sim.tick()


func test_r3_fraction_edges_cover_a_whole_cycle() -> void:
	for fraction: float in [0.0, 1.0]:
		var sim: Simulation = _sim(_params(true, fraction))
		for tick: int in range(121):
			assert_eq(_clock(sim).get("phase", ""), "day" if fraction == 0.0 else "night")
			sim.tick()


func test_offset_wraps_and_can_be_fractional() -> void:
	var sim: Simulation = _sim(_params(true, 0.5, 59.5))
	assert_eq(_clock(sim).get("phase", ""), "day")
	sim.tick()
	assert_eq(_clock(sim).get("phase", ""), "night")
	assert_eq(float(_clock(sim).get("cycle_progress", -1.0)), 60.5 / 120.0)
	for tick: int in range(60):
		sim.tick()
	assert_eq(_clock(sim).get("phase", ""), "day")
	assert_eq(float(_clock(sim).get("cycle_progress", -1.0)), 0.5 / 120.0)


func test_one_tick_cycle_is_valid() -> void:
	var sim: Simulation = _sim(_params(true, 0.5, 0.0, 1))
	for tick: int in range(3):
		assert_eq(_clock(sim).get("phase", ""), "day")
		assert_eq(float(_clock(sim).get("cycle_progress", -1.0)), 0.0)
		sim.tick()


func test_r4_same_seed_and_fixtures_give_same_phase_each_tick() -> void:
	var first: Simulation = _sim(_params())
	var second: Simulation = _sim(_params())
	for tick: int in range(240):
		assert_has(_clock(first), "phase")
		assert_eq(_clock(first), _clock(second))
		first.tick()
		second.tick()


func test_r5_save_in_night_restores_phase_and_next_180_ticks() -> void:
	var params: Params = _params()
	var uninterrupted: Simulation = _sim(params)
	for tick: int in range(90):
		uninterrupted.tick()
	var saved: Dictionary = bytes_to_var(var_to_bytes(uninterrupted.to_save()))
	assert_false(saved.has("clock"), "The clock has no saved state")
	var loaded: Simulation = Simulation.from_save(params, _context, [], saved)
	assert_eq(_clock(loaded).get("phase", ""), "night")
	assert_eq(float(_clock(loaded).get("cycle_progress", -1.0)), 0.75)
	assert_eq(_clock(loaded), _clock(uninterrupted))
	for tick: int in range(180):
		uninterrupted.tick()
		loaded.tick()
		assert_eq(loaded.snapshot(), uninterrupted.snapshot(), "post-load tick %d" % tick)


func test_old_save_without_tick_count_loads_at_tick_zero() -> void:
	var params: Params = _params()
	var saved: Dictionary = _sim(params).to_save()
	saved.erase("tick_count")
	var loaded: Simulation = Simulation.from_save(params, _context, [], saved)
	assert_eq(loaded.snapshot()["tick_count"], 0)
	assert_eq(_clock(loaded), {"enabled": true, "phase": "day", "cycle_progress": 0.0})


func test_r6_reading_snapshots_without_ticks_does_not_advance_time() -> void:
	var sim: Simulation = _sim(_params())
	for tick: int in range(90):
		sim.tick()
	var before: Dictionary = _clock(sim)
	assert_eq(before.get("phase", ""), "night")
	for read_index: int in range(10):
		assert_eq(_clock(sim), before)
	assert_eq(sim.snapshot()["tick_count"], 90)
