@tool
extends Node2D

const SEA := 137
var rng := RandomNumberGenerator.new()


func box(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(floorf(x), floorf(y), w, h), color)


func disc(x: int, y: int, radius: int, color: Color) -> void:
	for j in range(-radius, radius + 1):
		var w := roundi(sqrt(radius * radius - j * j))
		box(x - w, y + j, 2 * w + 1, 1, color)


func _draw() -> void:
	rng.seed = 507
	for j in range(0, SEA, 2):
		var sky := Color("101933").lerp(Color("46929a"), pow(j / 138.0, 1.5))
		box(-400, j, 1600, 2, sky)
	for i in 170:
		var x := rng.randi_range(-120, 930)
		var y := rng.randi_range(0, 85)
		box(x, y, 1, 1, Color("b4e2df99"))
		if i % 13 == 0:
			box(x - 1, y, 3, 1, Color("adfff880"))
			box(x, y - 1, 1, 3, Color("adfff880"))
	for r in [47, 36, 27, 22, 18]:
		disc(191, 51, r, Color("bffaf30c"))
	disc(191, 51, 15, Color("f2f2ce"))
	disc(196, 47, 13, Color("274761"))
	for i in 53:
		var x := rng.randi_range(-160, 910)
		var y := rng.randi_range(43, 118)
		for j in 6:
			box(x + rng.randi_range(-22, 20), y + j * 2, rng.randi_range(12, 56), 2, Color("a4cdbb15"))
	for layer in 2:
		var shade := Color("336474") if layer == 0 else Color("204159")
		var x := -160
		while x < 1010:
			var w := rng.randi_range(12, 32)
			var y := rng.randi_range(96, 123) + layer * 9
			box(x, y, w, SEA - y, shade)
			if rng.randf() < 0.7:
				for j in range(0, w / 2):
					box(x + j, y - j, w - j * 2, 1, shade)
			box(x + 3, y - 12, 3, 14, shade)
			box(x + 2, y - 13, 5, 2, shade)
			for wx in range(x + 3, x + w - 2, 5):
				for wy in range(y + 3, SEA - 2, 7):
					if rng.randf() > 0.59:
						box(wx, wy, 2, 3, Color("ffcb8088") if layer else Color("a1d1bc66"))
			x += w + rng.randi_range(0, 4)
	_beacon(269, 58)
	for x in [120, 370, 474, 620, 810]:
		_ship(x, 135)
	box(-400, SEA, 1600, 120, Color("173852"))
	for j in range(0, 68):
		box(-400, SEA+j, 1600, 1, Color("0b1729", j / 80.0))
		for i in 16:
			box(rng.randi_range(-100, 930), SEA+j, rng.randi_range(2, 22), 1, Color("5197a038"))
		for x in [191, 269, 415, 563, 722]:
			var width := rng.randi_range(2, 14)
			box(x + rng.randi_range(-10, 10) - width / 2, SEA+j, width, 1, Color("9ce2df50") if x == 191 else Color("ffb96447"))


func _beacon(x: int, y: int) -> void:
	var navy := Color("152f48")
	for j in 73:
		var w := 6 + j / 15
		box(x - w, y + 6 + j, w * 2, 1, navy)
		box(x - w, y + 6 + j, w - 1, 1, Color("3e6670") if j % 24 < 15 else Color("2b495b"))
		if j % 17 < 4:
			box(x + 2, y + 6 + j, 2, 1, Color("ffbd72"))
	for j in 5:
		box(x - 12 - j * 3, SEA - j, 24 + j * 6, 1, navy)
	for j in range(0, 135, 2):
		var h := 1 + j / 10
		box(x - j, y - h, 2, 2 * h, Color(1.0, 0.88, 0.58, 0.17 * (1.0 - j / 135.0)))
	box(x - 11, y + 5, 22, 3, navy)
	box(x - 7, y - 6, 14, 11, navy)
	box(x - 5, y - 4, 10, 8, Color("ffdc87"))
	box(x - 1, y - 5, 1, 10, navy)
	for i in 10:
		box(x - i, y - 15 + i, 2 * i + 1, 1, navy)
	box(x, y - 21, 1, 8, navy)
	for r in [21, 15, 10, 6]:
		disc(x, y, r, Color("ffbc5220"))


func _ship(x: int, y: int) -> void:
	var shade := Color("112c42")
	for i in 5:
		box(x - 20 - i, y - i, 40 + i * 2, 1, shade)
	box(x, y - 38, 1, 36, shade)
	box(x - 14, y - 26, 29, 1, shade)
	for i in 27:
		box(x - 2 - i / 2, y - 33 + i, 1 + i / 2, 1, shade)
		box(x + 3, y - 32 + i, i / 3, 1, shade)
	box(x + 1, y - 38, 7, 2, Color("b27659"))
