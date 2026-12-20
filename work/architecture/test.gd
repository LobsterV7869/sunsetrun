extends Node3D

func _ready():
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a3dffa")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c9dcff")
	env.ambient_light_energy = 0.64
	env.fog_enabled = true
	env.fog_light_color = Color("f0b890")
	env.fog_density = 0.00195
	get_world_3d().environment = env
	var light=DirectionalLight3D.new()
	light.light_color = Color("ffdda8")
	light.light_energy = .83
	light.shadow_enabled = true
	light.directional_shadow_max_distance=80
	add_child(light)
	light.look_at(Vector3(0.65,-0.7,-0.75))
	var plane=MeshInstance3D.new()
	plane.mesh=BoxMesh.new()
	plane.mesh.size=Vector3(700,0.31,700)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("787884")
	plane.mesh.material = mat
	add_child(plane)
	var camera = Camera3D.new()
	camera.fov = 60
	add_child(camera)
	var start = Time.get_ticks_msec()
	var architect = preload("res://architecture.gd").new()
	print("Atlas creation ms: ",Time.get_ticks_msec()-start)
	start=Time.get_ticks_msec()
	var fixed=Node3D.new()
	add_child(fixed)
	var i=0
	var rng=RandomNumberGenerator.new()
	rng.seed=1777
	for d in [0,1,2,3]:
		for y in 4:
			for x in 6:
				var span=Vector2(rng.randf_range(25,32),rng.randf_range(24,33))
				var center=Vector2(x*34 + 0.5*span.x,-y*40 - 0.5*span.y)
				var h=rng.randf_range([7,30,10,7][d],[21,102,31,19][d])
				architect.build(fixed,center,span,h,0,d,i*479+155)
				i+=1
		var tris=0
		var detail=0
		for mi in fixed.get_children():
			var t=mi.mesh.surface_get_array_index_len(0)/3
			if mi.visibility_range_end>0.0:detail+=t
			else: tris+=t
		print("Buildings ms: ",Time.get_ticks_msec()-start," Avg tris ",tris/24," + ",detail/24)
		if not '--headless' in OS.get_cmdline_args() and DisplayServer.get_name()!='headless':
			for j in 1:
				camera.position=[Vector3(5,2.8,17), Vector3(145,6,42), Vector3(61,30,80)][j]
				camera.look_at([Vector3(30,5.5,0),Vector3(108,10,0),Vector3(80,25,-25)][j])
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png('res://shot_%d_%d.png'%[d,j])
		for child in fixed.get_children():
			child.free()
		start=Time.get_ticks_msec()
	get_tree().quit()
