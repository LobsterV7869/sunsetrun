extends Node3D

const City=preload("res://city.gd")
const Streets=preload("res://streets.gd")
const Batch=preload("res://batch.gd")
const START=Vector2(-496.65,253.)
const JOBS=[
	["First Light",0,450,[
		[Vector2(-497,105),"Pick up the demo tape"],
		[Vector2(-300,0),"Take the tape to Midtown"],
		[Vector2(0,-100),"Deliver it to the studio"]]],
	["Bayside Blitz",85,900,[
		[Vector2(0,-300),"Beat the clock"],
		[Vector2(200,-300),"Turn east onto Hills Avenue"],
		[Vector2(200,0),"Race through Downtown"],
		[Vector2(200,300),"Reach the port"],
		[Vector2(400,300),"Cross the finish line"]]],
	["Walk-In Job",0,850,[
		[Vector2(450,387),"Get the case on foot","foot"],
		[Vector2(300,400),"Get in a car and leave Port Azure","drive"],
		[Vector2(-100,400),"Drop the case at the safe house","drive"]]],
	["Red Lights",0,1400,[
		[Vector2(-300,400),"Collect the getaway crew","drive"],
		[Vector2(-400,100),"Get the crew to the pier","drive"],
		[Vector2(-500,-300),"Lose the patrol, then reach Ocean Drive","clean"]]],
	["Sunset Run",130,2500,[
		[Vector2(-500,-500),"Start the island sprint","drive"],
		[Vector2(-100,-500),"Head for North Hills","drive"],
		[Vector2(-100,-100),"Cut through the tower district","drive"],
		[Vector2(-300,-100),"Follow the westbound road","drive"],
		[Vector2(-300,200),"Make it to the park","drive"],
		[Vector2(-497,200),"Return to the coast","drive"],
		[Vector2(-497,450),"Finish on Ocean Drive","drive"]]]]
const CHIPS=[Vector2(-500,26),Vector2(-369,150),Vector2(-450,-400),Vector2(25,-500),Vector2(-150,-270),Vector2(-200,-191),Vector2(100,-96),Vector2(290,-300),Vector2(430,-350),Vector2(500,90),Vector2(414,300),Vector2(200,310),Vector2(150,228),Vector2(-5,300),Vector2(-105,12),Vector2(-250,430),Vector2(-400,104),Vector2(-494,-238)]
const QNAMES=["Low","Medium","High","Auto","Extreme"]
const LEVELS=[0,1,2,4,3]
const SAVE="user://sunset.ini"
var city
var streets
var sound
var hud
var cam=Camera3D.new()
var mode="loading"
var previous="title"
var menu=0
var garage_row=0
var vehicle=null
var pos=START
var yaw=0.
var t=0.
var clock=0.
var speed=0.
var gas=0.
var slide=0.
var turn=0.
var alt=0.
var vertical=0.
var ramp_pitch=0.
var jump_length=0.
var slide_bonus=0.
var impact=0.
var pulse_cd=0.
var nitro=1.
var boosting=false
var skid=false
var cam_angle=0.
var cam_tilt=0.
var look_hold=0.
var cam_view=0
var shake=0.
var heat=0
var grace=0.
var escape=0.
var capture=0.
var cash=0
var found=0
var save_job=0
var job=-1
var stage=0
var countdown=0.
var intro=0.
var toast=""
var toast_t=0.
var toast_reward=""
var destination=null
var marker
var tokens={}
var paint=0
var owned=1
var tuning=0
var car_pick=0
var muted=false
var show_fps=false
var quality=3
var quality_live=1
var adjust_interval=4.
var menu_base=Vector2.ZERO
var menu_yaw=0.
var last_car=null
var respawn=0.
var check=false
var load_progress=0.
var battery=false
var quit_requested=false
var help_from_settings=false

