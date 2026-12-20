class_name Params
extends RefCounted

const WHEAT_POLICY_KEYS: Array[StringName] = [&"policy.wheat.default_accumulate_price",
	&"policy.wheat.default_max_price", &"policy.wheat.default_target_stock",
	&"market.wheat.storage_capacity", &"market.wheat.min_price", &"market.wheat.max_price",
	&"policy.wheat.default_reserve_minutes"]

# These keys are allowed to hold the literal string "sin dato" in base_values (loaded from data).
# get_value returns the string verbatim (no numeric cast, no range/modifier processing).
# Numeric values for the same keys validate and accept modifiers normally.
const PENDING_UI_KEYS: Array[StringName] = [
	&"ui.mobility.labor_notice_window_seconds",
	&"ui.mobility.demotion_warning_seconds",
	&"ui.mobility.max_buildings_listed"
]

# The chapter calendar (D-207) is structure, never numbers: the two anchors of the victorian_demo scenario,
# the default a Calendar reads when no EconomyContext picks the scenario in play's own .calendar.
const CALENDAR_KEY: StringName = &"calendar"
const DEFAULT_CALENDAR_SCENARIO: StringName = &"victorian_demo"

var _base_values: Dictionary[StringName, Variant] = {}
var _aliases: Dictionary[StringName, StringName] = {}
var _money_keys: Array[StringName] = []
var _boolean_keys: Array[StringName] = []
var _modifiers: Array[Modifier] = []
# The scenarios the default calendar is read from (D-207): their blocks are structure, never numbers here.
var _scenarios: Dictionary[StringName, Dictionary] = {}
# Values that already passed validation. Base values and modifiers never change after _init, so a key that
# validated once always gives the same value; the systems ask for the same keys many times a tick (once per
# class since issue #52), and validating every time was the slowest part of a tick. Failed reads are not
# kept, so every one of them still reports its errors.
var _validated: Dictionary[StringName, Variant] = {}


# `layers` are the difficulty's `set` modifiers (DataLayers). They go first so the role still applies last (D-065).
func _init(catalog: DataCatalog, role: RoleDef, layers: Array[Modifier] = []) -> void:
	_base_values.assign(catalog.base_values)
	_aliases.assign(catalog.key_aliases)
	_money_keys.assign(catalog.money_keys)
	_boolean_keys.assign(catalog.boolean_keys)
	_scenarios.assign(catalog.scenarios)
	for modifier: Modifier in layers + role.modifiers:
		_modifiers.append(Modifier.new(modifier.key, modifier.op, modifier.value))


func get_value(key: StringName) -> Variant:
	key = _aliases.get(key, key)
	if key == CALENDAR_KEY:
		# The default calendar is structure from the scenarios (D-207), served whole: no numeric validation,
		# no modifiers, and no cache of a block the catalog already keeps frozen after loading.
		return _default_calendar()
	if _validated.has(key):
		return _validated[key]
	var errors: Array[String] = []
	var value: Variant = _get_validated_value(key, errors)
	for message: String in errors:
		push_error(message)
	if errors.is_empty():
		_validated[key] = value
	return value


# True when the data defines the key (now includes ui.mobility keys that hold "sin dato" or numbers).
func has_value(key: StringName) -> bool:
	key = _aliases.get(key, key)
	if key == CALENDAR_KEY:
		return _scenarios.has(DEFAULT_CALENDAR_SCENARIO) \
			and _scenarios[DEFAULT_CALENDAR_SCENARIO].has("calendar")
	return _base_values.has(key)


# The default chapter calendar (D-207): victorian_demo's anchors, as the scenario loaded them; null when the
# data ships no such scenario or no calendar of its own (older fixtures and partial catalogs).
func _default_calendar() -> Variant:
	if not _scenarios.has(DEFAULT_CALENDAR_SCENARIO):
		return null
	return _scenarios[DEFAULT_CALENDAR_SCENARIO].get("calendar", null)


func validation_errors() -> Array[String]:
	# Loading must reject invalid roles without emitting runtime script errors.
	var errors: Array[String] = []
	for key: StringName in _base_values:
		_get_validated_value(key, errors)
	return errors


