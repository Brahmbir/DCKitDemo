extends Node3D
## Scene root: wires the demo modules together and reacts to the console opening.

@onready var _sun: DirectionalLight3D = $DirectionalLight3D
@onready var _pause: Node3D = $Pause


func _ready() -> void:
	DCKit.console_visibility_changed.connect(_on_console_visibility_changed)

	var cycle := DayNightCycle.new()
	cycle.name = "DayNightCycle"
	cycle.sun = _sun
	add_child(cycle)

	for node: Node in [UIPlayground.new(), UICommands.new(), DemoTypes.new()]:
		node.name = node.get_script().get_global_name()
		add_child(node)


func _input(event: InputEvent) -> void:
	if (
		event is InputEventKey and event.pressed
		and not event.echo and event.keycode == KEY_QUOTELEFT
	):
		DCKit.toggle_console()
		get_viewport().set_input_as_handled()


func _on_console_visibility_changed(is_open: bool) -> void:
	_pause.process_mode = Node.PROCESS_MODE_DISABLED if is_open else Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_open else Input.MOUSE_MODE_CAPTURED
