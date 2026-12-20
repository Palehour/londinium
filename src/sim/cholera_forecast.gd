class_name CholeraForecast
extends RefCounted

# The forecast of the cholera outbreak (issue #367, D-184 option C, D-208): the window of the outbreak's arrival
# and the Registrar General's weekly parts, every number read through Params and every date placed by the
# chapter's calendar (D-207). Deterministic by construction (criterio 12): no RNG and no stored window — each
# snapshot derives the window again from the tick, so a save carries nothing but the level that was bought.
# Reads only: the invest command writes the state, never the UI.


# (base_error − floor) / max_level (D-208 §5): a count, never a number read alone from data.
static func reduction_per_level(params: Params) -> float:
	return (float(params.get_value(&"forecast.base_error")) - float(params.get_value(&"forecast.min_error"))) \
		/ float(int(params.get_value(&"forecast.max_level")))


# The error of a bought level: each one takes off the reduction, and the maximum level is exactly the floor,
# so the window never collapses into the exact countdown D-184 discarded (D-208 §5).
static func error_at(params: Params, level: int) -> float:
	if level >= int(params.get_value(&"forecast.max_level")):
		return float(params.get_value(&"forecast.min_error"))
	return float(params.get_value(&"forecast.base_error")) - level * reduction_per_level(params)


# The price of one level of information (D-208 §3), in whole pence.
static func cost_pence(params: Params) -> int:
	return int(params.get_value(&"forecast.investment_cost"))


# How many levels the data allows (D-208 §4).
static func max_level(params: Params) -> int:
	return int(params.get_value(&"forecast.max_level"))


# Whether the outbreak's minute has come at this tick: from then on there is no window and nothing to buy.
static func has_arrived(params: Params, tick_count: int) -> bool:
	return tick_count >= SimTime.minutes_to_ticks(float(params.get_value(&"events.cholera.trigger_min")))


# The calendar that dates this chapter: the scenario's own when a context carries one (D-207 §1), the default
# one in the data for whoever runs without a scenario.
static func calendar(params: Params, context: EconomyContext) -> Array:
	if context != null:
		return context.calendar
	var records: Variant = params.get_value(&"calendar")
	if records is Array:
		return records as Array
	return []


# The [FACT] parts of the Registrar with the tick each arrives at (D-182, D-208 §2): converted once per game
# (Simulation._init), so no snapshot parses a date again. A part whose date the chapter does not reach — a
# minute below zero — never arrives at all (D-207 §4).
static func report_records(params: Params, calendar: Array) -> Array[Dictionary]:
	var records: Array[Dictionary] = []
	var parts: Variant = params.get_value(&"events.cholera.reports")
	if not (parts is Array):
		return records
	for part: Variant in parts:
		if not (part is Dictionary):
			continue
		var date: String = str((part as Dictionary).get("date", ""))
		var arrival: int = SimTime.minutes_to_ticks(ChapterCalendar.date_to_minutes(date, params, calendar))
		if arrival < 0:
			continue
		records.append({"date": date, "cholera": int((part as Dictionary).get("cholera", 0)),
			"diarrhoea": int((part as Dictionary).get("diarrhoea", 0)), "tick": arrival})
	return records


# The cholera_forecast section of the snapshot (the contract of the issue): {} while the historic events are
# off (criterio 9); with them on, the Registrar's latest part, the level bought, the price of the next one and
# the window of the outbreak's arrival.
static func snapshot(state: EconomyState, params: Params, context: EconomyContext,
		tick_count: int, parts: Array[Dictionary]) -> Dictionary:
	if not bool(params.get_value(&"events.enabled")):
		return {}
	return {
		"report": _report(parts, tick_count),
		"level": state.forecast_level,
		"cost_pence": cost_pence(params),
		"max_level": max_level(params),
		"forecast": _window(params, calendar(params, context), tick_count, state.forecast_level),
	}


# The Registrar's latest arrived part (criterio 8): the last arrival the clock has passed, never one still to
# come. {} until the first Saturday of the series.
static func _report(parts: Array[Dictionary], tick_count: int) -> Dictionary:
	for index: int in range(parts.size() - 1, -1, -1):
		if int(parts[index]["tick"]) <= tick_count:
			return {"date": parts[index]["date"], "cholera": parts[index]["cholera"],
				"diarrhoea": parts[index]["diarrhoea"]}
	return {}


# The window of the outbreak's arrival (D-208 §1): centered on the true minute, with a margin relative to the
# time that was missing at the weekly update — never at the current tick, so the window holds between updates
# (criterio 7) and only the passing Saturday refreshes it. {} from the outbreak's minute on (criterio 9).
static func _window(params: Params, calendar: Array, tick_count: int, level: int) -> Dictionary:
	if has_arrived(params, tick_count):
		return {}
	var trigger: float = float(params.get_value(&"events.cholera.trigger_min"))
	var error: float = error_at(params, level)
	var margin: float = error * (trigger - _updated_minute(params, calendar, tick_count))
	return {"error": error, "earliest_min": trigger - margin, "latest_min": trigger + margin}


# The minute of the weekly update the current tick sits in: whole weeks counted back from anchor 2's Saturday
# (D-207 §2), and never before the chapter began — the game starts inside a week, so its first update is its
# own start and the window exists from tick 0 with the margin of that update.
static func _updated_minute(params: Params, calendar: Array, tick_count: int) -> float:
	var week: float = ChapterCalendar.interval_minutes(params, calendar)
	if week <= 0.0:
		return 0.0
	var anchor: float = ChapterCalendar.anchor_minute(params, 1, calendar)
	# The minute the clock is at; the week that holds it began at its own Saturday, at or before it.
	var now: float = float(tick_count) / float(SimTime.TICKS_PER_MINUTE)
	return maxf(anchor - ceili((anchor - now) / week) * week, 0.0)
