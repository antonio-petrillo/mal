package mal

import "core:fmt"
import "core:strconv"
import "core:strings"

read_str :: proc(input: string, filename: string = "repl") -> (vals: []Value, err: Compile_Error) {
	defer free_all(context.temp_allocator)
	lexer: Lexer
	lexer_init(&lexer, filename, input)

	values := make([dynamic]Value)
	defer if err != nil {
		for val in values {
			release(val)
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

read_form :: proc(lexer: ^Lexer, tok: Token) -> (val: Value, err: Compile_Error) {
	#partial switch tok.kind {
	case .Left_Paren: val = read_list(lexer) or_return

	case .Left_Bracket: val = read_vector(lexer) or_return

	case .Left_Curly: val = read_map(lexer) or_return

	case .Invalid, .EOF:  return nil, .Invalid_Token

	case .Nil, .True, .False, .Number, .String, .Symbol, .Keyword:
		val = read_atom(lexer, tok) or_return

	case .Quote: val = read_quoted(lexer, "quote") or_return

	case .Quasi_Quote: val = read_quoted(lexer, "quasiquote") or_return

	case .Deref: val = read_quoted(lexer, "deref") or_return

	case .Unquote: val = read_quoted(lexer, "unquote") or_return

	case .Splice_Unquote: val = read_quoted(lexer, "splice-unquote") or_return

	case .Meta: val =read_meta(lexer) or_return

	case .Right_Paren, .Right_Bracket, .Right_Curly:
		return nil, .Unbalanced_Parentheses

	case:
		fmt.panicf("token %v not implemented yet", tok)
	}
	return
}

read_quoted :: proc(lexer: ^Lexer, quote_sym: string) -> (result: List, err: Compile_Error) {
	tok := get_token(lexer) or_return
	form := read_form(lexer, tok) or_return

	list := make([dynamic]Value, allocator = context.temp_allocator)
	sym := make_symbol(Symbol(quote_sym))
	append(&list, sym)
	append(&list, form)
	return make_list(list[:]), nil
}

read_meta :: proc(lexer: ^Lexer) -> (result: Value, err: Compile_Error) {
	tok := get_token(lexer) or_return
	meta := read_form(lexer, tok) or_return
	defer if err != nil { delete_value(meta) }

	tok = get_token(lexer) or_return
	form := read_form(lexer, tok) or_return

	list := make([dynamic]Value, allocator = context.temp_allocator)
	append(&list, make_symbol(Symbol("with-meta")))
	append(&list, form)
	append(&list, meta)

	return make_list(list[:]), nil
}

@(rodata, private)
escaped_runes := [0xFF]rune{
	'a' = '\a',
	'b' = '\b',
	'e' = '\e',
	'f' = '\f',
	'n' = '\n',
	'r' = '\r',
	't' = '\t',
	'v' = '\v',
	'\\' = '\\',
	'"' = '"',
	'\'' = '\'',
}

read_atom :: proc(lexer: ^Lexer, tok: Token) -> (val: Value, err: Compile_Error) {
	#partial switch tok.kind {
	case .Nil: val = NIL
	case .True: val = true
	case .False: val = false
	case .Number:
		value, ok := strconv.parse_i64_of_base(tok.text, 10)
		assert(ok) // the lexer already check that it is a valid number
		val = value
	case .String:
		sb := strings.builder_make(allocator = context.temp_allocator)
		escape_state := false
		for ch in tok.text {
			if escape_state {
				switch ch {
				case 'a', 'b', 'e', 'f', 'n', 'r', 't', 'v', '\\', '\"', '\'':
					escape_state = false
					strings.write_rune(&sb, escaped_runes[ch])
				case:
					return nil, .Wrong_Escape
				}
			}
			else if ch == '\\' { escape_state = true }
			else { strings.write_rune(&sb, ch) }
		}
		val = make_string(strings.to_string(sb))
	case .Symbol:
		val = make_symbol(Symbol(tok.text))
	case .Keyword:
		val = make_keyword(Keyword(tok.text))
	case:
		return nil, .Invalid_Token
	}
	return
}

read_list :: proc(lexer: ^Lexer) -> (result: Value, err: Compile_Error) {
	list := make([dynamic]Value, allocator = context.temp_allocator)
	defer if err != nil {
		for val in list {
			release(val)
		}
	}

	for {
		tok := get_token(lexer) or_return
		if tok.kind == .Right_Paren { break }
		if tok.kind == .EOF {
			return nil, .Unbalanced_Parentheses
		}
		val := read_form(lexer, tok) or_return
		append(&list, val)
	}
	return make_list(list[:]), nil
}

read_vector :: proc(lexer: ^Lexer) -> (result: Value, err: Compile_Error) {
	vector := make([dynamic]Value, allocator = context.temp_allocator)
	defer if err != nil {
		for val in vector {
			release(val)
		}
	}

	for {
		tok := get_token(lexer) or_return
		if tok.kind == .Right_Bracket { break }
		if tok.kind == .EOF {
			return nil, .Unbalanced_Parentheses
		}
		val := read_form(lexer, tok) or_return
		append(&vector, val)
	}
	return make_vector(vector[:]), nil
}

read_map :: proc(lexer: ^Lexer) -> (result: Value, err: Compile_Error) {
	keys := make([dynamic]Value, allocator = context.temp_allocator)
	values := make([dynamic]Value, allocator = context.temp_allocator)
	defer if err != nil {
		for key in keys {
			release(key)
		}
		for val in values {
			release(val)
		}
	}

	for {
		tok := get_token(lexer) or_return
		if tok.kind == .Right_Curly { break }
		if tok.kind == .EOF {
			return nil, .Unbalanced_Parentheses
		}
		key := read_form(lexer, tok) or_return
		append(&keys, key)

		tok = get_token(lexer) or_return
		if tok.kind == .EOF || tok.kind == .Right_Curly {
			return nil, .Unbalanced_Parentheses
		}
		val := read_form(lexer, tok) or_return
		append(&values, val)
	}
	return make_map(keys[:], values[:]), nil
}
