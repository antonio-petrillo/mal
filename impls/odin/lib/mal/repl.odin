package mal

import "core:fmt"
import "core:strings"

eval :: proc(input: Program) -> []Value {
	return input
}

@(private)
print_rec :: proc(sb: ^strings.Builder, val: Value) {
	switch kind in val {
	case Nil: strings.write_string(sb, "nil")
	case bool: strings.write_string(sb, kind ? "true" : "false")
	case i64: strings.write_i64(sb, kind)
	case f64: strings.write_f64(sb, kind, 'g')
	case Symbol: strings.write_string(sb, string(kind))
	case Keyword: strings.write_string(sb, string(kind))
	case string:
		strings.write_byte(sb, '"')
		strings.write_string(sb, kind)
		strings.write_byte(sb, '"')
	case List:
		strings.write_byte(sb, '(')
		for elem in kind {
			print_rec(sb, elem)
			strings.write_byte(sb, ' ')
		}
		if sb.buf[len(sb.buf) - 1] == ' ' { strings.pop_byte(sb) }
		strings.write_byte(sb, ')')
	case Vector:
		strings.write_byte(sb, '[')
		for elem in kind {
			print_rec(sb, elem)
			strings.write_byte(sb, ' ')
		}
		if sb.buf[len(sb.buf) - 1] == ' ' { strings.pop_byte(sb) }
		strings.write_byte(sb, ']')
	case Map:
		strings.write_byte(sb, '{')
		for key, i in kind.keys {
			print_rec(sb, key)
			strings.write_byte(sb, ' ')
			print_rec(sb, kind.values[i])
			strings.write_byte(sb, ' ')
		}
		if sb.buf[len(sb.buf) - 1] == ' ' { strings.pop_byte(sb) }
		
		strings.write_byte(sb, '}')
	case Program:
		for val in kind {
			print_rec(sb, val)
		}
	}
}

print :: proc(values: Program) -> string {
	sb := strings.builder_make()
	print_rec(&sb, values)
	return strings.to_string(sb)
}

rep :: proc(input: string) -> string {
	readed, err_parse := read_str(input)

	if err_parse != nil {
		return strings.clone(compile_error_string[err_parse])
	}

	evaluated := eval(readed)
	printed := print(evaluated)

	return printed
}
