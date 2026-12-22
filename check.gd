extends SceneTree


func _initialize():
	call_deferred("test")


func test():
	var g = load("res://Station.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	for level in 3:
		g.level = level
		g.start()
		for i in 7:
			assert(g.mode == "type" and g.bots.size() == 7 - i)
			if i == 0:
				g.press("Q" if g.phrase[0] != "Q" else "Y")
				assert(g.damage == 1 and g.cursor == 0)
			for ch in g.phrase:
				g.simulate(.05)
				g.press(ch)
			assert(g.mode == "pass")
			if i == 1:
				assert(g.damage == 0)
			g.simulate(1.7)
		assert(g.mode == "won")
		print("PASS ", level)
	g.start()
	g.simulate(g.limit + .1)
	assert(g.death == 0.)
	g.simulate(7.5)
	assert(g.mode == "lost")
	g.mode = "menu"
	var e = InputEventKey.new()
	e.pressed = true
	e.keycode = KEY_F9
	g._input(e)
	for i in 1450:
		g._process(1. / 60)
		if i == 864:
			assert(g.damage == 3 and g.hunt.active and !g.rig.body.visible)
	assert(!g.testing and g.mode == "menu" and !g.result.is_empty())
	print("PASS timeout, error 3 and benchmark")
	g.start()
	g.limit=50.
	for event in g.dread.EVENTS:
		g.dread.trigger(event)
		for n in 14:
			g._process(.11)
		assert(g.rig.head.is_finite())
		print("incident ",event)
	g.start()
	g.limit=120.
	g.dread.next=200.
	g.dread.roll.seed=192
	g.dread.wait=120.
	g.dread.desired=.72
	var planted = false
	var lifted = [false,false]
	for n in 180:
		var old = g.rig.gait.anchors.duplicate()
		g._process(1./60.)
		if old.size()!=2:continue
		for side in 2:
			var boot = g.rig.body.get_bone_pose(9+3*side).origin
			assert(boot.is_finite() and boot.y >= .111)
			if boot.y>.15: lifted[side]=true
			if boot.is_equal_approx(old[side]) and g.rig.gait.swing==1-side:
				planted=true
	assert(lifted[0] and lifted[1] and planted and g.rig.gait.footfalls>=2)
	var baseline=g.rig.head
	for ch in g.rig.LAYOUT:
		g.rig.strike(ch)
		g.dread.key(ch)
		g.scene(0.)
		assert(g.rig.head.is_equal_approx(baseline))
	g.damage=2
	for n in 360:g._process(1./60.)
	assert(g.rig.body.visible)
	g.phrase="AB"
	g.cursor=0
	g.press("Z")
	assert(g.hunt.active and g.death<0.)
	for i in 200:
		g._process(1./60.)
		if i==6:g.press("A")
		if i>45:assert(!g.rig.body.visible)
		for x in [-.493,.493]:
			for y in [1.01,1.202]:
				var pos=g.cam.unproject_position(Vector3(x,y,-.811))/g.cam.get_viewport().get_visible_rect().size
				assert(pos.x>0. and pos.x<1. and pos.y>0. and pos.y<1.)
	assert(g.cursor==1)
	g.press("B")
	assert(!g.hunt.active and g.mode=="pass" and g.damage==2)
	g.start()
	g.limit=30.
	g.damage=2
	g.press("X" if g.phrase[0]!="X" else "Y")
	g.simulate(3.61)
	assert(g.death>=0. and !g.hunt.active)
	print("PASS overhead jump, readable terminal, recovery and attack")
	g.start()
	g._process(.01)
	assert(g.rig.body.visible)
	print("PASS footfalls, stable helmet and last chance")
	var u=g.updates
	var installed=u.current
	u.current="1.0.1"
	assert(u.newer("1.10.0") and !u.newer(u.current) and !u.newer("0.9.9"))
	assert(!u.newer("2.0.0-beta") and !u.newer("1.2.3/4"))
	var entry={"draft":false,"prerelease":false,"tag_name":"v9.9.9","assets":[{"name":u.ZIP,"state":"uploaded","browser_download_url":u.RELEASE+"v9.9.9/"+u.ZIP}]}
	u._complete(0,200,[],JSON.stringify(entry).to_utf8_buffer())
	assert(u.available=="9.9.9")
	entry.assets[0].browser_download_url="https://example.com"
	u._complete(0,200,[],JSON.stringify(entry).to_utf8_buffer())
	assert(u.available=="")
	u._complete(0,404,[],PackedByteArray())
	assert(!u.pending and u.available=="")
	u.current=installed
	print("PASS release checks")
	for i in 3:
		var different=g.dread.prior
		g.start()
		g.fail()
		assert(g.dread.route!=different)
		g.dread.route=i
		for f in range(0,394,1):
			g.death=f/60.
			g.scene(.01667)
			assert(g.cam.transform.is_finite() and g.rig.head.is_finite())
		print("PASS route ",i)
	g.shutdown()
