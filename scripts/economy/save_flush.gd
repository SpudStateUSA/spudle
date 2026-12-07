extends RefCounted
class_name SaveFlush

## Debounce bursty save requests (focus loss, window close) into one flush.

var delay_seconds: float = 0.35
var pending: bool = false
var flush_count: int = 0
var _remaining: float = 0.0


func arm() -> void:
	pending = true
	_remaining = delay_seconds


func poll(delta: float) -> void:
	if not pending:
		return
	_remaining -= delta
	if _remaining > 0.0:
		return
	pending = false
	flush_count += 1