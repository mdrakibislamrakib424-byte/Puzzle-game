extends Node2D

const START = Vector2(360, 1080)
const MAX_LEN = 3200.0
const STEP = 10.0
const INK = Color("20233a")
const SHIRTS = [Color("f2a93b"), Color("e6298a"), Color("21c58e"), Color("4a7dff")]

var levels = []
var save = {"level": 0, "coins": 0, "girl": false, "shirt": 0}
var path = PackedVector2Array()
var state = "menu"
var dragging = false
var got = {}
var time = 0.0
var since = 0.0
var stars = 0
var used = 0.0

func _ready():
	levels = JSON.parse_string(FileAccess.get_file_as_string("res://levels.json"))
	var old = JSON.parse_string(FileAccess.get_file_as_string("user://save.json")) if FileAccess.file_exists("user://save.json") else null
	if old is Dictionary:
		save.merge(old, true)
	reset()
	state = "menu"

func store():
	FileAccess.open("user://save.json", FileAccess.WRITE).store_string(JSON.stringify(save))

func data():
	return levels[int(save["level"]) % levels.size()]

func vec(a):
	return Vector2(a[0], a[1])

func rect(a):
	return Rect2(a[0], a[1], a[2], a[3])

func reset():
	path = PackedVector2Array([START])
	got = {}
	dragging = false
	used = 0.0
	set_state("play")

func set_state(s):
	state = s
	since = 0.0

func laser_on():
	if not data().has("laser") or got.has("lever"):
		return false
	return data().has("lever") or fmod(time, 3.0) < 1.6

func tip():
	return path[path.size() - 1]

func solids():
	var list = []
	for w in data()["walls"]:
		list.append(rect(w))
	if data().has("door") and not got.has("key"):
		list.append(rect(data()["door"]))
	if data().has("block") and not got.has("rope"):
		list.append(rect(data()["block"]))
	return list

func blocked(p):
	if p.x < 16 or p.x > 704 or p.y < 130 or p.y > 1130:
		return true
	for w in solids():
		if w.grow(18).has_point(p):
			return true
	return false

func stretch(target):
	while (path.size() - 1) * STEP < MAX_LEN and tip().distance_to(target) >= STEP:
		var next = tip() + tip().direction_to(target) * STEP
		if blocked(next):
			return
		path.append(next)
		for item in ["key", "lever", "rope", "help", "trap", "gem"]:
			if data().has(item) and not got.has(item) and next.distance_to(vec(data()[item])) < 45:
				got[item] = time
				Input.vibrate_handheld(40)

func _unhandled_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var p = event.position - position
		if not event.pressed:
			if dragging:
				dragging = false
				used = (path.size() - 1) * STEP
				set_state("pull")
		elif state == "menu":
			if Rect2(160, 700, 400, 100).has_point(p):
				reset()
			elif Rect2(160, 830, 400, 90).has_point(p):
				save["girl"] = not save["girl"]
				store()
			elif Rect2(160, 940, 400, 90).has_point(p):
				save["shirt"] = (int(save["shirt"]) + 1) % SHIRTS.size()
				store()
		elif p.y > 1150:
			if p.x < 240:
				set_state("menu")
			elif p.x < 480:
				reset()
			elif int(save["coins"]) >= 30:
				save["coins"] = int(save["coins"]) - 30
				save["level"] = (int(save["level"]) + 1) % levels.size()
				store()
				reset()
		elif state == "win" or state == "lose":
			if since > 0.6:
				reset()
		elif state == "play" and p.distance_to(tip()) < 100:
			dragging = true
	elif event is InputEventMouseMotion and dragging:
		stretch(event.position - position)

func _process(delta):
	position.y = max(0.0, (get_viewport_rect().size.y - 1280) / 2)
	time += delta
	since += delta
	if state == "pull":
		path.resize(max(1, path.size() - max(1, int(delta * 220))))
		if path.size() == 1:
			if got.has("gem"):
				win()
			else:
				set_state("play")
				got = {}
	if (state == "play" or state == "pull") and caught():
		dragging = false
		set_state("lose")
		Input.vibrate_handheld(400)
	if (state == "play" or state == "pull") and laser_on():
		for p in path:
			if abs(p.y - data()["laser"]) < 12:
				dragging = false
				set_state("lose")
				Input.vibrate_handheld(300)
				break
	queue_redraw()

func looking():
	return data().has("watch") and not got.has("help") and fmod(time, 4.0) > 2.6

