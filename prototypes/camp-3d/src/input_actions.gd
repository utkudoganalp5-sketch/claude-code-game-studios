class_name InputActions
extends RefCounted
## Registers the game's input actions once at start, so touch, keyboard and gamepad share names.
## Usage: InputActions.register()

const KEYS: Dictionary[StringName, Array] = {
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"jump": [KEY_SPACE, KEY_W, KEY_UP],
	&"attack": [KEY_J, KEY_X],
	&"roll": [KEY_K, KEY_C],
	&"interact": [KEY_E, KEY_ENTER],
	&"sneak": [KEY_SHIFT],
	&"pause": [KEY_ESCAPE, KEY_P],
}
const PAD: Dictionary[StringName, JoyButton] = {
	&"jump": JOY_BUTTON_A, &"attack": JOY_BUTTON_X, &"roll": JOY_BUTTON_B,
	&"interact": JOY_BUTTON_Y, &"pause": JOY_BUTTON_START,
}


## Adds every action that is not there yet.
static func register() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.12)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
		if PAD.has(action):
			var button := InputEventJoypadButton.new()
			button.button_index = PAD[action]
			InputMap.action_add_event(action, button)
	for side: int in [-1, 1]:
		var axis := InputEventJoypadMotion.new()
		axis.axis = JOY_AXIS_LEFT_X
		axis.axis_value = side
		InputMap.action_add_event(&"move_left" if side < 0 else &"move_right", axis)
