class_name UIPlayground
extends Node
## Hotkeys that cycle DCUIConfig / DCConsoleConfig values, plus an on-screen legend and a toast that
## say what each key changes. Works on any exported property, so it also follows edits made by ui.* commands.

const BINDINGS := [
	{ "key": KEY_F1, "target": "ui", "prop": "mode", "label": "Dock mode" },
	{ "key": KEY_F2, "target": "ui", "prop": "edge", "label": "Window edge" },
	{ "key": KEY_F3, "target": "ui", "prop": "is_mobile", "label": "Mobile layout" },
	{ "key": KEY_F4, "target": "ui", "prop": "font_scale", "label": "Font scale" },
	{ "key": KEY_F5, "target": "ui", "prop": "space_scale", "label": "Spacing" },
	{ "key": KEY_F6, "target": "ui", "prop": "log_font_scale", "label": "Log font" },
	{ "key": KEY_F7, "target": "console", "prop": "mode", "label": "Theme" },
]
const FLOAT_STEPS := 10 # steps across a float's min..max range

var _legend: Label
var _toast: Label
var _toast_tween: Tween
var _legend_visible := true


func _ready() -> void:
	var cfg := DCKit.get_ui_config()
	var layer := CanvasLayer.new()
	layer.layer = cfg.canvas_layer + 1 # above the console
	add_child(layer)

	_legend = Label.new()
	_legend.position = Vector2(16, 16)
	_legend.add_theme_font_size_override("font_size", 14)
	_legend.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	layer.add_child(_legend)

	_toast = Label.new()
	_toast.set_anchors_and_offsets_preset(
		Control.PRESET_CENTER_TOP,
		Control.PRESET_MODE_MINSIZE,
		24,
	)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.add_theme_font_size_override("font_size", 22)
	_toast.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_toast.modulate.a = 0.0
	layer.add_child(_toast)

	_watch(cfg)
	_refresh_legend()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_F9:
		_legend_visible = not _legend_visible
		_legend.visible = _legend_visible
		get_viewport().set_input_as_handled()
		return
	for binding: Dictionary in BINDINGS:
		if binding.key == event.keycode:
			_cycle(binding, -1 if event.ctrl_pressed else 1)
			get_viewport().set_input_as_handled()
			return


func _cycle(binding: Dictionary, dir: int) -> void:
	var res := _resource(binding.target)
	if res == null:
		return
	var prop: String = binding.prop
	var before := _show(res, prop)
	res.set(prop, _next(res, prop, dir))
	_flash("%s   %s → %s" % [binding.label, before, _show(res, prop)])


func _resource(target: String) -> Resource:
	var cfg := DCKit.get_ui_config()
	return cfg if target == "ui" else cfg.console


func _watch(cfg: DCUIConfig) -> void:
	cfg.changed.connect(_refresh_legend)
	if cfg.console and not cfg.console.changed.is_connected(_refresh_legend):
		cfg.console.changed.connect(_refresh_legend)


func _refresh_legend() -> void:
	var lines: PackedStringArray = ["DCKit UI config   (Ctrl = backwards, F9 hides)"]
	for binding: Dictionary in BINDINGS:
		var res := _resource(binding.target)
		if res:
			lines.append(
				"%s  %-14s %s"
				% [OS.get_keycode_string(binding.key), binding.label, _show(res, binding.prop)]
			)
	_legend.text = "\n".join(lines)


func _flash(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.2)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


#region Generic property cycling
func _info(res: Object, prop: String) -> Dictionary:
	for p: Dictionary in res.get_property_list():
		if p.name == prop:
			return p
	return { }


func _enum_options(info: Dictionary) -> Dictionary: # name -> value
	var out := { }
	var next := 0
	for item: String in String(info.hint_string).split(","):
		var parts := item.split(":")
		if parts.size() > 1:
			next = parts[1].to_int()
		out[parts[0].strip_edges()] = next
		next += 1
	return out


func _show(res: Object, prop: String) -> String:
	var info := _info(res, prop)
	var value: Variant = res.get(prop)
	if info.get("hint") == PROPERTY_HINT_ENUM:
		return str(_enum_options(info).find_key(value))
	if value is Color:
		return "#" + value.to_html(false)
	if value is float:
		return "%.2f" % value
	return str(value)


func _next(res: Object, prop: String, dir: int) -> Variant:
	var info := _info(res, prop)
	var value: Variant = res.get(prop)
	if value is bool:
		return not value
	if info.get("hint") == PROPERTY_HINT_ENUM:
		var values := _enum_options(info).values()
		return values[posmod(values.find(value) + dir, values.size())]
	if value is float:
		var range_parts := String(info.get("hint_string", "")).split(",")
		var low := range_parts[0].to_float() if range_parts.size() > 1 else 0.0
		var high := range_parts[1].to_float() if range_parts.size() > 1 else 1.0
		var step := (high - low) / FLOAT_STEPS
		var next: float = value + dir * step
		if next > high + 0.001: # wrap around
			next = low
		elif next < low - 0.001:
			next = high
		return snappedf(clampf(next, low, high), 0.01)
	return value
#endregion
