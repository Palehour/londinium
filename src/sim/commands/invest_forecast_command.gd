class_name InvestForecastCommand
extends SimulationCommand

# Buys one level of the cholera forecast (issue #367, D-208 §3–§4): the window narrows on the tick this runs,
# and the level stays bought for the rest of the chapter. Every refusal says why and leaves the treasury
# untouched (criterio 4): knowing waits like disinfecting does, never on credit. Availability follows the clock
# the snapshot shows (criterio 9): once the outbreak's minute has come there is no arrival left to forecast.

# The tick the simulation is at when this runs (set by Simulation.tick, the same one snapshot() reads).
var tick_count: int = 0


func execute(state: EconomyState, params: Params, _rng: RandomNumberGenerator) -> void:
	accepted = false
	reason = _refusal(state, params)
	if reason != &"":
		return
	state.forecast_level += 1
	var cost: int = CholeraForecast.cost_pence(params)
	state.money -= cost
	# A one-off action, charged like the crisis response (D-104): one payment, no upkeep, no debt.
	state.construction_spent_tick += cost
	accepted = true


func _refusal(state: EconomyState, params: Params) -> StringName:
	if not bool(params.get_value(&"events.enabled")):
		return &"events_off"
	if CholeraForecast.has_arrived(params, tick_count):
		return &"outbreak_closed"
	if state.forecast_level >= CholeraForecast.max_level(params):
		return &"forecast_max_level"
	if state.money < CholeraForecast.cost_pence(params):
		return &"insufficient_money"
	return &""
