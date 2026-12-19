extends RefCounted
## Translates gameplay events after GUI routing. Releases can be observed before GUI.
## A single pending action expires at 200 ms (24 ticks in the default project).

signal gift_requested

enum Action { NONE, QUICK, HEAVY, HIGH, LOW, WARD, SHOT, STEP, DODGE, GIFT }
const Fighter = preload('res://fighter.gd')
const BUFFER_SECONDS := .2
const MOVEMENT_KEYS := [KEY_A, KEY_D, KEY_W, KEY_S, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]
const KEY_ACTIONS := {
	KEY_J: Action.QUICK, KEY_K: Action.HEAVY, KEY_Y: Action.HIGH, KEY_O: Action.LOW,
	KEY_I: Action.WARD, KEY_SHIFT: Action.STEP, KEY_SPACE: Action.DODGE,
}
const FIGHTER_COMMANDS := {
	Action.QUICK: Fighter.QUICK, Action.HEAVY: Fighter.COMMITTED, Action.HIGH: Fighter.HIGH,
	Action.LOW: Fighter.LOW, Action.WARD: Fighter.WARD, Action.SHOT: Fighter.SHOT,
	Action.STEP: Fighter.STEP, Action.DODGE: Fighter.STEP,
}

var allow_bow := false
var allow_gift := false
var buffer_gift := false
var side_on := false
var legacy_u_high := false
var pending := Action.NONE
var step_direction := Vector2.ZERO
var mouse_guard := false
var _held := {}
var _age := 0.0
var _press_direction := Vector2.ZERO
var _mouse_mode := -1

func clear() -> void:
	pending = Action.NONE
	step_direction = Vector2.ZERO
	_held.clear()
	mouse_guard = false

func sync_pointer(mode: int) -> void:
	if mode != _mouse_mode:
		clear()
		_mouse_mode = mode

static func key_for(event: InputEventKey) -> Key:
	return event.physical_keycode if event.physical_keycode != 0 else event.keycode

func observe_release(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_canceled():
		return
	if event is InputEventKey:
		_held.erase(key_for(event))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		mouse_guard = false

func movement() -> Vector2:
	var right := _held.has(KEY_D) or _held.has(KEY_RIGHT)
	var left := _held.has(KEY_A) or _held.has(KEY_LEFT)
	var back := _held.has(KEY_S) or _held.has(KEY_DOWN)
	var forward := _held.has(KEY_W) or _held.has(KEY_UP)
	return Vector2(int(right) - int(left), 0 if side_on else int(back) - int(forward)).normalized()

func guarding() -> bool:
	return mouse_guard or _held.has(KEY_L)

func handle_event(event: InputEvent, allow_mouse := true) -> bool:
	observe_release(event)
	if event is InputEventMouseButton:
		if not allow_mouse or event.alt_pressed or event.is_canceled():
			return false
		match event.button_index:
			MOUSE_BUTTON_RIGHT:
				mouse_guard = event.pressed
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE:
				if event.pressed:
					_queue(Action.QUICK if event.button_index == MOUSE_BUTTON_LEFT else Action.HEAVY)
			_: return false
		return true
	if not event is InputEventKey:
		return false
	var key := key_for(event)
	var fresh: bool = event.pressed and not event.echo and not event.is_canceled()
	if key in MOVEMENT_KEYS or key == KEY_L:
		if fresh:
			_held[key] = true
		return true
	if key == KEY_Q and allow_gift:
		if fresh:
			if buffer_gift: _queue(Action.GIFT)
			else: gift_requested.emit()
		return true
	var action: Action = KEY_ACTIONS.get(key, Action.NONE)
	if key == KEY_U:
		action = Action.SHOT if allow_bow else (Action.HIGH if legacy_u_high else Action.NONE)
	if action == Action.NONE:
		return false
	if fresh:
		if side_on and key == KEY_J:
			# Retain the directional keyboard chord for the side-on duel.
			var high := _held.has(KEY_W) or _held.has(KEY_UP)
			var low := _held.has(KEY_S) or _held.has(KEY_DOWN)
			if high != low:
				action = Action.HIGH if high else Action.LOW
		_queue(action)
	return true

func _queue(action: Action) -> void:
	pending = action
	_age = 0.0
	_press_direction = movement()

func consume(dt: float, ready: bool) -> Action:
	if pending == Action.NONE:
		return Action.NONE
	if _age >= BUFFER_SECONDS - .000001:
		pending = Action.NONE
		return Action.NONE
	_age += dt
	var direction := _press_direction
	if pending == Action.STEP and direction == Vector2.ZERO:
		direction = movement()
	if pending == Action.STEP and direction == Vector2.ZERO:
		return Action.NONE
	if not ready or (guarding() and pending not in [Action.STEP, Action.DODGE, Action.WARD, Action.GIFT]):
		return Action.NONE
	var action := pending
	pending = Action.NONE
	step_direction = direction
	return action

static func fighter_command(action: Action) -> int:
	return FIGHTER_COMMANDS.get(action, 0)
