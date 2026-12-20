extends SceneTree

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff3f6")
	env.ambient_light_energy = 0.59
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("586077")
	root.world_3d.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-47,27,0)
	sun.light_color = Color("ffd2ba")
	sun.light_energy = 1.2
	root.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 42
	root.add_child(camera)
	var models := preload("models.gd").new()
	var color := Color("ff413f")
	var all := []
	var begin := Time.get_ticks_usec()
	for kind in range(4):
		var start := Time.get_ticks_usec()
		var car := models.car(kind,color,true)
		print("Built car %s in %s us"%[kind,Time.get_ticks_usec()-start])
		root.add_child(car)
		car.position = Vector3(kind*12,0,0)
		car.update_car(0,0,false,0,0.1)
		all.append(car)
		var start2 := Time.get_ticks_usec()
		var traffic := models.car(kind,color,false)
		print("Traffic car %s in %s us"%[kind,Time.get_ticks_usec()-start2])
		traffic.free()
	print("Total: %s us"%(Time.get_ticks_usec()-begin))
	if DisplayServer.get_name() == "headless":
		quit()
		return
	for kind in range(4):
		for p in [Vector3(3.3,2.33,5.39),Vector3(-4.7,1.9,-4.3),Vector3(0,2.7,4.97)]:
			var at := Vector3(kind*12,0,0)
			camera.position = at + p
			camera.look_at(at + Vector3.UP*0.76)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://%s_%s.png" % [kind,p.x])
	quit()
