extends ScrollContainer

func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton       # wheel and click-drag
			or event is InputEventPanGesture     # trackpad
			or event is InputEventScreenTouch
			or event is InputEventScreenDrag):   # touch swipe
		accept_event()
