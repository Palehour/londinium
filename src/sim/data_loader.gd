class_name DataLoader
extends RefCounted

const BUILDING_FIELDS: Dictionary = {
	"cost": "money", "upkeep_per_minute": "money",
	"wage_per_worker_per_minute": "money", "jobs": "integer",
}
# Every tag a building may carry. Some change rules (housing, river, cultivable, and basic_infrastructure, which keeps
# a building out of construction escalation in BuildingCosts, #118), so a typo must stop loading instead of silently
# changing what a building costs or where it goes. A water building (issue #63, D-089) and the health post (issue #222,
# D-106) make nothing, so they have no recipe, nor do the service buildings (issue #87, D-118). A tavern raises the
# pressure of riots in its district (issue #87, D-119).
const BUILDING_TAGS: Array[String] = ["housing", "river", "source", "producer", "cultivable", "basic_infrastructure",
	"water", "health", "service", "tavern", "cemetery"]
# Distance model (issue #67): a building may hand out goods to the houses within its service radius, in metres since
# issue #186 (D-086), and the wharf may supply goods it brings beyond its recipe. All three are optional.
const BUILDING_SERVICE_FIELDS: Array[String] = ["service_radius_m", "distributes", "supplies"]
# The terrain a building may stand on (issue #88, D-149): firm ground, which the maps leave unlabelled, or the riverbank
# label of MapDef.TERRAIN_LABELS. Never the marsh, where nothing is built until it is drained (D-136). Firm ground when
# the field is missing, so a mod's building keeps loading.
const BUILDING_TERRAINS: Array[StringName] = [&"firm", &"riverbank"]
# As the JSON would write it.
const DEFAULT_BUILDING_TERRAIN: Array[String] = ["firm"]
# A cell of a terrain mask (issue #88, D-152) that stands on the river, like the wharf's side on the water.
const MASK_RIVER: StringName = &"river"
# Water buildings (issue #202, D-090): the Params section of their radius (`coverage`, required) and of their own
# source (`water_source`, optional: without it they drink from the district's source).
const WATER_FIELDS: Array[String] = ["coverage", "water_source"]
# Service buildings (issue #87, D-118): services/<id>.json holds the numbers of the building <id>, so a service
# building of buildings.json leaves out its cost and upkeep. The attribute it covers, the top of its availability and
# its recovery (service.<id>.*), and the building keys it fills: the service radius of D-086, its cost and its upkeep.
const SERVICES_FOLDER: String = "services"
const SERVICE_FIELDS: Dictionary[String, String] = {"availability_max": "percent", "recovery_per_min": "positive"}
const SERVICE_BUILDING_FIELDS: Dictionary[String, Array] = {"service_radius_m": ["service_radius_m", "integer"],
	"cost_build_p": ["cost", "money"], "upkeep_p_per_min": ["upkeep_per_minute", "money"]}
const SERVICE_PRICES: Array[String] = ["cost", "upkeep_per_minute"]
# Small incidents (issue #87, D-119): incidents/<attribute>.json holds the pressure of one district attribute
# (incident.<attribute>.*) and its causes, each the pressure per minute one unit of it adds (incident.<attribute>.cause.<id>).
const INCIDENTS_FOLDER: String = "incidents"
const INCIDENT_FIELDS: Dictionary[String, String] = {"pressure_max": "positive", "pressure_rate": "number",
	"k": "fraction", "pressure_drop": "number", "consume_amount": "number", "unresolved_penalty": "number",
	"unresolved_min": "number", "warning_threshold": "number"}
const INCIDENT_CAUSE_FIELDS: Array[String] = ["id", "per_unit_per_min"]
# The lessons of D-120 (issue #87, task 3): the severity of the crisis with no health and no lessons, what each lesson
# takes off it, and the most all of them can (incident.lessons.*).
const LESSONS_PATH: String = INCIDENTS_FOLDER + "/lessons.json"
const LESSON_FIELDS: Dictionary[String, String] = {"severity_base": "number", "lesson_value": "fraction",
	"lesson_cap": "fraction"}
const SIM_SCHEMAS: Dictionary = {
	"clock": {"enabled": "boolean", "cycle_seconds": "positive_integer",
		"night_fraction": "fraction", "start_offset_seconds": "number"},
}
const ECONOMY_SCHEMAS: Dictionary = {
	"startup": {"money": "money", "population": "integer", "seed": "integer", "wheat_purchases_enabled": "boolean",
		"tea_imports_enabled": "boolean", "flour_imports_enabled": "boolean", "dense_housing_occupied": "integer"},
	"ui": {
		"chains": {
			"bottleneck_margin": "pending_fraction",
			"min_samples": "pending_positive_integer",
			"tie_break": "pending_tie_break"
		},
		"blockers": {
			"max_lines": "pending_positive_integer",
			"sort": "pending_blockers_sort"
		}
	},
	"population": {
		"initial_bread": "integer",
		"bread_per_person_per_minute": "positive", "bread_decay_fraction_per_minute": "fraction",
		"empty_city_bread_lookahead_seconds": "number",
		"stats_window_seconds": "positive_integer",
		"hunger_coverage_snap_epsilon": "positive",
		"satisfaction": {"bread_weight": "number", "tax_weight": "number",
			"overcrowding_weight": "number", "smoothing_per_second": "number", "snap_epsilon": "positive"},
		"growth": {"immigration_threshold": "percent", "emigration_threshold": "percent",
			"immigration_per_minute": "number", "emigration_per_minute": "number",
			"hunger_emigration_threshold": "fraction", "hunger_emigration_recovery": "fraction",
			"hunger_emigration_multiplier": "number", "served_capacity_only": "boolean"},
		"tax": {"rate": "fraction", "base_per_employed_worker_per_minute": "money"},
		"tea": {"per_person_per_minute": "positive", "satisfaction_bonus": "number"},
	},
	"market": {"wheat": {"base_price": "money", "min_price": "money",
		"max_price": "money", "price_update_seconds": "positive_integer",
		"max_step": "positive_integer", "reversion": "fraction", "storage_capacity": "integer",
			"decay_fraction_per_minute": "fraction", "accumulate_factor": "number"},
		"barley": {"base_price": "money", "min_price": "money",
			"max_price": "money", "price_update_seconds": "positive_integer",
			"max_step": "positive_integer", "reversion": "fraction", "storage_capacity": "integer",
			"decay_fraction_per_minute": "fraction"},
		"malt": {"storage_capacity": "integer", "decay_fraction_per_minute": "fraction"},
		"beer": {"storage_capacity": "integer", "decay_fraction_per_minute": "fraction"},
		"imported_flour": {"price_per_lot": "money", "lot_size": "positive_integer",
			"max_debt_lots": "positive_integer"},
		"tea": {"price": "money", "buffer_seconds": "integer"}},
		"policy": {"wheat": {"default_accumulate_price": "optional_price", "default_max_price": "optional_price",
			"default_target_stock": "integer", "default_reserve_minutes": "integer"},
			"unloading": {"default_barley_percent": "integer", "step_percent": "integer"}},
	"demolish": {"refund_ratio": "fraction", "refund_grace_seconds": "number",
		"no_jobs_refund_ratio": "fraction"},
	# Repairing a damaged wharf of the map (issue #177, D-083): the share of a new wharf's cost it takes.
	"repair": {"wharf_cost_ratio": "fraction"},
	# Streets and transport of the distance model (issue #67, D-070, D-080), in metres since issue #186 (D-086).
	"roads": {"cost": "money", "upkeep_per_minute": "money"},
	"transport": {"cost_per_unit_per_m": "number", "expensive_m": "positive_integer"},
	# Side of a map cell (issue #186, D-086), and the least buildable land beside the river of a map drawn as rows of
	# text (issue #61, provisional until task 3).
	"map": {"cell_size_m": "positive_integer", "min_riverside_buildable": "positive_integer"},
	# Zones of the full map (issue #61, D-091): all open until their unlocking is decided.
	"zones": {"all_unlocked": "boolean"},
	# Transforming terrain (issue #88, D-150): draining a marsh costs drain_cost; turning firm ground beside water into
	# riverbank costs that times riverbank_cost_mult.
	"terrain": {"drain_cost": "money", "riverbank_cost_mult": "positive"},
	# Public fountain (issue #63, D-089): the houses it covers, centre to centre, not rounded to cells.
	"fountain": {"radius_m": "positive"},
	# Well and Lea Bridge (issue #202, D-090): the sections a water building names in `coverage` and `water_source`.
	"well": {"radius_m": "positive", "source_risk": "fraction"},
	"lea_bridge": {"max_fountains": "positive_integer", "source_risk": "fraction"},
	# Historic events (issue #63): off by default, so the water buildings wait for them. The risk of each water source.
	# The cholera mission's defeat_pause says whether it stops the depopulation timer (D-090).
	# Old Ford (issue #202): the minute of the outbreak and the weights of a district's preparation (D-088).
	# The cholera's weekly parts of 1866 (D-182, D-208 §1) are a series read as structure, below the numbers.
	"events": {"enabled": "boolean", "source_risk": {"neutral": "fraction", "old_ford": "fraction"},
		"cholera": {"defeat_pause": "boolean", "trigger_min": "positive"},
		"prep": {"w_water": "fraction", "w_sewer": "fraction", "w_health": "fraction"}},
	# The cholera forecast (issue #367, D-184; the [harness] values of D-208): the error of an unbought forecast,
	# the best case buying ever reaches (min_error), the price of knowing and how many actions there are. The
	# reduction per level and the update interval are derived counts, never numbers in data (D-208 §5–6).
	"forecast": {"base_error": "fraction", "min_error": "fraction", "investment_cost": "money",
		"max_level": "positive_integer"},
	# What a failed district of the Old Ford mission suffers, and the water it needs (issue #202, D-090).
	"cholera": {"fail_mortality": "fraction", "vacancy_min": "number", "recovery_mult": "positive",
		"recovery_min": "positive"},
	"mission": {"min_water_d": "fraction"},
	# What each crisis asks of a house (issue #222, D-105): only health so far. Its response (the disinfection of
	# D-104), the preventive quarantine of the exposed houses, shorter within the health post's radius (D-106, D-107;
	# the radius of the post as a service since D-121), and who is exposed: the houses within exposure_tiles of a sick
	# one, in a square or, with exposure_diamond, a diamond.
	"crisis": {"health": {"response_cost": "money", "response_min": "positive", "quarantine_min": "positive",
		"quarantine_post_min": "positive", "exposure_tiles": "positive_integer", "exposure_diamond": "boolean"}},
	# Money sinks of issue #118: upkeep grows with the city's size, construction with each copy of a type.
	"economy": {
		"administration": {"per_building": "number", "free_buildings": "integer", "max_multiplier": "number"},
		"construction_escalation": {"free_copies": "integer", "per_building": "number", "max_multiplier": "number"},
	},
	# Statistics history (issue #82, D-066): derived from the state, it never feeds back into the simulation.
	"stats": {
		"fine": {"span_seconds": "positive_integer"},
		"medium": {"bucket_seconds": "positive_integer", "span_seconds": "positive_integer"},
		"chapter": {"bucket_seconds": "positive_integer"},
		"causes": {"max_events": "positive_integer", "min_duration_seconds": "integer"},
	},
	# Loans on the rates (issue #72, D-127, D-128, D-129; values of D-138). Legitimacy and ratings run from 0 to 100.
	"loan": {"cap_multiple": "positive", "base_interest": "number", "rate_by_rating": "number", "rate_floor": "number",
		"sanction_min_legitimacy": "percent", "rate_full_legitimacy": "percent", "rating_arrears_penalty": "number",
		"term_installments": "positive_integer", "installment_interval_s": "positive_integer",
		"early_payoff_surcharge": "number", "early_payoff_legitimacy_gain": "percent",
		"default_after_s": "positive_integer", "receiver_window_s": "positive_integer"},
	"defeat": {
		# Off only through the defeats knob (D-065): the city can no longer lose, but the timers' inputs still run.
		"enabled": "boolean",
		"bankruptcy": {"threshold_tax_minutes": "non_positive", "duration_seconds": "positive_integer"},
		"hunger": {"threshold": "fraction", "duration_seconds": "positive_integer", "smoothing": "number"},
		"depopulation": {"warning_fraction": "fraction", "defeat_fraction": "fraction",
			"minimum_population": "integer", "duration_seconds": "positive_integer",
			"peak_decay_per_minute": "fraction", "stability_window_seconds": "positive_integer"},
		"grace_seconds": "number",
	},
	"mourning": {
		# Luto (issue #370, D-194): a satisfaction term fed by cholera deaths. Off unless a scenario/mod switches it on.
		"enabled": "boolean",
	},
	"satisfaction": {
		"mourning": {
			"buried_factor": "fraction",
			"deaths_memory_seconds": "positive",
			"weight": {"worker": "number", "artisan": "number"},
		},
	},
	"cemetery": {
		# St Mary Matfelon atrium (D-193) and the player cemetery (D-195): reach and capacity of each.
		"preplaced": {"radius_m": "positive", "capacity": "integer"},
		"player": {"radius_m": "positive", "capacity": "integer"},
	},
}

# ui.mobility.* (issue #352 lane datos/Params): soporte acotado opcional para keys pendientes.
# No se agregan a ECONOMY_SCHEMAS (no requeridos en prod), se cargan si "economy/ui.json" presente en documents (fixtures).
# Solo se cargan los números si provistos; se tolera "documentation" y ausencia de los fields (sin 'sin dato' aquí).
# Validación de finitos + enteros + ranges delegada a _number + ParameterRanges (sin inventar balance).
const PENDING_UI_MOBILITY: Dictionary = {
	"labor_notice_window_seconds": "positive_integer",
	"demotion_warning_seconds": "positive_integer",
	"max_buildings_listed": "positive_integer"
}

# One era's data is loaded: the engine is the same for every era, only these files change.
const DEFAULT_ERA: String = "victorian"
# Difficulty presets and knobs (D-065). Optional: without them the game runs on the base values alone.
const DIFFICULTY_FOLDER: String = "difficulty"
const PRESETS_PATH: String = "difficulty/presets.json"
const KNOBS_PATH: String = "difficulty/knobs.json"
const KNOB_KINDS: Array[String] = ["switch", "value", "price_volatility"]
# Missions (issue #63, D-090): one file each in the era's missions/ folder, optional.
const MISSIONS_FOLDER: String = "missions"
const MISSION_FIELDS: Array[String] = ["duration_min", "goal", "on_completed", "on_failed", "on_abandoned"]
const MISSION_OPTIONAL_FIELDS: Array[String] = ["defeat_pause", "trigger", "on_started", "card"]
const MISSION_METRICS: Array[String] = ["population", "water"]
# Chronicler's texts of each crisis (issue #222), optional: the note of the house's tooltip and the card.
const CRISIS_TEXTS_FILE: String = "crisis.json"
const CRISIS_TEXT_FIELDS: Array[String] = ["tooltip", "card"]
const CRISIS_CARD_FIELDS: Array[String] = ["year", "title", "text", "sources"]
# Each effect and the kind of its one number: money pays pence, source_risk sets the risk of the districts that drink
# from its source (Old Ford, issue #202; by district, issue #209), cholera kills in the districts that fail and
# empties their houses for a while.
const MISSION_EFFECTS: Dictionary[String, Dictionary] = {
	"money": {"pence": "money"}, "source_risk": {"risk": "fraction"}, "cholera": {},
}
# The effects that also name a district water source (MapDef.WATER_SOURCES), and the field that names it.
const MISSION_EFFECT_SOURCES: Dictionary[String, String] = {"source_risk": "source"}
# Chronicler's tag for a fact still to check: no card may ship with it (D-088).
const UNVERIFIED_TAG: String = "[A VERIFICAR]"
const PREP_WEIGHTS: Array[String] = ["w_water", "w_sewer", "w_health"]
const PREP_TOLERANCE: float = 0.001
# The fields of one weekly part of the Registrar General (D-182, D-208 §1): the week it closes and its two counts.
const REPORT_FIELDS: Array[String] = ["date", "cholera", "diarrhoea"]
const MAP_IMPORTED_FIELDS: Array[String] = ["dock_cells", "road_cells", "existing_cells", "terrain",
	"dense_housing_cells", "roads_enabled", "road_diagonals", "anchors", "named_sites", "history_notes",
	"period_houses", "damaged_wharves", "lot_styles"]