func _ready():
	check=OS.get_cmdline_user_args().has("test")
	read_save()
	battery=_on_battery()
	if quality==3 and battery:quality_live=0
	hud=preload("res://hud.gd").new()
	hud.g=self
	var ui=CanvasLayer.new()
	add_child(ui)
	ui.add_child(hud)
	add_child(cam)
	cam.near=.14
	cam.far=875.
	cam.current=true
	await get_tree().process_frame
	await get_tree().process_frame
	city=City.new()
	add_child(city)
	city.visible=false
	await city.create(self)
	load_progress=.78
	hud.queue_redraw()
	await get_tree().process_frame
	streets=Streets.new()
	add_child(streets)
	streets.setup(self)
	load_progress=.92
	hud.queue_redraw()
	await get_tree().process_frame
	city.visible=true
	sound=preload("res://sound.gd").new()
	add_child(sound)
	sound.set_muted(muted)
	_setup_pickups()
	apply_quality()
	get_viewport().size_changed.connect(apply_quality)
	go_title()
	if check: print("Ready at ",Time.get_ticks_msec()," ms")
	if check:verify_presets()

func read_save():
	var cfg=ConfigFile.new()
	if check or cfg.load(SAVE)!=OK: return
	cash=cfg.get_value("game","cash",0)
	found=cfg.get_value("game","chips",0)
	save_job=clampi(cfg.get_value("game","job",0),0,JOBS.size())
	tuning=clampi(cfg.get_value("game","tuning",0),0,3)
	owned=cfg.get_value("game","owned",1)
	paint=clampi(cfg.get_value("game","paint",0),0,7)
	car_pick=clampi(cfg.get_value("game","car",0),0,2)
	quality=clampi(cfg.get_value("game","quality",3),0,4)
	muted=cfg.get_value("game","muted",false)

func save_game():
	if check:return
	var cfg=ConfigFile.new()
	var state={"cash":cash,"chips":found,"job":save_job,"tuning":tuning,"owned":owned,"paint":paint,"car":car_pick,"quality":quality,"muted":muted}
	for k in state: cfg.set_value("game",k,state[k])
	if cfg.save(SAVE)!=OK:notify("Could not save progress",4.)

func apply_quality():
	if quality!=3:quality_live=quality
	var v=get_viewport()
	var width=v.get_visible_rect().size.x*v.get_final_transform().get_scale().x
	var q=quality_live
	v.scaling_3d_scale=clampf([902.,1280.,1650.,1280.,2560.][q]/max(width,1.),.38,1.)
	v.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_DISABLED,Viewport.MSAA_4X][q]
	city.sun.shadow_enabled=q!=0
	city.sun.directional_shadow_max_distance=[45.,74.,115.,74.,165.][q]
	city.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q==4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	cam.far=[425.,680.,970.,680.,1340.][q]
	city.env.fog_density=[.00285,.00195,.00162,.00195,.0014][q]
	city.road_mat.set_shader_parameter("detail",float(q))
	city.env.sky.sky_material.set_shader_parameter("cloud_detail",q>=2)
	city.env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY if q>0 else Environment.REFLECTION_SOURCE_DISABLED
	streets.models._paint.roughness=.32 if q>0 else .6
	streets.models._paint.metallic=.16 if q>0 else .0

func notify(message:String,secs:=2.,reward:=""):
	toast=message
	toast_t=secs
	toast_reward=reward

func change_screen(which):
	mode=which
	Engine.max_fps=(45 if battery and quality==3 else 60) if mode=="play" else (30 if mode=="title" else 20)
	menu=0
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if mode=="play" and not check else Input.MOUSE_MODE_VISIBLE
	sound.set_paused(mode in ["pause","map","garage","settings","help"])
	hud.queue_redraw()

func go_title():
	clear_heat()
	_clear_vehicle()
	job=-1
	destination=null
	toast_t=0.
	marker.visible=false
	pos=START
	yaw=0.
	fresh_car()
	change_screen("title")
	_showcase()

func _clear_vehicle():
	if vehicle!=null:streets.remove_car(vehicle)
	elif last_car!=null and streets.cars.has(last_car):streets.remove_car(last_car)
	vehicle=null
	last_car=null