func _get_validated_value(key: StringName, errors: Array[String]) -> Variant:
	var value: Variant = _get_modified_value(key, errors)
	if value == null:
		return null
	if key == &"ui.chains.tie_break":
		return value
	if key == &"ui.blockers.sort":
		if value is not String or value != "gap":
			errors.append("Params: 'ui.blockers.sort' must be gap")
			return null
		return value
	if key == &"ui.blockers.max_lines":
		if float(value) != floor(float(value)) or float(value) < 1.0:
			errors.append("Params: 'ui.blockers.max_lines' must be integer >= 1")
			return null
		return int(value)
	var defeat_key: StringName = &"defeat.depopulation.defeat_fraction"
	var cycle_key: StringName = &"clock.cycle_seconds"
	var offset_key: StringName = &"clock.start_offset_seconds"
	if key in [cycle_key, offset_key]:
		var other: Variant = _get_modified_value(offset_key if key == cycle_key else cycle_key, errors)
		if other == null:
			return null
		var cycle: float = float(value if key == cycle_key else other)
		var offset: float = float(value if key == offset_key else other)
		if offset >= cycle:
			errors.append("Params: clock.start_offset_seconds must be < clock.cycle_seconds after role modifiers")
			return null
	var warning_key: StringName = &"defeat.depopulation.warning_fraction"
	if key in [defeat_key, warning_key]:
		var other: Variant = _get_modified_value(warning_key if key == defeat_key else defeat_key, errors)
		if other == null:
			return null
		var defeat: float = float(value if key == defeat_key else other)
		var warning: float = float(value if key == warning_key else other)
		if defeat > warning:
			errors.append("Params: defeat.depopulation.defeat_fraction must be <= defeat.depopulation.warning_fraction after role modifiers")
			return null
	var threshold_key: StringName = &"population.growth.hunger_emigration_threshold"
	var recovery_key: StringName = &"population.growth.hunger_emigration_recovery"
	if key in [threshold_key, recovery_key]:
		var other: Variant = _get_modified_value(recovery_key if key == threshold_key else threshold_key, errors)
		if other == null:
			return null
		var threshold: float = float(value if key == threshold_key else other)
		var recovery: float = float(value if key == recovery_key else other)
		if recovery < threshold:
			errors.append("Params: population.growth.hunger_emigration_recovery must be >= population.growth.hunger_emigration_threshold after role modifiers")
			return null
	var partner: StringName = _class_hunger_partner(key)
	if partner != &"":
		var other_hunger: Variant = _get_modified_value(partner, errors)
		if other_hunger == null:
			return null
		var is_threshold: bool = String(key).ends_with("hunger_emigration_threshold")
		var class_threshold: float = float(value if is_threshold else other_hunger)
		var class_recovery: float = float(other_hunger if is_threshold else value)
		if class_recovery < class_threshold:
			errors.append("Params: %s must be >= %s after role modifiers" % [
				key if not is_threshold else partner, partner if not is_threshold else key])
			return null
	var forecast_floor_key: StringName = &"forecast.min_error"
	var forecast_base_key: StringName = &"forecast.base_error"
	if key in [forecast_floor_key, forecast_base_key] \
			and _base_values.has(forecast_floor_key) and _base_values.has(forecast_base_key):
		# The floor only exists to sit under the base error (D-208 §5); a fixture with just one of the pair
		# skips the check, the way a partial catalog skips every other pair.
		var partner_key: StringName = forecast_base_key if key == forecast_floor_key else forecast_floor_key
		var other: Variant = _get_modified_value(partner_key, errors)
		if other == null:
			return null
		var floor_error: float = float(value if key == forecast_floor_key else other)
		var base_error: float = float(value if key == forecast_base_key else other)
		if floor_error > base_error:
			errors.append("Params: forecast.min_error must be <= forecast.base_error after role modifiers")
			return null
	if key in WHEAT_POLICY_KEYS:
		var message: String = _wheat_policy_error(errors)
		if not message.is_empty():
			errors.append("Params: %s after role modifiers" % message)
			return null
	return value


# The other key of the hunger hysteresis pair of a class (class.<id>.growth.*), or &"" for any other key.
func _class_hunger_partner(key: StringName) -> StringName:
	var text: String = String(key)
	if not text.begins_with("class."):
		return &""
	if text.ends_with(".growth.hunger_emigration_threshold"):
		return StringName(text.trim_suffix("threshold") + "recovery")
	if text.ends_with(".growth.hunger_emigration_recovery"):
		return StringName(text.trim_suffix("recovery") + "threshold")
	return &""


func _wheat_policy_error(errors: Array[String]) -> String:
	var values: Array[int] = []
	for key: StringName in WHEAT_POLICY_KEYS:
		var other: Variant = _get_modified_value(key, errors)
		if other == null:
			return "wheat policy parameters are unavailable"
		values.append(int(other))
	return wheat_policy_error(values)