# A map drawn as rows of cell types (issue #61, D-093). The types replace the layers of coordinates, so only the
# optional fields that need none of them come along.
const GRID_MAP_FIELDS: Array[String] = ["id", "size", "cell_size_m", "cells", "districts", "district_by_cell", "zones"]
const GRID_MAP_OPTIONAL_FIELDS: Array[String] = ["roads_enabled", "road_diagonals", "named_sites", "history_notes",
	"existing_cells", "anchors"]
const DISTRICT_FIELDS: Array[String] = ["id", "name", "symbol", "water_source"]
# Factions and legitimacy (issue #84, D-116, D-139, D-140; values of D-141), optional per era: the numbers of the
# reserve and of the decree cost (factions.*), each faction's engine and target, and each class's affinity to each.
const FACTIONS_FILE: String = "factions.json"
# Optional, like factions (issue #71, D-124): an era without it has no decrees. The shipped file is empty.
const DECREES_FILE: String = "decrees.json"
const DECREE_FIELDS: Array[String] = ["for", "against", "upkeep_per_min", "name_key"]
const FACTION_SCHEMA: Dictionary = {"legitimacy_start": "percent", "legitimacy_fill_per_min": "positive",
	"legitimacy_drain_multiplier": "positive", "support_drift_per_min": "positive", "ratio_income_floor": "positive",
	"decree_legitimacy_cost": "percent", "low_legitimacy_threshold": "percent",
	"low_legitimacy_cost_multiplier": "positive"}
const FACTION_FIELDS: Array[String] = ["engine", "target_base", "target_scale", "names"]
const FACTION_NAME_FIELDS: Array[String] = ["from_year", "key"]

var _errors: Array[String] = []
# Keys whose value was rejected: their error already names the culprit, so a preset, knob or role that
# targets them does not add a second one (a broken mod value would otherwise read as a broken preset).
var _rejected_keys: Array[StringName] = []
var _era: String = DEFAULT_ERA
# The maps drawn as rows of text, checked once the economy values are known: map, path and declared cell_size_m.
var _grid_maps: Array[Dictionary] = []


# `mods_root` is where the player's mods live (ModLayer.DEFAULT_ROOT in the game); empty loads data/ alone, as
# tests and balance tools do so that nothing on the machine changes their results. `save_mods`, a list of mod names,
# loads exactly those in that order instead of the player's load_order.json (a saved game's mods, issue #136).
func load_all(root: String = "res://data", era: String = DEFAULT_ERA, mods_root: String = "",
		save_mods: Variant = null) -> DataLoadResult:
	_errors.clear()
	_rejected_keys.clear()
	_era = era
	var documents: Dictionary[String, Dictionary] = {}
	for folder: String in ["economy", "sim", "roles", "maps", "eras".path_join(_era), _missions_folder(), "scenarios",
			DIFFICULTY_FOLDER, SERVICES_FOLDER, INCIDENTS_FOLDER]:
		var directory: DirAccess = DirAccess.open(root.path_join(folder))
		if directory == null and folder in [DIFFICULTY_FOLDER, _missions_folder()]:
			continue
		if directory == null:
			if folder == "scenarios":
				continue
			_errors.append("%s/%s: cannot open directory" % [root, folder])
			continue
		var files: PackedStringArray = directory.get_files()
		files.sort()
		for file_name: String in files:
			if not file_name.ends_with(".json"):
				continue
			var path: String = folder.path_join(file_name)
			var file: FileAccess = FileAccess.open(root.path_join(path), FileAccess.READ)
			if file == null:
				_errors.append("%s: cannot read file" % path)
				continue
			var json: JSON = JSON.new()
			if json.parse(file.get_as_text()) != OK:
				_errors.append("%s:%d: %s" % [path, json.get_error_line(), json.get_error_message()])
			elif json.data is not Dictionary:
				_errors.append("%s: expected an object" % path)
			else:
				documents[path] = json.data
	# Disk data must ship the clock; load_documents also supports older, partial in-memory catalogs.
	for section: String in SIM_SCHEMAS:
		var path: String = "sim/%s.json" % section
		if not documents.has(path):
			_errors.append("%s: missing file" % path)
	var mods: ModLayer = ModLayer.new()
	mods.apply(documents, mods_root, era, save_mods)
	_errors.append_array(mods.errors)
	var result: DataLoadResult = _build(documents)
	result.errors.assign(result.errors.map(mods.blame))
	result.mods = mods.mods
	result.mod_conflicts = mods.conflicts
	result.mod_fingerprints = mods.fingerprints
	return result


# Also accepts in-memory documents so invalid fixtures never enter the game's data directory.
func load_documents(documents: Dictionary[String, Dictionary], era: String = DEFAULT_ERA) -> DataLoadResult:
	_errors.clear()
	_rejected_keys.clear()
	_era = era
	return _build(documents)


func _build(documents: Dictionary[String, Dictionary]) -> DataLoadResult:
	_grid_maps.clear()
	var catalog: DataCatalog = DataCatalog.new()
	var required: Array[String] = ["economy/goods.json", "economy/buildings.json",
		"roles/neutral_administrator.json", "maps/whitechapel_1850s.json", _needs_path(), _classes_path()]
	for section: String in ECONOMY_SCHEMAS:
		# forecast, like ui, is optional on disk: older partial fixtures ship no file of it (D-208).
		if section != "ui" and section != "forecast":
			required.append("economy/%s.json" % section)
	# The severity of D-120 needs the lessons file once there are incidents to learn from.
	if documents.keys().any(func(path: String) -> bool: return path.begins_with(INCIDENTS_FOLDER + "/")):
		required.append(LESSONS_PATH)
	for path: String in required:
		if not documents.has(path):
			_errors.append("%s: missing file" % path)
	_load_goods(documents.get("economy/goods.json", {}), catalog)
	_load_buildings(documents.get("economy/buildings.json", {}), catalog)
	# Before the maps, whose streets are made of these pieces.
	_load_road_footprint(documents.get("economy/roads.json", {}), catalog)
	for path: String in documents:
		var raw: Dictionary = documents[path]
		var section: String = path.get_file().get_basename()
		if path.begins_with("roles/"):
			_load_role(raw, path, catalog)
		elif path.begins_with("maps/"):
			_load_map(raw, path, catalog)
		elif path.begins_with("scenarios/") or path.begins_with(_missions_folder() + "/") 				or path in [_needs_path(), _classes_path(), _crisis_texts_path(), _factions_path(),
					_decrees_path(), PRESETS_PATH, KNOBS_PATH]:
			continue
		elif path.begins_with(SERVICES_FOLDER + "/"):
			_load_service(raw, path, catalog)
		elif path == LESSONS_PATH:
			_load_lessons(raw, catalog)
		elif path.begins_with(INCIDENTS_FOLDER + "/"):
			_load_incident(raw, path, catalog)
		elif path == "economy/ui.json":
			_load_ui_mobility(raw, catalog)
			var numeric: Dictionary = raw.duplicate()
			numeric.erase("documentation")
			numeric.erase("mobility")
			_numbers(numeric, ECONOMY_SCHEMAS["ui"], path, "ui", catalog)
		elif SIM_SCHEMAS.has(section) and path == "sim/%s.json" % section:
			var numeric: Dictionary = raw.duplicate()
			if numeric.get("documentation") is String:
				numeric.erase("documentation")
			_numbers(numeric, SIM_SCHEMAS[section], path, section, catalog)
		elif ECONOMY_SCHEMAS.has(section) and path == "economy/%s.json" % section:
			var numeric: Dictionary = raw.duplicate()
			# A note on how final the numbers are (e.g. harness placeholders, D-066), never a value.
			if numeric.get("documentation") is String:
				numeric.erase("documentation")
			# The street piece is structure, read above.
			if section == "roads":
				numeric.erase("footprint")
			elif section == "defeat":
				numeric.erase("ui")
			# The Registrar General's weekly parts (D-182, D-208 §1) are a series, read below the numbers.
			elif section == "events":
				var cholera_raw: Variant = raw.get("cholera")
				if cholera_raw is Dictionary and cholera_raw.has("reports"):
					var cholera_numbers: Dictionary = cholera_raw
					_load_cholera_reports(cholera_numbers["reports"], path + ".cholera.reports", catalog)
					cholera_numbers = cholera_numbers.duplicate()
					cholera_numbers.erase("reports")
					numeric["cholera"] = cholera_numbers
			_numbers(numeric, ECONOMY_SCHEMAS[section], path, section, catalog)
			if section == "defeat" and raw.has("ui"):
				# The typed call rejects an array or a scalar before _load_ui_defeat can record
				# economy/defeat.json.ui. Check the type here so that rejection is the result.
				var ui_raw: Variant = raw["ui"]
				if ui_raw is Dictionary:
					_load_ui_defeat(ui_raw, path, catalog)
				else:
					_errors.append("%s.ui: expected an object" % path)
		elif path not in required:
			_errors.append("%s: unsupported data file" % path)
	_check_grid_maps(catalog)
	_check_water_buildings(catalog)
	_check_services(catalog)
	_check_prep_weights(catalog)
	_check_quarantine(catalog)
	var cycle_key: StringName = &"clock.cycle_seconds"
	var offset_key: StringName = &"clock.start_offset_seconds"
	if catalog.base_values.has(cycle_key) and catalog.base_values.has(offset_key) \
			and float(catalog.base_values[offset_key]) >= float(catalog.base_values[cycle_key]):
		_errors.append("sim/clock.json: clock.start_offset_seconds must be < clock.cycle_seconds")
	if documents.has(_crisis_texts_path()):
		_load_crisis_texts(documents[_crisis_texts_path()], catalog)
	# Needs and classes refer to goods, buildings and Params keys, so they load after all of those.
	_load_needs(documents.get(_needs_path(), {}), catalog)
	_load_classes(documents.get(_classes_path(), {}), catalog)
	# The affinities name the classes, so the factions load after them.
	if documents.has(_factions_path()):
		_load_factions(documents[_factions_path()], catalog)
	# After the factions: a decree's for and against name faction ids.
	if documents.has(_decrees_path()):
		_load_decrees(documents[_decrees_path()], catalog)
	# A mission names the boolean key that pauses the defeat, so it loads once the economy keys exist.
	for path: String in documents:
		if path.begins_with(_missions_folder() + "/"):
			_load_mission(documents[path], path, catalog)
	for path: String in documents:
		if path.begins_with("scenarios/"):
			_load_scenario(documents[path], path, catalog)
	# Roles may precede economy files in the dictionary; resolve keys only after registration.
	for role: RoleDef in catalog.roles.values():
		for modifier: Modifier in role.modifiers:
			if not catalog.base_values.has(modifier.key) and modifier.key not in _rejected_keys:
				_errors.append("roles/%s.json.modifiers: unknown key '%s'" % [role.id, modifier.key])
	var defeat_key: StringName = &"defeat.depopulation.defeat_fraction"
	var warning_key: StringName = &"defeat.depopulation.warning_fraction"
	if catalog.base_values.has(defeat_key) and catalog.base_values.has(warning_key) \
			and float(catalog.base_values[defeat_key]) > float(catalog.base_values[warning_key]):
		_errors.append("economy/defeat.json: defeat.depopulation.defeat_fraction must be <= defeat.depopulation.warning_fraction")
	var threshold_key: StringName = &"population.growth.hunger_emigration_threshold"
	var recovery_key: StringName = &"population.growth.hunger_emigration_recovery"
	if catalog.base_values.has(threshold_key) and catalog.base_values.has(recovery_key) \
			and float(catalog.base_values[recovery_key]) < float(catalog.base_values[threshold_key]):
		_errors.append("economy/population.json: population.growth.hunger_emigration_recovery must be >= population.growth.hunger_emigration_threshold")
	_check_wheat_policy(catalog)
	var bucket_key: StringName = &"stats.medium.bucket_seconds"
	var span_key: StringName = &"stats.medium.span_seconds"
	if catalog.base_values.has(bucket_key) and catalog.base_values.has(span_key) \
			and int(catalog.base_values[span_key]) % int(catalog.base_values[bucket_key]) != 0:
		_errors.append("economy/stats.json: stats.medium.span_seconds must be a multiple of stats.medium.bucket_seconds")
	# The rate climbs between the two (D-127), so the sanction minimum must sit below the full legitimacy.
	var minimum_key: StringName = &"loan.sanction_min_legitimacy"
	var full_key: StringName = &"loan.rate_full_legitimacy"
	if catalog.base_values.has(minimum_key) and catalog.base_values.has(full_key) \
			and float(catalog.base_values[minimum_key]) >= float(catalog.base_values[full_key]):
		_errors.append("economy/loan.json: loan.sanction_min_legitimacy must be < loan.rate_full_legitimacy")
	# The best a bought forecast ever gets (D-208 §5) still sits under the error it starts from; Params re-checks
	# the pair once the role's modifiers have run.
	var floor_key: StringName = &"forecast.min_error"
	var base_error_key: StringName = &"forecast.base_error"
	if catalog.base_values.has(floor_key) and catalog.base_values.has(base_error_key) \
			and float(catalog.base_values[floor_key]) > float(catalog.base_values[base_error_key]):
		_errors.append("economy/forecast.json: forecast.min_error must be <= forecast.base_error")
	# Presets and knobs name Params keys, so they load once every key is registered.
	_load_presets(documents.get(PRESETS_PATH, {}), catalog)
	_load_knobs(documents.get(KNOBS_PATH, {}), catalog)
	if _errors.is_empty():
		for preset_id: StringName in catalog.difficulties:
			for message: String in DataLayers.resolve(catalog, preset_id).errors:
				_errors.append("%s.%s: %s" % [PRESETS_PATH, preset_id, message])
	if _errors.is_empty():
		for role: RoleDef in catalog.roles.values():
			for message: String in Params.new(catalog, role).validation_errors():
				var error: String = "roles/%s.json.modifiers: %s" % [role.id, message]
				if error not in _errors:
					_errors.append(error)
	var result: DataLoadResult = DataLoadResult.new()
	result.errors.assign(_errors)
	if _errors.is_empty():
		result.catalog = catalog
	return result


func _check_wheat_policy(catalog: DataCatalog) -> void:
	var values: Array[int] = []
	for key: StringName in Params.WHEAT_POLICY_KEYS:
		if not catalog.base_values.has(key):
			return
		values.append(int(catalog.base_values[key]))
	var message: String = Params.wheat_policy_error(values)
	if not message.is_empty():
		_errors.append("economy/policy.json: %s" % message)


func _object(raw: Variant, fields: Array[String], path: String) -> bool:
	if raw is not Dictionary:
		_errors.append("%s: expected an object" % path)
		return false
	var valid: bool = true
	for field: String in fields:
		if not raw.has(field):
			_errors.append("%s.%s: missing field" % [path, field])
			valid = false
	for field: Variant in raw:
		if field not in fields:
			_errors.append("%s.%s: unknown field" % [path, field])
			valid = false
	return valid


