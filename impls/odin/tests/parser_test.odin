package mal_test

import "core:testing"

import "mal:mal"

test_expected_ast :: proc(t: ^testing.T, source, test_name: string, expected: []mal.Mal_Value, loc := #caller_location) {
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
	expected := [?]mal.Mal_Value{}
	test_expected_ast(t, "", "<test parse empty source>", expected[:])
}

@(test)
test_expect_read_atoms :: proc(t: ^testing.T) {
	source := `"str" symbol 123 -123`
	expected := [?]mal.Mal_Value{
		string("str"),
		mal.Symbol("symbol"),
		123,
		-123,
	}

	test_expected_ast(t, source, "<test parse atoms>", expected[:])
}

@(test)
test_parse_empty_list :: proc(t: ^testing.T) {
	source := "( )"
	list := make(mal.Mal_List)
	defer delete(list)
	expected := [?]mal.Mal_Value{list}

	test_expected_ast(t, source, "<test empty simple list>", expected[:])
}

@(test)
test_parse_unbalanced_paren_result_in_error :: proc(t: ^testing.T) {
	source := "(+ 1 2"

	_, err := mal.read_str(source, "<test result in error if unbalanced paren>")
	testing.expect_value(t, err, .Unbalanced_Parentheses)
}

@(test)
test_parse_simple_list :: proc(t: ^testing.T) {
	source := "(+ 1 2 -42)"
	list := make(mal.Mal_List)
	defer delete(list)
	append(&list, mal.Symbol("+"))
	append(&list, i64(1))
	append(&list, i64(2))
	append(&list, i64(-42))
	expected := [?]mal.Mal_Value{
		list,
	}

	test_expected_ast(t, source, "<test parse simple list>", expected[:])
}
