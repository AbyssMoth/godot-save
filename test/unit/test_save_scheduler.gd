## Планировщик: mark_dirty/flush пишет текущее значение, flush без dirty не пишет.
## (c) 2026 Abyss Moth / RimuruDev. MIT.
extends AmSaveTest

const PATH := "user://_save_test3.dat"

func _service() -> AmSaveService:
	var c := AmSaveConfig.new(PATH)
	c.debug_copy = false
	return AmSaveService.new(c)

func after_each() -> void:
	_service().delete()

func test_mark_dirty_and_flush() -> void:
	var svc := _service()
	var sched := AmSaveScheduler.new()
	var coins := [0]
	sched.setup(svc, func(): return {"coins": coins[0]})
	assert_false(sched.is_dirty(), "сначала не dirty")
	coins[0] = 50
	sched.mark_dirty()
	assert_true(sched.is_dirty(), "после mark_dirty")
	sched.flush()
	assert_false(sched.is_dirty(), "после flush не dirty")
	var r := svc.load()
	assert_true(r.is_ok(), "flush записал файл")
	assert_eq(int(r.data.get("coins")), 50, "записалось текущее значение провайдера")
	sched.free()

func test_flush_without_dirty_is_noop() -> void:
	var svc := _service()
	svc.delete()
	var sched := AmSaveScheduler.new()
	sched.setup(svc, func(): return {"coins": 1})
	sched.flush()   # не dirty -> ничего не пишем
	assert_false(svc.exists(), "flush без изменений не создаёт файл")
	sched.free()

func test_throttle_coalesces_marks() -> void:
	var svc := _service()
	var sched := AmSaveScheduler.new()
	var writes := [0]
	sched.setup(svc, func(): writes[0] += 1; return {"n": writes[0]})
	# 100 пометок подряд - это одно состояние dirty, без записей
	for i in 100:
		sched.mark_dirty()
	assert_eq(writes[0], 0, "100 mark_dirty не вызвали ни одной записи")
	sched.flush()
	assert_eq(writes[0], 1, "записал ровно один раз")
	sched.free()