func _numbers(raw: Variant, schema: Dictionary, path: String,
		prefix: String, catalog: DataCatalog) -> void:
	var fields: Array[String] = []
	fields.assign(schema.keys())
	if not _object(raw, fields, path):
		return
	for field: String in schema:
		var location: String = "%s.%s" % [path, field]
		var key: String = "%s.%s" % [prefix, field]
		var knd: Variant = schema[field]
		if knd is Dictionary:
			_numbers(raw[field], knd, location, key, catalog)
		else:
			_number(raw[field], String(knd), location, key, catalog)


func _number(raw: Variant, kind: String, path: String, key: String, catalog: DataCatalog) -> bool:
	if kind.begins_with("pending_"):
		# Pending UI configuration is absent from Params, never a made-up numeric default.
		if raw is String and raw == "sin dato":
			return true
		kind = kind.trim_prefix("pending_")
	if kind == "tie_break":
		if raw is not String or raw != "upstream":
			_errors.append("%s: expected upstream or sin dato" % path)
			_rejected_keys.append(StringName(key))
			return false
		catalog.base_values[StringName(key)] = raw
		return true
	if kind == "blockers_sort":
		if raw is not String or raw != "gap":
			_errors.append("%s: expected gap or sin dato" % path)
			_rejected_keys.append(StringName(key))
			return false
		catalog.base_values[StringName(key)] = raw
		return true
	if kind == "boolean":
		return _boolean(raw, path, key, catalog)
	var integral: bool = kind in ["money", "integer", "positive_integer", "optional_price"]
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(raw)):
		_errors.append("%s: expected a finite %s" % [path, kind])
		_rejected_keys.append(StringName(key))
		return false
	var value: float = float(raw)
	# JSON numbers arrive as doubles; reject values outside int64 before conversion.
	# An optional price may be -1: "none" (see WheatPolicy), outside the price domain.
	# A non-positive number is a multiple of R below zero (bankruptcy threshold, D-131), so it runs from -INF to 0.
	var lowest: float = -INF if kind == "non_positive" else (-1.0 if kind == "optional_price" else 0.0)
	if value < lowest or (kind == "non_positive" and value > 0) or (integral and (value != floor(value) or value >= 9223372036854775808.0)) \
			or (kind.begins_with("positive") and value <= 0) \
			or (kind == "fraction" and value > 1) or (kind == "percent" and value > 100) \
			or not ParameterRanges.is_valid(StringName(key), value):
		_errors.append("%s: invalid %s value %s" % [path, kind, raw])
		_rejected_keys.append(StringName(key))
		return false
	catalog.base_values[StringName(key)] = int(raw) if integral else value
	if integral:
		catalog.integer_keys.append(StringName(key))
	if kind in ["money", "optional_price"]:
		catalog.money_keys.append(StringName(key))
	return true


func _boolean(raw: Variant, path: String, key: String, catalog: DataCatalog) -> bool:
	# JSON true/false only; 0/1 would hide a typo in a switch as a number.
	if typeof(raw) != TYPE_BOOL:
		_errors.append("%s: expected a boolean" % path)
		_rejected_keys.append(StringName(key))
		return false
	catalog.base_values[StringName(key)] = raw
	catalog.boolean_keys.append(StringName(key))
	return true


# _load_ui_defeat for defeat ui in economy/defeat.json per roads pattern (no generic object in _numbers).
# _object with mandatory ui/defeat/critical_seconds + 3 conds.
# null or 'sin dato' -> null; real >=0 via _number (0 valid).
# sound: null/'sin dato'->null, non-empty string valid, else error.
# _comment conserved and explicitly ignored per user (not removed).
func _load_ui_defeat(raw: Dictionary, path: String, catalog: DataCatalog) -> void:
	var ui_fields: Array[String] = ["defeat"]
	if not _object(raw, ui_fields, path + ".ui"):
		return
	var defeat_raw: Variant = raw.get("defeat", {})
	var defeat_fields: Array[String] = ["critical_seconds", "critical_sound", "_comment"]
	if not _object(defeat_raw, defeat_fields, path + ".ui.defeat"):
		return
	var cs_raw: Variant = defeat_raw.get("critical_seconds", {})
	var cs_fields: Array[String] = ["bankruptcy", "hunger", "depopulation"]
	if not _object(cs_raw, cs_fields, path + ".ui.defeat.critical_seconds"):
		return
	for cond: String in cs_fields:
		var v: Variant = cs_raw[cond]
		var ukey: StringName = StringName("ui.defeat.critical_seconds." + cond)
		if v == null or (v is String and v == "sin dato"):
			catalog.base_values[ukey] = null
		else:
			# use _number for real values, integer >=0, 0 valid
			_number(v, "integer", path + ".ui.defeat.critical_seconds." + cond, String(ukey), catalog)
	var snd: Variant = defeat_raw.get("critical_sound")
	var skey: StringName = &"ui.defeat.critical_sound"
	if snd == null or (snd is String and snd == "sin dato"):
		catalog.base_values[skey] = null
	elif snd is String and not snd.is_empty():
		catalog.base_values[skey] = snd
	else:
		_errors.append(path + ".ui.defeat.critical_sound: expected null, 'sin dato' or non-empty string")
	# _comment explicitly allowed and ignored (user requirement, not removed)
	if defeat_raw.has("_comment"):
		# conserved per user; no validation, just present
		pass


func _strings(raw: Variant, path: String, target: Array[String]) -> bool:
	if raw is not Array:
		_errors.append("%s: expected an array" % path)
		return false
	for entry: Variant in raw:
		if entry is not String or entry.is_empty():
			_errors.append("%s: expected nonempty strings" % path)
			return false
		target.append(entry)
	return true


func _known_tags(tags: Array[String], path: String) -> bool:
	var valid: bool = true
	for tag: String in tags:
		if tag not in BUILDING_TAGS:
			_errors.append("%s: unknown tag %s" % [path, tag])
			valid = false
	return valid


func _load_goods(raw: Dictionary, catalog: DataCatalog) -> void:
	if raw.is_empty():
		_errors.append("economy/goods.json: expected goods")
	for id: String in raw:
		var path: String = "economy/goods.json.%s" % id
		if not _object(raw[id], ["unit"], path):
			continue
		var unit: Variant = raw[id]["unit"]
		if unit is not String or unit.is_empty():
			_errors.append("%s.unit: expected a nonempty string" % path)
			continue
		var good: GoodDef = GoodDef.new()
		good.id = StringName(id)
		good.unit = unit
		catalog.goods[good.id] = good


func _load_buildings(raw: Dictionary, catalog: DataCatalog) -> void:
	if raw.is_empty():
		_errors.append("economy/buildings.json: expected buildings")
	for id: String in raw:
		var path: String = "economy/buildings.json.%s" % id
		if raw[id] is not Dictionary:
			_errors.append("%s: expected an object" % path)
			continue
		if not raw[id].has("tags"):
			_errors.append("%s.tags: missing field" % path)
			continue
		var building: BuildingDef = BuildingDef.new()
		building.id = StringName(id)
		if not _strings(raw[id]["tags"], path + ".tags", building.tags):
			continue
		if not _known_tags(building.tags, path + ".tags"):
			continue
		if raw[id].has("buildable"):
			if raw[id]["buildable"] is not bool:
				_errors.append("%s.buildable: expected a boolean" % path)
				continue
			building.buildable = raw[id]["buildable"]
		if raw[id].has("footprint") and not _footprint(raw[id]["footprint"], path + ".footprint", building):
			continue
		if raw[id].has("rotates"):
			if raw[id]["rotates"] is not bool:
				_errors.append("%s.rotates: expected a boolean" % path)
				continue
			building.rotates = raw[id]["rotates"]
		if not _building_terrain(raw[id].get("terrain", DEFAULT_BUILDING_TERRAIN), path + ".terrain", building):
			continue
		if raw[id].has("terrain_mask") \
				and not _terrain_mask(raw[id]["terrain_mask"], path + ".terrain_mask", building):
			continue
		var is_housing: bool = "housing" in building.tags
		var is_water: bool = WaterSystem.WATER_TAG in building.tags
		var is_service: bool = ServiceSystem.SERVICE_TAG in building.tags
		var is_cemetery: bool = "cemetery" in building.tags
		var makes_goods: bool = not is_housing and not is_water and not is_service \
			and CrisisSystem.POST_TAG not in building.tags and not is_cemetery
		# A building priced as another reads that one's keys (issue #202): it has none of its own to copy.
		var schema: Dictionary = {} if raw[id].has("priced_as") else BUILDING_FIELDS.duplicate()
		if is_service:
			for field: String in SERVICE_PRICES:
				schema.erase(field)
		if is_water and not _water_fields(raw[id], path, building):
			continue
		if raw[id].has("priced_as"):
			if raw[id]["priced_as"] is not String:
				_errors.append("%s.priced_as: expected a building id" % path)
				continue
			building.priced_as = StringName(raw[id]["priced_as"])
			for field: String in BUILDING_FIELDS:
				catalog.key_aliases[StringName("building.%s.%s" % [id, field])] = 					StringName("building.%s.%s" % [building.priced_as, field])
		if is_housing:
			schema["capacity"] = "integer"
		elif makes_goods:
			schema["recipe"] = "integer"
		var fields: Array[String] = []
		fields.assign(schema.keys())
		fields.append("tags")
		for field: String in ["buildable", "footprint", "rotates", "priced_as", "terrain", "terrain_mask"]:
			if raw[id].has(field):
				fields.append(field)
		for field: String in WATER_FIELDS:
			if is_water and raw[id].has(field):
				fields.append(field)
		for field: String in BUILDING_SERVICE_FIELDS:
			if raw[id].has(field):
				fields.append(field)
		if not _object(raw[id], fields, path):
			continue
		var numeric: Dictionary = raw[id].duplicate()
		for field: String in ["tags", "buildable", "footprint", "rotates", "priced_as", "terrain", "terrain_mask"] + WATER_FIELDS:
			numeric.erase(field)
		if numeric.has("service_radius_m"):
			schema["service_radius_m"] = "integer"
		for field: String in ["distributes", "supplies"]:
			numeric.erase(field)
		if not _goods_list(raw[id].get("distributes", []), path + ".distributes", building.distributes, catalog) \
				or not _goods_list(raw[id].get("supplies", []), path + ".supplies", building.supplies, catalog):
			continue
		if makes_goods:
			building.recipe = _recipe(numeric["recipe"], path + ".recipe",
				"building.%s.recipe" % id, catalog)
			numeric.erase("recipe")
			schema.erase("recipe")
		_numbers(numeric, schema, path, "building.%s" % id, catalog)
		catalog.buildings[building.id] = building


func _building_terrain(raw: Variant, path: String, building: BuildingDef) -> bool:
	if raw is not Array:
		_errors.append("%s: expected an array" % path)
		return false
	if raw.is_empty():
		_errors.append("%s: expected at least one terrain" % path)
		return false
	for entry: Variant in raw:
		var label: StringName = StringName(str(entry))
		if label == &"marsh":
			_errors.append("%s: nothing is built on marsh" % path)
			return false
		if entry is not String or label not in BUILDING_TERRAINS:
			_errors.append("%s: unknown terrain %s" % [path, entry])
			return false
		if label in building.allowed_terrain:
			_errors.append("%s: duplicate terrain %s" % [path, label])
			return false
		building.allowed_terrain.append(label)
	return true


# One row per row of the footprint, north to south, one label per cell (issue #88, D-152): a terrain the building
# allows or the river. Structure like the footprint, not a balance number.
func _terrain_mask(raw: Variant, path: String, building: BuildingDef) -> bool:
	var size: Vector2i = building.footprint
	if raw is not Array or raw.size() != size.y or not raw.all(func(row: Variant) -> bool:
			return row is Array and row.size() == size.x):
		_errors.append("%s: expected %d rows of %d cells, as the footprint" % [path, size.y, size.x])
		return false
	var mask: Array[StringName] = []
	for row: Array in raw:
		for entry: Variant in row:
			var label: StringName = StringName(str(entry))
			if entry is not String or (label != MASK_RIVER and label not in building.allowed_terrain):
				_errors.append("%s: %s is neither the river nor a terrain of the building" % [path, entry])
				return false
			mask.append(label)
	building.terrain_mask = mask
	return true


func _water_fields(raw: Dictionary, path: String, building: BuildingDef) -> bool:
	if not raw.has("coverage"):
		_errors.append("%s.coverage: missing field" % path)
		return false
	for field: String in WATER_FIELDS:
		if raw.has(field) and (raw[field] is not String or raw[field].is_empty()):
			_errors.append("%s.%s: expected a section name" % [path, field])
			return false
	building.coverage = StringName(raw["coverage"])
	building.water_source = StringName(raw.get("water_source", ""))
	return true


# Once every economy section is loaded: a water building's sections have its radius and its risk, and a building
# priced as another names a building that has prices of its own (issue #202).
func _check_water_buildings(catalog: DataCatalog) -> void:
	for building: BuildingDef in catalog.buildings.values():
		var path: String = "economy/buildings.json.%s" % building.id
		if building.coverage != &"" and not catalog.base_values.has(StringName("%s.radius_m" % building.coverage)):
			_errors.append("%s.coverage: expected a section with radius_m" % path)
		if building.water_source != &"" 				and not catalog.base_values.has(StringName("%s.source_risk" % building.water_source)):
			_errors.append("%s.water_source: expected a section with source_risk" % path)
		var target: BuildingDef = catalog.buildings.get(building.priced_as)
		if building.priced_as != &"" and (target == null or target.priced_as != &""):
			_errors.append("%s.priced_as: unknown building %s" % [path, building.priced_as])


# services/<id>.json of a service building of buildings.json (issue #87, D-118).
func _load_service(raw: Dictionary, path: String, catalog: DataCatalog) -> void:
	var id: StringName = StringName(path.get_file().get_basename())
	var fields: Array[String] = ["attribute"]
	fields.append_array(SERVICE_FIELDS.keys())
	fields.append_array(SERVICE_BUILDING_FIELDS.keys())
	if not _object(raw, fields, path):
		return
	var building: BuildingDef = catalog.buildings.get(id)
	if building == null or ServiceSystem.SERVICE_TAG not in building.tags:
		_errors.append("%s: expected a building of economy/buildings.json tagged %s" % [path, ServiceSystem.SERVICE_TAG])
		return
	if raw["attribute"] is not String or StringName(raw["attribute"]) not in ServiceSystem.ATTRIBUTES:
		_errors.append("%s.attribute: expected safety, health or order" % path)
		return
	building.service_attribute = StringName(raw["attribute"])
	for field: String in SERVICE_FIELDS:
		_number(raw[field], SERVICE_FIELDS[field], "%s.%s" % [path, field], "service.%s.%s" % [id, field], catalog)
	for field: String in SERVICE_BUILDING_FIELDS:
		var target: Array = SERVICE_BUILDING_FIELDS[field]
		_number(raw[field], target[1], "%s.%s" % [path, field], "building.%s.%s" % [id, target[0]], catalog)


# incidents/<attribute>.json (issue #87, D-119): the warning comes at a pressure the district can reach.
func _load_incident(raw: Dictionary, path: String, catalog: DataCatalog) -> void:
	var attribute: StringName = StringName(path.get_file().get_basename())
	if attribute not in ServiceSystem.ATTRIBUTES:
		_errors.append("%s: expected safety, health or order" % path)
		return
	var fields: Array[String] = ["causes"]
	fields.append_array(INCIDENT_FIELDS.keys())
	if not _object(raw, fields, path):
		return
	var prefix: String = "incident.%s" % attribute
	for field: String in INCIDENT_FIELDS:
		_number(raw[field], INCIDENT_FIELDS[field], "%s.%s" % [path, field], "%s.%s" % [prefix, field], catalog)
	var top: Variant = catalog.base_values.get(StringName(prefix + ".pressure_max"))
	var warning: Variant = catalog.base_values.get(StringName(prefix + ".warning_threshold"))
	if top != null and warning != null and float(warning) > float(top):
		_errors.append("%s.warning_threshold: must be <= pressure_max" % path)
	if raw["causes"] is not Array:
		_errors.append("%s.causes: expected an array" % path)
		return
	var seen: Array[String] = []
	for index: int in range(raw["causes"].size()):
		var where: String = "%s.causes[%d]" % [path, index]
		var cause: Variant = raw["causes"][index]
		if not _object(cause, INCIDENT_CAUSE_FIELDS, where):
			continue
		if cause["id"] is not String or StringName(cause["id"]) not in IncidentSystem.CAUSES or cause["id"] in seen:
			_errors.append("%s.id: expected one of %s, once" % [where, IncidentSystem.CAUSES])
			continue
		seen.append(cause["id"])
		_number(cause["per_unit_per_min"], "number", where + ".per_unit_per_min",
			"%s.cause.%s" % [prefix, cause["id"]], catalog)


