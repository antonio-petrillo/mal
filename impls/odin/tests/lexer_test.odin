package mal_test

import "core:testing"

import "mal:mal"

test_expected_tokens :: proc(t: ^testing.T, lexer: ^mal.Lexer, expected: []mal.Token) {
	for tok in expected {
		got := mal.get_token(lexer)
		testing.expect_value(t, got.kind, tok.kind)
		testing.expect_value(t, got.text, tok.text)
	}
	got_eof := mal.get_token(lexer)
	testing.expect_value(t, got_eof.kind, .EOF)
}

@(test)
test_lex_numbers :: proc(t: ^testing.T) {
	data := "(+ 1 2 -42)"
	lexer: mal.Lexer
	mal.lexer_init(&lexer, "<test lex number>", data)

	expected := [?]mal.Token{
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "+" },
		{ kind = .Number, text = "1" },
		{ kind = .Number, text = "2" },
		{ kind = .Number, text = "-42" },
		{ kind = .Right_Paren, text = ")" },
	}

	test_expected_tokens(t, &lexer, expected[:])
}

@(test)
test_lex_more_numbers :: proc(t: ^testing.T) {
	data := `(list
 1 2 -42
 0 1 2 3 4 5 6 7 8 9
 -9 -8 -7 -6 -5 -4 -3 -2 -1 -0
 1337 -1337
)`
	lexer: mal.Lexer
	mal.lexer_init(&lexer, "<test lex more number>", data)

	expected := [?]mal.Token{
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "list" },
		{ kind = .Number, text = "1" },
		{ kind = .Number, text = "2" },
		{ kind = .Number, text = "-42" },
		{ kind = .Number, text = "0" },
		{ kind = .Number, text = "1" },
		{ kind = .Number, text = "2" },
		{ kind = .Number, text = "3" },
		{ kind = .Number, text = "4" },
		{ kind = .Number, text = "5" },
		{ kind = .Number, text = "6" },
		{ kind = .Number, text = "7" },
		{ kind = .Number, text = "8" },
		{ kind = .Number, text = "9" },
		{ kind = .Number, text = "-9" },
		{ kind = .Number, text = "-8" },
		{ kind = .Number, text = "-7" },
		{ kind = .Number, text = "-6" },
		{ kind = .Number, text = "-5" },
		{ kind = .Number, text = "-4" },
		{ kind = .Number, text = "-3" },
		{ kind = .Number, text = "-2" },
		{ kind = .Number, text = "-1" },
		{ kind = .Number, text = "-0" },
		{ kind = .Number, text = "1337" },
		{ kind = .Number, text = "-1337" },
		{ kind = .Right_Paren, text = ")" },
	}

	test_expected_tokens(t, &lexer, expected[:])
}

@(test)
test_lex_symbols :: proc(t: ^testing.T) {
	data := `'(+ - / "asdf")`
	lexer: mal.Lexer
	mal.lexer_init(&lexer, "<test lex symbol>", data)

	expected := [?]mal.Token{
		{ kind = .Quote, text = "'" },
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "+" },
		{ kind = .Symbol, text = "-" },
		{ kind = .Symbol, text = "/" },
		{ kind = .String, text = `"asdf"` },
		{ kind = .Right_Paren, text = ")" },
	}

	test_expected_tokens(t, &lexer, expected[:])
}

@(test)
test_lex_quotes_and_parentheses :: proc(t: ^testing.T) {
	data := """
()
[]
{}
' ` ~ ~@ @
"""
	lexer: mal.Lexer
	mal.lexer_init(&lexer, "<test lex symbol>", data)


	expected := [?]mal.Token{
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Right_Paren, text = ")" },
		{ kind = .Left_Bracket, text = "[" },
		{ kind = .Right_Bracket, text = "]" },
		{ kind = .Left_Curly, text = "{" },
		{ kind = .Right_Curly, text = "}" },
		{ kind = .Quote, text = "'" },
		{ kind = .Quasi_Quote, text = "`" },
		{ kind = .Unquote, text = "~" },
		{ kind = .Splice_Unquote, text = "~@" },
		{ kind = .Deref, text = "@" },
	}

	test_expected_tokens(t, &lexer, expected[:])
}

@(test)
test_lex_string :: proc(t: ^testing.T) {
	data := ```
"simple string"
symbol
:key
"another string"
"multi
line"
```
	lexer: mal.Lexer
	mal.lexer_init(&lexer, "<test lex strings and symbols>", data)


	expected := [?]mal.Token{
		{ kind = .String, text = `"simple string"` },
		{ kind = .Symbol, text = "symbol" },
		{ kind = .Symbol, text = ":key" },
		{ kind = .String, text = `"another string"` },
		{ kind = .String, text = "\"multi\nline\"" },
	}

	test_expected_tokens(t, &lexer, expected[:])
}

@(test)
test_lex_source_code :: proc(t: ^testing.T) {
	data := ```
(def! fib
 (fn* (n)
  (if (<= n 1)
    n
    (+ (fib (- n 1))
       (fib (- n 2))))))
```
	lexer: mal.Lexer
	mal.lexer_init(&lexer, "<test lex source code>", data)


	expected := [?]mal.Token{
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "def!" },
		{ kind = .Symbol, text = "fib" },
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "fn*" },
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "n" },
		{ kind = .Right_Paren, text = ")" },
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "if" },
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "<=" },
		{ kind = .Symbol, text = "n" },
		{ kind = .Number, text = "1" },
		{ kind = .Right_Paren, text = ")" },
		{ kind = .Symbol, text = "n" },
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "+" },
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "fib" },
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "-" },
		{ kind = .Symbol, text = "n" },
		{ kind = .Number, text = "1" },
		{ kind = .Right_Paren, text = ")" },
		{ kind = .Right_Paren, text = ")" },
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "fib" },
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "-" },
		{ kind = .Symbol, text = "n" },
		{ kind = .Number, text = "2" },
		{ kind = .Right_Paren, text = ")" },
		{ kind = .Right_Paren, text = ")" },
		{ kind = .Right_Paren, text = ")" },
		{ kind = .Right_Paren, text = ")" },
		{ kind = .Right_Paren, text = ")" },
		{ kind = .Right_Paren, text = ")" },
	}

	test_expected_tokens(t, &lexer, expected[:])
}

@(test)
test_peek_token_dont_advance_lexer :: proc(t: ^testing.T) {
	data := "a b c"
	lexer: mal.Lexer
	mal.lexer_init(&lexer, "<test peek token don't advance lexer>", data)

	got := mal.peek_token(&lexer)
	testing.expect_value(t, got.kind, .Symbol)
	testing.expect_value(t, got.text, "a")

	got = mal.get_token(&lexer)
	testing.expect_value(t, got.kind, .Symbol)
	testing.expect_value(t, got.text, "a")

	got = mal.peek_token(&lexer)
	testing.expect_value(t, got.kind, .Symbol)
	testing.expect_value(t, got.text, "b")

	got = mal.get_token(&lexer)
	testing.expect_value(t, got.kind, .Symbol)
	testing.expect_value(t, got.text, "b")

	got = mal.peek_token(&lexer)
	testing.expect_value(t, got.kind, .Symbol)
	testing.expect_value(t, got.text, "c")

	got = mal.get_token(&lexer)
	testing.expect_value(t, got.kind, .Symbol)
	testing.expect_value(t, got.text, "c")

	got = mal.get_token(&lexer)
	testing.expect_value(t, got.kind, .EOF)
}
