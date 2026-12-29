package mal

Nil :: struct{}

Symbol :: distinct string
Keyword :: distinct string

List :: distinct [dynamic]Value
Vector :: distinct [dynamic]Value
Map :: struct {
	keys: [dynamic]Value,
	values: [dynamic]Value,
}

Program :: []Value

Value :: union {
	Nil,
	bool,
	i64,
	f64,
	string,
	Symbol,
	Keyword,
	List,
	Vector,
	Map,
	Program,
}

@(rodata)
NIL := Nil{}

value_equal :: proc(a, b: Value) -> (ok: bool) {
	switch val in a {
	case Nil:
		bval := b.(Nil) or_return
		return bval == val
	case bool:
		bval := b.(bool) or_return
		return bval == val
	case i64:
		bval := b.(i64) or_return
		return bval == val
	case f64:
		bval := b.(f64) or_return
		return bval == val
	case string:
		bval := b.(string) or_return
		return bval == val
	case Symbol:
		bval := b.(Symbol) or_return
		return bval == val
	case Keyword:
		bval := b.(Keyword) or_return
		return bval == val
	case List:
		bval := b.(List) or_return
		if len(val) != len(bval) { return }
		for el, idx in val {
			if !value_equal(el, bval[idx]) { return false }
		}
	case Vector:
		bval := b.(Vector) or_return
		if len(val) != len(bval) { return }
		for el, idx in val {
			if !value_equal(el, bval[idx]) { return false }
		}
	case Map:
		// NOTE(nto): this is order depended which is bad for a map
		bval := b.(Map) or_return
		assert(len(val.keys) == len(val.values))
		assert(len(bval.keys) == len(bval.values))
		if len(val.keys) != len(bval.keys) { return false }
		for el, idx in val.keys {
			if !value_equal(el, bval.keys[idx]) { return false }
		}
		for el, idx in val.values {
			if !value_equal(el, bval.values[idx]) { return false }
		}
	case Program:
		bval := b.(Program) or_return
		return raw_data(val) == raw_data(bval)
	}

	return true
}

delete_value :: proc(val: Value) {
	switch kind in val {
	case Nil, bool, i64, f64: // nil
	case string: delete(kind)
	case Symbol: delete(string(kind))
	case Keyword: delete(string(kind))
	case List:
		for el in kind {
			delete_value(el)
		}
		delete(kind)
	case Vector:
		for el in kind {
			delete_value(el)
		}
		delete(kind)
	case Map:
		for el in kind.keys {
			delete_value(el)
		}
		for el in kind.values {
			delete_value(el)
		}
		delete(kind.keys)
		delete(kind.values)
	case Program:
		for value in kind {
			delete_value(value)
		}
		delete(kind)
	}
}