func fresh_car():
	vehicle=streets.spawn(pos,yaw,car_pick,Streets.PAINTS[paint],true)
	streets.player.visible=false
	reset_driving()
	nitro=1.
	cam_angle=yaw
	look_hold=0.
	cam_tilt=0.
	for car in streets.cars:
		if car!=vehicle and pos.distance_to(car.p)<7.:
			car.p=Streets.street(car.p+Streets.forward(car.a)*21.)
			car.node.position=Streets.v3(car.p)

func reset_driving():
	speed=0.
	slide=0.
	turn=0.
	alt=0.
	vertical=0.
	ramp_pitch=0.
	impact=0.
	gas=0.
	skid=false
	boosting=false
	shake=0.
	jump_length=0.
	slide_bonus=0.

func play(story):
	if story:begin_job(save_job if save_job<JOBS.size() else 0,true)
	else:
		job=-1
		notify("Free ride",3.,"Find gold sun tokens around the city")
	intro=10.
	change_screen("play")
	_camera(.1,true)
	sound.cue("door")

func begin_job(idx,reset:bool):
	job=idx
	stage=0
	countdown=float(JOBS[job][1])
	destination=null
	if reset:
		_clear_vehicle()
		pos=START if job==0 else JOBS[job-1][3][-1][0]
		yaw=[0.,0.,PI*.5,-PI*.5,0.][job]
		fresh_car()
		clear_heat()
	if job==0:notify("Ocean Drive",2.6,"Drive through the gold checkpoint")
	else:notify(JOBS[job][0],2.7,"Job %02d  /  %02d"%[job+1,JOBS.size()])

func wanted(level:int):
	heat=clampi(maxi(heat,level),1,3)
	grace=4.
	escape=0.
	if streets.cops.is_empty():
		streets.replenish=0.
		notify("Patrol alerted",2.3,"Pull away to lose the heat")

func clear_heat():
	heat=0
	capture=0.
	escape=0.
	grace=0.
	streets.clear_cops()

func crash(damage):
	if impact>0:return
	impact=.44
	shake=.25
	sound.cue("crash")
	streets.effect(Streets.v3(pos+Streets.forward(yaw)*2.,.74),Color("ffb744"),9)
	vehicle.hp=maxf(0.,vehicle.hp-damage)

func fail(reason):
	var fine=mini(cash,80) if reason=="Busted" else 0
	cash-=fine
	clear_heat()
	if job>=0: begin_job(job,true)
	else:
		_clear_vehicle()
		pos=START
		yaw=0.
		fresh_car()
	notify(reason,3.2,"Job restarted" if job>=0 else "Back on Ocean Drive")
	sound.cue("busted")
	save_game()
	_camera(.0,true)

func active_target():
	if job>=0:return JOBS[job][3][stage][0]
	return destination

func objective():
	if job<0:return "Custom waypoint" if destination!=null else "Explore the city"
	return JOBS[job][3][stage][1]

func _progress(dt):
	toast_t-=dt
	intro-=dt
	if job>=0 and JOBS[job][1]>0:
		countdown-=dt
		if countdown<=0:
			fail("Out of time")
			return
	var point=active_target()
	marker.visible=point!=null
	if point!=null:
		marker.position=Streets.v3(point,.14)
		var dist=pos.distance_to(point)
		var current=JOBS[job][3][stage] if job>=0 else []
		var rule=current[2] if current.size()>=3 else ""
		if dist<(5. if rule=="foot" else 12.5):
			if rule=="foot" and vehicle!=null:return
			if rule=="drive" and vehicle==null:return
			if rule=="clean" and heat>0:return
			if job<0:
				destination=null
				notify("Waypoint reached")
				sound.cue("pickup")
			else:
				stage+=1
				if job==3 and stage==1:wanted(2)
				if job==4 and stage==3:wanted(3)
				if stage>=JOBS[job][3].size():
					var name_of_job=JOBS[job][0]
					var pay=JOBS[job][2]
					cash+=pay
					save_job=maxi(save_job,job+1)
					if job+1==JOBS.size():
						job=-1
						clear_heat()
						notify("City champion",5.,"+$%s    /    All jobs complete"%pay)
					else:
						begin_job(job+1,false)
						notify(name_of_job+" complete",3.7,"+$%s    /    Press G to visit the garage"%pay)
					save_game()
					sound.cue("success")
				else:
					sound.cue("pickup")
					if heat==0:toast_t=0.
	for i in tokens.keys():
		var obj=tokens[i]
		var d=CHIPS[i].distance_squared_to(pos)
		obj.visible=d<18000
		if d<18000:
			obj.rotation.y=t*2.25
			obj.position.y=1.61+sin(t*3.)*.21
		if d<13:
			found|=1<<i
			obj.queue_free()
			tokens.erase(i)
			cash+=175
			notify("Sun token  %d / %d"%[CHIPS.size()-tokens.size(),CHIPS.size()],2.3,"+$175")
			sound.cue("pickup")
			streets.effect(Streets.v3(pos,1.53),Color("ffe05a"),14)
			save_game()

