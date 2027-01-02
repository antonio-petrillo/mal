package mal

import "core:strings"

Env :: struct {
	outer: ^Env,
	hmap: map[Symbol]Value,
}

env_make :: proc(outer: ^Env = nil) -> ^Env {
	env := new(Env)
	env^ = {
		outer = outer,
		hmap = make(map[Symbol]Value),
	}
	return env
}

env_top_level_make :: proc() -> ^Env {
	env := env_make()
	env_register(env, Symbol("+"), add_func)
	env_register(env, Symbol("-"), sub_func)
	env_register(env, Symbol("*"), mul_func)
	env_register(env, Symbol("/"), div_func)

	return env
}

env_register :: proc(env: ^Env, sym: Symbol, value: Value) {
	sym := make_symbol(sym)
	env_set(env, sym, value)
	release(sym)
}

env_get :: proc(env: ^Env, sym: Symbol) -> (result: Value, ok: bool) {
	env := env
	for env != nil {
		if val, ok := env.hmap[sym]; ok {
			return val, true
		}
		env = env.outer
	}
	return NIL, false
}

env_set :: proc(env: ^Env, sym: Symbol, value: Value) {
	retain(value)

	if old_value, ok := &env.hmap[sym]; ok {
		release(old_value^)
		old_value^ = value
	} else {
		retain(sym)
		env.hmap[sym] = value
	}
}

env_destroy :: proc(env: ^Env) {
	for sym, val in env.hmap {
		release(sym)
		release(val)
	}
	delete(env.hmap)
	free(env)
}
