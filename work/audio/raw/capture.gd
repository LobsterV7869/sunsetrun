extends SceneTree
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var sound := preload("res://sound.gd").new()
	root.add_child(sound)
	var effect := AudioEffectCapture.new()
	effect.buffer_length = 1
	AudioServer.add_bus_effect(0, effect)
	sound.radio()
	var total := 0.0
	var count := 0
	var peak := 0.0
	var time := 0.0
	while time < 5.0:
		sound.drive(37+15*sin(time*2.1),1.0,true,true,true,0.0166)
		if time<1 and count==0:
			sound.cue("boost")
			sound.cue("crash")
		if time>3 and time<3.035:
			sound.cue("pulse")
			sound.cue("pickup")
		await process_frame
		time += root.get_process_delta_time()
		var buffer := effect.get_buffer(effect.get_frames_available())
		for point in buffer:
			total+=point.x*point.x
			count+=1
			peak=maxf(peak,absf(point.x))
	print(count, " captured. RMS ",linear_to_db(sqrt(total/maxi(1,count))), " dBFS. Peak ", linear_to_db(peak))
	sound.queue_free()
	await create_timer(.18).timeout
	quit()
