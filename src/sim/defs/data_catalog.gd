class_name DataCatalog
extends RefCounted

var goods: Dictionary[StringName, GoodDef] = {}
var buildings: Dictionary[StringName, BuildingDef] = {}
# Cells of one street piece, economy/roads.json (issue #186, D-086): the historic streets are made of these and the
# player places one at a time.
var road_footprint: Vector2i = Vector2i.ONE
var roles: Dictionary[StringName, RoleDef] = {}
var maps: Dictionary[StringName, MapDef] = {}
var classes: Dictionary[StringName, ClassDef] = {}
# The scenario files (data/scenarios/): each a Dictionary of its fields, among them the chapter `calendar`
# of D-207. Params serves victorian_demo's calendar as the default a Calendar reads without an EconomyContext;
# the context itself picks the scenario in play's own .calendar.
var scenarios: Dictionary[StringName, Dictionary] = {}
var missions: Dictionary[StringName, MissionDef] = {}
var difficulties: Dictionary[StringName, DifficultyDef] = {}
var knobs: Dictionary[StringName, KnobDef] = {}
# Chronicler's texts of each crisis (issue #222): the tooltip note and the card, text and never a rule.
var crisis_texts: Dictionary[StringName, Dictionary] = {}
# The era's factions (issue #84, D-139), in declaration order; none without a factions file.
var factions: Dictionary[StringName, FactionDef] = {}
# The era's decrees (issue #71, D-124); none without a decrees file, and none until one is named.
var decrees: Dictionary[StringName, DecreeDef] = {}
var categories: Array[StringName] = []
var base_values: Dictionary[StringName, Variant] = {}
# Keys read through another key (issue #202): a building priced as another has no numbers of its own.
var key_aliases: Dictionary[StringName, StringName] = {}
var money_keys: Array[StringName] = []
var integer_keys: Array[StringName] = []
var boolean_keys: Array[StringName] = []
