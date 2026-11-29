extends RefCounted
## Native fixed-point translation of 148A–14F0 and 1809–1845.
## No instruction interpreter: these are the game's explicit movement rules.
const FPS = 56.737589
const TICK = 1.0 / FPS
const GRAVITY = 12.0 / 256.0 * FPS * FPS
var x_fp = 64 * 256
var vx_fp = 0
# Original transition 01 -> 02 runs the background object on an even ISR.
# DEC E wraps only the low byte, leaving the first running state at 0x0102.
var road_fp = 258
var frame = 0
var remainder = 0.0
var data: Dictionary

func _init(source: Dictionary) -> void:
	data = source

func advance(dt: float, direction: float) -> Vector2:
	var moved = 0.0
	remainder += dt
	while remainder + 0.0000001 >= TICK:
		remainder -= TICK
		frame += 1
		var index = 1 if direction > 0 else 2 if direction < 0 else 0
		var blend = absf(direction)
		var target_x = int(lerpf(data.controller[1], data.controller[index * 2 + 1], blend) * 256)
		var target_road = int(lerpf(data.controller[0] * 2, data.controller[index * 2] * 2, blend))
		var difference = target_x - x_fp
		var difference_byte = int(ceil(-difference / 256.0)) if difference < 0 else int(difference / 256)
		var magnitude = int(data.horizontalCurve[mini(24, difference_byte)])
		var desired = -magnitude if difference < 0 else magnitude
		vx_fp += (2 if vx_fp < desired else -3) + (frame & 1)
		x_fp = (x_fp + vx_fp) & 65535
		var acceleration = 3 if target_road >= road_fp else -2
		if (frame & 1) == 0:
			road_fp = (road_fp & 65280) | ((road_fp - 1) & 255)
		road_fp = (road_fp + acceleration) & 65535
		moved += (road_fp - vx_fp) / 256.0
	return Vector2(moved, x_fp / 256.0 + 16)

func jump_impulse() -> float:
	var value = road_fp - 135
	if value < 0 or value >= 256:
		value = 209
	value = mini(value, 209)
	return -(value + int(value / 2) + 2) / 256.0 * FPS
