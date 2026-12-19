extends RefCounted
## A board of choices taken one step at a time. Pure state: no UI and no saving.
## Each step is [prompt, three options, correct index, why the others fail, hint].
## Subclasses set the data and may draw an illustration for the current step.

var title := ''
var brief := 'Alege cu 1–3 sau cu clic. Poți reveni oricând cu R.'
var steps: Array = []
var ending := ''
var action := 'E · Gata'
var phase := 0
var warning := ''
var tries := 0

func reset() -> void:
	phase=0
	warning=''

func finished() -> bool:
	return phase==steps.size()

func action_visible() -> bool:
	return finished()

func action_label() -> String:
	return action

func commit() -> bool:
	return finished()

func prompt() -> String:
	return ending if finished() else steps[phase][0]

func options() -> Array:
	return [] if finished() else steps[phase][1]

func help() -> String:
	return '' if finished() else steps[phase][4]

## One move. Returns true when the board advanced.
func choose(index: int) -> bool:
	if finished() or index<0 or index>=options().size(): return false
	tries+=1
	if index==steps[phase][2]:
		phase+=1
		warning=''
		return true
	warning=steps[phase][3]
	return false

## Keys that solve the board from the start, for tests and the replay helper.
func solution() -> Array:
	var keys: Array = []
	for step in steps: keys.append(step[2])
	return keys

func draw(_canvas: Control, _view: Control) -> void: pass
