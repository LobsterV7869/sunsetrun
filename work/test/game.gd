extends Node3D
func _ready():
	print("start ",Time.get_ticks_msec())
	var city=preload("res://city.gd").new()
	add_child(city)
	city.create()
	print("city ",Time.get_ticks_msec())
	var cam=Camera3D.new()
	add_child(cam)
	cam.position=Vector3(-496.6,3.7,258)
	cam.rotation.x=-.15
	cam.fov=62
	cam.far=900
	for i in 240:
		await get_tree().process_frame
		if i%30==1: print('frame ',i,' ',Time.get_ticks_msec())
	get_viewport().get_texture().get_image().save_png("/home/omar/Documents/Codex/2026-12-20/ma/work/test/../test1.png")
	print("end ",Time.get_ticks_msec()," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
