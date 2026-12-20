class_name ChapterCalendar
extends RefCounted

# The chapter's calendar (issue #367, D-207): the two anchors a scenario declares in data, {fecha, min}, turn a
# historical date into the minute of the scenario, linearly between them. Pure: no state, no RNG, and no number of
# its own — an anchor's minute is read through Params, so a modifier on the value it names moves the whole
# calendar (criterio 6b), and a date the chapter does not reach converts below zero and fires nothing (§4).
# The dates are validated by the loader, so this file only converts them.

# A calendar is exactly two anchors (D-207 §1): the chapter runs inside their scale, and nothing extends it.
const ANCHORS: int = 2
# The Registrar's week, Saturday to Saturday: what D-208's update interval is made of (§6).
const DAYS_PER_WEEK: int = 7
const SECONDS_PER_DAY: float = 86400.0
# The minute of a calendar that does not convert: below zero, and nothing fires on a minute below zero (D-207 §4).
const UNREACHED: float = -1.0


# min(fecha) = min1 + (fecha − fecha1) × (min2 − min1) / (fecha2 − fecha1) (D-207 §1). An earlier date gives an
# earlier minute, and one no chapter reaches lands below zero instead of being refused.
static func date_to_minutes(date: String, params: Params, calendar: Array = []) -> float:
	var anchors: Array = _anchors(params, calendar)
	if anchors.size() != ANCHORS:
		return UNREACHED
	var from: float = _days(str(anchors[0].get("fecha", "")))
	var span: float = _days(str(anchors[1].get("fecha", ""))) - from
	var min1: float = anchor_minute(params, 0, calendar)
	return min1 + (_days(date) - from) * (anchor_minute(params, 1, calendar) - min1) / span


# The minutes of one week of the anchors' scale (D-208 §6): the forecast's update interval, derived from the
# calendar and never fixed in data. Zero without a usable calendar: no week, nothing updates.
static func interval_minutes(params: Params, calendar: Array = []) -> float:
	var anchors: Array = _anchors(params, calendar)
	if anchors.size() != ANCHORS:
		return 0.0
	var span: float = _days(str(anchors[1].get("fecha", ""))) - _days(str(anchors[0].get("fecha", "")))
	return DAYS_PER_WEEK * (anchor_minute(params, 1, calendar) - anchor_minute(params, 0, calendar)) / span


# The minute one anchor (index 0 or 1) sits at: the parameter its `min` block names, one `minus` key less when it
# says so (the outbreak's minute less the mission's duration, D-090). Read through Params.
static func anchor_minute(params: Params, index: int, calendar: Array = []) -> float:
	var anchors: Array = _anchors(params, calendar)
	if index < 0 or index >= anchors.size():
		return UNREACHED
	var minute: Dictionary = anchors[index].get("min", {})
	var value: float = float(params.get_value(StringName(str(minute.get("key", "")))))
	if minute.has("minus"):
		value -= float(params.get_value(StringName(str(minute["minus"]))))
	return value


# The caller's anchors (a scenario's calendar) or the default ones the data ships.
static func _anchors(params: Params, calendar: Array) -> Array:
	if not calendar.is_empty():
		return calendar
	var records: Variant = params.get_value(&"calendar")
	return records as Array if records is Array else []


# Days since 1970-01-01 of an ISO date: the engine's own conversion, so a difference of two is plain subtraction.
static func _days(date: String) -> float:
	return float(Time.get_unix_time_from_datetime_string(date)) / SECONDS_PER_DAY
