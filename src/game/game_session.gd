class_name GameSession
extends RefCounted

signal snapshot_changed(snapshot: Dictionary)
signal command_resolved(accepted: bool, reason: StringName)

# The player's street on the build menu (issue #168, D-080). Not a building: it can be placed on any map with streets.
const ROAD: StringName = &"road"

var simulation: Simulation
var context: EconomyContext
# The preset this game runs on (D-065), kept for saving (#57).
var difficulty: StringName = DataLayers.NORMAL
# Active mods in load order and their conflicts (D-065), for the mods menu and saving (#57).
var mods: Array[StringName] = []
var mod_conflicts: Array[Dictionary] = []
# {name, version, hash} of each active mod, for saving (issue #136).
var mod_fingerprints: Array[Dictionary] = []
# On while this game runs on the mods of the save it loaded instead of the player's (issue #136, D-117).
var mods_from_save: bool = false
var _params: Params
var _initial_state: EconomyState
var _victory_stages: Array[Dictionary] = []
# The small incidents of D-119 run only in the scenarios that switch them on (D-122).
var _incidents_enabled: bool = false
var _mourning_enabled: bool = false
var _seed: int
var _pending: Array[SimulationCommand] = []
var _scenario_id: StringName


func _init(catalog: DataCatalog, params: Params, scenario_id: StringName = &"victorian_demo",
		preset_id: StringName = DataLayers.NORMAL) -> void:
	_scenario_id = scenario_id
	_use_catalog(catalog)
	_start(params, preset_id)


# A new game on data loaded again (another mod order): same scenario and difficulty, new definitions.
func restart_with_catalog(catalog: DataCatalog, params: Params) -> void:
	_pending.clear()
	_use_catalog(catalog)
	_start(params, difficulty)


# A new game on another difficulty: the startup values come from the new parameters, and from `catalog` when the
# data loaded again (back to the player's mods after a save's, issue #136).
func restart_with(params: Params, preset_id: StringName, catalog: DataCatalog = null) -> void:
	_pending.clear()
	if catalog != null:
		_use_catalog(catalog)
	_start(params, preset_id)


func _use_catalog(catalog: DataCatalog) -> void:
	var scenario: Dictionary = catalog.scenarios.get(_scenario_id, {})
	_victory_stages.assign(scenario.get("stages", []))
	_incidents_enabled = scenario.get("incidents_enabled", false)
	_mourning_enabled = scenario.get("mourning_enabled", false)
	context = EconomyContext.new(catalog, catalog.maps[scenario.get("map", MapDef.DEFAULT_ID)])
	context.apply_border(scenario)
	context.decree_competencies = _competencies(scenario)
	context.apply_calendar(scenario)


func _competencies(scenario: Dictionary) -> Array[StringName]:
	var competencies: Array[StringName] = []
	var listed: Variant = scenario.get("competencies", [])
	if listed is Array:
		for entry: Variant in listed:
			competencies.append(StringName(str(entry)))
	return competencies


func _start(params: Params, preset_id: StringName) -> void:
	_params = params
	difficulty = preset_id
	var state: EconomyState = EconomyState.new()
	state.money = int(params.get_value(&"startup.money"))
	state.population = int(params.get_value(&"startup.population"))
	state.wheat_purchases_enabled = params.get_value(&"startup.wheat_purchases_enabled")
	state.tea_imports_enabled = params.get_value(&"startup.tea_imports_enabled")
	state.flour_imports_enabled = params.get_value(&"startup.flour_imports_enabled")
	state.incidents_enabled = _incidents_enabled
	state.mourning_enabled = _mourning_enabled
	# create_new copies the state, so this template stays pristine for restarts.
	_initial_state = state
	_seed = int(params.get_value(&"startup.seed"))
	simulation = Simulation.create_new(params, _initial_state, _seed, context, _victory_stages)


# A saved game (issue #57) on the parameters of its difficulty: a later restart starts a new game on them. One saved on
# cells of 50 m is converted first (D-087). `catalog` is the data loaded with the save's own mods (issue #136).
func load_save(saved: Dictionary, params: Params, catalog: DataCatalog = null) -> void:
	_pending.clear()
	if catalog != null:
		_use_catalog(catalog)
	_start(params, StringName(saved["difficulty"]))
	var upgraded: Dictionary = SaveFile.upgraded(saved, int(params.get_value(&"map.cell_size_m")))
	# A house saved as 2x2 is 1x1 now (D-153). Keep it on the street that block touched, so an old
	# game still plays as it did (D-087).
	var economy: Dictionary = upgraded["simulation"]["economy"]
	var roads: Array[Dictionary] = []
	roads.assign(economy.get("player_roads", []))
	var network: RoadNetwork = RoadNetwork.build(context.map, roads, context.road_footprint)
	var moves: Dictionary = network.keep_shrunken_houses_on_their_street(economy.get("buildings", []))
	SaveFile.follow_moved_houses(upgraded, moves)
	simulation = Simulation.from_save(params, context, _victory_stages, upgraded["simulation"])


func scenario_id() -> StringName:
	return _scenario_id


# A parameter of this game's data, read through Params (issue #73: the narrator reads the crisis pause switch).
func parameter(key: StringName) -> Variant:
	return _params.get_value(key)


# The side of a map cell in metres (D-086, D-093), so the 3D city draws the map at its real size (issue #65).
func cell_size_m() -> int:
	return int(_params.get_value(&"map.cell_size_m"))


# The parameters of the running game, so the UI reads its own knobs (ui.mobility.*) from the same place as the sim.
func get_params() -> Params:
	return _params


# Who left their posts in the last tick (employed people who rose). It is not part of the snapshot: it is a transient
# reading of the running simulation, not saved state. The panel adds it up over its window.
func get_mobility_events() -> Dictionary:
	return simulation.mobility_events()


# The raw ui.defeat.critical_sound value (issue #350), or null while the data does not define it. The UI resolves
# the id; here nothing is invented for a missing one.
func critical_sound_id() -> Variant:
	if not _params.has_value(&"ui.defeat.critical_sound"):
		return null
	return _params.get_value(&"ui.defeat.critical_sound")


func get_snapshot() -> Dictionary:
	return simulation.snapshot()


func get_building_unavailable_reason(id: StringName) -> StringName:
	if id == ROAD:
		if simulation.is_bankruptcy_window_running():
			return &"bankruptcy_window"
		return &"" if context.map.roads_enabled else &"roads_disabled"
	return simulation.get_building_unavailable_reason(id)


# Taxes minus upkeep per minute, in pence, once the building is up (D-134); the tooltip shows it.
func get_projected_delta_per_minute(id: StringName) -> float:
	return simulation.get_projected_delta_per_minute(id)


# The loan quote the panel shows before asking (D-174). Read-only.
func loan_quote(amount: int) -> Dictionary:
	return simulation.loan_quote(amount)


func submit_command(command: SimulationCommand) -> void:
	simulation.apply_command(command)
	_pending.append(command)
	_resolve_commands()


# A restart is a brand-new game from the same startup data and seed.
func restart() -> void:
	_pending.clear()
	simulation = Simulation.create_new(_params, _initial_state, _seed, context, _victory_stages)


func publish_tick() -> void:
	snapshot_changed.emit(get_snapshot())
	_resolve_commands()


func _resolve_commands() -> void:
	var waiting: Array[SimulationCommand] = []
	for command: SimulationCommand in _pending:
		if command.reason == &"pending":
			waiting.append(command)
		else:
			command_resolved.emit(command.accepted, command.reason)
	_pending = waiting