func _setup_pickups():
	var b=Batch.new()
	var gold=Color("ffcb39")
	for i in 48:
		var a=Vector3(cos(TAU*i/48),0,sin(TAU*i/48))
		var c=Vector3(cos(TAU*(i+1)/48),0,sin(TAU*(i+1)/48))
		b.quad(a*5.65,c*5.65,c*6,a*6,gold)
		b.quad(a*5.99,c*5.99,c*5.99+Vector3.UP*.2,a*5.99+Vector3.UP*.2,gold)
		if i%6==0:b.box(a*5.88+Vector3.UP*1.,Vector3(.16,2.1,.16),gold)
	marker=b.finish(self,city.glow,280,false)
	marker.visible=false
	var mesh=Batch.new()
	for i in 12:
		var a=Vector3(cos(TAU*i/12),sin(TAU*i/12),0.)
		var c=Vector3(cos(TAU*(i+1)/12),sin(TAU*(i+1)/12),0.)
		mesh.beam(a*.87,c*.87,.18,gold)
		mesh.tri(a*.6,c*.6,Vector3.ZERO,gold if i%2 else Color("fff194"))
	for i in CHIPS.size():
		if found & (1<<i):continue
		var obj=mesh.finish(self,city.glow,133,false)
		obj.position=Streets.v3(CHIPS[i],1.6)
		tokens[i]=obj

func _key(code):
	return Input.is_physical_key_pressed(code)

