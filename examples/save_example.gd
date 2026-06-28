## Пример использования godot-save. Повесь на Node, запусти сцену, смотри консоль.
## Можешь удалить папку examples/ - на работу аддона не влияет.
##
## (c) 2026 Abyss Moth / RimuruDev. MIT.
extends Node

const PATH := "user://save_example.dat"

# Любой объект с serialize() -> Dictionary и deserialize(Dictionary).
# Тут простой класс; в реальном проекте это может быть ReactiveModel из godot-reactive.
class Progress:
	var coins := 0
	var level := 1

	func serialize() -> Dictionary:
		return {"coins": coins, "level": level}

	func deserialize(data: Dictionary) -> void:
		coins = int(data.get("coins", 0))
		level = int(data.get("level", 1))

var _progress := Progress.new()
var _service: AmSaveService
var _scheduler: AmSaveScheduler

func _ready() -> void:
	var config := AmSaveConfig.new(PATH)
	config.hmac_key = "change-me-per-project"   # ловит правку файла
	config.password = ""                        # задай пароль для AES-шифрования
	config.autosave_interval = 5.0              # авто-сейв не чаще раза в 5 сек

	_service = AmSaveService.new(config)

	# Загрузка со стадиями - видно, что именно случилось.
	var result := _service.load()
	match result.status:
		AmSaveResult.Status.OK:
			_progress.deserialize(result.data)
			print("загрузка ок: coins=", _progress.coins)
		AmSaveResult.Status.NO_FILE:
			print("новая игра (файла нет)")
		AmSaveResult.Status.TAMPERED:
			print("файл правили, откат к новой игре")
		_:
			print("проблема сейва: ", result.status_name(), " ", result.message)

	# Планировщик: высокочастотные изменения помечают dirty, на диск пишем редко.
	_scheduler = AmSaveScheduler.new()
	add_child(_scheduler)
	_scheduler.setup(_service, func(): return _progress.serialize())

	# Имитация кликера: 100 "монет" за кадр, но ни одной записи на диск.
	for _i in 100:
		_progress.coins += 1
		_scheduler.mark_dirty()
	print("после 100 изменений файла ещё нет, всё в памяти")

	# Обычно flush делает throttle или уход приложения в фон, тут вызовем вручную.
	_scheduler.flush()
	print("после flush сохранено: coins=", _progress.coins)
