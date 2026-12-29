package mal

import "core:fmt"
import "core:strconv"
import "core:strings"

read_str :: proc(input: string, filename: string = "repl") -> (vals: Mal_Program, err: Error) {
	lexer: Lexer
	lexer_init(&lexer, filename, input)

	values := make([dynamic]Mal_Value)
	defer if err != nil {
		for val in values {
			delete_value(val)
		}
		delete(values)
	}

	for {
		tok := get_token(&lexer) or_return
		if tok.kind == .EOF { break }

		form := read_form(&lexer, tok) or_return
		append(&values, form)
	}

	return values[:], err
}

read_form :: proc(lexer: ^Lexer, tok: Token) -> (val: Mal_Value, err: Error) {
	#partial switch tok.kind {
	case .Left_Paren: val = read_list(lexer) or_return
	case .Left_Bracket: val = read_vector(lexer) or_return
	case .Left_Curly: val = read_map(lexer) or_return
	case .Invalid, .EOF:  return nil, .Invalid_Token
	case .Nil, .True, .False, .Number, .String, .Symbol:
		val = read_atom(lexer, tok) or_return
	case .Right_Paren, .Right_Bracket, .Right_Curly:
		return nil, .Unbalanced_Parentheses
	case:
		fmt.panicf("token %v not implemented yet", tok)
	}
	return
}

read_atom :: proc(lexer: ^Lexer, tok: Token) -> (val: Mal_Value, err: Error) {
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
	case:
		return nil, .Invalid_Token
	}
	return
}

read_list :: proc(lexer: ^Lexer) -> (result: Mal_Value, err: Error) {
	list := make(Mal_List)
	defer if err != nil { delete(list) }

	for {
		tok := get_token(lexer) or_return
		if tok.kind == .Right_Paren { break }
		if tok.kind == .EOF {
			return nil, .Unbalanced_Parentheses
		}
		val := read_form(lexer, tok) or_return
		append(&list, val)
	}
	return list, err
}

read_vector :: proc(lexer: ^Lexer) -> (result: Mal_Value, err: Error) {
	vector := make(Mal_Vector)
	defer if err != nil { delete(vector) }

	for {
		tok := get_token(lexer) or_return
		if tok.kind == .Right_Bracket { break }
		if tok.kind == .EOF {
			return nil, .Unbalanced_Parentheses
		}
		val := read_form(lexer, tok) or_return
		append(&vector, val)
	}
	return vector, err
}

read_map :: proc(lexer: ^Lexer) -> (result: Mal_Value, err: Error) {
	hmap: Mal_Map
	hmap.keys = make([dynamic]Mal_Value)
	hmap.values = make([dynamic]Mal_Value)
	defer if err != nil {
		delete(hmap.keys)
		delete(hmap.values)
	}

	for {
		tok := get_token(lexer) or_return
		if tok.kind == .Right_Bracket { break }
		if tok.kind == .EOF {
			return nil, .Unbalanced_Parentheses
		}
		key := read_form(lexer, tok) or_return
		append(&hmap.keys, key)

		tok = get_token(lexer) or_return
		if tok.kind == .EOF {
			return nil, .Unbalanced_Parentheses
		}
		val := read_form(lexer, tok) or_return
		append(&hmap.values, val)
	}
	return hmap, err
}