func _drive(dt,x,z):
	var kind=vehicle.kind
	var brake=_key(KEY_SPACE)
	var power=_key(KEY_SHIFT) and nitro>.01 and z>0 and speed>2.
	var max_speed=[47.,42.,37.,44.][kind]+tuning*2.
	var accel=[13.8,12.3,10.6,13.8][kind]+tuning*1.2
	gas=z
	if power and not boosting:sound.cue("boost")
	boosting=power
	if power:
		nitro=maxf(0.,nitro-dt*.265)
		speed=move_toward(speed,max_speed+14,accel*2.36*dt)
	else:
		if not _key(KEY_SHIFT):nitro=minf(1.,nitro+dt*.089)
		if z==0:
			speed=move_toward(speed,0.,dt*(2.35+abs(speed)*.086))
		elif z*speed<0:
			speed=move_toward(speed,0.,dt*25.)
		else:
			speed=move_toward(speed,max_speed if z>0 else -13.,dt*accel*(1.-clampf(abs(speed)/max_speed,0,.94)*.54))
	if brake:speed=move_toward(speed,0.,dt*13.)
	turn=move_toward(turn,x,dt*(4.5 if x!=0 else 6.))
	var grip=1. if alt<.26 else .18
	var rotation_rate=(1.97-clampf((abs(speed)-9.)/48.,0.,1.)*1.08)*(1.47 if brake else 1.)
	var angle_delta=turn*rotation_rate*clampf(speed/6.,-1.,1.)*dt*grip
	yaw+=angle_delta
	var side=slide*cos(angle_delta)-speed*sin(angle_delta)
	speed=speed*cos(angle_delta)+slide*sin(angle_delta)
	slide=lerpf(side,0.,1.-exp(-dt*grip*(1.3 if brake else 7.1)))
	skid=abs(speed)>6. and (brake or absf(slide)>5.1) and alt<.24
	if skid:
		streets.marks(dt)
		slide_bonus+=dt*absf(slide)
	elif slide_bonus>3.4:
		var amount=mini(100,int(slide_bonus*2.))
		cash+=amount
		if toast_t<0:notify("Drift bonus",1.6,"+$%s"%amount)
		slide_bonus=0.
	else:slide_bonus=0.
	var d=Streets.forward(yaw)
	var vel=d*speed-d.orthogonal()*slide
	var proposal=pos+vel*dt
	var final=proposal
	for offset in [1.17,-1.17]:
		final=city.resolve(final+d*offset,1.04)-d*offset
	var correction=final-proposal
	if correction.length_squared()>.000001:
		var n=correction.normalized()
		var hit=-vel.dot(n)
		if hit>6.5:crash(minf(38.,hit*.81))
		if hit>0:
			vel+=n*hit*1.22
			speed=vel.dot(d)
			slide=vel.dot(-d.orthogonal())
	pos=final
	vertical-=dt*18.5
	alt+=vertical*dt
	var ramping=false
	for ramp in City.RAMPS:
		var delta=pos-ramp
		if abs(delta.x)<2.98 and abs(delta.y)<5.04 and vel.y<-.1:
			var rise=clampf((5.-delta.y)*.332,0.,3.33)
			if alt<=rise+.25:
				alt=rise
				vertical=-vel.y*.335
				ramping=true
	if alt<=0:
		if vertical< -7.:
			shake=.22
			if jump_length>15:
				var money=mini(280,int(jump_length*2.))
				cash+=money
				notify("Stunt jump  /  %d m"%jump_length,2.4,"+$%s"%money)
				sound.cue("pickup")
		alt=0.
		vertical=0.
		jump_length=0.
	elif not ramping:jump_length+=abs(speed)*dt
	ramp_pitch=lerpf(ramp_pitch,.31 if ramping else clampf(vertical*.018,-.19,.2),1.-exp(-dt*16.))
	vehicle.node.rotation=Vector3(ramp_pitch,-yaw,clampf(turn*speed*.0013,-.083,.083))
	vehicle.p=pos
	vehicle.a=yaw
	vehicle.speed=speed
	vehicle.node.update_car(speed,turn,z*speed<0. or brake,t,dt)
	vehicle.shadow.visible=alt<.25

func _walk(dt,x,z):
	var dir=Streets.forward(cam_angle)
	var move=(dir*z-dir.orthogonal()*x).normalized()
	speed=move_toward(speed,(8.7 if _key(KEY_SHIFT) else 4.9)*move.length(),dt*28.)
	if move.length()>.1:
		yaw=lerp_angle(yaw,atan2(move.x,-move.y),1.-exp(-dt*19.))
	pos=city.resolve(pos+move*speed*dt,.42)
	vertical-=dt*18.
	alt=maxf(0.,alt+vertical*dt)
	if alt==0.:vertical=0.
	streets.player.update_person(speed,t)
	streets.player.rotation.y=-yaw
	gas=0.

func interact():
	if vehicle!=null:
		if abs(speed)>5. or alt>.4:
			notify("Slow down to get out",1.4)
			return
		var d=Streets.forward(yaw)
		var exit=pos+d.orthogonal()*1.93
		if city.solid(exit,.45):exit=pos-d.orthogonal()*1.93
		if city.solid(exit,.45):exit=pos-d*3.51
		pos=city.resolve(exit,.42)
		vehicle.speed=0.
		vehicle.node.update_car(0.,0.,false,t,.016)
		last_car=vehicle
		vehicle=null
		reset_driving()
		streets.player.visible=true
		streets.player.position=Streets.v3(pos,streets.ground(pos))
		streets.player.rotation.y=-yaw
		cam_angle=yaw
		intro=6.
		sound.cue("door")
	else:
		var near=streets.closest(pos)
		if near==null:
			notify("Move closer to a vehicle",1.3)
			return
		if near.traffic or near.police:wanted(2 if near.police else 1)
		pos=near.p
		yaw=near.a
		var hp=near.hp
		vehicle=streets.spawn(pos,yaw,near.kind,near.paint,true)
		vehicle.hp=hp
		streets.remove_car(near)
		streets.player.visible=false
		reset_driving()
		look_hold=0.
		cam_tilt=0.
		cam_angle=yaw
		sound.cue("door")
		intro=0.