func caught():
	var d = data()
	if not d.has("who"):
		return false
	if got.has("trap") or (d.has("help") and got.has("gem") and not got.has("help")):
		return true
	if looking() and path.size() > 3:
		return true
	if d["kind"] == "dog" and got.has("help"):
		return false
	for p in path:
		if p.distance_to(vec(d["who"])) < 70:
			return true
	return false

func victim():
	var d = data()
	var c = vec(d["who"])
	var kind = d["kind"]
	var angry = state == "lose"
	var fooled = got.has("help")
	if fooled and kind == "dog":
		c = vec(d["help"]) + Vector2(60, 0)
	if angry:
		c = c.lerp(START + Vector2(30, -20), min(1.0, since * 1.6))
	var head = c + Vector2(0, -50)
	if kind == "dog":
		limb([c + Vector2(-40, 0), c + Vector2(40, 0)], 44, Color("d99a55"))
		for x in [-40, -15, 15, 40]:
			limb([c + Vector2(x, 15), c + Vector2(x, 55)], 12)
		head = c + Vector2(-45, -35)
		ball(head + Vector2(-28, -20), 16, Color("8a5a33"))
		ball(head + Vector2(28, -20), 16, Color("8a5a33"))
		ball(head, 34, Color("d99a55"))
		ball(head + Vector2(0, 14), 9, INK)
	else:
		limb([c, c + Vector2(0, 40), c + Vector2(-30, 90)])
		limb([c + Vector2(0, 40), c + Vector2(30, 90)])
		var swing = sin(time * 20) * 45 if angry else 20.0
		limb([c + Vector2(-55, -swing), c, c + Vector2(55, swing)])
		ball(head, 42, Color("ffc4b8") if angry else Color.WHITE)
	for side in [-14, 14]:
		var eye = head + Vector2(side, -6)
		if angry:
			limb([eye + Vector2(-side, 2), eye + Vector2(side * 0.6, -14)], 6)
			draw_circle(eye, 6, INK)
		elif kind == "sleep" or fooled or (kind == "phone" and not looking()):
			draw_line(eye + Vector2(-8, 0), eye + Vector2(8, 0), INK, 5, true)
		else:
			draw_circle(eye, 7, INK)
	if kind == "glasses" and not fooled:
		for side in [-16, 16]:
			draw_arc(head + Vector2(side, -6), 15, 0, TAU, 24, BROWN, 5, true)
	if kind == "phone" and not angry:
		panel(Rect2(c + Vector2(-75, -10), Vector2(30, 48)), Color("4a7dff"), 6, 4)
	if kind == "sleep" and not angry:
		text("Z z z", head.y - 55 + sin(time * 2) * 8, 34, BROWN, head.x - 60, 120)
	if looking() and not angry:
		text("!", head.y - 55, 70, Color("ff3b14"), head.x - 40, 80)
	if angry and since > 0.6:
		var hit = START + Vector2(-50, -80)
		for i in 8:
			var ray = Vector2.RIGHT.rotated(i * TAU / 8 + time * 3)
			draw_line(hit + ray * 15, hit + ray * 50, Color("ffb400"), 9, true)

func things():
	var d = data()
	if d.has("trap"):
		var t = vec(d["trap"])
		ball(t + Vector2(-22, -30), 14, Color("ffd23f"))
		ball(t + Vector2(22, -30), 14, Color("ffd23f"))
		ball(t, 36, Color("ff6b6b"))
		limb([t + Vector2(0, -22), t, t + Vector2(18, 6)], 5)
	if not d.has("help") or got.has("help") and d["kind"] != "dog":
		return
	var h = vec(d["help"])
	if d["kind"] == "dog":
		if got.has("help"):
			h += Vector2(0, 30)
		limb([h + Vector2(-28, 0), h + Vector2(28, 0)], 16, Color("f4ecd8"))
		for off in [Vector2(-32, -9), Vector2(-32, 9), Vector2(32, -9), Vector2(32, 9)]:
			ball(h + off, 11, Color("f4ecd8"))
	elif d["kind"] == "glasses":
		for side in [-20, 20]:
			draw_arc(h + Vector2(side, 0), 18, 0, TAU, 24, BROWN, 7, true)
	else:
		limb([h + Vector2(0, 40), h], 8, BROWN)
		ball(h, 28, Color("ffe36b"))

func win():
	var par = data()["par"]
	stars = 3 if used <= par else (2 if used <= par * 1.3 else 1)
	save["coins"] = int(save["coins"]) + stars * 10
	save["level"] = (int(save["level"]) + 1) % levels.size()
	store()
	path = PackedVector2Array([START])
	state = "win"
	since = 0.0

const BROWN = Color("6b4030")

