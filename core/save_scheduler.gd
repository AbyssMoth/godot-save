## Троттлинг записи. Реактивные изменения помечают dirty (дёшево), на диск пишем
## не чаще раза в autosave_interval, плюс гарантированный сброс при уходе приложения
## в фон / выходе. Так 100 изменений в минуту НЕ дают 100 записей.
##
## Добавь ноду в дерево (например, под точкой входа), отдай ей AmSaveService и провайдер
## данных, и зови mark_dirty() при изменениях:
##   scheduler.setup(service, func(): return progress.serialize())
##   # где-то при изменении: scheduler.mark_dirty()
##
## (c) 2026 Abyss Moth / RimuruDev. MIT.
class_name AmSaveScheduler
extends Node

signal saved()

var _service: AmSaveService
var _data_provider: Callable
var _interval: float = 5.0

var _dirty: bool = false
var _since_dirty: float = 0.0

## service - готовый AmSaveService; data_provider - Callable() -> Dictionary (что сохранять).
func setup(service: AmSaveService, data_provider: Callable) -> void:
	_service = service
	_data_provider = data_provider
	if service != null and service.config() != null:
		_interval = service.config().autosave_interval

## Пометить, что есть несохранённые изменения. Дёшево, зови сколько угодно.
func mark_dirty() -> void:
	if not _dirty:
		_dirty = true
		_since_dirty = 0.0

## Записать сейчас, если есть несохранённые изменения.
func flush() -> void:
	if not _dirty or _service == null or not _data_provider.is_valid():
		return
	_dirty = false
	_since_dirty = 0.0
	var data: Variant = _data_provider.call()
	if typeof(data) == TYPE_DICTIONARY:
		_service.save(data)
		saved.emit()

func is_dirty() -> bool:
	return _dirty

func _process(delta: float) -> void:
	if not _dirty or _interval <= 0.0:
		return
	_since_dirty += delta
	if _since_dirty >= _interval:
		flush()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST \
		or what == NOTIFICATION_WM_GO_BACK_REQUEST \
		or what == NOTIFICATION_EXIT_TREE \
		or what == MainLoop.NOTIFICATION_APPLICATION_PAUSED:
		flush()
