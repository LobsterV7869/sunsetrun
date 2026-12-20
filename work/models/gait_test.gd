extends SceneTree

func _initialize():
	call_deferred("run")
func run():
	var m := preload("models.gd").new()
	var p = m.person(0)
	root.add_child(p)
	var t := 0.0
	for speed in [0.0,1.5,3.3,6.3]:
		var lowest := 100.
		var highest := -100.
		var low_hip := 100.
		var high_hip := -100.
		for i in 180:
			p.update_person(speed,t)
			t+=0.01667
			if i < 20:
				continue
			var sole := 100.
			low_hip = minf(low_hip,p.upper.position.y)
			high_hip = maxf(high_hip,p.upper.position.y)
			for knee in p.knees:
				for z in [-0.1985,0.0825]:
					sole = minf(sole,knee.to_global(Vector3(0,-0.496,z)).y)
			lowest = minf(lowest,sole)
			highest = maxf(highest,sole)
		print("%s m/s, hip %.3f-%.3f, foot %.3f-%.3f"%[speed,low_hip,high_hip,lowest,highest])
		p.pulse()
		p.update_person(speed,t)
		t+=0.01667
		print("Pulse emitted from ",p.elbows[1].to_global(Vector3(0.058,-0.307,-0.066)))
		assert(p.flare.visible)
	p.update_person(0,t+1.)
	p.update_person(0,t+2.)
	assert(not p.flare.visible)
	quit()
