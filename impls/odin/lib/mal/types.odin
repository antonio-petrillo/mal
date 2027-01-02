package mal

import "core:mem"

Nil :: struct{}

Symbol :: distinct string
Keyword :: distinct string

List :: distinct []Value

Vector :: distinct []Value

Map :: struct {
	keys: []Value,
	values: []Value,
}

Function :: #type proc(args: []Value, env: ^Env) -> (result: Value, err: Eval_Err)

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
	Function,
}

@(rodata)
NIL := Nil{}

Header :: struct {
	rc: int,
}

header_of :: proc(data: rawptr) -> ^Header {
	return mem.ptr_offset((^Header)(data), -1)
}

data_of :: proc(val: Value) -> (ptr: rawptr) {
	switch kind in val {
	case Nil, bool, i64, f64, Function: ptr = nil
	case string: ptr = raw_data(kind)
	case Symbol: ptr = raw_data(kind)
	case Keyword: ptr = raw_data(kind)
	case List: ptr = raw_data(kind)
	case Vector: ptr = raw_data(kind)
	case Map: ptr = raw_data(kind.keys)
	}
	return
}

rc_alloc :: proc(size: int) -> rawptr {
	ptr, err := mem.alloc(size_of(Header) + size, align_of(Header))
	assert(err == nil)

	hdr := (^Header)(ptr)
	hdr.rc = 1
	return rawptr(mem.ptr_offset(hdr, 1))
}

rc_alloc_copy :: proc(src: rawptr, size: int) -> rawptr {
	start := rc_alloc(size)
	mem.copy(start, src, size)
	return start
}

retain :: proc(val: Value) {
	#partial switch _ in val {
		case Nil, bool, i64, f64, Function: return
	}


	ptr := data_of(val)
	assert(ptr != nil)
	header_of(ptr).rc += 1
}

release :: proc(val: Value) {
	#partial switch kind in val {
		case Nil, bool, i64, f64, Function: return
	}


	ptr := data_of(val)
	assert(ptr != nil)
	header := header_of(ptr)
	header.rc -= 1

	if header.rc <= 0 {
		delete_value(val)
	}
}

make_string :: proc(str: string) -> string {
	rc_str := rc_alloc_copy(raw_data(str), len(str))
	bytes_slice := ([^]byte)(rc_str)[:len(str)]
	return string(bytes_slice)
}

make_keyword :: proc(kwd: Keyword) -> Keyword {
	rc_kwd := rc_alloc_copy(raw_data(kwd), len(kwd))
	bytes_slice := ([^]byte)(rc_kwd)[:len(kwd)]
	return Keyword(bytes_slice)
}

make_symbol :: proc(sym: Symbol) -> Symbol {
	rc_sym := rc_alloc_copy(raw_data(sym), len(sym))
	bytes_slice := ([^]byte)(rc_sym)[:len(sym)]
	return Symbol(bytes_slice)
}

make_list :: proc(elems: []Value) -> List {
	rc_list := rc_alloc_copy(raw_data(elems), len(elems) * size_of(Value))
	values_slice := ([^]Value)(rc_list)[:len(elems)]
	return List(values_slice)
}

make_vector :: proc(elems: []Value) -> Vector {
	rc_vector := rc_alloc_copy(raw_data(elems), len(elems) * size_of(Value))
	values_slice := ([^]Value)(rc_vector)[:len(elems)]
	return Vector(values_slice)
}

make_vector_of_length :: proc(length: int) -> Vector {
	rc_vector := rc_alloc(length * size_of(Value))
	values_slice := ([^]Value)(rc_vector)[:length]

	return Vector(values_slice)
}

make_map :: proc(keys, values: []Value) -> Map {
	ptr := rc_alloc(2 * len(keys) * size_of(Value))

	backing := ([^]Value)(ptr)
	hmap := Map{
		keys = backing[:len(keys)],
		values = backing[len(values):2 * len(values)],
	}
	copy(hmap.keys, keys)
	copy(hmap.values, values)
	return hmap
}

make_map_of_length :: proc(length: int) -> Map {
	ptr := (^Header)(rc_alloc(2 * length * size_of(Value)))
	backing := ([^]Value)(ptr)
	hmap := Map {
		keys = backing[:length],
		values = backing[length:2 * length]
	}
	return hmap
}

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
		return true
	case Vector:
		bval := b.(Vector) or_return
		if len(val) != len(bval) { return }
		for el, idx in val {
			if !value_equal(el, bval[idx]) { return false }
		}
		return true
	case Map:
		// NOTE(nto): this is order dependent which is bad for a map
		bval := b.(Map) or_return
		assert(len(val.keys) == len(val.values))
		assert(len(bval.keys) == len(bval.values))
		if len(val.keys) != len(bval.keys) { return false }

		for key, idx in val.keys {
			if !value_equal(key, bval.keys[idx]) { return false }
		}
		for value, idx in val.values {
			if !value_equal(value, bval.values[idx]) { return false }
		}
		return true
	case Function:
		bval := b.(Function) or_return
		return val == bval
	}

	return false
}

delete_value :: proc(val: Value) {
	#partial switch kind in val {
	case Nil, bool, i64, f64, Function: return
	case List:
		for el in kind {
			release(el)
		}
	case Vector:
		for el in kind {
			release(el)
		}
	case Map:
		for el in kind.keys {
			release(el)
		}
		for el in kind.values {
			release(el)
		}
	}
	free(header_of(data_of(val)))
}

release_values :: proc(values: []Value) {
	for val in values {
		release(val)
	}
}
