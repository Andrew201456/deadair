extends Control
const MONO = preload("res://art/DejaVuSansMono-Bold.ttf")
const FACE = preload("res://art/BebasNeue_400Regular.ttf")
const UI = preload("res://art/DejaVuSans-Bold.ttf")
const ICE = Color("89f9df")
const WHITE = Color("f7f1df")
const CORAL = Color("ff643e")
const DULL = Color("92b3ae")
const BLACK = Color("031014")
var g
var crt = false
const UPDATE_RECT = Rect2(110, 858, 568, 60)


func labelat(t, x, y, size_px, col = WHITE, font = MONO, align = 0, space = 0):
	var w = (
		font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x + space * (t.length() - 1)
	)
	var left = x - align * w
	if space == 0:
		draw_string(font, Vector2(left, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, col)
	else:
		for c in t:
			draw_string(font, Vector2(left, y), c, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, col)
			left += font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x + space


func rect(x, y, w, h, col):
	draw_rect(Rect2(x, y, w, h), col)


func wave(x, y, w, h, col, flat = false):
	var p = PackedVector2Array()
	for i in range(0, int(w) + 1, 2):
		var u = float(i) / w
		var a = sin(g.clock * 4 + u * 58) * cos(u * 39. - g.clock)
		var b = sin(g.clock * 8 + u * 137) * sin(u * 9. - g.clock * 2)
		p.append(Vector2(x + i, y if flat else y + h * (.6 * a + .4 * b) * sin(u * PI)))
	draw_polyline(p, col, 3., true)


func screen():
	rect(0, 0, 1560, 308, Color("021714"))
	var danger = g.damage >= 2
	var hue = CORAL if danger else ICE
	rect(32, 64, 1496, 3, Color("2a544c"))
	if g.mode == "menu" or g.death > .36:
		if g.mode != "menu":
			labelat("STATION 08   /   HYDROPHONE", 42, 45, 33, DULL)
		labelat("NO CARRIER" if g.death > 5. else "CHANNEL OPEN", 1518, 45, 33, hue, MONO, 1)
		wave(38, 188, 1480, 100, ICE, g.death > 5.)
		return
	labelat("TX   %02d / 07" % (g.round_no + 1), 42, 46, 36, ICE)
	labelat("%d  ONLINE" % (g.bots.size() + 1), 775, 46, 36, DULL, MONO, .5)
	labelat(
		"%05.2f S" % maxf(0., g.limit - g.elapsed),
		1518,
		46,
		36,
		CORAL if g.limit - g.elapsed < 4 else ICE,
		MONO,
		1
	)
	if g.mode == "pass":
		labelat("SIGNAL SENT", 780, 197, 92, ICE, MONO, .5)
		labelat(g.eliminated + "   DISCONNECTED", 780, 266, 38, DULL, MONO, .5)
		return
	var s: String = g.phrase
	var split = s.length()
	if split > 29:
		for j in range(1, split):
			if s[j] == " " and absf(j - s.length() * .5) < absf(split - s.length() * .5):
				split = j
	var two = split < s.length()
	var fs = 76 if two else mini(105, 2250 / maxi(1, s.length()))
	var cw = MONO.get_string_size("M", 0, -1, fs).x
	for i in s.length():
		var row = i > split
		var count = s.length() - split - 1 if row else split
		var x = 780 - cw * count * .5 + (i - split - 1 if row else i) * cw
		var y = (139 if !row else 226) if two else 197
		if i == split and two:
			x = 780 + cw * count * .5
		var col = WHITE
		if i < g.cursor:
			col = Color("47ae95")
		if i == g.cursor:
			var marker = CORAL if g.hit > 0 else ICE
			rect(x, y - fs * .82, cw, fs, marker)
			col = BLACK
		var ch=s[i]
		if i==g.cursor and g.death>=0. and g.wrong!="":ch=g.wrong if g.wrong!=" " else "_"
		labelat(ch, x, y, fs, col)
	for i in 3:
		rect(42 + i * 77, 263, 63, 12, hue if i < 3 - g.damage else Color("4a312a"))
	labelat(("SIGNAL LOST" if g.hunt.missed else "FINISH NOW  %.1f" % minf(g.limit-g.elapsed,g.hunt.LENGTH-g.hunt.time)) if g.hunt.active else "LAST CHANCE" if danger else "INCLUDE SPACES", 780, 282, 33, hue, MONO, .5, 2)
	labelat("%03d WPM" % g.wpm(), 1518, 282, 33, DULL, MONO, 1)


func _draw():
	if crt:
		screen()
		return
	if g.mode == "menu" or g.paused or g.mode in ["lost", "won"]:
		for i in 240:
			var shade = 1. - smoothstep(.17, .62, i / 240.)
			rect(i * 8, 0, 8, 1080, Color(.006, .026, .032, .97 * shade))
		rect(108, 150, 12, 12, CORAL)
		labelat("STATION 08   /   CRUSH DEPTH", 144, 163, 22, ICE, MONO, 0, 3)
		var title = "DEAD AIR"
		if g.paused:
			title = "ON HOLD"
		elif g.mode == "lost":
			title = "SIGNAL LOST"
		elif g.mode == "won":
			title = "SURFACED"
		labelat(title, 101, 451, 245 if title == "DEAD AIR" else 182, WHITE, FACE)
		wave(112, 509, 565, 33, CORAL)
		if g.mode in ["lost", "won"]:
			labelat(
				"TX %02d     %d WPM     %d%% ACCURACY" % [g.round_no + 1, g.wpm(), g.accuracy()],
				110,
				591,
				24,
				ICE
			)
		else:
			labelat("Seven signals. One escape pod.", 110, 591, 28, WHITE, UI)
			labelat("Type faster than the slowest operator.", 110, 637, 23, DULL)
		rect(110, 706, 568, 81, CORAL)
		labelat(
			"RESUME" if g.paused else ("START TRANSMISSION" if g.mode == "menu" else "RETRY"),
			137,
			758,
			26,
			BLACK,
			UI
		)
		labelat("ENTER", 648, 758, 23, BLACK, MONO, 1)
		if !g.paused:
			labelat("<   " + g.LEVELS[g.level] + "   >", 393, 834, 24, WHITE, MONO, .5, 3)
		labelat(
			(
				"F2  COMFORT "
				+ ("ON" if g.reduced else "OFF")
				+ "   F8  STATS   F9  TEST   ESC  "
				+ ("MENU" if g.paused or g.mode != "menu" else "QUIT")
			),
			110,
			985,
			21,
			DULL
		)
	if g.mode=="menu":
		g.output.draw_menu(self)
		var hover = UPDATE_RECT.has_point(get_local_mouse_position()) and !g.updates.pending
		draw_rect(UPDATE_RECT, ICE if hover else Color("082329"))
		draw_rect(UPDATE_RECT, ICE if hover else Color("2c716a"), false, 2.)
		labelat(g.updates.caption(),137,896,22,BLACK if hover else ICE,UI)
		labelat("F5",648,896,21,BLACK if hover else ICE,MONO,1)
		labelat("v"+g.updates.current,702,895,20,DULL)
		if g.updates.message!="":
			rect(810,859,589,58,Color(.006,.026,.032,.93))
			labelat(g.updates.message,828,896,20,ICE)
	if g.mode=="menu" or g.paused:
		labelat("F3  FLASHES "+("LOW" if g.dim else "FULL")+"   F4  EFFECTS "+("LOW" if g.soft else "FULL"),110,954,21,DULL)
	if g.death >= 0. and g.mode == "type":
		rect(0, 0, 1920, 1080, Color(0, 0, 0, smoothstep(5.83, 6.42, g.death)))
	if g.result != "":
		rect(913, 905, 955, 88, Color(0, .026, .032, .93))
		labelat(g.result, 1840, 959, 24, ICE, MONO, 1)
	if g.stats:
		rect(1400, 24, 488, 82, Color(0, .028, .034, .89))
		labelat(
			"%s  /  %d FPS   %4.1f ms" % [g.renderer, Engine.get_frames_per_second(), g.smoothed],
			1865,
			57,
			21,
			ICE,
			MONO,
			1
		)
		labelat(
			(
				"%d DRAWS   %d TRIS"
				% [
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
					Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
				]
			),
			1865,
			89,
			20,
			WHITE,
			MONO,
			1
		)