func _camera(dt,snap=false):
	var drive=vehicle!=null
	look_hold-=dt
	if drive and (snap or look_hold<=0.):
		cam_angle=lerp_angle(cam_angle,yaw,1. if snap else 1.-exp(-dt*6.5))
		cam_tilt=lerpf(cam_tilt,0.,1. if snap else 1.-exp(-dt*5.))
	var angle=cam_angle+(PI if _key(KEY_C) else 0.)
	var d=Streets.forward(angle)
	var dist=([7.46,11.7,3.95][cam_view]+abs(speed)*.025) if drive else 4.16
	var height=[3.18,5.24,2.14][cam_view] if drive else 2.32
	var field=60. if drive else 63.
	var bias=Vector2.ZERO if drive else -d.orthogonal()*.52
	if drive:
		field+=abs(speed)*.17+(6. if boosting else 0.)
	cam.fov=lerpf(cam.fov,field,1. if snap else 1.-exp(-dt*4.))
	var p=pos-d*dist*cos(cam_tilt)+bias
	var factor=1.
	if city.solid(p,.37):
		for j in 18:
			if city.solid(pos.lerp(p,(j+1)/18.),.34):
				factor=maxf(.07,j/18.)
				break
	height+=sin(cam_tilt)*dist
	height=clampf(height,.54,12.)
	var y=lerpf(1.53,height,factor)
	cam.position=Streets.v3(pos.lerp(p,factor),y+alt+streets.ground(pos)*.6)
	var pitch=[-.176,-.25,-.184][cam_view] if drive else -.13
	cam.rotation=Vector3(pitch-cam_tilt*.87,-angle,0.)
	if shake>0:
		shake-=dt
		cam.position.x+=randf_range(-.52,.52)*shake
		cam.position.y+=randf_range(-.37,.37)*shake

func _showcase():
	var a=-.60+sin(clock*.18)*.047
	var offset=Streets.forward(a)
	cam.position=Streets.v3(pos-offset*5.94,1.57+sin(clock*.23)*.08)
	cam.rotation=Vector3(-.031,-a+.283,0)
	cam.fov=47.

func _process(real_dt):
	if mode=="loading" or quit_requested:return
	var dt=minf(.055,real_dt)
	clock+=dt
	if mode in ["title","garage"]:
		city.animate(clock)
		_showcase()
	if mode=="play":
		t+=dt
		impact-=dt
		grace-=dt
		pulse_cd-=dt
		respawn-=dt
		city.animate(clock)
		var x=float(_key(KEY_D) or _key(KEY_RIGHT))-float(_key(KEY_A) or _key(KEY_LEFT))
		var z=float(_key(KEY_W) or _key(KEY_UP))-float(_key(KEY_S) or _key(KEY_DOWN))
		if vehicle!=null:_drive(dt,x,z)
		else:_walk(dt,x,z)
		streets.step(dt,t)
		if vehicle!=null:
			vehicle.p=pos
			vehicle.node.position=Streets.v3(pos,streets.ground(pos)+alt)
			if vehicle.hp<=0:fail("Wrecked")
		else:streets.player.position=Streets.v3(pos,streets.ground(pos)+alt)
		sound.drive(speed,gas,skid,heat>0,vehicle!=null,dt)
		_progress(dt)
		_camera(dt)
		if quality==3:
			adjust_interval-=dt
			if adjust_interval<=0.:
				var fps=Engine.get_frames_per_second()
				if fps<33. and quality_live>0:
					quality_live-=1
					apply_quality()
				elif fps>=55 and quality_live<1 and not battery:
					quality_live+=1
					apply_quality()
				adjust_interval=7.
	hud.queue_redraw()

