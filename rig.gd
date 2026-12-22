extends Node3D
# Tracks: 49 diver joints, two 22-joint gloves, eye position, aim, up, zoom and visor.
const STRIDE = 1127
var take = FileAccess.get_file_as_bytes("res://art/motion.dat").to_float32_array()
var curves = FileAccess.get_file_as_bytes("res://art/expression.dat").to_float32_array()
var far_mesh = preload("res://art/distant.res")
var near_mesh = preload("res://art/suit.res")
var body: Skeleton3D
var arms: Skeleton3D
var keys: Skeleton3D
var face: MeshInstance3D
var diver: MeshInstance3D
var hands = [-1., -1.]
var pressed = [0, 0]
var finger=preload("res://claw.gd").new()
var glove:ShaderMaterial
var age = 0.
var actor_mat: ShaderMaterial
var head = Transform3D.IDENTITY
var walk = 0.
var gait = preload("res://gait.gd").new()
const LAYOUT = "QWERTYUIOPASDFGHJKLZXCVBNM "


func vec(i: int) -> Vector3:
	return Vector3(take[i], take[i + 1], take[i + 2])


func read_pose(i: int) -> Transform3D:
	return Transform3D(Basis(vec(i), vec(i + 3), vec(i + 6)), vec(i + 9))


func pose(j: int, f: float) -> Transform3D:
	var k = int(f) * STRIDE + j * 12
	return read_pose(k).interpolate_with(read_pose(k + STRIDE), f - floorf(f))


func mesh_node(part, mat, parent):
	var node = MeshInstance3D.new()
	node.mesh = load("res://art/" + part + ".res")
	node.material_override = mat
	parent.add_child(node)
	return node


func skeleton(part, mat, start, count):
	var s = Skeleton3D.new()
	add_child(s)
	var skin = Skin.new()
	for j in count:
		s.add_bone("Joint_%02d" % j)
		var rest = read_pose((start + j) * 12) if start >= 0 else Transform3D.IDENTITY
		skin.add_bind(j, rest.affine_inverse())
	var model = mesh_node(part, mat, s)
	model.skin = skin
	model.skeleton = NodePath("..")
	model.custom_aabb = AABB(Vector3(-3, -1, -11), Vector3(6, 5, 14))
	if start == 0:
		diver = model
	else:
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s


func setup(material):
	take.append_array(FileAccess.get_file_as_bytes("res://art/routes.dat").to_float32_array())
	glove = material.duplicate()
	glove.shader = Shader.new()
	glove.shader.code = material.shader.code.replace("cull_back", "cull_disabled")
	for uniform in material.shader.get_shader_uniform_list():
		var key = uniform.name
		glove.set_shader_parameter(key, material.get_shader_parameter(key))
	actor_mat = material.duplicate()
	actor_mat.set_shader_parameter("actor", true)
	body = skeleton("suit", actor_mat, 0, 49)
	arms = skeleton("arms", glove, 49, 44)
	arms.get_child(0).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	keys = skeleton("keys", material, -1, 27)
	face = mesh_node("abyss", actor_mat, self)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func strike(letter):
	var k = LAYOUT.find(letter)
	if k < 0:
		return
	var q = int(k == 26 or (k >= 5 and k < 10) or (k > 14 and k < 19) or (k >= 23))
	pressed[q] = k
	hands[q] = 0.


