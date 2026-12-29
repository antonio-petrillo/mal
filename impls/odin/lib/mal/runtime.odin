package mal

import "core:strings"

Compile_Error :: enum {
	None,
	Illegal_Character,
	Invalid_Token,
	Wrong_Escape,
	Unterminated_String,
	Unbalanced_Parentheses,
}

@(rodata)
compile_error_string := [Compile_Error]string{
		.None = "none",
		.Illegal_Character = "illegal character",
		.Invalid_Token = "invalid token",
		.Wrong_Escape = "wrong escape sequence in string",
		.Unterminated_String = "unbalanced string literal",
		.Unbalanced_Parentheses = "unbalanced parentheses",
}

Runtime :: struct {
	interner: strings.Intern,
}

runtime_init :: proc(r: ^Runtime) {
	strings.intern_init(&r.interner)
}

runtime_destroy :: proc(r: ^Runtime) {
	strings.intern_destroy(&r.interner)
}
