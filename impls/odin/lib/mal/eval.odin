package mal

Eval_Err :: enum {
	None,
	Bad_Arg,
	Wrong_Num_Arg,
	Not_Callable,
	Division_By_Zero,
	Unknown_Function,
}

eval_error_string := [Eval_Err]string{
		.None = "none",
		.Bad_Arg = "bad argument on function call",
		.Wrong_Num_Arg = "wrong number of argument to function call",
		.Not_Callable = "value is not a callable value",
		.Division_By_Zero = "division by zero",
		.Unknown_Function = "unknown function",
}

eval :: proc(value: Value, env: ^Env) -> (result: Value, err: Eval_Err) {
	switch kind in value {
	case Nil: result = NIL
	case bool: result = kind
	case i64: result = kind
	case f64: result = kind
	case string:
		retain(kind)
		result = kind
	case Symbol:
		retain(kind)
		result = kind
	case Keyword:
		retain(kind)
		result = kind

	case Vector:
		vec := ([]Value)(kind)
		new_vec := make_vector_of_length(len(vec))
		defer if err != nil {
			release(new_vec)
		}
		new_vec_slice := ([]Value)(new_vec)
		for val, i in vec {
			new_vec_slice[i] = eval(val, env) or_return
		}
		result = new_vec

	case Map:
		new_map := make_map_of_length(len(kind.keys))
		defer if err != nil {
			release(new_map)
		}

		for key, i in kind.keys {
			new_map.keys[i] = key
			retain(key)
		}

		for val, i in kind.values {
			new_map.values[i] = eval(val, env) or_return
		}

		result = new_map
	// ??
	case Function: result = kind

	case List:
		list := ([]Value)(kind)
		if len(list) == 0 { return NIL, .None }
		fn_sym, ok_sym := list[0].(Symbol)
		if !ok_sym { return NIL, .Bad_Arg }

		fn_val, ok_get := env_get(env, fn_sym)
		if ! ok_get { return NIL, .Unknown_Function }

		fn, ok := fn_val.(Function)
		if !ok { return NIL, .Not_Callable }

		return fn(list[1:], env)
	}
	return
}

add_func :: proc(args: []Value, env: ^Env) -> (result: Value, err: Eval_Err) {
	sum := i64(0)
	for arg in args {
		val := eval(arg, env) or_return
		num, ok := val.(i64)
		if !ok { return NIL, .Bad_Arg }
		sum += num
	}
	return sum, .None
}

sub_func :: proc(args: []Value, env: ^Env) -> (result: Value, err: Eval_Err) {
	if len(args) == 1 {
		val := eval(args[0], env) or_return
		num, ok := val.(i64)
		if !ok { return NIL, .Bad_Arg }
		return -num, .None
	}

	val := eval(args[0], env) or_return
	sum, ok := val.(i64)
	if !ok { return NIL, .Bad_Arg }

	for arg in args[1:] {
		val := eval(arg, env) or_return
		num, ok := val.(i64)
		if !ok { return NIL, .Bad_Arg }
		sum -= num
	}

	return sum, .None
}

mul_func :: proc(args: []Value, env: ^Env) -> (result: Value, err: Eval_Err) {
	prod := i64(1)
	for arg in args {
		val := eval(arg, env) or_return
		num, ok := val.(i64)
		if !ok { return NIL, .Bad_Arg }
		prod *= num

	}
	return prod, .None
}

div_func :: proc(args: []Value, env: ^Env) -> (result: Value, err: Eval_Err) {
	if len(args) == 1 {
		val := eval(args[0], env) or_return
		num, ok := val.(i64)
		if !ok { return NIL, .Bad_Arg }
		if num == 0 { return NIL, .Division_By_Zero }
		return 1 / num, .None
	}

	val := eval(args[0], env) or_return
	prod, ok := val.(i64)
	if !ok { return NIL, .Bad_Arg }

	for arg in args[1:] {
		val := eval(arg, env) or_return
		num, ok := val.(i64)
		if !ok { return NIL, .Bad_Arg }
		if num == 0 { return NIL, .Division_By_Zero }
		prod /= num
	}

	return prod, .None
}
