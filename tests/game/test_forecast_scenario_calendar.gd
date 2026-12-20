extends GutTest


# D-207: two chapters on the same map may have different calendars. Moving both dates
# by a week in a test scenario must postpone its first report without changing the other game.
func test_report_dates_belong_to_the_selected_scenario() -> void:
	var loaded: DataLoadResult = DataLoader.new().load_all()
	assert_true(loaded.is_ok(), str(loaded.errors))
	var catalog: DataCatalog = loaded.catalog
	var scenario: Dictionary = catalog.scenarios[&"victorian_demo"]
	assert_has(scenario, "calendar")
	if not scenario.has("calendar"):
		return
	var later: Dictionary = scenario.duplicate(true)
	later["calendar"][0]["fecha"] = "1866-06-20"
	later["calendar"][1]["fecha"] = "1866-07-14"
	catalog.scenarios[&"later"] = later
	var mods: Array[Modifier] = [Modifier.new(&"events.enabled", &"set", 1)]
	var params := Params.new(catalog, RoleDef.new(), mods)
	for id: StringName in [&"victorian_demo", &"later"]:
		var session := GameSession.new(catalog, params, id)
		var saved: Dictionary = session.simulation.to_save()
		saved["tick_count"] = SimTime.minutes_to_ticks(33.5)
		var sim := Simulation.from_save(params, session.context, [], saved)
		var forecast: Dictionary = sim.snapshot().get("cholera_forecast", {})
		assert_has(forecast, "report")
		if forecast.has("report"):
			assert_eq(forecast["report"].get("date", ""), "1866-06-23" if id == &"victorian_demo" else "")


func test_a_restored_clock_at_the_outbreak_cannot_charge_for_a_finished_forecast() -> void:
	var catalog: DataCatalog = DataLoader.new().load_all().catalog
	var mods: Array[Modifier] = [Modifier.new(&"events.enabled", &"set", 1)]
	var params := Params.new(catalog, RoleDef.new(), mods)
	var session := GameSession.new(catalog, params)
	# A save without Old Ford history (e.g. from a chapter without the mission).
	var saved: Dictionary = session.simulation.to_save()
	saved["tick_count"] = SimTime.minutes_to_ticks(float(params.get_value(&"events.cholera.trigger_min")))
	var sim := Simulation.from_save(params, session.context, [], saved)
	var before: int = sim.treasury()
	var buy := InvestForecastCommand.new()
	assert_eq(sim.snapshot()["cholera_forecast"]["forecast"], {})
	sim.apply_command(buy)
	sim.tick()
	assert_false(buy.accepted, "There is no arrival left to predict")
	assert_eq(sim.treasury(), before)
