extends Control
## Draws an original cartoon character from simple shapes, with a mood.
## Placeholder art until an illustrator draws the final cast.
## look keys: skin, hair (short|long|bun|curly|bald), hair_color, top, age ("elder"),
##            glasses, beard, bindi, badge (all bools optional)
## moods: neutral, happy, sad, worried, angry, surprised, ko

var look := {}
var mood := "neutral"


func setup(l: Dictionary, m := "neutral") -> void:
	look = l
	mood = m
	queue_redraw()


func set_mood(m: String) -> void:
	mood = m
	queue_redraw()


func _col(key: String, fallback: String) -> Color:
	return Color(String(look.get(key, fallback)))


func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)


func _rrect(r: Rect2, color: Color, radius: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	draw_style_box(sb, r)


func _cap() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 21:
		var a := deg_to_rad(195.0 + 150.0 * i / 20.0)
		pts.append(Vector2(100, 108) + Vector2(cos(a), sin(a)) * 56.0)
	return pts


func _draw() -> void:
	var s := minf(size.x / 200.0, size.y / 300.0)
	draw_set_transform(Vector2((size.x - 200.0 * s) / 2.0, size.y - 300.0 * s), 0.0, Vector2(s, s))
	var skin := _col("skin", "c68b5e")
	var hair := _col("hair_color", "2b2220")
	var top := _col("top", "3b6ea5")
	var style: String = look.get("hair", "short")
	var elder: bool = look.get("age", "") == "elder"

	_ellipse(Vector2(100, 294), 70, 8, Color(0, 0, 0, 0.2))
	if style == "long":
		_rrect(Rect2(46, 80, 108, 130), hair, 44)
	_rrect(Rect2(40, 178, 120, 122), top, 40)
	_rrect(Rect2(26, 192, 26, 92), top.darkened(0.15), 13)
	_rrect(Rect2(148, 192, 26, 92), top.darkened(0.15), 13)
	draw_circle(Vector2(39, 284), 12, skin)
	draw_circle(Vector2(161, 284), 12, skin)
	draw_colored_polygon(PackedVector2Array([Vector2(80, 178), Vector2(100, 202), Vector2(120, 178)]), top.lightened(0.3))
	if look.get("badge", false):
		draw_line(Vector2(84, 182), Vector2(100, 232), Color("2b3653"), 2.0)
		draw_line(Vector2(116, 182), Vector2(100, 232), Color("2b3653"), 2.0)
		_rrect(Rect2(89, 230, 22, 28), Color("f4f1ea"), 3)
		draw_rect(Rect2(93, 236, 14, 4), Color("58a6ff"))
	draw_rect(Rect2(88, 148, 24, 34), skin.darkened(0.1))

	if style == "bun":
		draw_circle(Vector2(100, 46), 20, hair)
	draw_circle(Vector2(50, 112), 11, skin.darkened(0.06))
	draw_circle(Vector2(150, 112), 11, skin.darkened(0.06))
	draw_circle(Vector2(100, 108), 52, skin)
	match style:
		"curly":
			for p in [Vector2(60, 78), Vector2(78, 62), Vector2(100, 56), Vector2(122, 62), Vector2(140, 78), Vector2(150, 96), Vector2(50, 96)]:
				draw_circle(p, 16, hair)
		"bald":
			draw_circle(Vector2(52, 98), 10, hair)
			draw_circle(Vector2(148, 98), 10, hair)
		_:
			draw_colored_polygon(_cap(), hair)
	if look.get("bindi", false):
		draw_circle(Vector2(100, 92), 3.5, Color("d13b3b"))

	_face(skin, elder)
	if look.get("beard", false):
		draw_colored_polygon(PackedVector2Array([Vector2(60, 118), Vector2(140, 118), Vector2(132, 150), Vector2(100, 166), Vector2(68, 150)]), hair)
		_mouth(Color("f4f1ea"))
	if look.get("glasses", false):
		var g := Color("1b2233")
		draw_arc(Vector2(80, 108), 14, 0, TAU, 24, g, 3.0)
		draw_arc(Vector2(120, 108), 14, 0, TAU, 24, g, 3.0)
		draw_line(Vector2(94, 106), Vector2(106, 106), g, 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _face(skin: Color, elder: bool) -> void:
	var ink := Color("1b2233")
	match mood:
		"ko":
			for cx in [80, 120]:
				draw_line(Vector2(cx - 7, 101), Vector2(cx + 7, 115), ink, 3.0)
				draw_line(Vector2(cx + 7, 101), Vector2(cx - 7, 115), ink, 3.0)
		"happy":
			draw_arc(Vector2(80, 112), 8, PI, TAU, 12, ink, 3.0)
			draw_arc(Vector2(120, 112), 8, PI, TAU, 12, ink, 3.0)
		_:
			for cx in [80, 120]:
				draw_circle(Vector2(cx, 108), 8, Color("ffffff"))
				draw_circle(Vector2(cx, 109), 4.5, ink)
	var brow := Color(String(look.get("hair_color", "2b2220"))).darkened(0.2)
	if elder:
		brow = Color("8a8a8a")
	match mood:
		"sad", "worried", "ko":
			draw_line(Vector2(70, 95), Vector2(88, 89), brow, 3.0)
			draw_line(Vector2(112, 89), Vector2(130, 95), brow, 3.0)
		"angry":
			draw_line(Vector2(70, 89), Vector2(88, 96), brow, 3.0)
			draw_line(Vector2(112, 96), Vector2(130, 89), brow, 3.0)
		"happy", "surprised":
			draw_arc(Vector2(80, 96), 10, deg_to_rad(200), deg_to_rad(340), 10, brow, 3.0)
			draw_arc(Vector2(120, 96), 10, deg_to_rad(200), deg_to_rad(340), 10, brow, 3.0)
		_:
			draw_line(Vector2(71, 92), Vector2(89, 92), brow, 3.0)
			draw_line(Vector2(111, 92), Vector2(129, 92), brow, 3.0)
	if mood == "happy":
		draw_circle(Vector2(68, 126), 7, Color(0.95, 0.45, 0.5, 0.35))
		draw_circle(Vector2(132, 126), 7, Color(0.95, 0.45, 0.5, 0.35))
	if elder:
		draw_line(Vector2(68, 118), Vector2(74, 123), skin.darkened(0.25), 1.5)
		draw_line(Vector2(132, 118), Vector2(126, 123), skin.darkened(0.25), 1.5)
	_mouth(ink)


func _mouth(ink: Color) -> void:
	match mood:
		"happy":
			draw_arc(Vector2(100, 124), 14, deg_to_rad(20), deg_to_rad(160), 16, ink, 3.0)
		"sad", "ko":
			draw_arc(Vector2(100, 144), 12, deg_to_rad(200), deg_to_rad(340), 16, ink, 3.0)
		"surprised":
			draw_circle(Vector2(100, 136), 6, ink)
		"worried":
			draw_polyline(PackedVector2Array([Vector2(88, 136), Vector2(94, 132), Vector2(100, 136), Vector2(106, 132), Vector2(112, 136)]), ink, 2.5)
		"angry":
			draw_line(Vector2(88, 138), Vector2(112, 133), ink, 3.0)
		_:
			draw_line(Vector2(90, 134), Vector2(110, 134), ink, 3.0)