func buttons():
	match mode:
		"title":return ["Play story" if save_job==0 else "Continue story" if save_job<JOBS.size() else "Replay story","Free ride","Garage","Settings","Quit"]
		"pause":return ["Resume","City map","Controls","Settings","Restart job" if job>=0 else "Start story","End job" if job>=0 else "Return to coast","Main menu"]
		"settings":return ["Graphics","Fullscreen","Sound","FPS counter","Controls","Back"]
		"garage":return ["Vehicle","Paint","Engine","Done"]
		_:return []

func open_garage():
	if heat>0 or abs(speed)>2. or vehicle==null or alt>.1:
		notify("Park your car and lose any patrols")
		return
	if mode=="play":
		# Return to the player's spot after the showroom preview.
		menu_base=pos
		menu_yaw=yaw
		pos=START
		yaw=0.
	previous=mode
	garage_row=paint
	change_screen("garage")
	toast=""
	_preview()

func _preview():
	_clear_vehicle()
	vehicle=streets.spawn(pos,yaw,car_pick,Streets.PAINTS[garage_row],true)
	_showcase()

func _garage_apply():
	if (owned & (1<<garage_row))!=0:
		paint=garage_row
		toast="Paint applied"
	elif cash>=250:
		cash-=250
		owned|=1<<garage_row
		paint=garage_row
		toast="Paint purchased"
	else:toast="Earn $250 to unlock this paint"
	save_game()

func close_garage():
	if previous=="play":
		pos=menu_base
		yaw=menu_yaw
	_clear_vehicle()
	fresh_car()
	save_game()
	change_screen(previous)
	toast_t=0.
	if previous=="play": _camera(.0,true)

func back():
	match mode:
		"map":change_screen(previous)
		"help":change_screen("settings" if help_from_settings else "pause")
		"settings":change_screen(previous)
		"pause":change_screen("play")
		"garage":close_garage()
		"play":change_screen("pause")
		"title":menu=4

func _fullscreen():
	var w=get_window()
	w.mode=Window.MODE_FULLSCREEN if w.mode==Window.MODE_WINDOWED else Window.MODE_WINDOWED
	await get_tree().process_frame
	await get_tree().process_frame
	apply_quality()

func choose(dir:=0):
	sound.cue("click")
	var step=1 if dir==0 else dir
	match mode:
		"title":
			match menu:
				0:play(true)
				1:play(false)
				2:open_garage()
				3:previous=mode; change_screen("settings")
				4:_quit()
		"pause":
			match menu:
				0:back()
				1:previous=mode; change_screen("map")
				2:help_from_settings=false; change_screen("help")
				3:previous=mode; change_screen("settings")
				4:
					begin_job(job if job>=0 else (save_job if save_job<JOBS.size() else 0),true)
					change_screen("play")
					_camera(.0,true)
				5:
					if job>=0:
						job=-1
						notify("Free ride")
					else:
						_clear_vehicle()
						clear_heat()
						pos=START
						yaw=0.
						fresh_car()
					change_screen("play")
				6:save_game();go_title()
		"settings":
			match menu:
				0:quality=LEVELS[posmod(LEVELS.find(quality)+step,5)]; quality_live=0 if battery else 1;apply_quality()
				1:_fullscreen()
				2:muted=not muted;sound.set_muted(muted)
				3:show_fps=not show_fps
				4:help_from_settings=true; change_screen("help")
				5:back()
			save_game()
		"garage":
			match menu:
				0:
					car_pick=posmod(car_pick+step,3)
					toast=""
					_preview()
				1:
					if dir==0:_garage_apply()
					else:garage_row=posmod(garage_row+step,8);toast="";_preview()
				2:
					var price=500*(1+tuning)
					if tuning>=3:toast="Engine fully tuned"
					elif cash<price:toast="You need $%s for this tune"%price
					else:cash-=price;tuning+=1;toast="Engine upgraded";save_game()
				3:close_garage()

