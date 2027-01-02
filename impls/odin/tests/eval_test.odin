package mal_test

import "core:testing"

import "mal:mal"

test_expected_value :: proc(t: ^testing.T, source, test_name: string, expected: []mal.Value, loc := #caller_location) {
	asts, err := mal.read_str(source, test_name)
	if !testing.expect_value(t, err, .None, loc = loc) {
		return
	}
	defer {
		for ast in asts {
			mal.release(ast)
		}
		delete(asts)
	}

	env := mal.env_top_level_make()
	defer mal.env_destroy(env)

	for ast, i in asts {
		got, err_eval := mal.eval(ast, env)
		if !testing.expect_value(t, err_eval, .None, loc = loc) {
			return
		}
		expected_val := expected[i]
		if !testing.expect(t, mal.value_equal(got, expected_val)) {
			return
		}
		mal.release(got)
	}
}

@(test)
test_eval_number :: proc(t: ^testing.T) {
	source := "1 2 3 4 -5"

	expected := [?]mal.Value{
		i64(1),
		i64(2),
		i64(3),
		i64(4),
		i64(-5),
	}

	test_expected_value(t, source, #procedure, expected[:])
}

@(test)
test_eval_strings_backed_type :: proc(t: ^testing.T) {
	source := `"str" sym :kwd`

	expected := [?]mal.Value{
		string("str"),
		mal.Symbol("sym"),
		mal.Keyword(":kwd"),
	}

	test_expected_value(t, source, #procedure, expected[:])
}

@(test)
test_eval_add_func :: proc(t: ^testing.T) {
	source := `
(+ 0)
(+ 1)
(+ 1 -2)
(+ 31 10 1)
(+ 1 2 3 4 5 6 7 8 9 10)
`

	expected := [?]mal.Value{
		i64(0),
		i64(1),
		i64(-1),
		i64(42),
		i64(55),
	}

	test_expected_value(t, source, #procedure, expected[:])
}

@(test)
test_eval_sub_func :: proc(t: ^testing.T) {
	source := `
(- 0)
(- 1)
(- -1 -2)
(- 31 10 1)
(- 0 1 2 3 4 5 6 7 8 9 10)
`

	expected := [?]mal.Value{
		i64(0),
		i64(-1),
		i64(1),
		i64(20),
		i64(-55),
	}

	test_expected_value(t, source, #procedure, expected[:])
}

@(test)
test_eval_mul_func :: proc(t: ^testing.T) {
	source := `
(* 0)
(* 1)
(* 1 -2)
(* 31 10 1)
(* 1 2 3 4 5 6 7 8 9 10)
`

	expected := [?]mal.Value{
		i64(0),
		i64(1),
		i64(-2),
		i64(310),
		i64(3628800),
	}

	test_expected_value(t, source, #procedure, expected[:])
}

@(test)
test_eval_div_func :: proc(t: ^testing.T) {
	source := `
(/ 1)
(/ 2)
(/ 10 -2)
(/ 31 10 1)
(/ 1000000 10 10 10 10 10 10)
`

	expected := [?]mal.Value{
		i64(1),
		i64(0),
		i64(-5),
		i64(3),
		i64(1),
	}

	test_expected_value(t, source, #procedure, expected[:])
}

@(test)
test_eval_div_with_zero_at_denominator_result_in_error :: proc(t: ^testing.T) {
	source := `
(/ 0)
(/ 1 0)
(/ 0 0)
`

	asts, err_parse := mal.read_str(source, #procedure)
	defer {
		for ast in asts {
			mal.release(ast)
		}
		delete(asts)
	}
	if !testing.expect_value(t, err_parse, .None) {
		return
	}

	env := mal.env_top_level_make()
	defer mal.env_destroy(env)

	for ast in asts {
		val, err_eval := mal.eval(ast, env)
		testing.expect(t, mal.value_equal(val, mal.NIL))
		testing.expect_value(t, err_eval, .Division_By_Zero)
	}
}

@(test)
test_nested_simple_math_expressions :: proc(t: ^testing.T) {
	source := `
(+ 1 2 3 (* 2 2) (+ 2 3))

(/ 6 (* 3 2 1))

(+ (+ (/ 40 2) 1)
   (* 3 7)

(* (/ 0 1)
   (* 1 2 3 4 5 6 7 8 9 10)))
`

	expected := [?]mal.Value{
		i64(15),
		i64(1),
		i64(42),
		i64(0),
	}

	test_expected_value(t, source, #procedure, expected[:])
}

@(test)
test_eval_vector :: proc(t: ^testing.T) {
	source := `
[1 2 3]

[1 2 (+ 1 2)]

[1 2 (+ 1 2 (- (/ 1 2)))]
`
	vec: [dynamic; 3]mal.Value
	append(&vec, i64(1))
	append(&vec, i64(2))
	append(&vec, i64(3))

	expected := [?]mal.Value {
		mal.Vector(vec[:]),
		mal.Vector(vec[:]),
		mal.Vector(vec[:]),
	}

	test_expected_value(t, source, #procedure, expected[:])
}


@(test)
test_eval_map :: proc(t: ^testing.T) {
	source := `
{:k1 1 :k2 2 :k3 3}

{:k1 1 :k2 2 :k3 (+ 1 2) }

{:k1 1 :k2 2 :k3 (+ 1 2 (- (/ 1 2)))}
`
	keys: [dynamic; 3]mal.Value
	values: [dynamic; 3]mal.Value

	append(&keys, mal.Keyword(":k1"))
	append(&keys, mal.Keyword(":k2"))
	append(&keys, mal.Keyword(":k3"))

	append(&values, i64(1))
	append(&values, i64(2))
	append(&values, i64(3))

	hmap := mal.Map{
		keys = keys[:],
		values = values[:],
	}

	expected := [?]mal.Value {
		hmap,
		hmap,
		hmap,
	}

	test_expected_value(t, source, #procedure, expected[:])
}
