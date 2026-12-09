extends Control
## Paints the background scene (room, office, campus, parents' home) with simple shapes.
## Placeholder art: an illustrator's images replace this later.

var scene_name := "pg_room"
var mood := 1.0  # 0 = gloomy, 1 = normal


func set_scene(n: String, m: float) -> void:
	scene_name = n
	mood = clampf(m, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	match scene_name:
		"office":
			_office()
		"campus":
			_campus()
		"home":
			_home()
		_:
			_pg_room()
	if mood < 0.5:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.12, (0.5 - mood) * 0.9))


func _r(x: float, y: float, w: float, h: float, c: String) -> void:
	draw_rect(Rect2(x, y, w, h), Color(c))


func _pg_room() -> void:
	_r(0, 0, 1280, 560, "1b2438")
	_r(0, 560, 1280, 240, "2a2320")
	_r(86, 110, 380, 270, "3a3330")
	_r(96, 120, 360, 250, "0b1020")
	for b in [[116, 150, 46], [176, 190, 60], [252, 120, 40], [306, 210, 70], [388, 140, 50]]:
		_r(b[0], 370 - b[1], b[2], b[1], "1c2742")
	for w in [[188, 230], [212, 270], [322, 210], [346, 250], [346, 310], [130, 290], [402, 280]]:
		_r(w[0], w[1], 8, 8, "f2c46d")
	draw_circle(Vector2(403, 158), 17, Color("e9e2cf"))
	_r(86, 380, 400, 12, "3a3330")
	_r(60, 500, 520, 110, "33405e")
	_r(60, 470, 150, 60, "d9d4c7")
	_r(560, 430, 140, 180, "3a3330")
	_r(600, 360, 6, 72, "5c524c")
	_r(576, 340, 60, 30, "f2a65a")
	draw_circle(Vector2(606, 440), 90, Color(0.95, 0.65, 0.35, 0.08))
	_r(580, 410, 90, 22, "4a6fa5")


func _office() -> void:
	_r(0, 0, 1280, 520, "cfd6e0")
	_r(0, 90, 1280, 300, "b9c4d3")
	for x in [120, 420, 860, 1140]:
		_r(x, 90, 6, 300, "9aa7b8")
	_r(0, 520, 1280, 280, "8a6a4f")
	_r(0, 520, 1280, 16, "a3815f")
	_r(150, 478, 150, 44, "e9e4d8")
	_r(1000, 470, 56, 60, "f4f1ea")
	draw_circle(Vector2(1180, 470), 46, Color("5f8f4e"))
	_r(1170, 470, 20, 60, "6b4e3a")


func _campus() -> void:
	_r(0, 0, 1280, 460, "9cc3e6")
	_r(0, 460, 1280, 340, "6a9f58")
	_r(140, 200, 560, 260, "d9c9a8")
	_r(140, 180, 560, 24, "b49a73")
	for i in 6:
		_r(170 + i * 88, 240, 48, 70, "7c95b3")
		_r(170 + i * 88, 350, 48, 70, "7c95b3")
	_r(380, 380, 80, 80, "6b4e3a")
	draw_circle(Vector2(900, 330), 90, Color("4f7d3f"))
	_r(888, 380, 24, 90, "6b4e3a")
	draw_circle(Vector2(1120, 120), 40, Color("f7e8a6"))
	_r(0, 600, 1280, 30, "c9b99a")


func _home() -> void:
	_r(0, 0, 1280, 560, "4a3528")
	_r(0, 560, 1280, 240, "2e211b")
	_r(96, 110, 340, 240, "3a2a20")
	_r(106, 120, 320, 220, "f2a65a")
	_r(106, 250, 320, 90, "c9744a")
	draw_circle(Vector2(330, 230), 34, Color("ffd9a0"))
	_r(80, 470, 460, 100, "7a3e3e")
	_r(80, 430, 460, 50, "8f4a4a")
	_r(620, 150, 120, 90, "d9c9a8")
	_r(630, 160, 100, 70, "9cc3e6")
	_r(820, 170, 80, 100, "d9c9a8")
	_r(830, 180, 60, 80, "b9e0b0")
	draw_circle(Vector2(640, 520), 120, Color(1.0, 0.75, 0.4, 0.06))
