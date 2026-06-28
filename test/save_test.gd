## Базовый класс юнит-теста для godot-save (без зависимостей).
## Наследуй и пиши методы test_*(). Ассерты копят результат, не роняя прогон.
##
## (c) 2026 Abyss Moth / RimuruDev. MIT.
class_name AmSaveTest
extends RefCounted

var _results: Array = []

func get_results() -> Array:
	return _results

func assert_true(c: bool, m: String = "") -> void:
	_put(c, "assert_true", m, "(got false)")

func assert_false(c: bool, m: String = "") -> void:
	_put(not c, "assert_false", m, "(got true)")

func assert_eq(a: Variant, b: Variant, m: String = "") -> void:
	_put(a == b, "assert_eq", m, "(got %s, expected %s)" % [a, b])

func assert_ne(a: Variant, b: Variant, m: String = "") -> void:
	_put(a != b, "assert_ne", m, "(both %s)" % [a])

func assert_null(v: Variant, m: String = "") -> void:
	_put(v == null, "assert_null", m, "(got %s)" % [v])

func assert_not_null(v: Variant, m: String = "") -> void:
	_put(v != null, "assert_not_null", m, "(got null)")

func _put(passed: bool, kind: String, m: String, detail: String) -> void:
	var label := kind if m.is_empty() else (kind + ": " + m)
	if passed:
		_results.append({"passed": true, "msg": label})
	else:
		_results.append({"passed": false, "msg": label + " " + detail})
