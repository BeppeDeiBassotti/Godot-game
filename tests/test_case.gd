class_name TestCase
extends RefCounted
## Base minima per i test (nessun addon richiesto).
## Ogni file in tests/unit/ estende TestCase; ogni metodo che inizia con
## "test_" viene eseguito da tests/run_tests.gd su un'istanza nuova.

var failures: Array[String] = []


func assert_true(cond: bool, msg := "atteso true") -> void:
	if not cond:
		failures.append(msg)


func assert_false(cond: bool, msg := "atteso false") -> void:
	if cond:
		failures.append(msg)


func assert_eq(actual: Variant, expected: Variant, msg := "") -> void:
	if actual != expected:
		failures.append("%s atteso <%s>, ottenuto <%s>" % [msg, expected, actual])


func assert_almost(actual: float, expected: float, tolerance := 0.001, msg := "") -> void:
	if absf(actual - expected) > tolerance:
		failures.append("%s atteso ~%s, ottenuto %s" % [msg, expected, actual])


func assert_not_null(value: Variant, msg := "atteso non null") -> void:
	if value == null:
		failures.append(msg)


## RNG con seme fisso: i test devono essere deterministici.
func seeded_rng(seed_value := 1234) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng
