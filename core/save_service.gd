## Сейв-сервис: запись и чтение по стадиям, опц. AES-шифрование и HMAC-подпись.
## Работает с обычным Dictionary. Модель сериализуй сам типизированным вызовом:
##   service.save(progress.serialize())
##   var r := service.load(); if r.is_ok(): progress.deserialize(r.data)
## Так нет вызовов методов по строке - обфускация-safe.
##
## Формат файла (до опц. шифрования): первая строка - HMAC-подпись (или пусто),
## дальше компактный JSON конверта {"version", "data"}. Подпись считается по точным
## байтам JSON, поэтому проверка не ломается на нюансе int/float.
##
## (c) 2026 Abyss Moth / RimuruDev. MIT.
class_name AmSaveService
extends RefCounted

const _SEP := "\n"

var _config: AmSaveConfig

func _init(config: AmSaveConfig = null) -> void:
	_config = config if config != null else AmSaveConfig.new()

func config() -> AmSaveConfig:
	return _config

## Сохранить данные. Возвращает Error (OK при успехе).
func save(data: Dictionary) -> Error:
	var payload := {"version": _config.version, "data": data}
	var payload_json := JSON.stringify(payload)
	var sig := _sign(payload_json) if _config.use_hmac() else ""
	var content := sig + _SEP + payload_json

	var file := _open(_config.path, FileAccess.WRITE, _config.password)
	if file == null:
		var err := FileAccess.get_open_error()
		push_error("AmSaveService: не записать " + _config.path + " (" + error_string(err) + ")")
		return err if err != OK else FAILED
	file.store_string(content)
	file.close()

	if _config.debug_copy and OS.has_feature("editor"):
		_write_debug_copy(_config.path, payload)
	return OK

## Загрузить из настроенного пути. Стадии видны в AmSaveResult.status.
func load() -> AmSaveResult:
	return _read(_config.path, _config.password)

## Восстановить из произвольного файла (например, присланного игроком). Пароль опц.
func restore_from(path: String, password: String = "") -> AmSaveResult:
	return _read(path, password)

func exists() -> bool:
	return FileAccess.file_exists(_config.path)

func delete() -> bool:
	if not FileAccess.file_exists(_config.path):
		return false
	var dir := DirAccess.open(_config.path.get_base_dir())
	if dir == null:
		return false
	return dir.remove(_config.path.get_file()) == OK

func _read(path: String, password: String) -> AmSaveResult:
	if not FileAccess.file_exists(path):
		return AmSaveResult.new(AmSaveResult.Status.NO_FILE)

	var file := _open(path, FileAccess.READ, password)
	if file == null:
		if not password.is_empty():
			return AmSaveResult.new(AmSaveResult.Status.DECRYPT_FAILED, "не расшифровать (пароль/порча)")
		return AmSaveResult.new(AmSaveResult.Status.NO_ACCESS, error_string(FileAccess.get_open_error()))

	var content := file.get_as_text()
	file.close()

	var sep := content.find(_SEP)
	if sep == -1:
		return AmSaveResult.new(AmSaveResult.Status.CORRUPT, "нет разделителя подписи")
	var sig := content.substr(0, sep)
	var payload_json := content.substr(sep + 1)

	if _config.use_hmac() and not _verify(payload_json, sig):
		return AmSaveResult.new(AmSaveResult.Status.TAMPERED, "HMAC не сходится")

	var payload: Variant = JSON.parse_string(payload_json)
	if typeof(payload) != TYPE_DICTIONARY:
		return AmSaveResult.new(AmSaveResult.Status.CORRUPT, "payload не парсится")
	var data: Variant = payload.get("data", {})
	if typeof(data) != TYPE_DICTIONARY:
		return AmSaveResult.new(AmSaveResult.Status.CORRUPT, "data не словарь")

	var from_version := int(payload.get("version", 1))
	if from_version != _config.version and _config.migrate.is_valid():
		var migrated: Variant = _config.migrate.call(data, from_version)
		if typeof(migrated) == TYPE_DICTIONARY:
			data = migrated

	var result := AmSaveResult.new(AmSaveResult.Status.OK)
	result.data = data
	result.from_version = from_version
	return result

func _write_debug_copy(path: String, payload: Dictionary) -> void:
	var f := FileAccess.open(path + ".debug.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()

func _open(path: String, mode: FileAccess.ModeFlags, password: String) -> FileAccess:
	if password.is_empty():
		return FileAccess.open(path, mode)
	return FileAccess.open_encrypted_with_pass(path, mode, password)

func _sign(text: String) -> String:
	var ctx := HMACContext.new()
	if ctx.start(HashingContext.HASH_SHA256, _config.hmac_key.to_utf8_buffer()) != OK:
		return ""
	ctx.update(text.to_utf8_buffer())
	return ctx.finish().hex_encode()

func _verify(text: String, sig: String) -> bool:
	var expected := _sign(text)
	if expected.is_empty() or sig.length() != expected.length():
		return false
	# сравнение без раннего выхода
	var diff := 0
	for i in expected.length():
		diff |= expected.unicode_at(i) ^ sig.unicode_at(i)
	return diff == 0
