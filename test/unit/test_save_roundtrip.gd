## Round-trip: плоский JSON, вложенные данные, юникод, шифрование, HMAC, restore, debug-копия.
## (c) 2026 Abyss Moth / RimuruDev. MIT.
extends AmSaveTest

const PATH := "user://_save_test.dat"

func _cfg(hmac := "", pwd := "") -> AmSaveConfig:
	var c := AmSaveConfig.new(PATH)
	c.hmac_key = hmac
	c.password = pwd
	c.debug_copy = false
	return c

func after_each() -> void:
	AmSaveService.new(_cfg()).delete()
	var d := DirAccess.open("user://")
	if d != null and d.file_exists("_save_test.dat.debug.json"):
		d.remove("_save_test.dat.debug.json")

func test_plain_round_trip() -> void:
	var s := AmSaveService.new(_cfg())
	assert_eq(s.save({"coins": 100, "name": "Rim"}), OK, "save ok")
	var r := s.load()
	assert_true(r.is_ok(), "load ok")
	assert_eq(int(r.data.get("coins")), 100, "coins")
	assert_eq(r.data.get("name"), "Rim", "name")

func test_nested_and_array_round_trip() -> void:
	var s := AmSaveService.new(_cfg())
	s.save({"inventory": {"items": ["sword", "potion"], "gold": 50}, "flags": [true, false]})
	var r := s.load()
	assert_true(r.is_ok(), "load ok")
	var items: Array = r.data.get("inventory").get("items")
	assert_eq(items.size(), 2, "вложенный массив сохранился")
	assert_eq(items[0], "sword", "элемент массива")
	assert_eq(int(r.data.get("inventory").get("gold")), 50, "вложенное число")

func test_unicode_round_trip() -> void:
	var s := AmSaveService.new(_cfg())
	s.save({"nick": "Тест Юзер 日本語"})
	assert_eq(s.load().data.get("nick"), "Тест Юзер 日本語", "юникод сохранился")

func test_no_file_is_new_game() -> void:
	var s := AmSaveService.new(_cfg())
	s.delete()
	var r := s.load()
	assert_eq(r.status, AmSaveResult.Status.NO_FILE, "no file -> NO_FILE")
	assert_true(r.is_new_game(), "is_new_game")

func test_exists_and_delete() -> void:
	var s := AmSaveService.new(_cfg())
	assert_false(s.exists(), "до сейва файла нет")
	s.save({"a": 1})
	assert_true(s.exists(), "после сейва есть")
	assert_true(s.delete(), "delete вернул true")
	assert_false(s.exists(), "после delete нет")

func test_hmac_round_trip() -> void:
	var s := AmSaveService.new(_cfg("secretkey"))
	assert_eq(s.save({"coins": 5}), OK, "save with hmac")
	var r := s.load()
	assert_true(r.is_ok(), "load ok with hmac")
	assert_eq(int(r.data.get("coins")), 5, "coins")

func test_encrypted_round_trip() -> void:
	var s := AmSaveService.new(_cfg("", "pass123"))
	assert_eq(s.save({"coins": 7}), OK, "encrypted save")
	var r := s.load()
	assert_true(r.is_ok(), "encrypted load")
	assert_eq(int(r.data.get("coins")), 7, "coins")

func test_hmac_and_encryption_together() -> void:
	var s := AmSaveService.new(_cfg("sig", "pwd"))
	s.save({"coins": 3})
	var r := s.load()
	assert_true(r.is_ok(), "AES + HMAC вместе")
	assert_eq(int(r.data.get("coins")), 3, "coins")

func test_wrong_password() -> void:
	AmSaveService.new(_cfg("", "right")).save({"coins": 1})
	assert_eq(AmSaveService.new(_cfg("", "wrong")).load().status, AmSaveResult.Status.DECRYPT_FAILED, "wrong pass -> DECRYPT_FAILED")

func test_encrypted_read_of_plain_file() -> void:
	AmSaveService.new(_cfg()).save({"coins": 1})            # сохранили без шифрования
	var r := AmSaveService.new(_cfg("", "pass")).load()     # читаем как зашифрованный
	assert_eq(r.status, AmSaveResult.Status.DECRYPT_FAILED, "plain как encrypted -> DECRYPT_FAILED")

func test_restore_from() -> void:
	AmSaveService.new(_cfg()).save({"coins": 42})
	var other := AmSaveService.new(AmSaveConfig.new("user://_other.dat"))
	var r := other.restore_from(PATH)
	assert_true(r.is_ok(), "restore ok")
	assert_eq(int(r.data.get("coins")), 42, "restored coins")

func test_debug_copy_in_editor() -> void:
	if not OS.has_feature("editor"):
		assert_true(true, "пропуск: не в редакторе")
		return
	var c := AmSaveConfig.new(PATH)
	c.password = "enc"        # основной файл зашифрован
	c.debug_copy = true
	AmSaveService.new(c).save({"coins": 9})
	assert_true(FileAccess.file_exists(PATH + ".debug.json"), "debug-копия создана")
	assert_true(FileAccess.get_file_as_string(PATH + ".debug.json").contains("coins"), "debug-копия читается (не шифрована)")