func text(value, y, size, color = BROWN, x = 0, width = 720):
	draw_string_outline(ThemeDB.fallback_font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_CENTER, width, size, 6, color)
	draw_string(ThemeDB.fallback_font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

func panel(r, color, radius = 26, border = 7):
	var box = StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = BROWN
	box.set_border_width_all(border)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	draw_style_box(box, r)

func button(r, label, color):
	panel(r, color)
	text(label, r.position.y + r.size.y / 2 + 13, 36, BROWN, r.position.x, r.size.x)

func limb(points, width = 9.0, color = INK):
	draw_polyline(PackedVector2Array(points), color, width, true)
	for p in points:
		draw_circle(p, width / 2, color)

func ball(c, r, fill):
	draw_circle(c, r, fill)
	draw_arc(c, r, 0, TAU, 48, INK, 6, true)

func gem(c):
	var pts = PackedVector2Array([c + Vector2(-22, -28), c + Vector2(22, -28), c + Vector2(40, -6), c + Vector2(0, 36), c + Vector2(-40, -6), c + Vector2(-22, -28)])
	draw_colored_polygon(pts, Color("4fd6f2"))
	draw_polyline(pts, INK, 6, true)
	draw_line(c + Vector2(-40, -6), c + Vector2(40, -6), INK, 3, true)
	draw_line(c + Vector2(-18, -20), c + Vector2(-6, -20), Color.WHITE, 6, true)
	var spark = c + Vector2(34, -34)
	var k = 8 + sin(time * 6) * 4
	draw_line(spark - Vector2(k, 0), spark + Vector2(k, 0), Color("ffb400"), 4, true)
	draw_line(spark - Vector2(0, k), spark + Vector2(0, k), Color("ffb400"), 4, true)

func hero(base, mood):
	var c = base + Vector2(0, sin(time * 3) * 3)
	if mood == "win":
		c.y -= abs(sin(time * 8)) * 40
	if mood == "lose":
		c.x += sin(time * 40) * 6
	draw_set_transform(base + Vector2(0, 92), 0, Vector2(1, 0.25))
	draw_circle(Vector2.ZERO, 54, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO)
	var hip = c + Vector2(0, 34)
	limb([hip, c + Vector2(-22, 62), base + Vector2(-34, 92), base + Vector2(-52, 92)])
	limb([hip, c + Vector2(22, 62), base + Vector2(34, 92), base + Vector2(52, 92)])
	limb([c + Vector2(0, -12), hip])
	var lift = -60 if mood == "win" else 30
	limb([c, c + Vector2(-34, 12), c + Vector2(-52, lift)])
	var head = c + Vector2(0, -56)
	ball(head, 44, Color.WHITE)
	var cap = SHIRTS[int(save["shirt"])]
	panel(Rect2(head + Vector2(-42, -52), Vector2(84, 30)), cap, 14, 5)
	if save["girl"]:
		ball(head + Vector2(-48, 4), 15, Color("8a4a2f"))
		ball(head + Vector2(48, 4), 15, Color("8a4a2f"))
	for side in [-16, 16]:
		var eye = head + Vector2(side, -4)
		draw_circle(head + Vector2(side * 1.7, 14), 7, Color("ffb0b0"))
		if mood == "lose":
			limb([eye + Vector2(-8, -7), eye + Vector2(7, 0), eye + Vector2(-8, 7)] if side < 0 else [eye + Vector2(8, -7), eye + Vector2(-7, 0), eye + Vector2(8, 7)], 5)
		elif mood == "win" or fmod(time, 3.0) < 0.12:
			draw_arc(eye + Vector2(0, 3), 8, PI, TAU, 12, INK, 5, true)
		else:
			draw_circle(eye, 9, INK)
			draw_circle(eye + Vector2(3, -3), 3, Color.WHITE)
	if mood == "lose":
		ball(head + Vector2(0, 22), 10, Color("d9534f"))
	else:
		draw_arc(head + Vector2(0, 12), 16 if mood == "win" else 10, 0.2, 2.9, 16, INK, 5, true)

func scenery():
	draw_rect(Rect2(0, -position.y, 720, 1280 + position.y * 2), Color("fffdf8"))
	panel(Rect2(10, 125, 700, 1012), Color("fffdf8"), 30, 9)
	draw_rect(Rect2(20, 860, 680, 40), Color("c9e28a"))
	draw_rect(Rect2(20, 900, 680, 226), Color("d9c8b6"))
	draw_rect(Rect2(20, 896, 680, 9), Color("b09a86"))
	for x in [70, 110, 600, 640]:
		limb([Vector2(x, 900), Vector2(x, 815)], 16, Color("c99863"))
	limb([Vector2(50, 840), Vector2(130, 840)], 10, Color("b58350"))
	limb([Vector2(580, 840), Vector2(660, 840)], 10, Color("b58350"))
	panel(Rect2(560, 1040, 110, 75), Color("c58a48"), 12, 5)
	panel(Rect2(592, 1020, 46, 24), Color(0, 0, 0, 0), 8, 5)

func _draw():
	scenery()
	if state == "menu":
		text("SHADOW HEIST", 250, 72)
		hero(Vector2(360, 480), "win")
		button(Rect2(160, 700, 400, 100), "PLAY", Color("ffd89a"))
		button(Rect2(160, 830, 400, 90), "HERO: GIRL" if save["girl"] else "HERO: BOY", Color("e9ccff"))
		button(Rect2(160, 940, 400, 90), "CHANGE CAP", Color("c8f2e8"))
		return
	var d = data()
	for w in d["walls"]:
		var r = rect(w)
		panel(r, Color("e8955a"), 10, 6)
		for x in range(int(r.position.x) + 48, int(r.end.x) - 10, 56):
			draw_line(Vector2(x, r.position.y + 6), Vector2(x - 8, r.end.y - 6), BROWN, 4, true)
	if d.has("door") and not got.has("key"):
		panel(rect(d["door"]), Color("aeb8cc"), 8, 6)
	if d.has("rope"):
		var at = vec(d["rope"])
		var box = rect(d["block"])
		if got.has("rope"):
			box.position.y += pow(time - got["rope"], 2) * 1500
		else:
			limb([at, box.get_center()], 9, Color("c9974f"))
			ball(at, 20, Color("e8c48a"))
		panel(box, Color("c58a48"), 8, 6)
	if d.has("laser"):
		var y = d["laser"]
		draw_line(Vector2(20, y), Vector2(700, y), Color(1, 0.15, 0.2, 1.0 if laser_on() else 0.15), 7, true)
		ball(Vector2(28, y), 15, Color("8b95ad"))
		ball(Vector2(692, y), 15, Color("8b95ad"))
	if d.has("key") and not got.has("key"):
		var k = vec(d["key"]) + Vector2(0, sin(time * 4) * 6)
		limb([k, k + Vector2(36, 0), k + Vector2(36, 16)], 10, Color("f2b705"))
		ball(k + Vector2(-12, 0), 17, Color("ffd23f"))
	if d.has("lever"):
		var l = vec(d["lever"])
		var knob = l + Vector2(30 if got.has("lever") else -30, -40)
		limb([l, knob], 11, Color("8b95ad"))
		ball(knob, 18, Color("5fd38d") if got.has("lever") else Color("ff5a5a"))
		panel(Rect2(l + Vector2(-36, -4), Vector2(72, 26)), Color("aeb8cc"), 10, 5)
	things()
	if d.has("who"):
		victim()
	var man = START + Vector2(-90, 0)
	hero(man, state)
	if state != "win":
		var arm = PackedVector2Array([man, man + Vector2(45, 25)])
		arm.append_array(path)
		draw_polyline(arm, INK, 22, true)
		draw_polyline(arm, Color.WHITE, 10, true)
		var h = tip()
		for a in [-0.7, 0.0, 0.7]:
			ball(h + Vector2(0, -20).rotated(a), 9, Color.WHITE)
		ball(h, 21, Color.WHITE)
		gem(h if got.has("gem") else vec(d["gem"]))
	text("Level %d" % (int(save["level"]) + 1), 58, 46)
	text(d["tip"] + "   |   Coins %d" % int(save["coins"]), 105, 28)
	button(Rect2(30, 1160, 200, 100), "MENU", Color("e9ccff"))
	button(Rect2(260, 1160, 200, 100), "RETRY", Color("ffd89a"))
	button(Rect2(490, 1160, 200, 100), "SKIP 30", Color("c8f2e8"))
	if state == "win" or state == "lose":
		var won = state == "win"
		var grow = min(1.0, since * 4)
		draw_set_transform(Vector2(360, 600), -0.18, Vector2(grow, grow))
		text("AWESOME!" if won else "OOPS!!!", 0, 100, Color("2fa84f") if won else Color("ff3b14"), -360)
		draw_set_transform(Vector2.ZERO)
		if won:
			for i in 3:
				ball(Vector2(260 + i * 100, 690), 32, Color("ffd23f") if i < stars else Color("e6e0d8"))
			for i in 50:
				draw_rect(Rect2(Vector2((i * 97) % 720, fmod(since * 300 + i * 71, 1100)), Vector2(10, 18)), SHIRTS[i % 4])
		text("Tap to continue" if won else "Go on! You can do it!", 780, 36)
