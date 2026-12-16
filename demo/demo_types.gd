class_name DemoTypes
extends Node
## Custom console types: Meters(5), Meters(5, km), Meters(ONE). Registered while the node is in the tree.

const UNITS := { "m": 1.0, "km": 1000.0, "cm": 0.01 }


func _ready() -> void:
	var meters := DCType.new("Meters", "A distance, stored as a float in metres.", ["dist"])
	meters.returns(TYPE_FLOAT)
	meters.constant("ONE", 1.0)
	meters.signature(
		"Named constant",
		[DCType.Part.constant()],
		func(value: float) -> float:
			return value,
	)
	meters.signature(
		"From a number",
		[DCType.Part.number("amount", "Distance in metres.")],
		func(amount: float) -> float:
			return amount,
	)
	meters.signature(
		"With a unit",
		[
			DCType.Part.number("amount", "How many units."),
			DCType
			.Part
			.custom(
				"unit",
				"String",
				"m, km or cm.",
				func(r: DCResult) -> Variant:
					@warning_ignore("incompatible_ternary")
					return r.value_text() if UNITS.has(r.value_text()) else null,
				"one of m, km, cm",
			)
			.completions(UNITS.keys()),
		],
		func(amount: float, unit: String) -> float:
			return amount * UNITS.get(unit, 1.0),
	)
	DCKit.register_type(meters)


func _exit_tree() -> void:
	DCKit.unregister_type("Meters")