func _load_lessons(raw: Dictionary, catalog: DataCatalog) -> void:
	var fields: Array[String] = []
	fields.assign(LESSON_FIELDS.keys())
	if not _object(raw, fields, LESSONS_PATH):
		return
	for field: String in LESSON_FIELDS:
		_number(raw[field], LESSON_FIELDS[field], "%s.%s" % [LESSONS_PATH, field], "incident.lessons.%s" % field,
			catalog)


# Once every file is read: each service building got its services/<id>.json.
func _check_services(catalog: DataCatalog) -> void:
	for building: BuildingDef in catalog.buildings.values():
		if ServiceSystem.SERVICE_TAG in building.tags and building.service_attribute == &"":
			_errors.append("economy/buildings.json.%s: expected %s/%s.json" % [building.id, SERVICES_FOLDER, building.id])


# Cells the building covers, [w, h] (issue #184, D-086): structure like the tags, not a balance number.
func _footprint(raw: Variant, path: String, building: BuildingDef) -> bool:
	var footprint: Vector2i = _cells_size(raw, path)
	if footprint == Vector2i.ZERO:
		return false
	building.footprint = footprint
	return true


# [w, h] of whole numbers of at least 1, or (0, 0) with the error noted.
func _cells_size(raw: Variant, path: String) -> Vector2i:
	if raw is not Array or raw.size() != 2 \
			or not raw.all(func(side: Variant) -> bool: return _is_whole_number(side) and float(side) >= 1.0):
		_errors.append("%s: expected [w, h] of whole numbers of at least 1" % path)
		return Vector2i.ZERO
	return Vector2i(int(raw[0]), int(raw[1]))


# The piece a street is made of (issue #186, D-086): square, so that a route is measured piece by piece. Without it a
# street is one cell.
func _load_road_footprint(raw: Dictionary, catalog: DataCatalog) -> void:
	if not raw.has("footprint"):
		return
	var footprint: Vector2i = _cells_size(raw["footprint"], "economy/roads.json.footprint")
	if footprint != Vector2i.ZERO and footprint.x != footprint.y:
		_errors.append("economy/roads.json.footprint: expected a square piece")
	elif footprint != Vector2i.ZERO:
		catalog.road_footprint = footprint


func _goods_list(raw: Variant, path: String, target: Array[StringName], catalog: DataCatalog) -> bool:
	var names: Array[String] = []
	if not _strings(raw, path, names):
		return false
	for good: String in names:
		if not catalog.goods.has(StringName(good)):
			_errors.append("%s: unknown good %s" % [path, good])
			return false
		target.append(StringName(good))
	return true


func _recipe(raw: Variant, path: String, prefix: String, catalog: DataCatalog) -> RecipeDef:
	if not _object(raw, ["inputs", "outputs", "seconds"], path):
		return null
	var recipe: RecipeDef = RecipeDef.new()
	_number(raw["seconds"], "positive_integer", path + ".seconds", prefix + ".seconds", catalog)
	for direction: String in ["inputs", "outputs"]:
		if raw[direction] is not Dictionary:
			_errors.append("%s.%s: expected an object" % [path, direction])
			continue
		if direction == "outputs" and raw[direction].is_empty():
			_errors.append("%s.outputs: expected at least one good" % path)
		for good: String in raw[direction]:
			var location: String = "%s.%s.%s" % [path, direction, good]
			if not catalog.goods.has(StringName(good)):
				_errors.append("%s: unknown good" % location)
			_number(raw[direction][good], "positive", location,
				"%s.%s.%s" % [prefix, direction, good], catalog)
			var references: Array[StringName] = recipe.inputs if direction == "inputs" else recipe.outputs
			references.append(StringName(good))
	return recipe


# The files of the selected era; another era is another folder under data/eras/ and no code edit.
func _needs_path() -> String:
	return "eras".path_join(_era).path_join("needs.json")


func _classes_path() -> String:
	return "eras".path_join(_era).path_join("classes.json")


func _crisis_texts_path() -> String:
	return "eras".path_join(_era).path_join(CRISIS_TEXTS_FILE)


func _factions_path() -> String:
	return "eras".path_join(_era).path_join(FACTIONS_FILE)


func _decrees_path() -> String:
	return "eras".path_join(_era).path_join(DECREES_FILE)


func _load_factions(raw: Dictionary, catalog: DataCatalog) -> void:
	var path: String = _factions_path()
	var fields: Array[String] = []
	fields.assign(FACTION_SCHEMA.keys() + ["factions", "affinity"])
	if not _object(raw, fields, path):
		return
	var numbers: Dictionary = raw.duplicate()
	numbers.erase("factions")
	numbers.erase("affinity")
	_numbers(numbers, FACTION_SCHEMA, path, "factions", catalog)
	if raw["factions"] is not Dictionary or raw["factions"].is_empty():
		_errors.append("%s.factions: expected factions" % path)
		return
	for id: String in raw["factions"]:
		_load_faction(raw["factions"][id], "%s.factions.%s" % [path, id], StringName(id), catalog)
	_load_affinity(raw["affinity"], path + ".affinity", catalog)


func _load_faction(raw: Variant, path: String, id: StringName, catalog: DataCatalog) -> void:
	var fields: Array[String] = FACTION_FIELDS.duplicate()
	if raw is Dictionary and raw.get("engine") == String(FactionDef.SERVICE_COVERAGE):
		fields.append("coverage")
	if not _object(raw, fields, path):
		return
	var faction: FactionDef = FactionDef.new()
	faction.use_id(id)
	faction.engine = StringName(str(raw["engine"]))
	if faction.engine not in FactionDef.ENGINES:
		_errors.append("%s.engine: unknown engine %s" % [path, raw["engine"]])
		return
	_number(raw["target_base"], "percent", path + ".target_base", faction.target_base_key, catalog)
	_number(raw["target_scale"], "number", path + ".target_scale", faction.target_scale_key, catalog)
	if fields.has("coverage"):
		var attributes: Array[String] = []
		# Any attribute a service building of the data covers, so a new service needs no code here.
		var known: Array[StringName] = _service_attributes(catalog)
		if not _strings(raw["coverage"], path + ".coverage", attributes) or attributes.is_empty() \
				or not attributes.all(func(name: String) -> bool: return StringName(name) in known):
			_errors.append("%s.coverage: expected service attributes" % path)
			return
		faction.coverage.assign(attributes.map(func(name: String) -> StringName: return StringName(name)))
	if raw["names"] is not Array or raw["names"].is_empty():
		_errors.append("%s.names: expected names" % path)
		return
	var last_year: int = -1
	for entry: Variant in raw["names"]:
		if not _object(entry, FACTION_NAME_FIELDS, path + ".names") or not _is_whole_number(entry["from_year"]) \
				or int(entry["from_year"]) <= last_year or entry["key"] is not String or entry["key"].is_empty():
			_errors.append("%s.names: expected a translation key from each year, by ascending year" % path)
			return
		last_year = int(entry["from_year"])
		faction.names.append({"from_year": last_year, "key": StringName(entry["key"])})
	catalog.factions[id] = faction


func _service_attributes(catalog: DataCatalog) -> Array[StringName]:
	var found: Array[StringName] = []
	for building: BuildingDef in catalog.buildings.values():
		if building.service_attribute != &"" and building.service_attribute not in found:
			found.append(building.service_attribute)
	return found


# Every class splits its support among every faction (D-115): relative weights of 0 or more, not all 0.
func _load_affinity(raw: Variant, path: String, catalog: DataCatalog) -> void:
	var classes: Array[String] = []
	classes.assign(catalog.classes.keys().map(func(id: StringName) -> String: return String(id)))
	if not _object(raw, classes, path):
		return
	var factions: Array[String] = []
	factions.assign(catalog.factions.keys().map(func(id: StringName) -> String: return String(id)))
	for class_id: String in classes:
		var location: String = "%s.%s" % [path, class_id]
		if not _object(raw[class_id], factions, location):
			continue
		var total: float = 0.0
		for faction_id: String in factions:
			var key: StringName = FactionDef.affinity_key(StringName(class_id), StringName(faction_id))
			if _number(raw[class_id][faction_id], "number", "%s.%s" % [location, faction_id], key, catalog):
				total += float(raw[class_id][faction_id])
				catalog.factions[StringName(faction_id)].affinity_keys[StringName(class_id)] = key
		if total <= 0.0:
			_errors.append("%s: expected an affinity above 0" % location)


func _load_decrees(raw: Dictionary, catalog: DataCatalog) -> void:
	var path: String = _decrees_path()
	if not _object(raw, ["decrees"], path):
		return
	if raw["decrees"] is not Dictionary:
		_errors.append("%s.decrees: expected an object" % path)
		return
	for id: String in raw["decrees"]:
		_load_decree(raw["decrees"][id], "%s.decrees.%s" % [path, id], StringName(id), catalog)


func _load_decree(raw: Variant, path: String, id: StringName, catalog: DataCatalog) -> void:
	if not _object(raw, DECREE_FIELDS, path):
		return
	var supporters: Array[String] = []
	var opponents: Array[String] = []
	if not _strings(raw["for"], path + ".for", supporters) \
			or not _strings(raw["against"], path + ".against", opponents):
		return
	if not _decree_factions(supporters, opponents, path, catalog):
		return
	if raw["name_key"] is not String or raw["name_key"].is_empty():
		_errors.append("%s.name_key: expected a translation key" % path)
		return
	var key: String = "decree.%s.upkeep_per_min" % id
	if not _number(raw["upkeep_per_min"], "money", path + ".upkeep_per_min", key, catalog):
		return
	var decree: DecreeDef = DecreeDef.new()
	decree.use_id(id)
	decree.name_key = StringName(raw["name_key"])
	decree.for_factions.assign(supporters.map(func(name: String) -> StringName: return StringName(name)))
	decree.against_factions.assign(opponents.map(func(name: String) -> StringName: return StringName(name)))
	catalog.decrees[id] = decree


func _decree_factions(supporters: Array[String], opponents: Array[String], path: String,
		catalog: DataCatalog) -> bool:
	var valid: bool = true
	for name: String in supporters:
		if name in opponents:
			_errors.append("%s: %s is both for and against" % [path, name])
			valid = false
		elif not catalog.factions.has(StringName(name)):
			_errors.append("%s.for: unknown faction %s" % [path, name])
			valid = false
	for name: String in opponents:
		if not catalog.factions.has(StringName(name)):
			_errors.append("%s.against: unknown faction %s" % [path, name])
			valid = false
	return valid


# The quarantine within the post's radius is the shorter one (D-107).
func _check_quarantine(catalog: DataCatalog) -> void:
	var full: Variant = catalog.base_values.get(&"crisis.health.quarantine_min")
	var short: Variant = catalog.base_values.get(&"crisis.health.quarantine_post_min")
	if full != null and short != null and float(short) >= float(full):
		_errors.append("economy/crisis.json: crisis.health.quarantine_post_min must be < crisis.health.quarantine_min")


# Text, not rules: a known crisis, its tooltip note and a card with its year and sources.
func _load_crisis_texts(raw: Dictionary, catalog: DataCatalog) -> void:
	var path: String = _crisis_texts_path()
	for crisis: String in raw:
		var location: String = "%s.%s" % [path, crisis]
		if StringName(crisis) not in CrisisSystem.TYPES:
			_errors.append("%s: unknown crisis" % location)
			continue
		if not _object(raw[crisis], CRISIS_TEXT_FIELDS, location) \
				or not _object(raw[crisis]["card"], CRISIS_CARD_FIELDS, location + ".card"):
			continue
		var card: Dictionary = raw[crisis]["card"]
		var sources: Array[String] = []
		var texts: Array = [raw[crisis]["tooltip"], card["title"], card["text"]]
		if texts.any(func(text: Variant) -> bool: return text is not String or text.is_empty()) \
				or not _is_whole_number(card["year"]) or card["sources"] is not Array \
				or not _strings(card["sources"], location + ".card.sources", sources) or sources.is_empty():
			_errors.append("%s: expected a tooltip and a card with a year, a title, a text and sources" % location)
			continue
		catalog.crisis_texts[StringName(crisis)] = raw[crisis].duplicate(true)


func _missions_folder() -> String:
	return "eras".path_join(_era).path_join(MISSIONS_FOLDER)


# A mission (issue #63, D-090): its structure goes to MissionDef and its numbers to the Params keys `mission.<id>.*`,
# the way the victory stages do. Old Ford (issue #202) adds a trigger, effects at the start and Chronicler's card.
func _load_mission(raw: Dictionary, path: String, catalog: DataCatalog) -> void:
	var mission: MissionDef = MissionDef.new()
	mission.id = StringName(path.get_file().get_basename())
	var prefix: String = "mission.%s" % mission.id
	var fields: Array[String] = MISSION_FIELDS.duplicate()
	for field: String in MISSION_OPTIONAL_FIELDS:
		if raw.has(field):
			fields.append(field)
	if not _object(raw, fields, path):
		return
	var valid: bool = _number(raw["duration_min"], "positive", path + ".duration_min", prefix + ".duration_min", catalog)
	if raw.has("defeat_pause"):
		mission.defeat_pause = StringName(str(raw["defeat_pause"]))
		if raw["defeat_pause"] is not String or mission.defeat_pause not in catalog.boolean_keys:
			_errors.append("%s.defeat_pause: expected the key of a boolean parameter" % path)
			valid = false
	if raw.has("trigger"):
		valid = _mission_trigger(raw["trigger"], path + ".trigger", mission, catalog) and valid
	if raw.has("card"):
		valid = _mission_card(raw["card"], path + ".card", mission) and valid
	valid = _mission_goal(raw["goal"], path + ".goal", prefix + ".goal", mission, catalog) and valid
	for outcome: StringName in [MissionSystem.STARTED, MissionSystem.COMPLETED, MissionSystem.FAILED,
			MissionSystem.ABANDONED]:
		var field: String = "on_%s" % outcome
		valid = _mission_effects(raw.get(field, []), "%s.%s" % [path, field], "%s.%s" % [prefix, field], outcome,
			mission, catalog) and valid
	if valid:
		catalog.missions[mission.id] = mission


# The event that starts it and the minute key it closes at, so it starts duration_min before that minute.
func _mission_trigger(raw: Variant, path: String, mission: MissionDef, catalog: DataCatalog) -> bool:
	if not _object(raw, ["id", "closes_at_min"], path):
		return false
	if raw["id"] is not String or raw["id"].is_empty():
		_errors.append("%s.id: expected a trigger id" % path)
		return false
	if raw["closes_at_min"] is not String or not catalog.base_values.has(StringName(raw["closes_at_min"])):
		_errors.append("%s.closes_at_min: unknown parameter %s" % [path, raw["closes_at_min"]])
		return false
	mission.trigger_id = StringName(raw["id"])
	mission.closes_at_key = StringName(raw["closes_at_min"])
	return true


