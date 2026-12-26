class_name InputActions
extends RefCounted
## Keyboard and gamepad controls. Mouse and touch are handled where they are used.

const ROTATE_LEFT: StringName = &"camera_rotate_left"
const ROTATE_RIGHT: StringName = &"camera_rotate_right"
const TILT: StringName = &"camera_tilt"
const CURSOR_LEFT: StringName = &"cursor_left"
const CURSOR_RIGHT: StringName = &"cursor_right"
const CURSOR_UP: StringName = &"cursor_up"
const CURSOR_DOWN: StringName = &"cursor_down"
const ALTITUDE_UP: StringName = &"altitude_up"
const ALTITUDE_DOWN: StringName = &"altitude_down"
const CONFIRM: StringName = &"battle_confirm"
const CANCEL: StringName = &"battle_cancel"
const UNDO: StringName = &"battle_undo"
const END_TURN: StringName = &"battle_end_turn"
const NEXT_ABILITY: StringName = &"battle_next_ability"

const KEYS: Dictionary[StringName, Array] = {
	ROTATE_LEFT: [KEY_Q], ROTATE_RIGHT: [KEY_E], TILT: [KEY_T],
	CURSOR_LEFT: [KEY_LEFT, KEY_A], CURSOR_RIGHT: [KEY_RIGHT, KEY_D],
	CURSOR_UP: [KEY_UP, KEY_W], CURSOR_DOWN: [KEY_DOWN, KEY_S],
	ALTITUDE_UP: [KEY_PAGEUP, KEY_R], ALTITUDE_DOWN: [KEY_PAGEDOWN, KEY_F],
	CONFIRM: [KEY_ENTER, KEY_SPACE], CANCEL: [KEY_ESCAPE], UNDO: [KEY_Z, KEY_BACKSPACE],
	END_TURN: [KEY_X], NEXT_ABILITY: [KEY_TAB],
}
const BUTTONS: Dictionary[StringName, JoyButton] = {
	ROTATE_LEFT: JOY_BUTTON_LEFT_SHOULDER, ROTATE_RIGHT: JOY_BUTTON_RIGHT_SHOULDER,
	TILT: JOY_BUTTON_RIGHT_STICK,
	CURSOR_LEFT: JOY_BUTTON_DPAD_LEFT, CURSOR_RIGHT: JOY_BUTTON_DPAD_RIGHT,
	CURSOR_UP: JOY_BUTTON_DPAD_UP, CURSOR_DOWN: JOY_BUTTON_DPAD_DOWN,
	CONFIRM: JOY_BUTTON_A, CANCEL: JOY_BUTTON_B, UNDO: JOY_BUTTON_X,
	NEXT_ABILITY: JOY_BUTTON_Y, END_TURN: JOY_BUTTON_START,
}
const TRIGGERS: Dictionary[StringName, JoyAxis] = {
	ALTITUDE_UP: JOY_AXIS_TRIGGER_RIGHT, ALTITUDE_DOWN: JOY_AXIS_TRIGGER_LEFT,
}


## Safe to call more than once.
static func register() -> void:
	if InputMap.has_action(ROTATE_LEFT):
		return
	for action: StringName in KEYS:
		InputMap.add_action(action)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
		if BUTTONS.has(action):
			var button := InputEventJoypadButton.new()
			button.button_index = BUTTONS[action]
			button.device = -1
			InputMap.action_add_event(action, button)
		if TRIGGERS.has(action):
			var trigger := InputEventJoypadMotion.new()
			trigger.axis = TRIGGERS[action]
			trigger.axis_value = 1.0
			trigger.device = -1
			InputMap.action_add_event(action, trigger)
