class_name DemoCommands
extends RefCounted

enum Mode {
	FAST,
	SAFE,
	WILD,
}
enum Slot {
	HEAD,
	CHEST,
	LEGS,
}


static func register_all(dckit) -> DemoCommands: # dckit = your autoload / backend
	const P := DCDefinition.Param
	var d := DemoCommands.new()
	for m in d.get_method_list():
		if m.name.begins_with("t_"):
			dckit.register("demo." + m.name.trim_prefix("t_"), Callable(d, m.name))

	dckit.set_param_spec("demo.slots", 0, "slots", P.array(P.scalar().enum_of(Slot)).unique().limit(
			1,
			3,
		))
	dckit.set_param_spec("demo.tags", 0, "tags", P.array(["boss", "fire", "ice"]).unique())
	dckit.set_param_spec("demo.matrix", 0, "m", P.array(P.array(TYPE_INT)))
	dckit.set_param_spec(
		"demo.waves",
		0,
		"w",
		P.array(P.dictionary({ "kind!": ["orc", "elf"], "count": TYPE_INT })),
	)
	dckit.set_param_spec(
		"demo.stats",
		0,
		"stats",
		P.dictionary(
			{
				"hp!": P.scalar().typed(TYPE_INT).limit(1, 100),
				"mode": P.scalar().enum_of(Mode),
				"name": ["Ada", "Bob"],
				"tags": P.array(["boss", "fire"]).unique(),
				"pos": TYPE_VECTOR2,
			}
		),
	)
	dckit.set_param_spec("demo.open", 0, "d", P.dictionary().open(TYPE_INT))
	dckit.set_param_spec(
		"demo.level",
		0,
		"n",
		P.scalar().typed(TYPE_INT, PROPERTY_HINT_RANGE, "0,10"),
	)
	dckit.set_param_spec(
		"demo.even",
		0,
		"n",
		P.scalar().validate(
			func(v):
				return "" if v % 2 == 0 else "must be even",
		),
	)
	dckit.set_param_spec("demo.short", 0, "s", P.scalar().limit(2, 8))
	dckit.set_param_spec("demo.choice", 0, "s", P.scalar().suggest(["red", "green", "blue"]))
	dckit.set_param_spec(
		"demo.live",
		0,
		"s",
		P
		.scalar()
		.suggest(
			func(_kind, _position):
				return func(prefix, _suffix):
					return [prefix + "1", { value = prefix + "2", desc = "live" }],
		),
	)
	return d


# --- scalars (types come from the signature) ---
func t_int(n: int) -> String:
	return _show(n)


func t_float(x: float) -> String:
	return _show(x)


func t_bool(b: bool) -> String:
	return _show(b)


func t_string(s: String) -> String:
	return _show(s)


func t_name(n: StringName) -> String:
	return _show(n)


func t_color(c: Color) -> String:
	return _show(c)


func t_vec(v: Vector2) -> String:
	return _show(v)


func t_any(v) -> String:
	return _show(v) # untyped: raw text, or the real value


func t_enum(m: Mode) -> String:
	return _show(m)


func t_default(a: int, b: int = 5) -> String:
	return _show([a, b])


# --- typed collections (from the signature) ---
func t_ints(a: Array[int]) -> String:
	return _show(a)


func t_strings(a: Array[String]) -> String:
	return _show(a)


func t_vectors(a: Array[Vector2]) -> String:
	return _show(a)


func t_modes(a: Array[Mode]) -> String:
	return _show(a)


func t_counts(d: Dictionary[String, int]) -> String:
	return _show(d)


func t_stances(d: Dictionary[String, Mode]) -> String:
	return _show(d)


# --- untyped parameters, refined by Param below ---
func t_slots(a: Array) -> String:
	return _show(a)


func t_tags(a: Array) -> String:
	return _show(a)


func t_matrix(a: Array) -> String:
	return _show(a)


func t_waves(a: Array) -> String:
	return _show(a)


func t_stats(d: Dictionary) -> String:
	return _show(d)


func t_open(d: Dictionary) -> String:
	return _show(d)


func t_level(n: int) -> String:
	return _show(n)


func t_even(n: int) -> String:
	return _show(n)


func t_short(s: String) -> String:
	return _show(s)


func t_choice(s: String) -> String:
	return _show(s)


func t_live(s: String) -> String:
	return _show(s)


func _show(v) -> String:
	return "%s <%s>" % [var_to_str(v).replace("\n", " "), type_string(typeof(v))]