# Chronicler's fields (D-088): text, not rules, but never unverified and always with sources.
func _mission_card(raw: Variant, path: String, mission: MissionDef) -> bool:
	if not _object(raw, ["year", "location", "tag", "sources", "liberties"], path):
		return false
	if raw["tag"] is not String or raw["tag"] == UNVERIFIED_TAG:
		_errors.append("%s.tag: %s is not allowed" % [path, raw["tag"]])
		return false
	for field: String in ["sources", "liberties"]:
		var texts: Array[String] = []
		if not _strings(raw[field], "%s.%s" % [path, field], texts) or (field == "sources" and texts.is_empty()) \
				or texts.any(func(text: String) -> bool: return text.contains(UNVERIFIED_TAG)):
			_errors.append("%s.%s: expected a nonempty list of texts" % [path, field])
			return false
	mission.card = raw.duplicate(true)
	return true


# `at_least` is a number of the mission (`mission.<id>.goal.at_least`) or the name of a shared key.
func _mission_goal(raw: Variant, path: String, prefix: String, mission: MissionDef, catalog: DataCatalog) -> bool:
	if not _object(raw, ["metric", "at_least"], path):
		return false
	if str(raw["metric"]) not in MISSION_METRICS:
		_errors.append("%s.metric: unknown metric %s" % [path, raw["metric"]])
		return false
	mission.goal_metric = StringName(raw["metric"])
	if raw["at_least"] is String:
		mission.goal_key = StringName(raw["at_least"])
		if not catalog.base_values.has(mission.goal_key):
			_errors.append("%s.at_least: unknown parameter %s" % [path, raw["at_least"]])
			return false
		return true
	mission.goal_key = StringName(prefix + ".at_least")
	return _number(raw["at_least"], "integer", path + ".at_least", prefix + ".at_least", catalog)


func _mission_effects(raw: Variant, path: String, prefix: String, outcome: StringName, mission: MissionDef,
		catalog: DataCatalog) -> bool:
	if raw is not Array:
		_errors.append("%s: expected an array" % path)
		return false
	var effects: Array[Dictionary] = []
	for index: int in range(raw.size()):
		var where: String = "%s[%d]" % [path, index]
		var entry: Variant = raw[index]
		if entry is not Dictionary or str(entry.get("type", "")) not in MISSION_EFFECTS:
			_errors.append("%s.type: unknown effect" % where)
			return false
		# The effect's number, if it has one, becomes `mission.<id>.on_<outcome>.<index>.<field>`.
		var number: Dictionary = MISSION_EFFECTS[str(entry["type"])]
		var source_field: String = MISSION_EFFECT_SOURCES.get(str(entry["type"]), "")
		var fields: Array[String] = ["type"]
		fields.append_array(number.keys())
		if source_field != "":
			fields.append(source_field)
		if not _object(entry, fields, where):
			return false
		var effect: Dictionary = {"type": StringName(entry["type"])}
		if source_field != "":
			if entry[source_field] is not String or StringName(entry[source_field]) not in MapDef.WATER_SOURCES:
				_errors.append("%s.%s: expected one of %s" % [where, source_field, MapDef.WATER_SOURCES])
				return false
			effect[source_field] = StringName(entry[source_field])
		for field: String in number:
			var key: String = "%s.%d.%s" % [prefix, index, field]
			if not _number(entry[field], number[field], "%s.%s" % [where, field], key, catalog):
				return false
			effect["key"] = StringName(key)
		effects.append(effect)
	mission.effects[outcome] = effects
	return true


# The three weights of prep (D-088) add up to 1, within 0.001.
func _check_prep_weights(catalog: DataCatalog) -> void:
	var total: float = 0.0
	for weight: String in PREP_WEIGHTS:
		total += float(catalog.base_values.get(StringName("events.prep.%s" % weight), 0.0))
	if absf(total - 1.0) > PREP_TOLERANCE:
		_errors.append("economy/events.json.prep: the weights must add up to 1")


# The Registrar General's weekly parts of the cholera of 1866 (D-182, D-208 §1): the fixed [FACT] series the
# player reads, which no forecast predicts. One part closes a week: its date is ISO and comes after the one
# before (so no week appears twice), and its counts are whole numbers of 0 or more. Stored as the series it
# is, never as numbers, so Params hands it over whole.
func _load_cholera_reports(raw: Variant, path: String, catalog: DataCatalog) -> void:
	if raw is not Array:
		_errors.append("%s: expected an array" % path)
		return
	var reports: Array[Dictionary] = []
	var previous: String = ""
	for index: int in range(raw.size()):
		var where: String = "%s[%d]" % [path, index]
		var entry: Variant = raw[index]
		if not _object(entry, REPORT_FIELDS, where):
			continue
		var date: Variant = entry["date"]
		if date is not String or not _is_calendar_date(String(date)):
			_errors.append("%s.date: expected an ISO date (YYYY-MM-DD)" % where)
			continue
		# Zero-padded ISO: the order of the strings is the order of the weeks.
		if String(date) <= previous:
			_errors.append("%s.date: weeks must be unique and ascending" % where)
			continue
		var part: Dictionary = {"date": String(date)}
		var valid: bool = true
		for field: String in ["cholera", "diarrhoea"]:
			var count: Variant = entry[field]
			if not _is_whole_number(count) or float(count) < 0.0:
				_errors.append("%s.%s: expected a whole count of at least 0" % [where, field])
				valid = false
			else:
				part[field] = int(count)
		if not valid:
			continue
		reports.append(part)
		previous = String(date)
	catalog.base_values[&"events.cholera.reports"] = reports


func _load_needs(raw: Dictionary, catalog: DataCatalog) -> void:
	if not _object(raw, ["housing_bonus_per_category", "categories"], _needs_path()):
		return
	_number(raw["housing_bonus_per_category"], "integer", _needs_path() + ".housing_bonus_per_category",
		"needs.housing_bonus_per_category", catalog)
	var categories: Variant = raw["categories"]
	if categories is not Dictionary or categories.is_empty():
		_errors.append("%s.categories: expected categories" % _needs_path())
		return
	for id: String in categories:
		var path: String = "%s.categories.%s" % [_needs_path(), id]
		if _object(categories[id], ["threshold"], path) \
				and _number(categories[id]["threshold"], "percent", path + ".threshold", "needs.%s.threshold" % id, catalog):
			catalog.categories.append(StringName(id))


const CLASS_FIELDS: Array[String] = ["base", "takes_jobs", "housing_building", "housing_max_bonus",
	"satisfaction", "growth", "tax", "needs"]
# Per block of a class: field -> number kind. Each field either points at an existing Params key (a string)
# or is a number that becomes the key class.<id>.<block>.<field>.
const CLASS_SATISFACTION: Dictionary = {"tax_weight": "number", "overcrowding_weight": "number",
	"smoothing_per_second": "number", "snap_epsilon": "positive", "mourning_weight": "number"}
const CLASS_GROWTH: Dictionary = {"immigration_threshold": "percent", "emigration_threshold": "percent",
	"immigration_per_minute": "number", "emigration_per_minute": "number",
	"hunger_emigration_threshold": "fraction", "hunger_emigration_recovery": "fraction",
	"hunger_emigration_multiplier": "number"}
# Optional field of a class's growth (issue #180, D-085): the need categories that make a house count for immigrants.
const CLASS_SERVED_CATEGORIES: String = "served_categories"
# Optional block of a class (issue #53): how people of another class rise into it and fall back.
const CLASS_MOBILITY_FIELDS: Array[String] = ["from", "promotion", "demotion"]
const CLASS_PROMOTION: Dictionary = {"source_satisfaction": "percent", "per_minute": "number"}
const CLASS_DEMOTION: Dictionary = {"below": "percent", "seconds": "positive_integer", "per_minute": "number"}


func _load_classes(raw: Dictionary, catalog: DataCatalog) -> void:
	if raw.is_empty():
		_errors.append("%s: expected classes" % _classes_path())
	var claimed: Array[StringName] = []
	var bases: int = 0
	var mobility: Dictionary[StringName, Variant] = {}
	for id: String in raw:
		var path: String = "%s.%s" % [_classes_path(), id]
		var fields: Array[String] = CLASS_FIELDS.duplicate()
		if raw[id] is Dictionary and raw[id].has("mobility"):
			fields.append("mobility")
			mobility[StringName(id)] = raw[id]["mobility"]
		if not _object(raw[id], fields, path):
			continue
		var definition: ClassDef = ClassDef.new()
		definition.id = StringName(id)
		if raw[id]["base"] is not bool or raw[id]["takes_jobs"] is not bool:
			_errors.append("%s: base and takes_jobs must be booleans" % path)
		else:
			definition.base = raw[id]["base"]
			definition.takes_jobs = raw[id]["takes_jobs"]
		if definition.base:
			bases += 1
			if not definition.takes_jobs:
				_errors.append("%s: the base class must take jobs" % path)
		_number(raw[id]["housing_max_bonus"], "integer", path + ".housing_max_bonus",
			"class.%s.housing_max_bonus" % id, catalog)
		definition.housing_building = _housing_building(raw[id]["housing_building"], path, claimed, catalog)
		_load_class_blocks(raw[id], path, definition, catalog)
		_load_class_needs(raw[id]["needs"], path + ".needs", definition, catalog)
		_load_served_categories(raw[id]["growth"], path + ".growth", definition)
		catalog.classes[definition.id] = definition
	if not raw.is_empty() and bases != 1:
		_errors.append("%s: exactly one class must be the base class" % _classes_path())
	# Mobility names another class, so it resolves once every class is known.
	for id: StringName in mobility:
		if catalog.classes.has(id):
			_load_class_mobility(mobility[id], "%s.%s.mobility" % [_classes_path(), id], catalog.classes[id], catalog)
	_check_class_hunger(catalog)


func _load_class_blocks(raw: Dictionary, path: String, definition: ClassDef, catalog: DataCatalog) -> void:
	var satisfaction: Dictionary = _class_block(raw["satisfaction"], CLASS_SATISFACTION, path + ".satisfaction",
		"class.%s.satisfaction" % definition.id, catalog)
	# The served categories are names, not numbers: _load_served_categories reads them once the needs are known.
	var growth_numbers: Variant = raw["growth"]
	if growth_numbers is Dictionary:
		growth_numbers = growth_numbers.duplicate()
		growth_numbers.erase(CLASS_SERVED_CATEGORIES)
	var growth: Dictionary = _class_block(growth_numbers, CLASS_GROWTH, path + ".growth",
		"class.%s.growth" % definition.id, catalog)
	definition.tax_weight_key = satisfaction.get("tax_weight", &"")
	definition.overcrowding_weight_key = satisfaction.get("overcrowding_weight", &"")
	definition.smoothing_key = satisfaction.get("smoothing_per_second", &"")
	definition.snap_epsilon_key = satisfaction.get("snap_epsilon", &"")
	definition.mourning_weight_key = satisfaction.get("mourning_weight", &"")
	definition.immigration_threshold_key = growth.get("immigration_threshold", &"")
	definition.emigration_threshold_key = growth.get("emigration_threshold", &"")
	definition.immigration_per_minute_key = growth.get("immigration_per_minute", &"")
	definition.emigration_per_minute_key = growth.get("emigration_per_minute", &"")
	definition.hunger_threshold_key = growth.get("hunger_emigration_threshold", &"")
	definition.hunger_recovery_key = growth.get("hunger_emigration_recovery", &"")
	definition.hunger_multiplier_key = growth.get("hunger_emigration_multiplier", &"")
	var tax: Variant = raw["tax"]
	if not _object(tax, ["basis", "base"], path + ".tax"):
		return
	if tax["basis"] not in [ClassDef.TAX_EMPLOYED, ClassDef.TAX_RESIDENTS]:
		_errors.append("%s.tax.basis: expected employed or residents" % path)
	else:
		definition.tax_basis = StringName(tax["basis"])
	definition.tax_base_key = _key_or_number(tax["base"], "money", path + ".tax.base",
		"class.%s.tax.base" % definition.id, catalog)


# Resolves every field of a block to the Params key it uses; a missing or bad field is left out and reported.
func _class_block(raw: Variant, schema: Dictionary, path: String, prefix: String, catalog: DataCatalog) -> Dictionary:
	var fields: Array[String] = []
	fields.assign(schema.keys())
	var keys: Dictionary = {}
	if not _object(raw, fields, path):
		return keys
	for field: String in schema:
		var key: StringName = _key_or_number(raw[field], schema[field], "%s.%s" % [path, field],
			"%s.%s" % [prefix, field], catalog)
		if key != &"":
			keys[field] = key
	return keys


# A string is the key of a numeric parameter that already exists; a number is a new parameter under own_key.
func _key_or_number(raw: Variant, kind: String, path: String, own_key: String, catalog: DataCatalog) -> StringName:
	if typeof(raw) in [TYPE_INT, TYPE_FLOAT]:
		return StringName(own_key) if _number(raw, kind, path, own_key, catalog) else &""
	if raw is String and typeof(catalog.base_values.get(StringName(raw))) in [TYPE_INT, TYPE_FLOAT]:
		return StringName(raw)
	_errors.append("%s: expected the key of a numeric parameter" % path)
	return &""


func _load_class_mobility(raw: Variant, path: String, definition: ClassDef, catalog: DataCatalog) -> void:
	if not _object(raw, CLASS_MOBILITY_FIELDS, path):
		return
	var source: StringName = StringName(str(raw["from"]))
	if source == definition.id or not catalog.classes.has(source):
		_errors.append("%s.from: expected another class" % path)
		return
	var own_categories: Array[StringName] = []
	for need: NeedDef in definition.needs:
		own_categories.append(need.category)
	var prefix: String = "class.%s.mobility" % definition.id
	var promotion: Variant = raw["promotion"]
	var promotion_fields: Array[String] = ["min_scores"]
	promotion_fields.append_array(CLASS_PROMOTION.keys())
	if not _object(promotion, promotion_fields, path + ".promotion"):
		return
	# The numeric fields resolve like any class block; the categories are read below.
	var numbers: Dictionary = promotion.duplicate()
	numbers.erase("min_scores")
	var keys: Dictionary = _class_block(numbers, CLASS_PROMOTION, path + ".promotion", prefix + ".promotion", catalog)
	var scores: Variant = promotion["min_scores"]
	if scores is not Dictionary or scores.is_empty():
		_errors.append("%s.promotion.min_scores: expected categories" % path)
		return
	for category: String in scores:
		var location: String = "%s.promotion.min_scores.%s" % [path, category]
		# A category the class has no need in never gets a score, so nobody could ever rise.
		if StringName(category) not in own_categories:
			_errors.append("%s: not a category of this class's needs" % location)
			continue
		var key: StringName = _key_or_number(scores[category], "percent", location,
			"%s.promotion.%s.min_score" % [prefix, category], catalog)
		if key != &"":
			definition.promotion_min_score_keys[StringName(category)] = key
	var demotion: Dictionary = {}
	var demotion_fields: Array[String] = ["category"]
	demotion_fields.append_array(CLASS_DEMOTION.keys())
	if _object(raw["demotion"], demotion_fields, path + ".demotion"):
		var demotion_numbers: Dictionary = raw["demotion"].duplicate()
		demotion_numbers.erase("category")
		demotion = _class_block(demotion_numbers, CLASS_DEMOTION, path + ".demotion", prefix + ".demotion", catalog)
		definition.demotion_category = StringName(str(raw["demotion"]["category"]))
		if definition.demotion_category not in own_categories:
			_errors.append("%s.demotion.category: not a category of this class's needs" % path)
	if keys.size() != CLASS_PROMOTION.size() or demotion.size() != CLASS_DEMOTION.size():
		return
	definition.mobility_from = source
	definition.promotion_source_satisfaction_key = keys["source_satisfaction"]
	definition.promotion_per_minute_key = keys["per_minute"]
	definition.demotion_below_key = demotion["below"]
	definition.demotion_seconds_key = demotion["seconds"]
	definition.demotion_per_minute_key = demotion["per_minute"]


