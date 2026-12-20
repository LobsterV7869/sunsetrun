extends SceneTree
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var sound := preload("res://sound.gd").new()
	var begun := Time.get_ticks_usec()
	root.add_child(sound)
	print("sound ready ",(Time.get_ticks_usec()-begun)/1000.0," ms")
	sound.radio()
	var total := 0
	var frames := 0
	var peak := 0
	for i in range(240):
		var before := Time.get_ticks_usec()
		sound.drive(42,1,i%23<14,true,true,.0166)
		if i%33==0:
			sound.cue("pulse")
		var usec := Time.get_ticks_usec()-before
		if usec>600:print("frame ",i,"  ",usec," us")
		peak=maxi(peak,usec)
		total+=usec
		frames+=1
		await process_frame
	print("sound per frame ",total/float(frames)," microseconds, peak ",peak)
	sound.queue_free()
	await create_timer(.18).timeout
	quit()
