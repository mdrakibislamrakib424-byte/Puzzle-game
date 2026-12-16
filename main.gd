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
	if p.x < 16 or p.x > 704 or p.y < 130 or p.y > 1260:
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
		for item in ["key", "lever", "rope", "gem"]:
			if data().has(item) and not got.has(item) and next.distance_to(vec(data()[item])) < 45:
				got[item] = time
				Input.vibrate_handheld(40)

func _unhandled_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var p = event.position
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
		elif p.y < 110 and p.x < 160:
			set_state("menu")
		elif p.y < 110 and p.x > 560:
			reset()
		elif state == "win" or state == "lose":
			if since > 0.6:
				reset()
		elif state == "play" and p.distance_to(tip()) < 100:
			dragging = true
	elif event is InputEventMouseMotion and dragging:
		stretch(event.position)

func _process(delta):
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
	if (state == "play" or state == "pull") and laser_on():
		for p in path:
			if abs(p.y - data()["laser"]) < 12:
				dragging = false
				set_state("lose")
				Input.vibrate_handheld(300)
				break
	queue_redraw()

func win():
	var par = data()["par"]
	stars = 3 if used <= par else (2 if used <= par * 1.3 else 1)
	save["coins"] = int(save["coins"]) + stars * 10
	save["level"] = (int(save["level"]) + 1) % levels.size()
	store()
	path = PackedVector2Array([START])
	state = "win"
	since = 0.0

func text(value, y, size, color = Color.WHITE, x = 0, width = 720):
	draw_string(ThemeDB.fallback_font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

func button(r, label, color):
	draw_rect(Rect2(r.position + Vector2(0, 8), r.size), INK)
	draw_rect(r, color)
	draw_rect(r, INK, false, 5)
	text(label, r.position.y + r.size.y / 2 + 14, 38, INK, r.position.x, r.size.x)

func limb(a, b, width, color):
	draw_line(a, b, INK, width + 8, true)
	draw_line(a, b, color, width, true)

func gem(c):
	draw_circle(c, 46 + sin(time * 4) * 4, Color(1, 0.3, 0.75, 0.25))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -36), c + Vector2(34, -6), c + Vector2(0, 36), c + Vector2(-34, -6)]), Color("e6298a"))
	draw_line(c + Vector2(-16, -8), c + Vector2(0, -22), Color.WHITE, 5)

func hero(base, mood):
	var c = base + Vector2(0, sin(time * 3) * 3)
	if mood == "win":
		c.y -= abs(sin(time * 8)) * 40
	if mood == "lose":
		c.x += sin(time * 40) * 6
	limb(c + Vector2(0, 30), base + Vector2(-30, 100), 8, INK)
	limb(c + Vector2(0, 30), base + Vector2(30, 100), 8, INK)
	if mood == "win":
		limb(c, c + Vector2(-60, -50), 10, Color("ffd9b0"))
		limb(c, c + Vector2(60, -50), 10, Color("ffd9b0"))
	draw_rect(Rect2(c + Vector2(-26, -12), Vector2(52, 62)), SHIRTS[int(save["shirt"])])
	var head = c + Vector2(0, -48)
	if save["girl"]:
		draw_circle(head + Vector2(-38, 8), 18, Color("7a3b2e"))
		draw_circle(head + Vector2(38, 8), 18, Color("7a3b2e"))
	draw_circle(head, 42, INK)
	draw_circle(head, 36, Color.WHITE)
	draw_rect(Rect2(head + Vector2(-38, -44), Vector2(76, 24)), INK)
	for side in [-13, 13]:
		var eye = head + Vector2(side, -4)
		if mood == "lose":
			draw_line(eye - Vector2(7, 7), eye + Vector2(7, 7), INK, 4)
			draw_line(eye + Vector2(-7, 7), eye + Vector2(7, -7), INK, 4)
		elif fmod(time, 3.0) < 0.12:
			draw_line(eye - Vector2(6, 0), eye + Vector2(6, 0), INK, 4)
		else:
			draw_circle(eye, 6, INK)
	if mood == "lose":
		draw_circle(head + Vector2(0, 17), 9, INK)
	else:
		draw_arc(head + Vector2(0, 8), 14 if mood == "win" else 9, 0.3, 2.8, 12, INK, 4)

