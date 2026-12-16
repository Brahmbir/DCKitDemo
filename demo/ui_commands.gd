class_name UICommands
extends Node
## Console commands that drive DCUIConfig / DCConsoleConfig: ui.theme, ui.accent, ui.opacity, ui.font, ui.dock, ui.preset, ui.get, ui.reset

const THEME_PROPS := [
	&"mode",
	&"primary",
	&"neutral",
	&"contrast",
	&"opacity",
	&"borders",
	&"success",
	&"warning",
	&"danger",
	&"info",
]
const PRESETS := {
	"default": { },
	"dracula": {
		"primary": Color("bd93f9"),
		"neutral": DCConsoleConfig.Neutral.SLATE,
		"opacity": 60,
		"success": Color("50fa7b"),
		"warning": Color("ffb86c"),
		"danger": Color("ff5555"),
		"info": Color("8be9fd"),
	},
	"nord": {
		"primary": Color("88c0d0"),
		"neutral": DCConsoleConfig.Neutral.SLATE,
		"success": Color("a3be8c"),
		"warning": Color("ebcb8b"),
		"danger": Color("bf616a"),
		"info": Color("81a1c1"),
	},
	"solar-light": {
		"mode": DCConsoleConfig.Mode.LIGHT,
		"primary": Color("268bd2"),
		"neutral": DCConsoleConfig.Neutral.STONE,
		"opacity": 90,
		"success": Color("859900"),
		"warning": Color("b58900"),
		"danger": Color("dc322f"),
		"info": Color("2aa198"),
	},
	"terminal": {
		"primary": Color("33ff66"),
		"contrast": DCConsoleConfig.Level.HIGH,
		"borders": DCConsoleConfig.Level.HIGH,
		"opacity": 85,
		"success": Color("33ff66"),
		"warning": Color("ffd400"),
		"danger": Color("ff4d4d"),
		"info": Color("33ccff"),
	},
}

var _registered: Array[String] = []


func _ready() -> void:
	_reg("ui.preset", apply_preset, "Applies a colour preset to the console.")
	DCKit.merge_param(
		"ui.preset",
		0,
		DCDefinition.Param.new("name").enum_of(PRESETS.keys()).describe("Preset name."),
	)

	_reg("ui.theme", set_theme, "Dark, light or system theme.")
	_reg("ui.accent", set_accent, "Sets the brand colour, e.g. ui.accent Color(\"ff7a59\").")

	_reg("ui.opacity", set_opacity, "Console background opacity.")
	DCKit.merge_param(
		"ui.opacity",
		0,
		DCDefinition.Param.scalar("percent").describe("0 = clear, 100 = solid.").limit(0, 100),
	)

	_reg("ui.font", set_font_scale, "Scales the console font.")
	DCKit.merge_param("ui.font", 0, DCDefinition.Param.scalar("scale").limit(0.5, 3.0))

	_reg("ui.dock", set_dock, "Docks the console or opens it as a window on an edge.")
	_reg("ui.get", get_settings, "Prints every UI setting.")
	_reg("ui.reset", reset, "Restores the default UI and theme.")


func _reg(cmd: String, fn: Callable, desc := "") -> void:
	if DCKit.register(cmd, fn, desc):
		_registered.append(cmd)


func _exit_tree() -> void:
	for cmd in _registered:
		DCKit.unregister(cmd)


func apply_preset(_name: String) -> DCResult:
	var console := _console()
	if console == null:
		return DCResult.fail("This console has no DCConsoleConfig.")
	var base := DCConsoleConfig.new()
	for prop in THEME_PROPS:
		console.set(prop, base.get(prop))
	for prop: String in PRESETS[_name]:
		console.set(prop, PRESETS[_name][prop])
	return DCResult.say("Preset [b]%s[/b] applied." % _name)


func set_theme(mode: DCConsoleConfig.Mode) -> Variant:
	return _set_console(&"mode", mode, "Theme: %s." % DCConsoleConfig.Mode.keys()[mode])


func set_accent(color: Color) -> Variant:
	return _set_console(&"primary", color, "Accent: #%s." % color.to_html(false))


func set_opacity(percent: int) -> Variant:
	return _set_console(&"opacity", clampi(percent, 0, 100), "Opacity: %d%%." % percent)


func set_font_scale(scale: float) -> String:
	DCKit.get_ui_config().font_scale = scale
	return "Font scale: %.2f." % DCKit.get_ui_config().font_scale


func set_dock(
	mode: DCUIConfig.ConsoleMode,
	edge: DCUIConfig.WindowEdge = DCUIConfig.WindowEdge.BOTTOM,
) -> String:
	var cfg := DCKit.get_ui_config()
	cfg.mode = mode
	cfg.edge = edge
	return "Console: %s, %s." % [
		DCUIConfig.ConsoleMode.keys()[mode],
		DCUIConfig.WindowEdge.keys()[edge],
	]


func get_settings() -> Dictionary:
	var cfg := DCKit.get_ui_config()
	var out := {
		"mode": DCUIConfig.ConsoleMode.keys()[cfg.mode],
		"edge": DCUIConfig.WindowEdge.keys()[cfg.edge],
		"is_mobile": cfg.is_mobile,
		"font_scale": cfg.font_scale,
		"space_scale": cfg.space_scale,
		"log_font_scale": cfg.log_font_scale,
	}
	var console := _console()
	if console:
		out["theme"] = DCConsoleConfig.Mode.keys()[console.mode]
		out["accent"] = "#" + console.primary.to_html(false)
		out["opacity"] = console.opacity
	return out


func reset() -> String:
	var cfg := DCKit.get_ui_config()
	var base := DCUIConfig.new()
	for prop in [&"mode", &"edge", &"is_mobile", &"font_scale", &"space_scale", &"log_font_scale"]:
		cfg.set(prop, base.get(prop))
	apply_preset("default")
	return "UI reset."


func _console() -> DCConsoleConfig:
	return DCKit.get_ui_config().console as DCConsoleConfig


func _set_console(prop: StringName, value: Variant, message: String) -> Variant:
	var console := _console()
	if console == null:
		return DCResult.fail("This console has no DCConsoleConfig.")
	console.set(prop, value)
	return message
