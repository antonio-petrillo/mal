package mal

import "core:os"
import "core:fmt"
import "core:strings"
import "core:unicode"
import "core:unicode/utf8"

Pos :: struct {
	line: int,
	column: int,
	offset: int,
}

Token :: struct {
	using pos: Pos,
	kind: Token_Kind,
	text: string,
}

Token_Kind :: enum {
	Invalid,
	EOF,

	Nil,
	True,
	False,
	Number,
	String,
	Symbol,
	Keyword,

	Left_Paren,
	Right_Paren,
	Left_Bracket,
	Right_Bracket,
	Left_Curly,
	Right_Curly,

	Quote,
	Quasi_Quote,
	Unquote,
	Splice_Unquote,
	Deref,
	Metadata,
}

@(rodata)
token_kind_string := [Token_Kind]string {
	.Invalid        = "INVALID",
	.EOF            = "eof",

	.Nil            = "nil",

	.True           = "true",
	.False          = "false",
	.Symbol         = "symbol",
	.Keyword        = "keyword",
	.String         = "string",
	.Number         = "number",

	.Left_Paren     = "(",
	.Right_Paren    = ")",
	.Left_Bracket   = "[",
	.Right_Bracket  = "]",
	.Left_Curly     = "{",
	.Right_Curly    = "}",
	.Quote          = "'",
	.Quasi_Quote    = "`",
	.Unquote        = "~",
	.Splice_Unquote = "~@",
	.Deref          = "@",
	.Metadata       = "^",
}

Lexer :: struct {
	using pos: Pos,
	data: string,
	filename: string,
	ch: rune,
	w: int,
	curr_line_offset: int,
}

lexer_init :: proc(l: ^Lexer, filename: string, data: string) {
	l ^= {
		pos = {line = 1},
		data = data,
		filename = filename,
		ch = 0,
		w = 0,
	}
	next_rune(l)
	if l.ch == utf8.RUNE_BOM {
		next_rune(l)
	}
}

next_rune :: proc(l: ^Lexer) -> rune {
	if l.offset < len(l.data) {
		l.offset += l.w
		l.ch, l.w = utf8.decode_rune_in_string(l.data[l.offset:])
		l.column = l.offset - l.curr_line_offset
	}

	if l.offset >= len(l.data) {
		l.ch = utf8.RUNE_EOF
		l.w = 1
	}

	return l.ch
}

peek_rune :: proc(l: ^Lexer) -> rune {
	copy_lexer := l^
	return next_rune(&copy_lexer)
}

Error :: enum {
	None,
	Illegal_Character,
	Invalid_Token,
	Wrong_Escape,
	Unterminated_String,
	Unbalanced_Parentheses,
}

@(rodata)
error_string := [Error]string{
		.None = "none",
		.Illegal_Character = "illegal character",
		.Invalid_Token = "invalid token",
		.Wrong_Escape = "wrong escape sequence in string",
		.Unterminated_String = "missing closing \" in string literal",
		.Unbalanced_Parentheses = "unclosed parentheses",
}

// TODO(nto): add f64
get_token :: proc(l: ^Lexer) -> (token: Token, err: Error) {
	skip_whitespace :: proc(l: ^Lexer) {
		for l.offset < len(l.data) {
			switch l.ch {
			case ' ', ',', '\t', '\r', '\f', '\v':
				next_rune(l)
			case '\n':
				l.line += 1
				l.curr_line_offset = l.offset
				l.column = 1
				next_rune(l)
			case ';':
				for l.ch != '\n' && l.ch != utf8.RUNE_EOF {
					next_rune(l)
				}
				skip_whitespace(l)
			case:
				return
			}
		}
		return
	}

	skip_whitespace(l)

	token.pos = l.pos
	token.kind = .Invalid

	ch := l.ch
	next_rune(l)

	switch ch {
	case utf8.RUNE_ERROR:
		err = .Illegal_Character
		return

	case utf8.RUNE_EOF, '\x00': token.kind = .EOF

	case '(': token.kind = .Left_Paren

	case ')': token.kind = .Right_Paren

	case '[': token.kind = .Left_Bracket

	case ']': token.kind = .Right_Bracket

	case '{': token.kind = .Left_Curly

	case '}': token.kind = .Right_Curly

	case '\'': token.kind = .Quote

	case '`': token.kind = .Quasi_Quote

	case '@': token.kind = .Deref

	case '^': token.kind = .Metadata

	case '~':
		next := l.ch
		if next == '@' {
			token.kind = .Splice_Unquote
			next_rune(l)
		} else {
			token.kind = .Unquote
		}

	case '-':
		next := l.ch
		if next < '0' || next > '9' {
			token.kind = .Symbol
			break
		}
		fallthrough

	case '0'..='9':
		for l.offset < len(l.data) {
			if l.ch < '0' || l.ch > '9' { break }
			next_rune(l)
		}
		token.kind = .Number

	case '"':
		escape_state := false
		token.kind = .String
		for l.offset < len(l.data) {
			if escape_state {
				switch l.ch {
				case 'a', 'b', 'e', 'f', 'n', 'r', 't', 'v', '\\', '\"', '\'':
					escape_state = false
				case:
					err = .Wrong_Escape
				}
			}
			else if l.ch == '\\' { escape_state = true }
			else if l.ch == '"' { break }
			next_rune(l)
		}
		token.text = l.data[token.offset+1 : l.offset] // discard '"'
		if l.ch != '"' {
			err = .Unterminated_String
			return
		}
		next_rune(l)
		return

	case:
		for l.offset < len(l.data) {
			if unicode.is_white_space(l.ch) || l.ch == ')' || l.ch == ']' || l.ch == '}' {
				break
			}
			next_rune(l)
		}
		token.kind = l.data[token.offset] == ':' ? .Keyword : .Symbol

	}

	token.text = l.data[token.offset:l.offset]

	if token.kind == .Symbol {
		switch token.text {
		case "true": token.kind = .True
		case "false": token.kind = .False
		case "nil": token.kind = .Nil
		}
	}

	return
}

peek_token :: proc(l: ^Lexer) -> (token: Token, err: Error) {
	lexer := l^
	return get_token(&lexer)
}
