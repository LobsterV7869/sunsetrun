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
	var start := Time.get_ticks_usec()
	for k in 12:
		var model := models.person(k)
		root.add_child(model)
		model.position = Vector3(k*3.5,0,0)
		all.append(model)
	print("All characters took ",(Time.get_ticks_usec()-start)/1000.0," ms")
	if DisplayServer.get_name() == "headless":
		quit()
		return
	for k in [0,1,2]:
		for p in [Vector3(0.72,1.46,3.5),Vector3(-1.7,1.3,-3.2),Vector3(-3.2,1.37,0.36)]:
			var at := Vector3(k*3.5,0,0)
			camera.position = at + p
			camera.look_at(at + Vector3.UP*0.91)
			if p.x < -2:
				for i in 16:
					all[k].update_person(6.4,i*0.04)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://human%s_%s.png" % [k,int(p.x)])
	quit()
