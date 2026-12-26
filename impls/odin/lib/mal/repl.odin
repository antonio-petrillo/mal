package mal

import "core:fmt"

eval :: proc(input: string) -> string {
	return input
}

print :: proc(input: string) -> string {
	return input
}

rep :: proc(input: string) -> string {
	readed := read(input)
	evaluated := eval(readed)
	printed := print(evaluated)

	return printed
}
