package mal_test

import "core:testing"

import "mal:mal"

@(test)
test_expect_eof_on_empty_source :: proc(t: ^testing.T) {
	lexer: mal.Lexer
	mal.lexer_init(&lexer, #procedure, "")

	tok, err := mal.get_token(&lexer)
	if testing.expect_value(t, err, .None) { return }
	testing.expect_value(t, tok.kind, .EOF)
	tok, err = mal.get_token(&lexer)
	if testing.expect_value(t, err, .None) { return }
	testing.expect_value(t, tok.kind, .EOF)
}

test_expected_tokens :: proc(t: ^testing.T, lexer: ^mal.Lexer, expected: []mal.Token, loc := #caller_location) {
	for tok in expected {
		got, err := mal.peek_token(lexer)
		if testing.expect_value(t, err, .None, loc = loc) { return }
		testing.expect_value(t, got.kind, tok.kind, loc = loc)
		testing.expect_value(t, got.text, tok.text, loc = loc)

		got, err = mal.get_token(lexer)
		if testing.expect_value(t, err, .None, loc = loc) { return }
		testing.expect_value(t, got.kind, tok.kind, loc = loc)
		testing.expect_value(t, got.text, tok.text, loc = loc)
	}
	got_eof, err_on_eof := mal.get_token(lexer)
	if testing.expect_value(t, err_on_eof, .None, loc = loc) { return }
	testing.expect_value(t, got_eof.kind, .EOF, loc = loc)
}

@(test)
test_lex_numbers :: proc(t: ^testing.T) {
	data := "(+ 1 2 -42)"
	lexer: mal.Lexer
	mal.lexer_init(&lexer, #procedure, data)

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
	mal.lexer_init(&lexer, #procedure, data)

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
	mal.lexer_init(&lexer, #procedure, data)

	expected := [?]mal.Token{
		{ kind = .Quote, text = "'" },
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Symbol, text = "+" },
		{ kind = .Symbol, text = "-" },
		{ kind = .Symbol, text = "/" },
		{ kind = .String, text = `asdf` },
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
	mal.lexer_init(&lexer, #procedure, data)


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
:keyword
"another string"
"multi
line"
"\"quoted string\""
```
	lexer: mal.Lexer
	mal.lexer_init(&lexer, #procedure, data)


	expected := [?]mal.Token{
		{ kind = .String, text = `simple string` },
		{ kind = .Symbol, text = "symbol" },
		{ kind = .Keyword, text = ":keyword" },
		{ kind = .String, text = `another string` },
		{ kind = .String, text = "multi\nline" },
		{ kind = .String, text = `\"quoted string\"` },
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
	mal.lexer_init(&lexer, #procedure, data)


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
test_lex_atoms :: proc(t: ^testing.T) {
	data := ```
"string"
symbol
123
true
false
nil
```
	lexer: mal.Lexer
	mal.lexer_init(&lexer, #procedure, data)


	expected := [?]mal.Token{
		{ kind = .String, text = "string" },
		{ kind = .Symbol, text = "symbol" },
		{ kind = .Number, text = "123" },
		{ kind = .True, text = "true" },
		{ kind = .False, text = "false" },
		{ kind = .Nil, text = "nil" },
	}

	test_expected_tokens(t, &lexer, expected[:])
}


@(test)
test_lex_ignore_comments :: proc(t: ^testing.T) {
	data := ```
"string" ; this is a string
symbol   ; this is a symbol
123      ; this is a number
true     ; this is boolean true
false    ; this is boolean false
nil      ; this is nil value
```
	lexer: mal.Lexer
	mal.lexer_init(&lexer, #procedure, data)


	expected := [?]mal.Token{
		{ kind = .String, text = "string" },
		{ kind = .Symbol, text = "symbol" },
		{ kind = .Number, text = "123" },
		{ kind = .True, text = "true" },
		{ kind = .False, text = "false" },
		{ kind = .Nil, text = "nil" },
	}

	test_expected_tokens(t, &lexer, expected[:])
}

@(test)
test_lex_all_kind_of_tokens :: proc(t: ^testing.T) {
	data := """
\"string\"
symbol
123
true
false
nil
:keyword
()
[]
{}
' ` @ ~ ~@ ^
"""
	lexer: mal.Lexer
	mal.lexer_init(&lexer, #procedure, data)

	expected := [?]mal.Token{
		{ kind = .String, text = "string" },
		{ kind = .Symbol, text = "symbol" },
		{ kind = .Number, text = "123" },
		{ kind = .True, text = "true" },
		{ kind = .False, text = "false" },
		{ kind = .Nil, text = "nil" },
		{ kind = .Keyword, text = ":keyword" },
		{ kind = .Left_Paren, text = "(" },
		{ kind = .Right_Paren, text = ")" },
		{ kind = .Left_Bracket, text = "[" },
		{ kind = .Right_Bracket, text = "]" },
		{ kind = .Left_Curly, text = "{" },
		{ kind = .Right_Curly, text = "}" },
		{ kind = .Quote, text = "'" },
		{ kind = .Quasi_Quote, text = "`" },
		{ kind = .Deref, text = "@" },
		{ kind = .Unquote, text = "~" },
		{ kind = .Splice_Unquote, text = "~@" },
		{ kind = .Meta, text = "^" },
	}

	test_expected_tokens(t, &lexer, expected[:])
}

@(test)
test_expect_error_on_unclosed_string_literal :: proc(t: ^testing.T) {
	lexer: mal.Lexer
	mal.lexer_init(&lexer, #procedure, `"unclosed`)

	tok, err := mal.get_token(&lexer)
	testing.expect_value(t, err, .Unterminated_String)
}


@(test)
test_expect_error_on_wrong_char_escape :: proc(t: ^testing.T) {
	lexer: mal.Lexer
	mal.lexer_init(&lexer, #procedure, `"this not valid \z"`)

	tok, err := mal.get_token(&lexer)
	testing.expect_value(t, err, .Wrong_Escape)
}