# Values in WHEAT_POLICY_KEYS order.
static func wheat_policy_error(values: Array[int]) -> String:
	return WheatPolicy.validation_error(values[0], values[1], values[2], values[6], values[3], values[4], values[5])


func _get_modified_value(key: StringName, errors: Array[String]) -> Variant:
	if not _base_values.has(key):
		errors.append("Params: unknown key '%s'" % key)
		return null
	var value: Variant = _base_values[key]
	var was_sin_dato: bool = key in PENDING_UI_KEYS and typeof(value) == TYPE_STRING and value == "sin dato"
	if key in _boolean_keys:
		return _modified_boolean(key, value, errors)
	var key_str: String = String(key)
	if key_str.ends_with("critical_sound"):
		if value != null and not (value is String):
			errors.append("Params: sound key '%s' must be string or null" % key)
			return null
		for modifier: Modifier in _modifiers:
			if modifier.key != key:
				continue
			errors.append("Params: modification of sound key '%s' is prohibited (only float modifiers exist)" % key)
			return null
		return value
	if key == &"ui.chains.tie_break":
		for modifier: Modifier in _modifiers:
			if modifier.key == key:
				errors.append("Params: '%s' does not accept numeric modifiers" % key)
				return null
		if value is not String or value != "upstream":
			errors.append("Params: '%s' must be upstream" % key)
			return null
		return value
	if key == &"ui.blockers.sort":
		for modifier: Modifier in _modifiers:
			if modifier.key == key:
				errors.append("Params: '%s' does not accept numeric modifiers" % key)
				return null
		if value is not String or value != "gap":
			errors.append("Params: '%s' must be gap" % key)
			return null
		return value
	# The Registrar General's weekly parts (D-182, D-208 §1) are a series read whole: never a number, so no
	# role or difficulty layer may bend them.
	if key == &"events.cholera.reports":
		for modifier: Modifier in _modifiers:
			if modifier.key == key:
				errors.append("Params: '%s' does not accept numeric modifiers" % key)
				return null
		return value
	# null base (e.g. ui.defeat.critical_*) resolved only by set; arith only after set in modifier order (layers then role)
	if value == null:
		for modifier: Modifier in _modifiers:
			if modifier.key != key:
				continue
			if modifier.op == &"set":
				value = modifier.value
			elif modifier.op in [&"add", &"mul"]:
				if value == null:
					errors.append("Params: cannot add/mul on null for '%s'" % key)
					return null
				if modifier.op == &"add":
					value = float(value) + modifier.value
				else:
					value = float(value) * modifier.value
		if value == null:
			return null  # valid unresolved null (no set), no global error
	else:
		for modifier: Modifier in _modifiers:
			if modifier.key != key:
				continue
			if typeof(value) == TYPE_STRING and modifier.op != &"set":
				errors.append("Params: arithmetic modifier on 'sin dato' key '%s' not allowed (set only)" % key)
				return null
			match modifier.op:
				&"add": value = float(value) + modifier.value
				&"mul": value = float(value) * modifier.value
				&"set": value = modifier.value
				_:
					errors.append("Params: unknown operation '%s' for '%s'" % [modifier.op, key])
					return null
	if was_sin_dato and typeof(value) == TYPE_STRING and value == "sin dato":
		# no set modifier was applied; return literal without numeric processing
		return value
	if not is_finite(float(value)):
		errors.append("Params: nonfinite result for '%s'" % key)
		return null
	if not ParameterRanges.is_valid(key, float(value)):
		errors.append("Params: invalid range for '%s'" % key)
		return null
	if key == &"ui.chains.min_samples" and float(value) != floor(float(value)):
		errors.append("Params: '%s' must be an integer" % key)
		return null
	# Rounding once preserves the specified order, including intermediate fractions.
	if key in _money_keys and typeof(value) == TYPE_FLOAT:
		if value >= 9223372036854775808.0 or value < -9223372036854775808.0:
			errors.append("Params: money result outside int64 for '%s'" % key)
			return null
		return roundi(value)
	return value


# Switches stay booleans: a role may only set them, with 0 (off) or 1 (on).
func _modified_boolean(key: StringName, value: Variant, errors: Array[String]) -> Variant:
	for modifier: Modifier in _modifiers:
		if modifier.key != key:
			continue
		if modifier.op != &"set" or modifier.value not in [0.0, 1.0]:
			errors.append("Params: boolean '%s' only accepts set 0 or 1" % key)
			return null
		value = modifier.value == 1.0
	return value