# A category the class has no need in would never be within reach, so no house of the class would ever count.
func _load_served_categories(raw: Variant, path: String, definition: ClassDef) -> void:
	if raw is not Dictionary or not raw.has(CLASS_SERVED_CATEGORIES):
		return
	var location: String = "%s.%s" % [path, CLASS_SERVED_CATEGORIES]
	var categories: Variant = raw[CLASS_SERVED_CATEGORIES]
	if categories is not Array:
		_errors.append("%s: expected a list of categories" % location)
		return
	var own_categories: Array[StringName] = []
	for need: NeedDef in definition.needs:
		own_categories.append(need.category)
	for category: Variant in categories:
		if category is not String or StringName(category) not in own_categories:
			_errors.append("%s: %s is not a category of this class's needs" % [location, str(category)])
		elif StringName(category) not in definition.served_categories:
			definition.served_categories.append(StringName(category))


# Recovery below the threshold would make the hunger flag flip every tick (same rule as the worker's, per class).
func _check_class_hunger(catalog: DataCatalog) -> void:
	for definition: ClassDef in catalog.classes.values():
		if catalog.base_values.has(definition.hunger_threshold_key) and catalog.base_values.has(definition.hunger_recovery_key) 				and float(catalog.base_values[definition.hunger_recovery_key]) < float(catalog.base_values[definition.hunger_threshold_key]):
			_errors.append("%s.%s.growth: hunger_emigration_recovery must be >= hunger_emigration_threshold" % [_classes_path(), definition.id])


func _housing_building(raw: Variant, path: String, claimed: Array[StringName], catalog: DataCatalog) -> StringName:
	var location: String = path + ".housing_building"
	if raw is not String or not catalog.buildings.has(StringName(raw)):
		_errors.append("%s: unknown building" % location)
		return &""
	var id: StringName = StringName(raw)
	if "housing" not in catalog.buildings[id].tags:
		_errors.append("%s: '%s' is not a housing building" % [location, id])
	elif id in claimed:
		_errors.append("%s: '%s' already belongs to another class" % [location, id])
	claimed.append(id)
	return id


func _load_class_needs(raw: Variant, path: String, definition: ClassDef, catalog: DataCatalog) -> void:
	if raw is not Dictionary or raw.is_empty():
		_errors.append("%s: expected needs" % path)
		return
	for good: String in raw:
		var location: String = "%s.%s" % [path, good]
		if not _object(raw[good], ["category", "value", "satisfaction_key", "consumption_key"], location):
			continue
		var need: NeedDef = NeedDef.new()
		need.good = StringName(good)
		if not catalog.goods.has(need.good):
			_errors.append("%s: unknown good" % location)
		need.category = StringName(str(raw[good]["category"]))
		if need.category not in catalog.categories:
			_errors.append("%s.category: unknown category" % location)
		need.satisfaction_key = _key_or_number(raw[good]["satisfaction_key"], "number",
			location + ".satisfaction_key", "class.%s.need.%s.satisfaction_weight" % [definition.id, good], catalog)
		need.consumption_key = _key_or_number(raw[good]["consumption_key"], "positive",
			location + ".consumption_key", "class.%s.need.%s.per_person_per_minute" % [definition.id, good], catalog)
		_number(raw[good]["value"], "percent", location + ".value",
			"class.%s.need.%s.value" % [definition.id, good], catalog)
		definition.needs.append(need)


func _load_role(raw: Dictionary, path: String, catalog: DataCatalog) -> void:
	if not _object(raw, ["id", "modifiers"], path):
		return
	if raw["id"] != path.get_file().get_basename() or raw["modifiers"] is not Array:
		_errors.append("%s: id must match filename; modifiers must be an array" % path)
		return
	var role: RoleDef = RoleDef.new()
	role.id = StringName(raw["id"])
	for index: int in range(raw["modifiers"].size()):
		var entry: Variant = raw["modifiers"][index]
		var location: String = "%s.modifiers[%d]" % [path, index]
		if not _object(entry, ["key", "op", "value"], location):
			continue
		if entry["key"] is not String or entry["op"] not in ["add", "mul", "set"] \
				or typeof(entry["value"]) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(entry["value"])):
			_errors.append("%s: expected key string, op add|mul|set and finite numeric value" % location)
			continue
		role.modifiers.append(Modifier.new(StringName(entry["key"]),
			StringName(entry["op"]), float(entry["value"])))
	catalog.roles[role.id] = role


func _load_map(raw: Dictionary, path: String, catalog: DataCatalog) -> void:
	if raw.has("size"):
		_load_grid_map(raw, path, catalog)
		return
	var fields: Array[String] = ["id", "width", "height", "river_cells", "cultivable_cells"]
	# The imported layers (issue #60) are optional, so the 8x8 map and older fixtures stay valid.
	for field: String in MAP_IMPORTED_FIELDS:
		if raw.has(field):
			fields.append(field)
	if not _object(raw, fields, path):
		return
	var dimensions: DataCatalog = DataCatalog.new()
	if raw["id"] != path.get_file().get_basename():
		_errors.append("%s.id: must match filename" % path)
		return
	if not _number(raw["width"], "positive_integer", path + ".width", "width", dimensions) \
			or not _number(raw["height"], "positive_integer", path + ".height", "height", dimensions):
		return
	var map: MapDef = MapDef.new()
	map.id = StringName(raw["id"])
	map.width = int(raw["width"])
	map.height = int(raw["height"])
	# A cell holds one area layer at most; streets are drawn over them, so they only need to be unique.
	var occupied: Array[Vector2i] = []
	var layers: Dictionary[String, Array] = {"river_cells": map.river_cells, "cultivable_cells": map.cultivable_cells,
		"dock_cells": map.dock_cells, "existing_cells": map.existing_cells, "road_cells": map.road_cells}
	for field: String in layers:
		if not raw.has(field):
			continue
		var taken: Array[Vector2i] = occupied
		if field == "road_cells":
			taken = []
		for position: Vector2i in _map_cells(raw[field], "%s.%s" % [path, field], map, taken):
			layers[field].append(position)
	_check_road_pieces(path + ".road_cells", map, catalog.road_footprint)
	if raw.has("terrain"):
		_load_terrain(raw["terrain"], path + ".terrain", map)
	if raw.has("dense_housing_cells"):
		_load_dense_housing_cells(raw["dense_housing_cells"], path + ".dense_housing_cells", map, catalog)
	_load_map_extras(raw, path, map)
	if raw.has("anchors"):
		_load_anchors(raw["anchors"], path + ".anchors", map, catalog)
	if raw.has("period_houses"):
		_load_period_houses(raw["period_houses"], path + ".period_houses", map, catalog)
	if raw.has("damaged_wharves"):
		_load_damaged_wharves(raw["damaged_wharves"], path + ".damaged_wharves", map, catalog)
	# After the period houses, whose cells carry no lot style.
	if raw.has("lot_styles"):
		_load_lot_styles(raw["lot_styles"], path + ".lot_styles", map, catalog)
	catalog.maps[map.id] = map


# The optional fields both map formats share, once the streets are known.
func _load_map_extras(raw: Dictionary, path: String, map: MapDef) -> void:
	if raw.has("roads_enabled"):
		if typeof(raw["roads_enabled"]) != TYPE_BOOL:
			_errors.append("%s.roads_enabled: expected a boolean" % path)
		else:
			map.roads_enabled = raw["roads_enabled"]
	if raw.has("road_diagonals"):
		_load_diagonals(raw["road_diagonals"], path + ".road_diagonals", map)
	if raw.has("named_sites"):
		for entry: Dictionary in _named_places(raw["named_sites"], path + ".named_sites", map):
			map.named_sites[entry["cell"]] = entry["name"]
	# Liberties of the whole map (issue #152): only checked here, the simulation never reads them.
	if raw.has("history_notes") and (raw["history_notes"] is not Array
			or not raw["history_notes"].all(MapDef.is_history_note)):
		_errors.append("%s.history_notes: expected notes that open with a history tag" % path)


# The full map (issue #61, D-093): rows of cell types and of district symbols, y=0 to the north, at the 25 m of every
# map (D-086). What needs the economy values is checked later, in _check_grid_maps.
func _load_grid_map(raw: Dictionary, path: String, catalog: DataCatalog) -> void:
	var fields: Array[String] = GRID_MAP_FIELDS.duplicate()
	for field: String in GRID_MAP_OPTIONAL_FIELDS:
		if raw.has(field):
			fields.append(field)
	if not _object(raw, fields, path):
		return
	if raw["id"] != path.get_file().get_basename():
		_errors.append("%s.id: must match filename" % path)
		return
	var size: Variant = raw["size"]
	if size is not Array or size.size() != 2 or not size.all(func(side: Variant) -> bool:
			return _is_whole_number(side) and float(side) > 0.0):
		_errors.append("%s.size: expected [width, height] of positive whole numbers" % path)
		return
	var map: MapDef = MapDef.new()
	map.id = StringName(raw["id"])
	map.width = int(size[0])
	map.height = int(size[1])
	var types: Dictionary[Vector2i, String] = _grid_rows(raw["cells"], path + ".cells", map)
	var layers: Dictionary[StringName, Array] = {&"river": map.river_cells, &"dock": map.dock_cells,
		&"stairs": map.stairs_cells, &"street": map.road_cells}
	for cell: Vector2i in types:
		var type: StringName = MapDef.CELL_TYPES.get(types[cell], &"")
		if type == &"":
			_errors.append("%s.cells: [%d, %d] has unknown cell type %s" % [path, cell.x, cell.y, types[cell]])
		elif layers.has(type):
			layers[type].append(cell)
		elif type in MapDef.TERRAIN_LABELS:
			# Buildable land with its terrain label (issue #88, D-136): the riverbank where a wharf meets the water.
			map.terrain[cell] = type
	_check_road_pieces(path + ".cells", map, catalog.road_footprint)
	var symbols: Dictionary[String, StringName] = _load_districts(raw["districts"], path + ".districts", map)
	var districts: Dictionary[Vector2i, String] = _grid_rows(raw["district_by_cell"], path + ".district_by_cell", map)
	for cell: Vector2i in districts:
		var symbol: String = districts[cell]
		if symbol == MapDef.NO_DISTRICT:
			continue
		if not symbols.has(symbol):
			_errors.append("%s.district_by_cell: [%d, %d] has unknown district %s" % [path, cell.x, cell.y, symbol])
		else:
			map.district_by_cell[cell] = symbols[symbol]
	# Every buildable cell belongs to a district; water and streets may lie outside them all.
	for cell: Vector2i in types:
		if not districts.is_empty() and _is_free_land(map, cell) and districts[cell] == MapDef.NO_DISTRICT:
			_errors.append("%s.district_by_cell: buildable cell [%d, %d] has no district" % [path, cell.x, cell.y])
	_load_zones(raw["zones"], path + ".zones", map)
	_load_map_extras(raw, path, map)
	if raw.has("existing_cells"):
		for position: Vector2i in _map_cells(raw["existing_cells"], path + ".existing_cells", map, []):
			map.existing_cells.append(position)
	if raw.has("anchors"):
		_load_anchors(raw["anchors"], path + ".anchors", map, catalog)
	catalog.maps[map.id] = map
	_grid_maps.append({"map": map, "path": path, "cell_size_m": raw["cell_size_m"]})


# One character per cell, one row per y: every cell when the rows fit the map's size, none when they do not.
func _grid_rows(raw: Variant, location: String, map: MapDef) -> Dictionary[Vector2i, String]:
	var cells: Dictionary[Vector2i, String] = {}
	if raw is not Array or raw.size() != map.height or not raw.all(func(row: Variant) -> bool:
			return row is String and row.length() == map.width):
		_errors.append("%s: expected %d rows of %d cells" % [location, map.height, map.width])
		return cells
	for y: int in range(map.height):
		for x: int in range(map.width):
			cells[Vector2i(x, y)] = raw[y][x]
	return cells


# The parishes of the map (D-093), each with the one character that marks it in district_by_cell. The water source is
# read by the district's id, never by its name (D-089); without one it is the neutral water (D-088).
func _load_districts(raw: Variant, location: String, map: MapDef) -> Dictionary[String, StringName]:
	var symbols: Dictionary[String, StringName] = {}
	if raw is not Array:
		_errors.append("%s: expected an array" % location)
		return symbols
	for entry: Variant in raw:
		if entry is not Dictionary or not entry.keys().all(func(field: Variant) -> bool: return field in DISTRICT_FIELDS) \
				or entry.get("id") is not String or entry.get("name") is not String \
				or entry.get("symbol") is not String or entry.get("water_source", "") is not String \
				or entry["id"].is_empty() or entry["name"].is_empty() or entry["symbol"].length() != 1 \
				or entry["symbol"] == MapDef.NO_DISTRICT:
			_errors.append("%s: expected id, name and a one-character symbol, and a water_source or none" % location)
			continue
		var id: StringName = StringName(entry["id"])
		if map.district_names.has(id) or symbols.has(entry["symbol"]):
			_errors.append("%s: duplicate district %s or symbol %s" % [location, id, entry["symbol"]])
			continue
		symbols[entry["symbol"]] = id
		map.district_names[id] = entry["name"]
		map.district_water_sources[id] = StringName(entry.get("water_source", MapDef.DEFAULT_WATER_SOURCE))
	return symbols


# Zones of the map (D-091): an id and its cells, none in two zones. Whether they open is zones.all_unlocked.
func _load_zones(raw: Variant, location: String, map: MapDef) -> void:
	if raw is not Array:
		_errors.append("%s: expected an array" % location)
		return
	var taken: Array[Vector2i] = []
	for entry: Variant in raw:
		if entry is not Dictionary or entry.keys().size() != 2 or entry.get("id") is not String \
				or entry["id"].is_empty() or not entry.has("cells") or map.zones.has(StringName(entry["id"])):
			_errors.append("%s: expected zones with a unique id and cells" % location)
			continue
		map.zones[StringName(entry["id"])] = _map_cells(entry["cells"], "%s.%s" % [location, entry["id"]], map, taken)


# What a map drawn as rows of text owes the economy values (issue #61): the 25 m of every map (D-086), water sources
# of MapDef.WATER_SOURCES that have a source_risk in the data (issue #209), a street beside all of its buildable land
# (D-079) and enough of it by the river.
func _check_grid_maps(catalog: DataCatalog) -> void:
	for grid: Dictionary in _grid_maps:
		var map: MapDef = grid["map"]
		var path: String = grid["path"]
		var cell_size: Variant = catalog.base_values.get(&"map.cell_size_m")
		if not _is_whole_number(grid["cell_size_m"]) or cell_size == null \
				or int(grid["cell_size_m"]) != int(cell_size):
			_errors.append("%s.cell_size_m: must be map.cell_size_m (%s)" % [path, cell_size])
		for district: StringName in map.district_water_sources:
			var source: StringName = map.district_water_sources[district]
			if source not in MapDef.WATER_SOURCES 					or not (catalog.base_values.has(StringName("events.source_risk.%s" % source))
						or catalog.base_values.has(StringName("%s.source_risk" % source))):
				_errors.append("%s.districts: %s has an unknown water_source %s" % [path, district, source])
		var land: Dictionary[Vector2i, bool] = _free_land(map)
		_check_street_access(map, land, path + ".cells")
		var floor_key: StringName = &"map.min_riverside_buildable"
		if catalog.base_values.has(floor_key):
			_check_riverside_land(map, land, int(catalog.base_values[floor_key]), path + ".cells")


