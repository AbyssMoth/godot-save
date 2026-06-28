## Результат загрузки сейва со стадией-статусом, чтобы проверить каждый этап.
##
## (c) 2026 Abyss Moth / RimuruDev. MIT.
class_name AmSaveResult
extends RefCounted

enum Status {
	OK,              ## Загружено успешно.
	NO_FILE,         ## Файла нет (обычно это новая игра, не ошибка).
	NO_ACCESS,       ## Файл есть, но не открыть (права/занят).
	CORRUPT,         ## Открылся, но не парсится (битые данные).
	TAMPERED,        ## HMAC-подпись не сходится (данные правили).
	DECRYPT_FAILED,  ## Не расшифровать (не тот пароль или порча).
}

var status: int = Status.OK
var data: Dictionary = {}
var from_version: int = 1
var message: String = ""

func _init(p_status: int = Status.OK, p_message: String = "") -> void:
	status = p_status
	message = p_message

func is_ok() -> bool:
	return status == Status.OK

## Нет файла - это нормальный кейс "новая игра", а не сбой.
func is_new_game() -> bool:
	return status == Status.NO_FILE

func status_name() -> String:
	return Status.keys()[status]
