extends RefCounted
# Hip, knee and boot have independent world transforms in the baked suit.
# Anchor the support boot in station space, then solve the bent leg to it.
const DECK = 0.112
const SEGMENT = 0.55
var anchors: Array[Vector3] = []
var last_root = Vector3.ZERO
var swing = -1
var next_leg = 0
var start: Vector3
var goal: Vector3
var phase = 0.0
var duration = 0.0
var footfalls = 0

func reset():
	anchors.clear()
	swing = -1
	next_leg = 0
	phase = 0.
	footfalls = 0

func rest_point(center: Vector3, side: int) -> Vector3:
	return Vector3(center.x + (-.202 if side == 0 else .202), DECK, center.z + (.045 if side == 0 else -.045))

func stride(body: Skeleton3D, dt: float, g):
	var center = body.get_bone_pose(0).origin
	center.y = 0.
	var shift = center - last_root
	last_root = center
	if anchors.is_empty() or shift.length() > .85:
		anchors = [rest_point(center, 0), rest_point(center, 1)]
		swing = -1
		shift = Vector3.ZERO
	var velocity = (shift / maxf(.001, dt)).limit_length(5.5)
	var speed = velocity.length()
	if swing < 0:
		var lag = anchors[next_leg].distance_to(rest_point(center, next_leg))
		var other = anchors[1-next_leg].distance_to(rest_point(center, 1-next_leg))
		if maxf(lag, other) > .115:
			if other > lag + .24 or lag < .054:
				next_leg = 1-next_leg
			swing = next_leg
			start = anchors[swing]
			duration = clampf(.52 / maxf(1., speed), .095, .34)
			phase = 0.
			goal = rest_point(center,swing) + (velocity * duration * 1.40).limit_length(.69)
	if swing >= 0:
		phase = minf(1.,phase + dt/duration)
		# Correct the landing if the diver changes course during the swing.
		var rest = rest_point(center,swing)
		var forecast = rest + (velocity * duration * (1.42-phase)).limit_length(.69)
		goal = goal.move_toward(forecast, dt * 2.8)
		anchors[swing] = start.lerp(goal,smoothstep(0.,1.,phase))
		anchors[swing].y += sin(phase*PI)*clampf(start.distance_to(goal)*.24,.055,.20)
		if phase >= 1.:
			anchors[swing] = goal
			next_leg = 1-swing
			swing = -1
			footfalls += 1
			if g.dread.hush <= 0. and g.mode == "type":
				g.sound("step", -16.+g.fear*10.,g.dread.roll.randf_range(.8,1.04))
	for side in 2:
		var first = 7+side*3
		var hip = body.get_bone_pose(first).origin
		var ankle = anchors[side]
		var axis = hip.direction_to(ankle)
		var bend = Vector3((side*2-1)*.12,0.,1.).slide(axis).normalized()
		var height = sqrt(maxf(.0004, SEGMENT*SEGMENT - .25*hip.distance_squared_to(ankle)))
		var knee = (hip+ankle)*.5 + bend*height
		place(body,first,hip,knee)
		place(body,first+1,knee,ankle)
		var toe = Basis(Vector3.UP,(side*2-1)*.105)
		if side == swing:
			toe *= Basis(Vector3.RIGHT,.21*sin(TAU*phase))
		body.set_bone_pose(first+2,Transform3D(toe,ankle))

func place(body: Skeleton3D, index: int, a: Vector3, b: Vector3):
	var y = a.direction_to(b)
	var x = y.cross(Vector3.BACK).normalized()
	var basis = Basis(x, (b-a)/SEGMENT, x.cross(y))
	body.set_bone_pose(index,Transform3D(basis,a))