static func _free_land(map: MapDef) -> Dictionary[Vector2i, bool]:
	var land: Dictionary[Vector2i, bool] = {}
	for y: int in range(map.height):
		for x: int in range(map.width):
			if _is_free_land(map, Vector2i(x, y)):
				land[Vector2i(x, y)] = true
	return land


static func _cell_set(cells: Array[Vector2i]) -> Dictionary[Vector2i, bool]:
	var found: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in cells:
		found[cell] = true
	return found


# No buildable land cut off from the streets (D-079): each patch of it, joined side to side, has a street on a side.
# Stairs are no street.
func _check_street_access(map: MapDef, land: Dictionary[Vector2i, bool], location: String) -> void:
	var streets: Dictionary[Vector2i, bool] = _cell_set(map.road_cells)
	var seen: Dictionary[Vector2i, bool] = {}
	for y: int in range(map.height):
		for x: int in range(map.width):
			var start: Vector2i = Vector2i(x, y)
			if not land.has(start) or seen.has(start):
				continue
			seen[start] = true
			var pending: Array[Vector2i] = [start]
			var reached: bool = false
			while not pending.is_empty():
				var cell: Vector2i = pending.pop_back()
				for side: Vector2i in RoadNetwork.SIDES:
					reached = reached or streets.has(cell + side)
					if land.has(cell + side) and not seen.has(cell + side):
						seen[cell + side] = true
						pending.append(cell + side)
			if not reached:
				_errors.append("%s: buildable land at [%d, %d] has no street on any side" % [location, x, y])


# Buildable cells with a side on a river cell; dock basins and stairs are not the river (issue #61).
func _check_riverside_land(map: MapDef, land: Dictionary[Vector2i, bool], least: int, location: String) -> void:
	var river: Dictionary[Vector2i, bool] = _cell_set(map.river_cells)
	var riverside: int = land.keys().filter(func(cell: Vector2i) -> bool:
		return RoadNetwork.SIDES.any(func(side: Vector2i) -> bool: return river.has(cell + side))).size()
	if riverside < least:
		_errors.append("%s: %d buildable cells beside the river, map.min_riverside_buildable is %d"
			% [location, riverside, least])


# Historic anchors (issue #152): each stands where its building can, a wharf on its terrain mask (issue #321, D-155)
# and others on a standing building; dense housing only on a start cell, so the startup knob of D-075 still decides it. The whole
# footprint counts (issue #186, D-086); an anchor with no use is its one cell.
func _load_anchors(raw: Variant, location: String, map: MapDef, catalog: DataCatalog) -> void:
	for entry: Dictionary in _named_places(raw, location, map):
		var cell: Vector2i = entry["cell"]
		var building: StringName = StringName(str(entry.get("building")))
		var problem: String = ""
		if entry.get("building") is not String or (building != &"" and not catalog.buildings.has(building)):
			problem = "unknown building %s" % building
		elif not _fits(map, _area(catalog, building, cell)):
			problem = "does not fit on the map"
		elif building != &"" and "river" in catalog.buildings[building].tags:
			problem = "" if _on_terrain_mask(map, catalog, building, cell) \
				else "does not match the terrain mask of %s" % building
		elif not _all_in(_area(catalog, building, cell), map.existing_cells):
			problem = "is not a standing building"
		elif building == Simulation.DENSE_HOUSING and cell not in map.dense_housing_cells:
			problem = "is not a dense housing start cell"
		if not problem.is_empty():
			_errors.append("%s: [%d, %d] %s" % [location, cell.x, cell.y, problem])
			continue
		if entry.has("historical_ref"):
			var ref: Dictionary = _historical_ref(entry["historical_ref"], location, cell)
			if ref.is_empty():
				continue
			map.anchor_historical_refs[cell] = ref
		map.anchors[cell] = building


# The optional historical card of an anchor (issue #370, D-192): a name, a whole year, a license label that opens with a
# history tag, a source note and, optionally, a handoff id. An empty result is an invalid card (already reported).
func _historical_ref(raw: Variant, location: String, cell: Vector2i) -> Dictionary:
	var where: String = "%s: [%d, %d].historical_ref" % [location, cell.x, cell.y]
	if raw is not Dictionary:
		_errors.append("%s: expected an object" % where)
		return {}
	var allowed: Array[String] = ["name", "year", "license", "source_note", "handoff_id"]
	for field: Variant in raw:
		if field not in allowed:
			_errors.append("%s.%s: unknown field" % [where, field])
			return {}
	for field: String in ["name", "license", "source_note"]:
		if raw.get(field) is not String or raw[field].is_empty():
			_errors.append("%s.%s: expected a text" % [where, field])
			return {}
	if not MapDef.is_history_note(raw["license"]):
		_errors.append("%s.license: must open with a history tag" % where)
		return {}
	if not _is_whole_number(raw.get("year")):
		_errors.append("%s.year: expected a whole year" % where)
		return {}
	if raw.has("handoff_id") and (raw["handoff_id"] is not String or raw["handoff_id"].is_empty()):
		_errors.append("%s.handoff_id: expected a text" % where)
		return {}
	var ref: Dictionary = raw.duplicate()
	ref["year"] = int(raw["year"])
	return ref


# The 1870 houses (issue #176, D-083): free land with a street on one side, the access every housing needs (D-079).
# The simulation places them as dense housing (#180, D-085) with start_population people, none when it is missing.
# The whole footprint of the house counts (issue #186, D-086).
func _load_period_houses(raw: Variant, location: String, map: MapDef, catalog: DataCatalog) -> void:
	for entry: Dictionary in _named_places(raw, location, map):
		var cell: Vector2i = entry["cell"]
		var area: Rect2i = _area(catalog, Simulation.DENSE_HOUSING, cell)
		var people: Variant = entry.get("start_population", 0)
		if not _fits(map, area) or not EconomyContext.cells_of(area).all(func(other: Vector2i) -> bool:
				return _is_free_land(map, other)):
			_errors.append("%s: [%d, %d] is not free land" % [location, cell.x, cell.y])
		elif not map.beside_road(area):
			_errors.append("%s: [%d, %d] has no street on any side" % [location, cell.x, cell.y])
		elif not _is_whole_number(people) or float(people) < 0.0:
			_errors.append("%s: [%d, %d] start_population must be a whole number of at least 0"
				% [location, cell.x, cell.y])
		else:
			map.period_houses.append(cell)
			map.period_house_population[cell] = int(people)


# Damaged wharves (issue #176, D-083): where a wharf stands, all of its footprint (D-086) on the wharf's terrain mask
# (issue #321, D-155). What repairing one costs is not the map's: it is repair.wharf_cost_ratio in economy/repair.json
# (#177).
func _load_damaged_wharves(raw: Variant, location: String, map: MapDef, catalog: DataCatalog) -> void:
	for entry: Dictionary in _named_places(raw, location, map):
		var cell: Vector2i = entry["cell"]
		var wharf: StringName = RepairWharfCommand.WHARF
		if not _fits(map, _area(catalog, wharf, cell)) or not _on_terrain_mask(map, catalog, wharf, cell):
			_errors.append("%s: [%d, %d] does not match the terrain mask of %s" % [location, cell.x, cell.y, wharf])
		else:
			map.damaged_wharves.append(cell)


# Whether a building of the map's lists, from its north-west corner, matches its terrain mask cell by cell (issue #321,
# D-155): the river where the mask says so, otherwise free land of that terrain, as building there asks (D-152). With
# no mask, all of its footprint is on the river, as before the masks.
static func _on_terrain_mask(map: MapDef, catalog: DataCatalog, id: StringName, cell: Vector2i) -> bool:
	var definition: BuildingDef = catalog.buildings.get(id)
	var area: Rect2i = _area(catalog, id, cell)
	if definition == null or definition.terrain_mask.is_empty():
		return _all_in(area, map.river_cells)
	return EconomyContext.cells_of(area).all(func(other: Vector2i) -> bool:
		var offset: Vector2i = other - cell
		var label: StringName = definition.terrain_mask[offset.y * definition.footprint.x + offset.x]
		if label == MASK_RIVER:
			return other in map.river_cells
		return _is_free_land(map, other) and map.terrain.get(other, EconomyContext.FIRM) == label)


# Lot styles (issue #176, D-083): only drawing, one for each cell of free land that no period house covers and none
# anywhere else.
func _load_lot_styles(raw: Variant, location: String, map: MapDef, catalog: DataCatalog) -> void:
	if raw is not Dictionary or not raw.keys().all(func(style: Variant) -> bool: return style is String):
		_errors.append("%s: expected an object of style to cells" % location)
		return
	var houses: Array[Vector2i] = []
	for cell: Vector2i in map.period_houses:
		houses.append_array(EconomyContext.cells_of(_area(catalog, Simulation.DENSE_HOUSING, cell)))
	var taken: Array[Vector2i] = []
	for style: String in raw:
		for cell: Vector2i in _map_cells(raw[style], "%s.%s" % [location, style], map, taken):
			if not _is_free_land(map, cell) or cell in houses:
				_errors.append("%s.%s: [%d, %d] is not free land" % [location, style, cell.x, cell.y])
			else:
				map.lot_styles[cell] = StringName(style)
	for y: int in range(map.height):
		for x: int in range(map.width):
			var cell: Vector2i = Vector2i(x, y)
			if _is_free_land(map, cell) and cell not in taken and cell not in houses:
				_errors.append("%s: [%d, %d] has no lot style" % [location, cell.x, cell.y])


# The cells a building of the map's lists covers from its cell, the north-west corner (issue #186, D-086). A type the
# data does not have, or an anchor with no use, is its one cell.
static func _area(catalog: DataCatalog, id: StringName, cell: Vector2i) -> Rect2i:
	var definition: BuildingDef = catalog.buildings.get(id)
	return Rect2i(cell, definition.footprint if definition != null else Vector2i.ONE)


static func _fits(map: MapDef, area: Rect2i) -> bool:
	return Rect2i(Vector2i.ZERO, Vector2i(map.width, map.height)).encloses(area)


static func _all_in(area: Rect2i, cells: Array[Vector2i]) -> bool:
	return EconomyContext.cells_of(area).all(func(cell: Vector2i) -> bool: return cell in cells)


# The historic streets are whole pieces of economy/roads.json on the grid of pieces (issue #186, D-086), so a route is
# measured piece by piece like the player's streets.
func _check_road_pieces(location: String, map: MapDef, piece: Vector2i) -> void:
	for cell: Vector2i in map.road_cells:
		var origin: Vector2i = RoadNetwork.piece_origin(cell, piece)
		if not _all_in(Rect2i(origin, piece), map.road_cells):
			_errors.append("%s: [%d, %d] is not part of a whole street piece of %dx%d from [%d, %d]"
				% [location, cell.x, cell.y, piece.x, piece.y, origin.x, origin.y])


static func _is_free_land(map: MapDef, cell: Vector2i) -> bool:
	return cell not in map.river_cells and cell not in map.dock_cells and cell not in map.road_cells 		and cell not in map.existing_cells and cell not in map.stairs_cells


# Entries with a name, a source and a cell of the map, each with its cell as a Vector2i.
func _named_places(raw: Variant, location: String, map: MapDef) -> Array[Dictionary]:
	var places: Array[Dictionary] = []
	if raw is not Array:
		_errors.append("%s: expected an array" % location)
		return places
	for entry: Variant in raw:
		if entry is not Dictionary or entry.get("name") is not String or entry.get("source") is not String \
				or entry["name"].is_empty() or entry["source"].is_empty() \
				or not MapDef.is_history_note(entry.get("history")):
			_errors.append("%s: %s needs a name, a source and a history tag" % [location, str(entry)])
			continue
		for cell: Vector2i in _map_cells([entry.get("cell")], location, map, []):
			var place: Dictionary = entry.duplicate()
			place["cell"] = cell
			places.append(place)
	return places


# Diagonal edges of the historic streets (D-058, D-080): listed one by one, never guessed from the cells. Each joins
# two street cells that touch corner to corner.
func _load_diagonals(raw: Variant, location: String, map: MapDef) -> void:
	if raw is not Array:
		_errors.append("%s: expected an array" % location)
		return
	for entry: Variant in raw:
		if entry is not Array or entry.size() != 4 or not entry.all(_is_whole_number):
			_errors.append("%s: expected [x1, y1, x2, y2]" % location)
			continue
		var edge: Vector4i = Vector4i(int(entry[0]), int(entry[1]), int(entry[2]), int(entry[3]))
		var from: Vector2i = Vector2i(edge.x, edge.y)
		var to: Vector2i = Vector2i(edge.z, edge.w)
		if from not in map.road_cells or to not in map.road_cells or absi(from.x - to.x) != 1 \
				or absi(from.y - to.y) != 1:
			_errors.append("%s: [%d, %d, %d, %d] must join two diagonal street cells"
				% [location, edge.x, edge.y, edge.z, edge.w])
			continue
		map.road_diagonals.append(edge)


static func _is_whole_number(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)) and float(value) == floor(float(value))


# Where dense housing stands at the start (issue #154): on a standing building with a street on one side, the access
# every housing needs (D-079). The whole footprint of the house counts (issue #186, D-086).
func _load_dense_housing_cells(raw: Variant, location: String, map: MapDef, catalog: DataCatalog) -> void:
	for position: Vector2i in _map_cells(raw, location, map, []):
		var area: Rect2i = _area(catalog, Simulation.DENSE_HOUSING, position)
		if not _fits(map, area) or not _all_in(area, map.existing_cells):
			_errors.append("%s: [%d, %d] is not a standing building" % [location, position.x, position.y])
		elif not map.beside_road(area):
			_errors.append("%s: [%d, %d] has no street on any side" % [location, position.x, position.y])
		else:
			map.dense_housing_cells.append(position)


# Valid cells of one layer, in order; each accepted cell is added to `taken`.
func _map_cells(raw: Variant, location: String, map: MapDef, taken: Array[Vector2i]) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if raw is not Array:
		_errors.append("%s: expected an array" % location)
		return cells
	var dimensions: DataCatalog = DataCatalog.new()
	for cell: Variant in raw:
		if cell is not Array or cell.size() != 2:
			_errors.append("%s: expected [x, y]" % location)
			continue
		if not _number(cell[0], "integer", location + ".x", "x", dimensions) \
				or not _number(cell[1], "integer", location + ".y", "y", dimensions):
			continue
		var position: Vector2i = Vector2i(int(cell[0]), int(cell[1]))
		if position.x >= map.width or position.y >= map.height or position in taken:
			_errors.append("%s: out of bounds or duplicate cell %s" % [location, position])
			continue
		taken.append(position)
		cells.append(position)
	return cells


# Basic terrain labels (D-073, D-074) on dry cells, one per cell; firm ground is every cell left out.
func _load_terrain(raw: Variant, location: String, map: MapDef) -> void:
	if raw is not Dictionary:
		_errors.append("%s: expected an object" % location)
		return
	for label: Variant in raw:
		if StringName(str(label)) not in MapDef.TERRAIN_LABELS:
			_errors.append("%s.%s: unknown terrain label" % [location, label])
			continue
		var taken: Array[Vector2i] = []
		for position: Vector2i in _map_cells(raw[label], "%s.%s" % [location, label], map, taken):
			if position in map.river_cells or position in map.dock_cells or map.terrain.has(position):
				_errors.append("%s.%s: water or duplicate cell %s" % [location, label, position])
				continue
			map.terrain[position] = StringName(label)