func _mouse_menu(p:Vector2,click:bool):
	if mode=="map" and click:
		if p.x>1100 and p.y<94: back()
		elif job<0 and Rect2(81,72,576,576).has_point(p):
			destination=Streets.street((p-Vector2(369,360))/.54)
			change_screen("play")
			notify("Waypoint set",1.2)
		return
	if mode=="help" and click:back();return
	for i in buttons().size():
		if hud.button_rect(i).has_point(p):
			menu=i
			if click:
				if mode=="garage" and menu==1:
					if p.x<151:choose(-1)
					elif p.x>421:choose(1)
					else:choose()
				elif mode=="garage" and menu==0: choose(-1 if p.x<176 else 1)
				else:choose()
			return

func recover():
	if heat>0:
		notify("Lose the patrol before recovery")
		return
	if respawn>0:return
	respawn=3.
	var p=Streets.street(pos)
	var a=0. if abs(p.x-round(p.x*.01)*100.)<.01 else PI*.5
	if Streets.forward(a).dot(Streets.forward(yaw))<0:a+=PI
	pos=p-Streets.forward(a).orthogonal()*3.2
	yaw=a
	_clear_vehicle()
	fresh_car()
	notify("Car recovered",1.7)

func _input(e):
	if mode=="loading" or quit_requested:return
	if e is InputEventMouseMotion:
		if mode=="play":
			if absf(e.relative.x)+absf(e.relative.y)>1.5:
				cam_angle+=e.relative.x*.0039
				cam_tilt=clampf(cam_tilt+e.relative.y*.0025,-.27,.69)
				look_hold=1.17
		else:_mouse_menu(e.position,false)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if mode!="play": _mouse_menu(e.position,true)
			elif vehicle==null and pulse_cd<=0:pulse_cd=1.1;streets.pulse()
		elif e.button_index==MOUSE_BUTTON_RIGHT and mode!="play":back()
	if not (e is InputEventKey) or not e.pressed or e.echo:return
	var k=e.physical_keycode if e.physical_keycode else e.keycode
	if k==KEY_F11:_fullscreen();return
	if k==KEY_F3:show_fps=not show_fps;return
	if k==KEY_ESCAPE or k==KEY_P and mode in ["play","pause"]:back();return
	if k==KEY_M and mode=="map" or k==KEY_G and mode=="garage":back();return
	if mode!="play":
		var n=buttons().size()
		if n>0:
			if k in [KEY_UP,KEY_W]:menu=posmod(menu-1,n)
			if k in [KEY_DOWN,KEY_S]:menu=(menu+1)%n
			if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:choose()
			elif mode in ["settings","garage"] and menu<2:
				if k in [KEY_LEFT,KEY_A]:choose(-1)
				if k in [KEY_RIGHT,KEY_D]:choose(1)
		elif k in [KEY_ENTER,KEY_SPACE]:back()
		return
	match k:
		KEY_E,KEY_F:interact()
		KEY_M:previous=mode;change_screen("map")
		KEY_G:open_garage()
		KEY_R:recover()
		KEY_V:cam_view=(cam_view+1)%3
		KEY_H:if vehicle!=null:sound.cue("horn")
		KEY_B:notify("Radio  /  "+sound.radio(),2.)
		KEY_SPACE:if vehicle==null and alt<=0.:vertical=6.7
		KEY_Q:if vehicle==null and pulse_cd<=0.:pulse_cd=1.1;streets.pulse()

func _quit():
	quit_requested=true
	save_game()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	sound.queue_free()
	await get_tree().create_timer(.17).timeout
	get_tree().quit()

func _notification(what):
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and mode=="play" and not check:
		change_screen("pause")
	if what==NOTIFICATION_WM_CLOSE_REQUEST and mode!="loading":save_game()

func _on_battery():
	# Linux power supply status, read only. Other hosts use the default profile.
	for id in ["BAT0","BAT1"]:
		var file="/sys/class/power_supply/"+id+"/status"
		if FileAccess.file_exists(file):
			var stream=FileAccess.open(file,FileAccess.READ)
			if stream and stream.get_line().strip_edges()=="Discharging":return true
	return false

func verify_presets():
	play(true)
	for q in LEVELS:
		quality=q
		apply_quality()
		for frame in 3:await get_tree().process_frame
		print(QNAMES[q]," ",get_viewport().msaa_3d)
	_quit()
