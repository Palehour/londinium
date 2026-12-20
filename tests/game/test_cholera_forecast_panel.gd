extends GutTest

# Issue #367 (D-184, D-207, D-208): the real HUD shows the Registrar General's weekly report, the forecast window for the
# cholera and one button to buy information. The default game has events.enabled=false and the forecast is off there;
# the other tests switch the events on in the fixture only, and jump the simulation to a tick where a report exists
# instead of ticking for minutes. No balance number lives here: figures are read back from
# snapshot()["cholera_forecast"] and the panel is found by name (it does not exist before the implementation).

const PANEL_NAME: String = "CholeraForecastPanel"
const REPORTS_NAME: String = "Reports"
const WINDOW_NAME: String = "Window"
const SOURCE_NAME: String = "Source"
const INVEST_NAME: String = "Invest"
const SOURCE_TEXT: String = "Registrar General"
# One minute before the outbreak: the mission started 6.5 min earlier (D-090), so reports have been published.
const BEFORE_TRIGGER_MIN: float = 1.0

var _view: Node2D
var _session: GameSession


func before_each() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(1280, 800)
	add_child_autofree(viewport)
	var scene: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_view = scene.get_node("Map") as Node2D
	viewport.add_child(scene)
	(_view.get("clock") as SimClock).speed = 0
	await get_tree().process_frame
	_session = _view.get("session") as GameSession


func after_each() -> void:
	Strings.use_default_locale()


# The fixture: the same game with the historic events on, resumed at `tick_count` through Simulation.from_save.
func _start_at(tick_count: int) -> void:
	var catalog: DataCatalog = _view.get("_catalog") as DataCatalog
	var params: Params = Params.new(catalog, catalog.roles[&"neutral_administrator"],
			[Modifier.new(&"events.enabled", &"set", 1.0)] as Array[Modifier])
	_session.restart_with(params, DataLayers.NORMAL)
	var saved: Dictionary = _session.simulation.to_save()
	saved["tick_count"] = tick_count
	var stages: Array[Dictionary] = []
	stages.assign(_session.get("_victory_stages"))
	_session.simulation = Simulation.from_save(params, _session.context, stages, saved)
	_view.call("_reset_view")
	_session.publish_tick()


func _trigger_ticks() -> int:
	return SimTime.minutes_to_ticks(float(_session.parameter(&"events.cholera.trigger_min")))


func _tick() -> void:
	_session.simulation.tick()
	_session.publish_tick()


func _forecast() -> Dictionary:
	var snapshot: Dictionary = _session.get_snapshot()
	assert_true(snapshot.has("cholera_forecast"), "The snapshot always carries cholera_forecast")
	return snapshot.get("cholera_forecast", {})


func _money() -> int:
	return int(_session.get_snapshot()["economy"]["money"])


func _width(forecast: Dictionary) -> float:
	var window: Dictionary = forecast["forecast"]
	return float(window["latest_min"]) - float(window["earliest_min"])


func _panel() -> Control:
	return _view.find_child(PANEL_NAME, true, false) as Control


# True only when the panel and its four parts exist, so a red run reports what is missing instead of crashing.
func _has_parts() -> bool:
	var panel: Control = _panel()
	assert_not_null(panel, "The real HUD has a %s" % PANEL_NAME)
	if panel == null:
		return false
	var complete: bool = true
	for part_name: String in [REPORTS_NAME, WINDOW_NAME, SOURCE_NAME, INVEST_NAME]:
		var found: bool = panel.find_child(part_name, true, false) != null
		assert_true(found, "%s is missing %s" % [PANEL_NAME, part_name])
		complete = complete and found
	return complete


func _part(part_name: String) -> Control:
	return _panel().find_child(part_name, true, false) as Control


func _text(part_name: String) -> String:
	return str(_part(part_name).get("text"))


func _can_buy() -> bool:
	var panel: Control = _panel()
	if panel == null:
		return false
	var invest: Button = panel.find_child(INVEST_NAME, true, false) as Button
	return invest != null and invest.is_visible_in_tree() and not invest.disabled


# Default game: events off, so no forecast and nothing on the HUD.
func test_default_game_has_no_forecast() -> void:
	assert_eq(_forecast(), {})
	var panel: Control = _panel()
	assert_false(panel != null and panel.visible, "Off means the panel is not shown")


# At a tick with a report before the outbreak the HUD shows the report, the window, the source and the cost button.
func test_hud_shows_report_window_source_and_cost() -> void:
	_start_at(_trigger_ticks() - SimTime.minutes_to_ticks(BEFORE_TRIGGER_MIN))
	var forecast: Dictionary = _forecast()
	assert_false(forecast.is_empty(), "Events on switch the forecast on")
	for key: String in ["report", "level", "cost_pence", "max_level", "forecast"]:
		assert_true(forecast.has(key), "cholera_forecast.%s" % key)
	if not _has_parts() or forecast.is_empty():
		return
	assert_true(_panel().visible)
	var report: Dictionary = forecast["report"]
	assert_false(report.is_empty(), "A report exists before the outbreak")
	for key: String in ["date", "cholera", "diarrhoea"]:
		assert_true(report.has(key), "report.%s" % key)
	var window: Dictionary = forecast["forecast"]
	assert_false(window.is_empty(), "Before the trigger there is a window")
	for key: String in ["error", "earliest_min", "latest_min"]:
		assert_true(window.has(key), "forecast.%s" % key)
	assert_eq(int(forecast["level"]), 0)
	for value: Variant in report.values():
		assert_string_contains(_text(REPORTS_NAME), str(value))
	assert_false(_text(WINDOW_NAME).is_empty())
	assert_string_contains(_text(SOURCE_NAME), SOURCE_TEXT)
	assert_string_contains(_text(INVEST_NAME), Strings.money(int(forecast["cost_pence"])))
	assert_false(_text(INVEST_NAME).begins_with("ui."), "A translated label, not a key")
	assert_true(_can_buy())


# The button sends invest_forecast; nothing changes until the tick, then the margin is narrower and the cost is paid.
# After the outbreak the forecast is over.
func test_buying_narrows_the_margin_on_the_tick_and_ends_at_the_trigger() -> void:
	_start_at(_trigger_ticks() - SimTime.minutes_to_ticks(BEFORE_TRIGGER_MIN))
	var before: Dictionary = _forecast()
	if before.is_empty() or before["forecast"].is_empty() or not _has_parts():
		fail_test("No forecast on the HUD to buy from")
		return
	assert_gte(_money(), int(before["cost_pence"]), "The start treasury can pay it")
	var money: int = _money()
	var window_text: String = _text(WINDOW_NAME)
	(_part(INVEST_NAME) as Button).pressed.emit()
	assert_true(_session.simulation.has_queued_commands(), "The panel queues a command, it does not edit the state")
	assert_eq(_forecast(), before, "Nothing moves on the click")
	assert_eq(_money(), money)
	_tick()
	var after: Dictionary = _forecast()
	assert_eq(int(after["level"]), 1)
	assert_lt(_width(after), _width(before), "Buying information shrinks the margin")
	assert_ne(_text(WINDOW_NAME), window_text, "The HUD shows the narrower window")
	assert_lt(_money(), money, "The tick charged the cost")
	assert_false(_can_buy(), "max_level is reached")
	# The brote comes: no window left and nothing to buy.
	_start_at(_trigger_ticks() - 1)
	_tick()
	_tick()
	assert_true(_forecast()["forecast"].is_empty(), "After the trigger the window is {}")
	assert_false(_can_buy())
