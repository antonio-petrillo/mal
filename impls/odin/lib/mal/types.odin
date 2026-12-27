package mal

Nil :: struct{}
NIL :: Nil{}

Symbol :: distinct string

List :: []

Mal_Type :: enum {
	Nil,
	Bool,
	Integer,
	Float,
	String,
	Symbol,
	List,
	Vector,
	Map,
}

Mal_Value :: struct {
	type: Mal_Type,
	value :: struct #raw_union {
		number: i64,
		float_number: f64,
		str: string,
		sym: Symbol,
		vector: [dynamic]Mal_Value,
		hmap: struct {
			keys: [dynamic]Value,
			values: [dynamic]Value,
		},
	},
}
