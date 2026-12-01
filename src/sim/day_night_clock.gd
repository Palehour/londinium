class_name DayNightClock
extends RefCounted


# D-191 / D-206: derived only when read; no timer, saved state or economic effects.
static func snapshot(tick: int, params: Params) -> Dictionary:
	# Small isolated catalogs predate the clock; absence is not an enabled clock.
	if not params.has_value(&"clock.enabled") or not bool(params.get_value(&"clock.enabled")):
		return {"enabled": false}
	var cycle: int = int(params.get_value(&"clock.cycle_seconds"))
	var offset: float = float(params.get_value(&"clock.start_offset_seconds"))
	var night_fraction: float = float(params.get_value(&"clock.night_fraction"))
	# Reduce the integer tick first, preserving its remainder even beyond float's exact integer range.
	var elapsed: float = fposmod(float(tick % cycle) + offset, float(cycle))
	return {
		"enabled": true,
		"phase": "night" if elapsed >= cycle * (1.0 - night_fraction) else "day",
		"cycle_progress": elapsed / float(cycle),
	}
