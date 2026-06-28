## Конфиг сейв-сервиса. Создаётся в коде (обычно в точке входа проекта).
##
## (c) 2026 Abyss Moth / RimuruDev. MIT.
class_name AmSaveConfig
extends RefCounted

## Куда сохранять. По умолчанию user://database.json.
var path: String = "user://database.json"

## Пароль AES-шифрования. Пусто = без шифрования.
## Важно: клиентский ключ это deterrence, а не настоящая защита (ключ есть в бинаре).
var password: String = ""

## Ключ HMAC-подписи. Ловит правку файла руками. Пусто = без подписи.
var hmac_key: String = ""

## Версия формата (пишется в конверт). Миграции - на стороне твоей модели.
var version: int = 1

## Авто-сейв не чаще раза в N секунд (для AmSaveScheduler). 0 = только вручную/по событиям.
var autosave_interval: float = 5.0

## В редакторе писать НЕшифрованную копию рядом (path + ".debug.json"), чтобы читать глазами.
var debug_copy: bool = true

## Опц. миграция при загрузке, если версия файла отличается от version.
## Callable(data: Dictionary, from_version: int) -> Dictionary.
var migrate: Callable = Callable()

func _init(p_path: String = "user://database.json") -> void:
	path = p_path

func use_encryption() -> bool:
	return not password.is_empty()

func use_hmac() -> bool:
	return not hmac_key.is_empty()
