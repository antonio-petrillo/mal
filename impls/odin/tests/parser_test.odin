package mal_test

import "core:testing"

import "mal:mal"

test_expected_ast :: proc(t: ^testing.T, source, test_name: string, expected: []mal.Value, loc := #caller_location) {
	ast, err := mal.read_str(source, test_name)
	defer {
		for node in ast {
			mal.delete_value(node)
		}
		delete(ast)
	}
	if !testing.expect_value(t, err, .None, loc = loc) { return }
	if !testing.expect_value(t, len(ast), len(expected), loc = loc) { return }

	for got, idx in ast {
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
	list := make(mal.List)
	defer delete(list)
	expected := [?]mal.Value{list}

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
	list := make(mal.List)
	defer delete(list)
	append(&list, mal.Symbol("+"))
	append(&list, i64(1))
	append(&list, i64(2))
	append(&list, i64(-42))
	expected := [?]mal.Value{
		list,
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_simple_vector :: proc(t: ^testing.T) {
	source := "[1 2 -42]"
	vector := make(mal.Vector)
	defer delete(vector)
	append(&vector, i64(1))
	append(&vector, i64(2))
	append(&vector, i64(-42))
	expected := [?]mal.Value{
		vector,
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_simple_map :: proc(t: ^testing.T) {
	source := `{:key1 1 "key2" 42 '(1 2 3) [4 5 6]}`
	hmap: mal.Map
	hmap.keys = make([dynamic]mal.Value)
	hmap.values = make([dynamic]mal.Value)
	quoted := make(mal.List)
	list := make(mal.List)
	vector := make(mal.Vector)
	defer {
		delete(hmap.keys)
		delete(hmap.values)
		delete(quoted)
		delete(list)
		delete(vector)
	}

	append(&hmap.keys, mal.Keyword(":key1"))
	append(&hmap.values, i64(1))

	append(&hmap.keys, string("key2"))
	append(&hmap.values, i64(42))

	append(&list, i64(1))
	append(&list, i64(2))
	append(&list, i64(3))

	append(&quoted, mal.Symbol("quote"))
	append(&quoted, list)

	append(&vector, i64(4))
	append(&vector, i64(5))
	append(&vector, i64(6))

	append(&hmap.keys, quoted)
	append(&hmap.values, vector)

	expected := [?]mal.Value{
		hmap,
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_quote :: proc(t: ^testing.T) {
	source := "'a"

	quote := make(mal.List)

	defer delete(quote)

	append(&quote, mal.Symbol("quote"))
	append(&quote, mal.Symbol("a"))

	expected := [?]mal.Value{
		quote,
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_quasi_quote :: proc(t: ^testing.T) {
	source := "`a"

	quasi_quote := make(mal.List)

	defer delete(quasi_quote)

	append(&quasi_quote, mal.Symbol("quasiquote"))
	append(&quasi_quote, mal.Symbol("a"))

	expected := [?]mal.Value{
		quasi_quote,
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_unquote :: proc(t: ^testing.T) {
	source := "~a"

	unquote := make(mal.List)

	defer delete(unquote)

	append(&unquote, mal.Symbol("unquote"))
	append(&unquote, mal.Symbol("a"))

	expected := [?]mal.Value{
		unquote,
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_deref :: proc(t: ^testing.T) {
	source := "@a"

	deref := make(mal.List)

	defer delete(deref)

	append(&deref, mal.Symbol("deref"))
	append(&deref, mal.Symbol("a"))

	expected := [?]mal.Value{
		deref,
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_splice_unquote :: proc(t: ^testing.T) {
	source := "~@a"

	splice_unquote := make(mal.List)

	defer delete(splice_unquote)

	append(&splice_unquote, mal.Symbol("splice-unquote"))
	append(&splice_unquote, mal.Symbol("a"))

	expected := [?]mal.Value{
		splice_unquote,
	}

	test_expected_ast(t, source, #procedure, expected[:])
}

@(test)
test_parse_meta :: proc(t: ^testing.T) {
	source := "^{:a 1 :b 2} [1 2 3]"

	meta := make(mal.List)
	vector := make(mal.Vector)
	hmap: mal.Map
	hmap.keys = make([dynamic]mal.Value)
	hmap.values = make([dynamic]mal.Value)
	defer {
		delete(meta)
		delete(vector)
		delete(hmap.keys)
		delete(hmap.values)
	}

	append(&hmap.keys, mal.Keyword(":a"))
	append(&hmap.values, i64(1))
	append(&hmap.keys, mal.Keyword(":b"))
	append(&hmap.values, i64(2))

	append(&vector, i64(1))
	append(&vector, i64(2))
	append(&vector, i64(3))

	append(&meta, mal.Symbol("with-meta"))
	append(&meta, vector)
	append(&meta, hmap)

	expected := [?]mal.Value{
		meta,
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

	context.allocator = context.temp_allocator
	defer free_all(context.temp_allocator)

	func := make(mal.List)
	lambda := make(mal.List)
	args := make(mal.List)
	ifform := make(mal.List)
	cond := make(mal.List)
	plus := make(mal.List)
	branch1 := make(mal.List)
	branch2 := make(mal.List)
	sub1 := make(mal.List)
	sub2 := make(mal.List)

	append(&sub1, mal.Symbol("-"))
	append(&sub1, mal.Symbol("n"))
	append(&sub1, i64(1))

	append(&sub2, mal.Symbol("-"))
	append(&sub2, mal.Symbol("n"))
	append(&sub2, i64(2))

	append(&branch1, mal.Symbol("fib"))
	append(&branch1, sub1)

	append(&branch2, mal.Symbol("fib"))
	append(&branch2, sub2)

	append(&cond, mal.Symbol("<="))
	append(&cond, mal.Symbol("n"))
	append(&cond, i64(1))

	append(&plus, mal.Symbol("+"))
	append(&plus, branch1)
	append(&plus, branch2)

	append(&ifform, mal.Symbol("if"))
	append(&ifform, cond)
	append(&ifform, mal.Symbol("n"))
	append(&ifform, plus)

	append(&args, mal.Symbol("n"))

	append(&lambda, mal.Symbol("fn*"))
	append(&lambda, args)
	append(&lambda, ifform)

	append(&func, mal.Symbol("def!"))
	append(&func, mal.Symbol("fib"))
	append(&func, lambda)
	expected := [?]mal.Value {
		func,
	}
	test_expected_ast(t, source, #procedure, expected[:])
}
