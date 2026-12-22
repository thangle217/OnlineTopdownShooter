extends RefCounted
## Keep only the strongest slow, with its own lifetime.
var remaining := 0.0
var factor := 1.0


func apply(fraction: float, seconds: float) -> void:
	if seconds > 0.0 and 1.0 - fraction < factor:
		factor = 1.0 - fraction
		remaining = seconds


func tick(delta: float) -> void:
	remaining = maxf(0.0, remaining - delta)
	if remaining <= 0.0:
		factor = 1.0


func clear() -> void:
	tick(remaining)
