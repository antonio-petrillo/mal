package mal

import "core:fmt"
import "core:strconv"
import "core:strings"

read_str :: proc(input: string, filename: string = "repl") -> []Mal_Value {
	lexer: Lexer
	lexer_init(&lexer, filename, input)

	values := make([dynamic]Mal_Value)
	for tok := get_token(&lexer); tok.kind != .EOF; tok = get_token(&lexer) {
		append(&values, read_form(&lexer, tok))
	}

	return values[:]
}

read_form :: proc(lexer: ^Lexer, tok: Token) -> (val: Mal_Value) {
	#partial switch tok.kind {
	case .Left_Paren: val = read_list(lexer)
	case .Left_Bracket: val = read_vector(lexer)
	case .Left_Curly: val = read_map(lexer)
	case .Invalid, .EOF:  mal_error(lexer, tok, "unexpected token: %v", tok)
	case .Nil, .True, .False, .Number, .String, .Symbol:
		val = read_atom(lexer, tok)
	case .Right_Paren, .Right_Bracket, .Right_Curly:
		panic("right parentheses can't appear as top level form")
	case:
		fmt.panicf("token %v not implemented yet", tok)
	}
	return
}

read_atom :: proc(lexer: ^Lexer, tok: Token) -> (val: Mal_Value) {
	#partial switch tok.kind {
	case .Nil: val = NIL
	case .True: val = true
	case .False: val = false
	case .Number:
		value, ok := strconv.parse_i64_of_base(tok.text, 10)
		assert(ok) // the lexer already check that it is a valid number
		val = value
	case .String:
		val = strings.clone(tok.text)
	case .Symbol:
		val = Symbol(strings.clone(tok.text))
	case .Keyword:
		val = Keyword(strings.clone(tok.text))
	case: mal_error(lexer, tok, "unexpected token: %v", tok)
	}
	return
}

read_list :: proc(lexer: ^Lexer) -> Mal_Value {
	list := make(Mal_List)

	for tok := get_token(lexer); tok.kind != .Right_Paren; tok = get_token(lexer) {
		if tok.kind == .EOF {
			mal_error(lexer, tok, "Unterminated list")
		}
		val := read_form(lexer, tok)
		append(&list, val)
	}
	return list
}

read_vector :: proc(lexer: ^Lexer) -> Mal_Value {
	vector := make(Mal_Vector)

	for tok := get_token(lexer); tok.kind != .Right_Bracket; tok = get_token(lexer) {
		if tok.kind == .EOF {
			mal_error(lexer, tok, "Unterminated vector")
		}
		val := read_form(lexer, tok)
		append(&vector, val)
	}
	return vector
}

read_map :: proc(lexer: ^Lexer) -> Mal_Value {
	hmap: Mal_Map
	hmap.keys = make([dynamic]Mal_Value)
	hmap.values = make([dynamic]Mal_Value)

	for tok := get_token(lexer); tok.kind != .Right_Curly; tok = get_token(lexer) {
		if tok.kind == .EOF { mal_error(lexer, tok, "Unterminated map") }
		key := read_form(lexer, tok)
		append(&hmap.keys, key)

		tok = get_token(lexer)
		if tok.kind == .EOF { mal_error(lexer, tok, "Unterminated map, missing value for key") }
		val := read_form(lexer, tok)
		append(&hmap.values, val)
	}
	return hmap
}
