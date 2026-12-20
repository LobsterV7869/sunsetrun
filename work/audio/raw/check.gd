extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var sound := preload("res://sound.gd").new()
	root.add_child(sound)
	assert(sound.station() == "Off")
	for child in sound.get_children():
		if child != sound._radio:
			assert(child.stream and child.stream.get_length() > 0.08)
	for song in sound._songs:
		assert(song and song.loop)
		print(song.get_length())
	sound.drive(10, 1, false, false, true, .033)
	assert(sound._players.motor.playing)
	assert(sound._players.rev.playing)
	assert(sound._players.road.playing)
	print(sound.radio())
	sound.drive(18, 1, true, true, true, .033)
	assert(sound._radio.playing)
	assert(sound._players.skid.playing)
	assert(sound._players.siren.playing)
	for effect in sound.EFFECTS:
		sound.cue(effect)
		assert(sound._players[effect].playing)
	sound.set_paused(true)
	assert(sound._radio.stream_paused)
	sound.set_muted(true)
	sound.set_paused(false)
	assert(sound._radio.stream_paused)
	sound.set_muted(false)
	assert(not sound._radio.stream_paused)
	print(sound.radio())
	for i in 240:
		sound.drive(3.8, 0, false, false, false, .033)
	assert(not sound._players.motor.playing)
	assert(sound._players.street.playing)
	assert(not sound._players.siren.playing)
	assert(sound._radio.playing)
	print(sound.radio())
	assert(not sound._radio.playing)
	for i in range(360):
		sound.drive(60*sin(i/36.0),0.7,i%17==0,i%87==0,true,.0166)
		await process_frame
	sound.queue_free()
	await create_timer(.15).timeout
	await process_frame
	print("OK")
	quit()
