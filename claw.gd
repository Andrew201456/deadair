extends RefCounted
# Only the diver's own arm may touch the outside of the glass.
var wet_center=Vector2(.59,.43)

func on_window(rig,w,time):
	if w<.001:return
	var actor=rig.body
	var motion=.048*sin(time*.78)
	var wrist=Transform3D(Basis(Vector3.BACK,PI-.12),Vector3(.324+motion,1.295,-1.953))
	wet_center=Vector2(.5+wrist.origin.x/3.66,1.-(.5+(1.48-1.58)/1.61))
	var elbow=Vector3(.707,1.0,-2.16)
	var shoulder=actor.get_bone_pose(16).origin
	for j in [16,17]:
		var a=shoulder if j==16 else elbow
		var b=elbow if j==16 else wrist.origin
		var y=a.direction_to(b)
		var x=y.cross(Vector3.BACK).normalized()
		var basis=Basis(x,y*a.distance_to(b)/.52,x.cross(y))
		actor.set_bone_pose(j,actor.get_bone_pose(j).interpolate_with(Transform3D(basis,a),w))
	actor.set_bone_pose(18,actor.get_bone_pose(18).interpolate_with(wrist,w))
	for i in 5:
		var a=wrist.translated_local(Vector3((i-2)*.034,-.067 if i==0 else -.146,.005))
		a=a.rotated_local(Vector3.BACK,(i-2)*.227).rotated_local(Vector3.RIGHT,-.21)
		for j in 3:
			var idx=34+i*3+j
			if j>0:a=a.translated_local(Vector3(0,-.105 if j==1 else -.083,0)).rotated_local(Vector3.RIGHT,.21)
			actor.set_bone_pose(idx,actor.get_bone_pose(idx).interpolate_with(a,w))
