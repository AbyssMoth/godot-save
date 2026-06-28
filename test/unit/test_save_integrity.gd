## Целостность: подмена данных и подписи, чужой ключ, битый и пустой файл.
## (c) 2026 Abyss Moth / RimuruDev. MIT.
extends AmSaveTest

const PATH := "user://_save_test2.dat"

func _cfg(hmac := "") -> AmSaveConfig:
	var c := AmSaveConfig.new(PATH)
	c.hmac_key = hmac
	c.debug_copy = false
	return c

func after_each() -> void:
	AmSaveService.new(_cfg()).delete()

func test_tamper_data_detected() -> void:
	AmSaveService.new(_cfg("key123")).save({"coins": 100})
	var raw := FileAccess.get_file_as_string(PATH)
	var sep := raw.find("\n")
	var payload := raw.substr(sep + 1).replace("100", "999")   # правим данные, подпись не трогаем
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(raw.substr(0, sep) + "\n" + payload)
	f.close()
	assert_eq(AmSaveService.new(_cfg("key123")).load().status, AmSaveResult.Status.TAMPERED, "правка данных -> TAMPERED")

func test_bad_signature_detected() -> void:
	var s := AmSaveService.new(_cfg("key123"))
	s.save({"coins": 1})
	var raw := FileAccess.get_file_as_string(PATH)
	var payload := raw.substr(raw.find("\n") + 1)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("deadbeef\n" + payload)   # подменили саму подпись
	f.close()
	assert_eq(s.load().status, AmSaveResult.Status.TAMPERED, "битая подпись -> TAMPERED")

func test_wrong_hmac_key() -> void:
	AmSaveService.new(_cfg("keyA")).save({"coins": 1})
	assert_eq(AmSaveService.new(_cfg("keyB")).load().status, AmSaveResult.Status.TAMPERED, "чужой ключ -> TAMPERED")

func test_corrupt_not_json() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("\nне json вообще")
	f.close()
	assert_eq(AmSaveService.new(_cfg()).load().status, AmSaveResult.Status.CORRUPT, "не json -> CORRUPT")

func test_empty_file_corrupt() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("")
	f.close()
	assert_eq(AmSaveService.new(_cfg()).load().status, AmSaveResult.Status.CORRUPT, "пустой файл -> CORRUPT")

func test_no_hmac_no_false_tamper() -> void:
	var s := AmSaveService.new(_cfg())
	s.save({"x": 1})
	assert_true(s.load().is_ok(), "без hmac нет ложного TAMPERED")

func test_status_name_readable() -> void:
	assert_eq(AmSaveResult.new(AmSaveResult.Status.TAMPERED).status_name(), "TAMPERED", "status_name даёт имя статуса")