func animate(dt, damage, death, cam, panic, reduced, menu):
	var g=get_parent()
	var fx=g.dread
	age+=dt
	var f:float=fx.track(dt,damage,menu)
	if death>=0.:f=[672.,1602.,1992.][fx.route]+minf(death*60.,389.)
	var d = death >= 0.
	var amp = .22 if reduced else 1.
	var h = 0.
	if d:
		var k = int(f) * STRIDE + 1116
		var s = f - floorf(f)
		var a = vec(k).lerp(vec(k + STRIDE), s)
		var aim = vec(k + 3).lerp(vec(k + 3 + STRIDE), s)
		var up = vec(k + 6).lerp(vec(k + 6 + STRIDE), s)
		cam.transform = Transform3D(Basis.looking_at(aim, up), a)
		cam.fov = rad_to_deg(2. * atan(.533 / take[k + 9]))
		h = take[k + 10]
		if reduced:
			cam.rotation.z*=.38
		if death<.36:
			var mixin=smoothstep(.04,.36,death)
			cam.transform=fx.entry.interpolate_with(cam.transform,mixin)
			cam.fov=lerpf(fx.entry_fov,cam.fov,mixin)
	actor_mat.set_shader_parameter("seal", h)
	var distant = not d and not menu and f < 252.
	var model = far_mesh if distant else near_mesh
	if diver.mesh != model:
		diver.mesh = model
	for j in 49:
		var t = pose(j, f)
		if !d:
			t.origin+=fx.offset
			if j in [4,5,6]:
				var pivot=pose(4,f).origin+fx.offset
				var head_rotation=Basis(Vector3.FORWARD,fx.tilt)*Basis(Vector3.UP,fx.gaze)
				t.origin=pivot+head_rotation*(t.origin-pivot)
				t.basis=head_rotation*t.basis
		if g.hunt.active:
			t=g.hunt.lift(t,pose(0,f).origin+fx.offset)
		body.set_bone_pose(j, t)
		if j == 4:
			head = t
	# The withdrawal track wraps from the corridor to behind the camera.
	# Suppress that off-stage segment so neither wrist clips the player.
	body.visible = !g.hunt.active or g.hunt.time<.69
	if !d and !menu and body.visible and (!g.hunt.active or g.hunt.time<.14):
		gait.stride(body, dt, g)
		if f > 440.:
			finger.on_window(self,fx.touch*smoothstep(440.,465.,f),age)
	else:
		gait.reset()
	face.visible = d and h > .012 and death < 5.4
	if face.visible:
		face.transform = head
		var sample = clampf((death * 60. - 138.) * .25, 0., 41.999)
		for j in 8:
			var idx = int(sample) * 8 + j
			face.set_blend_shape_value(
				j, lerpf(curves[idx], curves[idx + 8], sample - floorf(sample))
			)
	for j in 27:
		keys.set_bone_pose_position(j, Vector3.ZERO)
	if d and death<.36 and g.wrong!="" and LAYOUT.contains(g.wrong):
		keys.set_bone_pose_position(LAYOUT.find(g.wrong),Vector3.DOWN*.013)
	for q in 2:
		var hf: float = f
		if hands[q] >= 0. and not d:
			hands[q] += dt
			var u: float = hands[q]
			hf = 1062. + pressed[q] * 20. + minf(u * 60., 18.99)
			keys.set_bone_pose_position(
				pressed[q],
				Vector3.DOWN * .013 * smoothstep(-.02, .04, u) * (1. - smoothstep(.067, .148, u))
			)
			if u > .31:
				hands[q] = -1.
		var shake = (
			Vector3(sin(39 * age + q), sin(35 * age + q * 4), cos(42 * age)) * .005 * panic * amp
		)
		for i in 22:
			var j = q * 22 + i
			var t = pose(j + 49, hf)
			if !d:
				t.origin += shake
				var wrist=pose(49+q*22,hf).origin
				var rotation=Basis(Vector3.FORWARD,amp*(.028*panic*sin(26.*age+q)+fx.kick*.077)*(-1 if q==1 else 1))
				if i>=2:
					rotation=rotation*Basis(Vector3.RIGHT,amp*panic*(.029*sin(32.*age+floor((i-2.)/4.)*2.7+q)+.019*sin(21.*age+i*.24)))
				t.origin=wrist+rotation*(t.origin-wrist)+Vector3.UP*fx.kick*.022*amp
				t.basis=rotation*t.basis
			arms.set_bone_pose(j, t)
