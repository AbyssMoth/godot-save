## Версии и миграции: from_version читается, миграция применяется при несовпадении.
## (c) 2026 Abyss Moth / RimuruDev. MIT.
extends AmSaveTest

const PATH := "user://_save_test_ver.dat"

func after_each() -> void:
	var d := DirAccess.open("user://")
	if d != null and d.file_exists("_save_test_ver.dat"):
		d.remove("_save_test_ver.dat")

# Пишет сырой конверт нужной версии без подписи (имитация старого файла).
func _write_raw(version: int, data: Dictionary) -> void:
	var payload := {"version": version, "data": data}
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("\n" + JSON.stringify(payload))
	f.close()

func test_version_written_and_read() -> void:
	var c := AmSaveConfig.new(PATH)
	c.version = 3
	c.debug_copy = false
	var s := AmSaveService.new(c)
	s.save({"x": 1})
	var r := s.load()
	assert_true(r.is_ok(), "load ok")
	assert_eq(r.from_version, 3, "from_version == version из конфига")

func test_old_version_exposed() -> void:
	_write_raw(1, {"coins": 10})
	var c := AmSaveConfig.new(PATH)
	c.version = 2
	c.debug_copy = false
	var r := AmSaveService.new(c).load()
	assert_true(r.is_ok(), "старый файл грузится")
	assert_eq(r.from_version, 1, "from_version отражает версию файла (1)")

func test_missing_version_defaults_to_1() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("\n" + JSON.stringify({"data": {"a": 1}}))   # без поля version
	f.close()
	var c := AmSaveConfig.new(PATH)
	c.debug_copy = false
	var r := AmSaveService.new(c).load()
	assert_true(r.is_ok(), "грузится без version")
	assert_eq(r.from_version, 1, "по умолчанию version=1")

func test_migration_applied() -> void:
	_write_raw(1, {"name": "OldHero"})   # старое поле name
	var c := AmSaveConfig.new(PATH)
	c.version = 2
	c.debug_copy = false
	c.migrate = func(data: Dictionary, from_version: int) -> Dictionary:
		if from_version < 2 and data.has("name"):
			data["player_name"] = data["name"]
			data.erase("name")
		return data
	var r := AmSaveService.new(c).load()
	assert_true(r.is_ok(), "load ok")
	assert_eq(r.data.get("player_name"), "OldHero", "миграция name -> player_name")
	assert_false(r.data.has("name"), "старый ключ убран")

func test_migration_not_called_when_same_version() -> void:
	var c := AmSaveConfig.new(PATH)
	c.version = 1
	c.debug_copy = false
	var called := [false]
	c.migrate = func(data: Dictionary, _fv: int) -> Dictionary:
		called[0] = true
		return data
	var s := AmSaveService.new(c)
	s.save({"a": 1})
	s.load()
	assert_false(called[0], "при совпадении версии миграция не вызывается")
