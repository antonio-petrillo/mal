package mal_test

import "core:testing"

import "mal:mal"

test_expected_ast :: proc(t: ^testing.T, source, test_name: string, expected: []mal.Value, loc := #caller_location) {
	asts, err := mal.read_str(source, test_name)
	if !testing.expect_value(t, err, nil) {
		return
	}

	defer {
		for ast in asts {
			mal.release(ast)
		}
		delete(asts)
	}
	if !testing.expect_value(t, err, .None, loc = loc) { return }
	if !testing.expect_value(t, len(asts), len(expected), loc = loc) { return }

	for got, idx in asts {
		expected_ast := expected[idx]
		if !testing.expect(t, mal.value_equal(got, expected_ast), loc = loc) { return }
	}
}

@(test)
test_expect_empty_ast_from_empty_source :: proc(t: ^testing.T) {
	expected := [?]mal.Value{}
	test_expected_ast(t, "", #procedure, expected[:])
}

@(test)
test_expect_read_atoms :: proc(t: ^testing.T) {
	source := `"str" symbol 123 -123`
	expected := [?]mal.Value{
		string("str"),
		mal.Symbol("symbol"),
		123,
		-123,
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_empty_list :: proc(t: ^testing.T) {
	source := "( )"
	list := make([dynamic]mal.Value)
	defer delete(list)
	expected := [?]mal.Value{mal.List(list[:])}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_unbalanced_paren_result_in_error :: proc(t: ^testing.T) {
	source := "(+ 1 2"

	_, err := mal.read_str(source, #procedure)
	testing.expect_value(t, err, .Unbalanced_Parentheses)
}

@(test)
test_parse_simple_list :: proc(t: ^testing.T) {
	source := "(+ 1 2 -42)"
	list := make([dynamic]mal.Value)
	defer delete(list)
	append(&list, mal.Symbol("+"))
	append(&list, i64(1))
	append(&list, i64(2))
	append(&list, i64(-42))
	expected := [?]mal.Value{
		mal.List(list[:]),
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_simple_vector :: proc(t: ^testing.T) {
	source := "[1 2 -42]"
	vector := make([dynamic]mal.Value)
	defer delete(vector)
	append(&vector, i64(1))
	append(&vector, i64(2))
	append(&vector, i64(-42))
	expected := [?]mal.Value{
		mal.Vector(vector[:]),
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_simple_map :: proc(t: ^testing.T) {
	source := `{:key1 1 "key2" 42 '(1 2 3) [4 5 6]}`
	hmap: mal.Map
	keys := make([dynamic]mal.Value)
	values := make([dynamic]mal.Value)
	quoted := make([dynamic]mal.Value)
	list := make([dynamic]mal.Value)
	vector := make([dynamic]mal.Value)
	defer {
		delete(keys)
		delete(values)
		delete(quoted)
		delete(list)
		delete(vector)
	}

	append(&keys, mal.Keyword(":key1"))
	append(&values, i64(1))

	append(&keys, string("key2"))
	append(&values, i64(42))

	append(&list, i64(1))
	append(&list, i64(2))
	append(&list, i64(3))

	append(&quoted, mal.Symbol("quote"))
	append(&quoted, mal.List(list[:]))

	append(&vector, i64(4))
	append(&vector, i64(5))
	append(&vector, i64(6))

	append(&keys, mal.List(quoted[:]))
	append(&values, mal.Vector(vector[:]))

	expected := [?]mal.Value{
		mal.Map{
			keys = keys[:],
			values = values[:],
		},
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_quote :: proc(t: ^testing.T) {
	source := "'a"

	quote := make([dynamic]mal.Value)

	defer delete(quote)

	append(&quote, mal.Symbol("quote"))
	append(&quote, mal.Symbol("a"))

	expected := [?]mal.Value{
		mal.List(quote[:]),
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_quasi_quote :: proc(t: ^testing.T) {
	source := "`a"

	quasi_quote := make([dynamic]mal.Value)

	defer delete(quasi_quote)

	append(&quasi_quote, mal.Symbol("quasiquote"))
	append(&quasi_quote, mal.Symbol("a"))

	expected := [?]mal.Value{
		mal.List(quasi_quote[:]),
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_unquote :: proc(t: ^testing.T) {
	source := "~a"

	unquote := make([dynamic]mal.Value)

	defer delete(unquote)

	append(&unquote, mal.Symbol("unquote"))
	append(&unquote, mal.Symbol("a"))

	expected := [?]mal.Value{
		mal.List(unquote[:]),
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_deref :: proc(t: ^testing.T) {
	source := "@a"

	deref := make([dynamic]mal.Value)

	defer delete(deref)

	append(&deref, mal.Symbol("deref"))
	append(&deref, mal.Symbol("a"))

	expected := [?]mal.Value{
		mal.List(deref[:]),
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_splice_unquote :: proc(t: ^testing.T) {
	source := "~@a"

	splice_unquote := make([dynamic]mal.Value)

	defer delete(splice_unquote)

	append(&splice_unquote, mal.Symbol("splice-unquote"))
	append(&splice_unquote, mal.Symbol("a"))

	expected := [?]mal.Value{
		mal.List(splice_unquote[:]),
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_meta :: proc(t: ^testing.T) {
	source := "^{:a 1 :b 2} [1 2 3]"

	meta := make([dynamic]mal.Value)
	vector := make([dynamic]mal.Value)
	keys := make([dynamic]mal.Value)
	values := make([dynamic]mal.Value)
	defer {
		delete(meta)
		delete(vector)
		delete(keys)
		delete(values)
	}

	append(&keys, mal.Keyword(":a"))
	append(&values, i64(1))
	append(&keys, mal.Keyword(":b"))
	append(&values, i64(2))

	append(&vector, i64(1))
	append(&vector, i64(2))
	append(&vector, i64(3))

	append(&meta, mal.Symbol("with-meta"))
	append(&meta, mal.Vector(vector[:]))
	append(&meta, mal.Map{
		keys = keys[:],
		values = values[:],
	})

	expected := [?]mal.Value{
		mal.List(meta[:]),
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_fibonacci_func :: proc(t: ^testing.T) {
	source := `
(def! fib
 (fn* (n)
  (if (<= n 1)
	n
	(+ (fib (- n 1))
	   (fib (- n 2))))))
`


	func    := make([dynamic]mal.Value)
	lambda  := make([dynamic]mal.Value)
	args    := make([dynamic]mal.Value)
	ifform  := make([dynamic]mal.Value)
	cond    := make([dynamic]mal.Value)
	plus    := make([dynamic]mal.Value)
	branch1 := make([dynamic]mal.Value)
	branch2 := make([dynamic]mal.Value)
	sub1    := make([dynamic]mal.Value)
	sub2    := make([dynamic]mal.Value)

	defer {
		delete(func)
		delete(lambda)
		delete(args)
		delete(ifform)
		delete(cond)
		delete(plus)
		delete(branch1)
		delete(branch2)
		delete(sub1)
		delete(sub2)
	}

	append(&sub1, mal.Symbol("-"))
	append(&sub1, mal.Symbol("n"))
	append(&sub1, i64(1))

	append(&sub2, mal.Symbol("-"))
	append(&sub2, mal.Symbol("n"))
	append(&sub2, i64(2))

	append(&branch1, mal.Symbol("fib"))
	append(&branch1, mal.List(sub1[:]))

	append(&branch2, mal.Symbol("fib"))
	append(&branch2, mal.List(sub2[:]))

	append(&cond, mal.Symbol("<="))
	append(&cond, mal.Symbol("n"))
	append(&cond, i64(1))

	append(&plus, mal.Symbol("+"))
	append(&plus, mal.List(branch1[:]))
	append(&plus, mal.List(branch2[:]))

	append(&ifform, mal.Symbol("if"))
	append(&ifform, mal.List(cond[:]))
	append(&ifform, mal.Symbol("n"))
	append(&ifform, mal.List(plus[:]))

	append(&args, mal.Symbol("n"))

	append(&lambda, mal.Symbol("fn*"))
	append(&lambda, mal.List(args[:]))
	append(&lambda, mal.List(ifform[:]))

	append(&func, mal.Symbol("def!"))
	append(&func, mal.Symbol("fib"))
	append(&func, mal.List(lambda[:]))
	expected := [?]mal.Value {
		mal.List(func[:]),
	}
	test_expected_ast(t, source, #procedure, expected[:])
}
