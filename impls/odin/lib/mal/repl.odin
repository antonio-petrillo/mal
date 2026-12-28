package mal

import "core:fmt"
import "core:strings"

eval :: proc(input: []Mal_Value) -> []Mal_Value {
	return input
}

print_rec :: proc(sb: ^strings.Builder, val: Mal_Value) {
	switch kind in val {
	case Mal_Nil: strings.write_string(sb, "nil")
	case bool: strings.write_string(sb, kind ? "true" : "false")
	case i64: strings.write_i64(sb, kind)
	case f64: strings.write_f64(sb, kind, 'g')
	case Symbol: strings.write_string(sb, string(kind))
	case Keyword: strings.write_string(sb, string(kind))
	case string:
		strings.write_byte(sb, '"')
		strings.write_string(sb, kind)
		strings.write_byte(sb, '"')
	case Mal_List:
		strings.write_byte(sb, '(')
		for elem in kind {
			print_rec(sb, elem)
			strings.write_byte(sb, ' ')
		}
		if sb.buf[len(sb.buf) - 1] == ' ' { strings.pop_byte(sb) }
		strings.write_byte(sb, ')')
	case Mal_Vector:
		strings.write_byte(sb, '[')
		for elem in kind {
			print_rec(sb, elem)
			strings.write_byte(sb, ' ')
		}
		if sb.buf[len(sb.buf) - 1] == ' ' { strings.pop_byte(sb) }
		strings.write_byte(sb, ']')
	case Mal_Map:
		strings.write_byte(sb, '{')
		for key, i in kind.keys {
			print_rec(sb, key)
			strings.write_byte(sb, ' ')
			print_rec(sb, kind.values[i])
			strings.write_byte(sb, ' ')
		}
		if sb.buf[len(sb.buf) - 1] == ' ' { strings.pop_byte(sb) }
		
		strings.write_byte(sb, '}')
	}
}

print :: proc(values: []Mal_Value) -> string {
	sb := strings.builder_make()
	for val in values {
		print_rec(&sb, val)
	}
	return strings.to_string(sb)
}

rep :: proc(input: string) -> string {
	readed := read_str(input)
	evaluated := eval(readed)
	printed := print(evaluated)

	return printed
}
