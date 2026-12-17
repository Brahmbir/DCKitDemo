class_name DayNightCycle
extends Node
## Rotates a sun light through a day. Commands: time.get / time.set / time.length / time.pause / time.preset

enum Preset {
	DAWN,
	NOON,
	DUSK,
	MIDNIGHT,
}

const PRESET_PROGRESS := {
	Preset.DAWN: 0.0,
	Preset.NOON: 0.25,
	Preset.DUSK: 0.5,
	Preset.MIDNIGHT: 0.75,
}
const DAY_COLOR := Color(1.0, 0.98, 0.92)
const SUNSET_COLOR := Color(1.0, 0.65, 0.35)
const NIGHT_COLOR := Color(0.45, 0.55, 0.8)

@export var sun: DirectionalLight3D
@export_range(1.0, 3600.0, 1.0, "suffix:s") var day_length := 60.0
@export var running := true

var time := 0.0

var _registered: Array[String] = []


func _ready() -> void:
	_reg("dn_cycle_time.get", get_status, "Shows the day/night cycle state.")

	_reg("dn_cycle_time.set", set_time, "Jumps to a time in the cycle.")
	DCKit.merge_param(
		"dn_cycle_time.set",
		0,
		DCDefinition.Param.scalar("seconds").describe("Seconds into the cycle."),
	)
	DCKit.add_alias("dn_cycle_time.set", "settime")

	_reg("dn_cycle_time.length", set_day_length, "Sets the length of a full day.")
	DCKit.merge_param(
		"dn_cycle_time.length",
		0,
		DCDefinition.Param.scalar("seconds").describe("Length of one day."),
	)

	_reg(
		"dn_cycle_time.pause",
		pause_cycle,
		"Pauses or resumes the cycle. Without an argument it toggles.",
	)
	DCKit.merge_param(
		"dn_cycle_time.pause",
		0,
		DCDefinition.Param.new("paused", [true, false, Vector2(1, 1)]),
	)

	_reg("dn_cycle_time.preset", apply_preset, "Jumps to a named time of day.") # the enum gives the completions
	_apply_sun(1.0)


func _reg(cmd: String, fn: Callable, desc := "") -> void:
	if DCKit.register_method(cmd, fn, desc):
		_registered.append(cmd)


func _exit_tree() -> void:
	for cmd in _registered:
		DCKit.unregister(cmd)


func _process(delta: float) -> void:
	if not running or sun == null:
		return

	if not is_finite(time):
		DCKit.log_warn("Day/night time became non-finite. Resetting to 0.")
		time = 0.0

	if not is_finite(day_length) or day_length <= 0.0:
		DCKit.log_warn("Invalid day length. Resetting to 60 seconds.")
		day_length = 60.0

	time += delta
	_apply_sun(1.0 - exp(-2.0 * delta))


func get_status() -> Dictionary:
	var progress := fposmod(time, day_length) / day_length
	return {
		"time": snappedf(time, 0.01),
		"progress": snappedf(progress, 0.001),
		"day_length": day_length,
		"running": running,
	}


func set_time(seconds: float) -> String:
	if not is_finite(seconds):
		DCKit.log_warn("Invalid time received (%s). Resetting to 0." % seconds)
		seconds = 0.0

	time = seconds
	_apply_sun(1.0)
	return "Time set to %.2f s." % time


func set_day_length(seconds: float = 60.0) -> String:
	if not is_finite(seconds):
		DCKit.log_warn("Invalid day length (%s). Using 60 seconds." % seconds)
		seconds = 60.0

	seconds = maxf(seconds, 1.0)

	time *= seconds / day_length
	day_length = seconds

	return "Day length set to %.0f s." % seconds


func pause_cycle(paused: Variant = null) -> String:
	running = not running if paused == null else not bool(paused)
	return "Cycle %s." % ("running" if running else "paused")


func apply_preset(preset: Preset) -> String:
	time = PRESET_PROGRESS[preset] * day_length
	_apply_sun(1.0)
	return "Time of day: %s." % Preset.keys()[preset].capitalize()


func _apply_sun(weight: float) -> void:
	if sun == null:
		return
	sun.rotation_degrees.x = (time / day_length) * 360.0 + 180.0
	var height := sun.global_basis.z.y # -1..1
	var color := NIGHT_COLOR
	if height > 0.2:
		color = SUNSET_COLOR.lerp(DAY_COLOR, smoothstep(0.2, 0.6, height))
	elif height > -0.1:
		color = NIGHT_COLOR.lerp(SUNSET_COLOR, smoothstep(-0.1, 0.2, height))
	var energy := clampf(height * 2.0, 0.0, 1.5) if height > -0.1 else 0.08
	sun.light_color = sun.light_color.lerp(color, weight)
	sun.light_energy = lerpf(sun.light_energy, energy, weight)
