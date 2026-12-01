extends GutTest

const ROOT: String = "user://test_clock_save_compatibility"
const PATH: String = ROOT + "/legacy.sav"


func after_each() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
	if DirAccess.dir_exists_absolute(ROOT):
		DirAccess.remove_absolute(ROOT)


func _session() -> GameSession:
	var catalog: DataCatalog = DataLoader.new().load_all().catalog
	return GameSession.new(catalog, Params.new(catalog, catalog.roles[&"neutral_administrator"]))


func test_legacy_file_without_tick_count_can_be_read_listed_and_loaded() -> void:
	var session: GameSession = _session()
	var saved: Dictionary = SaveFile.build(session)
	saved["simulation"].erase("tick_count")
	assert_eq(SaveFile.write(PATH, saved), OK)
	var read_back: Dictionary = SaveFile.read(PATH)
	assert_eq(read_back["reason"], &"")
	if read_back["reason"] != &"":
		return
	assert_eq(SaveFile.list(ROOT)[0]["tick"], 0)
	var catalog: DataCatalog = DataLoader.new().load_all().catalog
	session.load_save(read_back["data"], Params.new(catalog, catalog.roles[&"neutral_administrator"]))
	assert_eq(session.get_snapshot()["tick_count"], 0)
	assert_eq(session.get_snapshot()["clock"], {"enabled": false})


func test_present_but_malformed_tick_count_is_still_rejected() -> void:
	var saved: Dictionary = SaveFile.build(_session())
	for invalid: Variant in ["bad", null, 1.5, true]:
		saved["simulation"]["tick_count"] = invalid
		assert_eq(SaveFile.validate(saved)["reason"], SaveFile.INVALID_FILE)
