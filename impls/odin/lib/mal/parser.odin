package mal

read_str :: proc(input: string, filename: string = "repl") -> []Mal_Value {
	lexer: Lexer
	lexer_init(&lexer, filename, input)

	values := make([dynamic]Mal_Value)

	for tok := get_token(&lexer); tok.kind != .EOF; tok = get_token(&lexer) {
		switch tok.kind {
		case .Invalid, .EOF:
			mal_error(&lexer, tok, "invalid token kind %v", tok.kind)
		case .Left_Paren:
		case .Left_Bracket:
		case .Left_Curly:
		case .Number, .String, .Symbol:
		}
	}


	return values[:]
}
