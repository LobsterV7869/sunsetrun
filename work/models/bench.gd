extends SceneTree
func _initialize():
	var m = preload("models.gd").new()
	var t = Time.get_ticks_usec()
	for kind in 4:
		for detailed in [true,false]:
			var item=m.car(kind,Color.ORANGE,detailed)
			var tris=0
			var surfaces=0
			for c in item.get_children():
				if c.visible:
					tris += c.mesh.surface_get_array_index_len(0)/3
					surfaces+=1
			print("car %d, detailed %s: %d visible tris, %d draws"%[kind,detailed,tris,surfaces])
			item.free()
	print("8 base vehicles ",(Time.get_ticks_usec()-t)*0.001," ms")
	t=Time.get_ticks_usec()
	for i in 8:
		for j in 3:
			var c=m.car(j,Color.from_hsv(i/8.,1,1),false)
			c.free()
	print("24 fresh traffic colors ",(Time.get_ticks_usec()-t)*0.001," ms")
	t=Time.get_ticks_usec()
	for i in 1000:
		var c=m.car(i%3,Color.from_hsv((i%8)/8.,1,1),false)
		c.free()
	print("1k cached vehicles ",(Time.get_ticks_usec()-t)*0.001," ms")
	t=Time.get_ticks_usec()
	for i in 13:
		var c=m.person(i)
		if c.has_method("pulse") and i==0:
			c.pulse()
		c.update_person(4,1.5)
		c.free()
	print("13 people ",(Time.get_ticks_usec()-t)*0.001," ms")
	quit()
