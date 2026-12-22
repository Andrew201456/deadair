extends RefCounted

const LENGTH = 3.6
var time = -1.
var missed = false
var active: bool:
	get: return time >= 0.

func clear():
	time = -1.
	missed = false

func begin(g):
	time = 0.
	missed = false
	g.dread.event = ""
	g.dread.timers.clear()
	g.dread.hush = 0.
	g.dread.kick = .58
	g.sound("stop")
	g.sound("gasp",-5.)
	g.sound("hit",-9.)

func step(g, dt):
	var previous = time
	time += dt
	for cue in [[.17,"gate"],[.42,"nails"],[.86,"in"],[1.52,"knock"],[2.12,"out"],[2.73,"ear"],[3.17,"in"]]:
		if previous < cue[0] and time >= cue[0]:
			g.sound(cue[1],-7.)
	if time>=LENGTH:
		clear()
		g.fail()

func look(camera, reduced):
	# Tilt first, then scan the pipes and return to the console. Keep both
	# lines of the terminal within the frustum, even at peak panic zoom.
	var weight = .22 if reduced else 1.
	var up = smoothstep(.07,.37,time)*(1.-smoothstep(.76,1.16,time))
	var down = smoothstep(.9,1.22,time)*(1.-smoothstep(1.25,1.57,time))
	var right = smoothstep(1.18,1.73,time)*(1.-smoothstep(1.87,2.38,time))
	var left = smoothstep(2.,2.52,time)*(1.-smoothstep(2.69,3.21,time))
	var high = smoothstep(2.47,2.99,time)*(1.-smoothstep(3.06,3.56,time))
	var arc = smoothstep(0.,.39,time)*(1.-smoothstep(3.14,LENGTH,time))
	camera.fov += 6.*arc*weight
	camera.rotation.x += weight*(.167*up-.048*down+.113*high+.004*sin(26.*time)*arc)
	camera.rotation.y += weight*(.103*left-.102*right)
	camera.rotation.z += weight*(.034*right-.031*left)
	camera.position.x += weight*(right-left)*.021

func lift(t: Transform3D, pivot: Vector3) -> Transform3D:
	var crouch = smoothstep(0.,.14,time)*(1.-smoothstep(.14,.26,time))
	var launch = clampf((time-.14)/.55,0.,1.)
	var rise = launch*(1.55-.55*launch)
	var roll = Basis(Vector3.BACK,.24*rise)
	var curl = Basis(Vector3.RIGHT,-.21*crouch+.33*rise)
	t.origin = pivot + roll*curl*(t.origin-pivot)
	t.basis = roll*curl*t.basis
	t.origin += Vector3(.38*rise,3.65*rise-.18*crouch,-.38*rise)
	return t