func background():
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(720, 0), Vector2(720, 1280), Vector2(0, 1280)]), PackedColorArray([Color("1b1f4b"), Color("1b1f4b"), Color("6a5ab5"), Color("6a5ab5")]))
	for i in 40:
		draw_circle(Vector2((i * 191) % 720, (i * 137) % 600), 2 + sin(time * 2 + i), Color(1, 1, 1, 0.7))
	draw_circle(Vector2(610, 190), 56, Color("fff1b8"))
	for i in 8:
		var h = 180 + (i * 97) % 220
		draw_rect(Rect2(i * 90, 1150 - h, 84, h), Color("2b2a5e"))
		for j in 3:
			draw_rect(Rect2(i * 90 + 16 + j * 20, 1170 - h, 10, 16), Color("ffd66b"))
	draw_rect(Rect2(0, 1150, 720, 130), Color("3b3566"))

func block(r, color):
	draw_rect(Rect2(r.position + Vector2(0, 10), r.size), Color(0, 0, 0, 0.25))
	draw_rect(r, color)
	draw_rect(r, INK, false, 5)
	draw_line(r.position + Vector2(8, 9), r.position + Vector2(r.size.x - 8, 9), Color(1, 1, 1, 0.35), 5)

func _draw():
	background()
	if state == "menu":
		text("SHADOW HEIST", 250, 76)
		hero(Vector2(360, 480), "win")
		button(Rect2(160, 700, 400, 100), "PLAY", Color("ffd66b"))
		button(Rect2(160, 830, 400, 90), "HERO: GIRL" if save["girl"] else "HERO: BOY", Color("a9ddff"))
		button(Rect2(160, 940, 400, 90), "CHANGE OUTFIT", SHIRTS[int(save["shirt"])])
		return
	var d = data()
	for w in d["walls"]:
		block(rect(w), Color("c8643c"))
	if d.has("door") and not got.has("key"):
		block(rect(d["door"]), Color("8b95ad"))
	if d.has("rope"):
		var at = vec(d["rope"])
		var box = rect(d["block"])
		if got.has("rope"):
			box.position.y += pow(time - got["rope"], 2) * 1500
		else:
			draw_line(at, box.get_center(), Color("e8c48a"), 8, true)
			draw_circle(at, 22, Color("e8c48a"))
		block(box, Color("9c6b3f"))
	if d.has("laser"):
		draw_line(Vector2(0, d["laser"]), Vector2(720, d["laser"]), Color(1, 0.1, 0.3, 1.0 if laser_on() else 0.15), 8)
	if d.has("key") and not got.has("key"):
		var k = vec(d["key"]) + Vector2(0, sin(time * 4) * 6)
		draw_arc(k + Vector2(-14, 0), 15, 0, TAU, 20, Color("ffd66b"), 8)
		limb(k, k + Vector2(32, 0), 8, Color("ffd66b"))
		limb(k + Vector2(26, 0), k + Vector2(26, 16), 6, Color("ffd66b"))
	if d.has("lever"):
		var l = vec(d["lever"])
		var knob = l + Vector2(30 if got.has("lever") else -30, -40)
		limb(l, knob, 10, Color("cfd5e6"))
		draw_circle(knob, 18, Color("21c58e") if got.has("lever") else Color("ff1a4d"))
		draw_rect(Rect2(l + Vector2(-34, 0), Vector2(68, 22)), INK)
	hero(START, state)
	if path.size() > 1:
		draw_polyline(path, INK, 28, true)
		draw_polyline(path, Color("ffd9b0"), 18, true)
	if state != "win":
		draw_circle(tip(), 28, INK)
		draw_circle(tip(), 23, Color.WHITE)
		gem(tip() if got.has("gem") else vec(d["gem"]))
	button(Rect2(20, 25, 130, 70), "MENU", Color.WHITE)
	button(Rect2(570, 25, 130, 70), "RETRY", Color.WHITE)
	text("Coins %d" % int(save["coins"]), 75, 40, Color("ffd66b"))
	if state == "win":
		text("GREAT HEIST!", 600, 70, Color("7dffb0"))
		for i in 3:
			draw_circle(Vector2(260 + i * 100, 680), 34, Color("ffd66b") if i < stars else Color("44406e"))
		for i in 50:
			draw_rect(Rect2(Vector2((i * 97) % 720, fmod(since * 300 + i * 71, 1280)), Vector2(10, 18)), SHIRTS[i % 4])
		text("Tap for next level", 780, 36)
	elif state == "lose":
		text("OOPS!", 640, 90, Color("ff8fa3"))
		text("Tap to try again", 720, 36)
	else:
		text("Level %d: %s" % [int(save["level"]) + 1, d["tip"]], 1245, 30)
