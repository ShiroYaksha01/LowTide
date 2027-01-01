extends Sprite2D
## A sluice wheel. It turns through drawn steps, so its pixels never tilt.

const STEP := TAU / 64.0

var turn := 0.0:
	set(value):
		turn = value
		frame = posmod(roundi(turn / STEP), hframes)
