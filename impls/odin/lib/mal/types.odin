package mal

Mal_Nil :: struct{}

Symbol :: distinct string
Keyword :: distinct string

Mal_List :: distinct [dynamic]Mal_Value
Mal_Vector :: distinct [dynamic]Mal_Value
Mal_Map :: struct {
	keys: [dynamic]Mal_Value,
	values: [dynamic]Mal_Value,
}

Mal_Program :: []Mal_Value

Mal_Value :: union {
	Mal_Nil,
	bool,
	i64,
	f64,
	string,
	Symbol,
	Keyword,
	Mal_List,
	Mal_Vector,
	Mal_Map,
	Mal_Program,
}

@(rodata)
NIL := Mal_Nil{}

value_equal :: proc(a, b: Mal_Value) -> (ok: bool) {
	switch val in a {
	case Mal_Nil:
		bval := b.(Mal_Nil) or_return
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
	case Mal_List:
		bval := b.(Mal_List) or_return
		if len(val) != len(bval) { return }
		for el, idx in val {
			if !value_equal(el, bval[idx]) { return false }
		}
	case Mal_Vector:
		bval := b.(Mal_Vector) or_return
		if len(val) != len(bval) { return }
		for el, idx in val {
			if !value_equal(el, bval[idx]) { return false }
		}
	case Mal_Map:
		// NOTE(nto): this is order depended which is bad for a map
		bval := b.(Mal_Map) or_return
		assert(len(val.keys) == len(val.values))
		assert(len(bval.keys) == len(bval.values))
		if len(val.keys) != len(bval.keys) { return false }
		for el, idx in val.keys {
			if !value_equal(el, bval.keys[idx]) { return false }
		}
		for el, idx in val.values {
			if !value_equal(el, bval.values[idx]) { return false }
		}
	case Mal_Program:
		bval := b.(Mal_Program) or_return
		return raw_data(val) == raw_data(bval)
	}

	return true
}

delete_value :: proc(val: Mal_Value) {
	switch kind in val {
	case Mal_Nil, bool, i64, f64: // nil
	case string: delete(kind)
	case Symbol: delete(string(kind))
	case Keyword: delete(string(kind))
	case Mal_List:
		for el in kind {
			delete_value(el)
		}
		delete(kind)
	case Mal_Vector:
		for el in kind {
			delete_value(el)
		}
		delete(kind)
	case Mal_Map:
		for el in kind.keys {
			delete_value(el)
		}
		for el in kind.values {
			delete_value(el)
		}
		delete(kind.keys)
		delete(kind.values)
	case Mal_Program:
		for value in kind {
			delete_value(value)
		}
		delete(kind)
	}
}