# Scenario files are optional: a harness or old fixture without victory has no objectives.
func _load_scenario(raw: Dictionary, path: String, catalog: DataCatalog) -> void:
	var id: StringName = StringName(path.get_file().get_basename())
	var stages: Array[Dictionary] = []
	catalog.scenarios[id] = {"stages": stages, "map": MapDef.DEFAULT_ID, "incidents_enabled": false,
		"mourning_enabled": false, "import_entries": [] as Array[Vector2i], "import_goods": [] as Array[StringName],
		"competencies": [] as Array[StringName]}
	var scenario_fields: Array[String] = []
	for field: String in ["victory", "map", "incidents_enabled", "mourning_enabled", "import_entries", "import_goods", "competencies", "calendar"]:
		if raw.has(field):
			scenario_fields.append(field)
	if not _object(raw, scenario_fields, path):
		return
	# Off unless the scenario switches the incidents of D-119 on (D-122).
	if raw.has("incidents_enabled"):
		if raw["incidents_enabled"] is not bool:
			_errors.append("%s.incidents_enabled: expected a boolean" % path)
		else:
			catalog.scenarios[id]["incidents_enabled"] = raw["incidents_enabled"]
	# Same pattern for the mourning of D-194: off until the harness sets its values (D-195, D-122 / D-191).
	if raw.has("mourning_enabled"):
		if raw["mourning_enabled"] is not bool:
			_errors.append("%s.mourning_enabled: expected a boolean" % path)
		else:
			catalog.scenarios[id]["mourning_enabled"] = raw["mourning_enabled"]
	if raw.has("map"):
		if raw["map"] is not String or not catalog.maps.has(StringName(raw["map"])):
			_errors.append("%s.map: unknown map %s" % [path, raw["map"]])
		else:
			catalog.scenarios[id]["map"] = StringName(raw["map"])
	_load_border_imports(raw, path, catalog, id)
	if raw.has("competencies"):
		_load_competencies(raw["competencies"], path, catalog, id)
	if raw.has("calendar"):
		_load_scenario_calendar(raw["calendar"], path, catalog, id)
	if not raw.has("victory"):
		return
	if not _object(raw["victory"], ["stages"], path + ".victory"):
		return
	var entries: Variant = raw["victory"]["stages"]
	if entries is not Array or entries.is_empty():
		_errors.append("%s.victory.stages: expected a nonempty array" % path)
		return
	for entry: Variant in entries:
		var where: String = "%s.victory.stages[%d]" % [path, stages.size()]
		if entry is not Dictionary:
			_errors.append("%s: expected an object" % where)
			continue
		var mode: String = str(entry.get("mode", ""))
		var metric: String = str(entry.get("metric", ""))
		var duration: String = "duration_seconds" if mode == "mean" else "required_minutes"
		var fields: Array[String] = ["id", "metric", "mode", "threshold", duration]
		if metric == "class_population":
			fields.append("class_id")
		if not _object(entry, fields, where):
			continue
		if entry["id"] is not String or not String(entry["id"]).is_valid_identifier():
			_errors.append("%s.id: expected an identifier" % where)
			continue
		var stage_id: StringName = StringName(entry["id"])
		if stages.any(func(stage: Dictionary) -> bool: return stage["id"] == stage_id):
			_errors.append("%s.id: duplicate stage" % where)
			continue
		if not ((mode == "mean" and metric in ["population", "class_population"]) \
				or (mode == "consecutive_minutes" and metric == "revenue")):
			_errors.append("%s: unsupported metric/mode" % where)
			continue
		var prefix: String = "victory.%s.%s" % [id, stage_id]
		var def: Dictionary = {"id": stage_id, "metric": StringName(metric), "mode": StringName(mode), "prefix": prefix}
		if metric == "class_population":
			if entry["class_id"] is not String or not catalog.classes.has(StringName(entry["class_id"])):
				_errors.append("%s.class_id: unknown class" % where)
				continue
			def["class_id"] = StringName(entry["class_id"])
			def["class_base"] = catalog.classes[def["class_id"]].base
		_number(entry["threshold"], "money" if metric == "revenue" else "integer", where + ".threshold", prefix + ".threshold", catalog)
		_number(entry[duration], "positive_integer", where + "." + duration, prefix + "." + duration, catalog)
		stages.append(def)


# The chapter's calendar (issue #367, D-207): the two anchors {fecha, min} a scenario dates its events with.
# Each anchor's minute comes from an existing Params key, one duration less than the other when it says so, so
# the block adds no balance value of its own; its dates are structure, ISO and ordered, never numbers here.
const CALENDAR_ANCHORS: int = 2
const CALENDAR_FIELDS: Array[String] = ["fecha", "min"]
const CALENDAR_MISSION_PREFIX: String = "mission."


func _load_scenario_calendar(raw: Variant, path: String, catalog: DataCatalog, id: StringName) -> void:
	if raw is not Array or raw.size() != CALENDAR_ANCHORS:
		_errors.append("%s.calendar: expected %d anchor records" % [path, CALENDAR_ANCHORS])
		return
	var anchors: Array[Dictionary] = []
	var previous: String = ""
	for index: int in range(CALENDAR_ANCHORS):
		var where: String = "%s.calendar[%d]" % [path, index]
		var record: Variant = raw[index]
		if record is not Dictionary:
			_errors.append("%s: expected an object" % where)
			continue
		if not _object(record, CALENDAR_FIELDS, where):
			continue
		var date: Variant = record["fecha"]
		if date is not String or not _is_calendar_date(String(date)):
			_errors.append("%s.fecha: expected an ISO date (YYYY-MM-DD)" % where)
			continue
		# Zero-padded ISO: the order of the strings is the order of the dates.
		if String(date) <= previous:
			_errors.append("%s.fecha: anchor dates must be ordered" % where)
			continue
		var minute: Variant = record["min"]
		if minute is not Dictionary:
			_errors.append("%s.min: expected an object" % where)
			continue
		var fields: Array[String] = ["key"]
		if minute.has("minus"):
			fields.append("minus")
		if not _object(minute, fields, where + ".min"):
			continue
		var key: StringName = _calendar_key(minute["key"], where + ".min.key", catalog)
		if key == &"":
			continue
		var anchor: Dictionary = {"fecha": String(date), "min": {"key": key}}
		if minute.has("minus"):
			var minus: StringName = _calendar_key(minute["minus"], where + ".min.minus", catalog)
			if minus == &"":
				continue
			anchor["min"]["minus"] = minus
		anchors.append(anchor)
		previous = String(date)
	if anchors.size() == CALENDAR_ANCHORS:
		catalog.scenarios[id]["calendar"] = anchors


# The key an anchor's minute is read from: an existing numeric parameter, so the calendar never adds a number.
func _calendar_key(raw: Variant, where: String, catalog: DataCatalog) -> StringName:
	if raw is not String or String(raw).is_empty():
		_errors.append("%s: expected a parameter key" % where)
		return &""
	var key: StringName = StringName(String(raw))
	# A rejected value already has the error that names it; a second one would only blame the calendar.
	if key in _rejected_keys:
		return &""
	# A partial catalog with no missions (tests, mods) cannot resolve a mission key: it is no error, but the calendar
	# is left out so nothing reads an unresolved key at runtime. A full catalog must resolve every key.
	if String(key).begins_with(CALENDAR_MISSION_PREFIX) and catalog.missions.is_empty():
		return &""
	var value: Variant = catalog.base_values.get(key, null)
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or key in catalog.boolean_keys:
		_errors.append("%s: unknown or non-numeric key '%s'" % [where, key])
		return &""
	return key


# A fecha of the calendar: zero-padded ISO (YYYY-MM-DD) and a real day of a real month, so string order is date order.
static func _is_calendar_date(date: String) -> bool:
	if date.length() != 10 or date[4] != "-" or date[7] != "-" or not date.replace("-", "").is_valid_int():
		return false
	var parts: PackedStringArray = date.split("-")
	if parts.size() != 3 or parts[0].length() != 4 or parts[1].length() != 2 or parts[2].length() != 2:
		return false
	var month: int = int(parts[1])
	var day: int = int(parts[2])
	if month < 1 or month > 12 or day < 1:
		return false
	return day <= _calendar_days_in(int(parts[0]), month)


static func _calendar_days_in(year: int, month: int) -> int:
	if month == 2:
		var leap: bool = year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)
		return 29 if leap else 28
	return 31 if month in [1, 3, 5, 7, 8, 10, 12] else 30


# Entry cells and goods of a scenario without a river (issue #306, D-164). Wheat and barley stay on the wharf.
func _load_border_imports(raw: Dictionary, path: String, catalog: DataCatalog, id: StringName) -> void:
	if raw.has("import_entries"):
		var map_id: StringName = catalog.scenarios[id]["map"]
		if catalog.maps.has(map_id):
			var taken: Array[Vector2i] = []
			var cells: Array[Vector2i] = _map_cells(raw["import_entries"], "%s.import_entries" % path,
				catalog.maps[map_id], taken)
			catalog.scenarios[id]["import_entries"] = cells
	if not raw.has("import_goods"):
		return
	var names: Array[String] = []
	if not _strings(raw["import_goods"], "%s.import_goods" % path, names):
		return
	var goods: Array[StringName] = []
	for good: String in names:
		if good != "tea" and good != "flour":
			_errors.append("%s.import_goods: %s is not imported at the edge (tea or flour)" % [path, good])
			continue
		goods.append(StringName(good))
	catalog.scenarios[id]["import_goods"] = goods


# A fixed list of decree ids (issue #71, D-125). Missing means the empty default; an unknown id is a load error.
func _load_competencies(raw: Variant, path: String, catalog: DataCatalog, id: StringName) -> void:
	var names: Array[String] = []
	if not _strings(raw, path + ".competencies", names):
		return
	var competencies: Array[StringName] = []
	for name: String in names:
		if not catalog.decrees.has(StringName(name)):
			_errors.append("%s.competencies: unknown decree %s" % [path, name])
			continue
		competencies.append(StringName(name))
	catalog.scenarios[id]["competencies"] = competencies


func _load_presets(raw: Dictionary, catalog: DataCatalog) -> void:
	for id: Variant in raw:
		var location: String = "%s.%s" % [PRESETS_PATH, id]
		if not _object(raw[id], ["modifiers", "events"], location):
			continue
		if raw[id]["modifiers"] is not Array or raw[id]["events"] is not Array or not raw[id]["events"].is_empty():
			_errors.append("%s: modifiers must be an array; events must be an empty array (reserved for #63)" % location)
			continue
		var preset: DifficultyDef = DifficultyDef.new()
		preset.id = StringName(id)
		for index: int in range(raw[id]["modifiers"].size()):
			var modifier: Modifier = _relative_modifier(raw[id]["modifiers"][index],
				"%s.modifiers[%d]" % [location, index], catalog)
			if modifier != null:
				preset.modifiers.append(modifier)
		catalog.difficulties[preset.id] = preset


# A preset is relative to the values below it (D-065): mul or add on a numeric key, never set.
func _relative_modifier(entry: Variant, location: String, catalog: DataCatalog) -> Modifier:
	if not _object(entry, ["key", "op", "value"], location):
		return null
	if entry["key"] is not String or entry["op"] not in ["add", "mul"] 			or typeof(entry["value"]) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(entry["value"])):
		_errors.append("%s: expected key string, op add|mul and finite numeric value" % location)
		return null
	var key: StringName = StringName(entry["key"])
	if key in _rejected_keys:
		return null
	if not catalog.base_values.has(key) or key in catalog.boolean_keys:
		_errors.append("%s: unknown or non-numeric key '%s'" % [location, key])
		return null
	return Modifier.new(key, StringName(entry["op"]), float(entry["value"]))


func _load_knobs(raw: Dictionary, catalog: DataCatalog) -> void:
	for id: Variant in raw:
		var location: String = "%s.%s" % [KNOBS_PATH, id]
		var entry: Variant = raw[id]
		var is_switch: bool = entry is Dictionary and entry.get("kind") == "switch"
		var fields: Array[String] = ["kind", "keys"]
		if not is_switch:
			fields.append_array(["min", "max", "step"])
		if not _object(entry, fields, location):
			continue
		var knob: KnobDef = KnobDef.new()
		knob.id = StringName(id)
		if entry["kind"] not in KNOB_KINDS or not _knob_keys(entry["keys"], location, knob):
			_errors.append("%s: kind must be one of %s, with a non-empty list of keys" % [location, KNOB_KINDS])
			continue
		knob.kind = StringName(entry["kind"])
		if not is_switch and not _knob_range(entry, location, knob):
			continue
		if _knob_targets_valid(knob, location, catalog):
			catalog.knobs[knob.id] = knob


func _knob_keys(raw: Variant, location: String, knob: KnobDef) -> bool:
	var keys: Array[String] = []
	if not _strings(raw, location + ".keys", keys) or keys.is_empty():
		return false
	for key: String in keys:
		knob.keys.append(StringName(key))
	return true


func _knob_range(entry: Dictionary, location: String, knob: KnobDef) -> bool:
	for field: String in ["min", "max", "step"]:
		if typeof(entry[field]) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(entry[field])):
			_errors.append("%s.%s: expected a finite number" % [location, field])
			return false
	knob.minimum = float(entry["min"])
	knob.maximum = float(entry["max"])
	knob.step = float(entry["step"])
	if knob.step <= 0.0 or knob.minimum > knob.maximum:
		_errors.append("%s: step must be positive and min <= max" % location)
		return false
	return true


# Every value the knob can take must be one its keys accept, so the player can never pick an invalid one.
func _knob_targets_valid(knob: KnobDef, location: String, catalog: DataCatalog) -> bool:
	var valid: bool = true
	for target: StringName in knob.keys:
		if target in _rejected_keys or StringName("market.%s.max_step" % target) in _rejected_keys:
			valid = false
			continue
		match knob.kind:
			&"switch":
				if target not in catalog.boolean_keys:
					_errors.append("%s.keys: '%s' is not a switch" % [location, target])
					valid = false
			&"value":
				if not catalog.base_values.has(target) or target in catalog.boolean_keys 						or not ParameterRanges.is_valid(target, knob.minimum) 						or not ParameterRanges.is_valid(target, knob.maximum):
					_errors.append("%s: min and max must be valid values of '%s'" % [location, target])
					valid = false
			&"price_volatility":
				if knob.minimum <= 0.0 or not catalog.base_values.has(StringName("market.%s.max_step" % target)):
					_errors.append("%s: '%s' is not a traded grain, or min is not positive" % [location, target])
					valid = false
	return valid


# Load ui.mobility keys if the data file is present. File is optional. If "mobility" block present,
# require exact structure with the three fields (no silent missing/malformed). Accept only the literal
# string "sin dato" or a finite number (validated per kind for numeric case). Store strings verbatim
# into base_values so Params can return them without numeric cast or range checks.
func _load_ui_mobility(raw: Dictionary, catalog: DataCatalog) -> void:
	if not raw.has("mobility"):
		return
	if raw["mobility"] is not Dictionary:
		_errors.append("economy/ui.json.mobility: expected an object")
		return
	var mobility: Dictionary = raw["mobility"]
	var required: Array = PENDING_UI_MOBILITY.keys()
	for f: String in required:
		if not mobility.has(f):
			_errors.append("economy/ui.json.mobility.%s: missing field for ui.mobility.%s" % [f, f])
	for f: Variant in mobility:
		if f not in required and f != "documentation":
			_errors.append("economy/ui.json.mobility.%s: unknown field" % f)
	if not _errors.is_empty():
		return
	for field: String in required:
		var location: String = "economy/ui.json.mobility.%s" % field
		var key: StringName = StringName("ui.mobility.%s" % field)
		var val: Variant = mobility[field]
		if typeof(val) == TYPE_STRING and val == "sin dato":
			catalog.base_values[key] = "sin dato"
		elif typeof(val) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(val)):
			var kind: String = PENDING_UI_MOBILITY[field]
			_number(val, kind, location, key, catalog)
		else:
			_errors.append("%s: expected 'sin dato' or finite number" % location)
			_rejected_keys.append(key)
