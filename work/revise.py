from pathlib import Path
def edit(name,edits):
 f=Path('outputs/SunsetRun')/name
 s=f.read_text()
 for a,b in edits:
  assert a in s,a
  s=s.replace(a,b)
 f.write_text(s)
edit("game.gd",[
('var check=false','var check=false\nvar load_progress=0.\nvar battery=false'),
('read_save()\n\thud=', '''read_save()
	battery=OS.get_power_state()==OS.POWERSTATE_ON_BATTERY
	if quality==3 and battery:quality_live=0
	hud='''),
('city.create()','''city.visible=false
	await city.create(self)
	load_progress=.78
	hud.queue_redraw()
	await get_tree().process_frame'''),
('streets.setup(self)','''streets.setup(self)
	load_progress=.92
	hud.queue_redraw()
	await get_tree().process_frame
	city.visible=true'''),
('apply_quality()\n\tgo_title()', '''apply_quality()
	get_viewport().size_changed.connect(apply_quality)
	go_title()'''),
('v.scaling_3d_scale=clampf([864.,1280.,1920.][quality_live]/max(width,1.),.45,1.)','''v.scaling_3d_scale=clampf([902.,1200.,1920.][quality_live]/max(width,1.),.38,1.)'''),
('cam.far=[480.,795.,1070.]','cam.far=[395.,630.,960.]'),
('city.sun.directional_shadow_max_distance=78.', 'city.sun.directional_shadow_max_distance=66.'),
('mode=which\n\tmenu=0', '''mode=which
	Engine.max_fps=(45 if battery and quality==3 else 60) if mode=="play" else (30 if mode=="title" else 20)
	menu=0'''),
('if fps<36.', 'if fps<33.'),('elif fps>=55 and quality_live<1:', 'elif fps>=55 and quality_live<1 and not battery:'),
('[8.1,11.7,3.95]', '[7.46,11.7,3.95]'),('[3.68,5.24,2.14]', '[3.18,5.24,2.14]'),('[-.221,-.25,-.184]', '[-.176,-.25,-.184]'),
('last_disrupt=0.', 'help_from_settings=false'),('last_disrupt=1.', 'help_from_settings=true'),('last_disrupt==1.', 'help_from_settings'),
('var menu_car\n',''),('var start_chip=-1\n',''),('var test_time=0.\n',''),('var demo_clock=0.\nvar saved_mouse=Vector2.ZERO\nvar steering_mouse=false\n',''),('var rally=0.\n',''),
("Garage unlocked with G","Press G to visit the garage"),
('func _clear_vehicle():','''func _clear_vehicle():'''),
('var a=-.68+sin(clock*.18)*.07','var a=-.60+sin(clock*.18)*.047'),
('if heat>0 or abs(speed)>2. or vehicle==null:', 'if heat>0 or abs(speed)>2. or vehicle==null or alt>.1:'),
('elif last_car!=null and streets.cars.has(last_car):streets.remove_car(last_car)','elif last_car!=null and streets.cars.has(last_car):streets.remove_car(last_car)'),
('if mode=="play":\n\t\t# Return to the player', 'if mode=="play":\n\t\t# Return to the player'),
])
edit('city.gd',[
('func create():','func create(game):'),
('_road(x,z)\n\t\t\tif x<5 and z<5: _block(x,z)\n\t_pier()', '''_road(x,z)
			if x<5 and z<5: _block(x,z)
		game.load_progress=.11+.66*(x+5.)/10.
		game.hud.queue_redraw()
		await get_tree().process_frame
	_pier()'''),
('var lights=[]\nvar wheel','var lights=[]\nvar wheel'),
('var sun:=DirectionalLight3D.new()', 'var sun:=DirectionalLight3D.new()'),
('var frame_phase=-1','var frame_phase=-1\nvar signals=StandardMaterial3D.new()'),
('glow.cull_mode=BaseMaterial3D.CULL_DISABLED','''glow.cull_mode=BaseMaterial3D.CULL_DISABLED
	signals=glow.duplicate()'''),
('var light=Batch.new()', 'var light=Batch.new()\n\tvar reverse=Batch.new()'),
('light.box(q+Vector3.UP*(-.14-j*.48)+face*.316,Vector3(.318,.318,.318),[Color("ff534b"),Color("372532"),Color("1a2e33")][j] if dir==Vector3.BACK else [Color("372532"),Color("342c29"),Color("46ffb6")][j])','''var dot_pos=q+Vector3.UP*(-.14-j*.48)+face*.31
				var red_lens=[Color("ff534b"),Color("372532"),Color("1a2e33")][j]
				var green_lens=[Color("372532"),Color("342c29"),Color("46ffb6")][j]
				var dim=Vector3(.314,.314,.314)
				light.box(dot_pos,dim,red_lens if dir==Vector3.BACK else green_lens)
				reverse.box(dot_pos,dim,green_lens if dir==Vector3.BACK else red_lens)'''),
('light.finish(self,glow,150,false)','''var a=light.finish(self,glow,121,false)
	var c=reverse.finish(self,glow,121,false)
	c.visible=false
	lights.append([a,c])'''),
('func animate(t:float):','''func signals_step(t:float):
	var phase=int(t/8.)%2
	if phase!=frame_phase:
		frame_phase=phase
		for pair in lights:
			pair[phase].visible=true
			pair[1-phase].visible=false

func animate(t:float):'''),
('const PAVING=Color("d2bbab")','const PAVING=Color("bfae9f")'),
('var signals=StandardMaterial3D.new()\n',''),('\tsignals=glow.duplicate()\n',''),
('if axis else Vector3(.88,.05,.39),Color("fff3ab"))','if axis else Vector3(.88,.05,.39),Color("fff3ab"))'),
('light.box(arm-', 'b.box(arm-')])
edit('streets.gd',[
('for j in 3:\n\t\t\t\t\tvar a=', 'var cruise=rng.randf_range(10.3,13.8)\n\t\t\t\tfor j in 4:\n\t\t\t\t\tvar a='),
('var d=forward(a)\n\t\t\t\t\tvar p=d*(rng.randf_range(-450,-180)+j*300.)','var d=forward(a).round()\n\t\t\t\t\tvar p=d*(rng.randf_range(-465,-304)+j*251.)'),
('if p.distance_to(g.pos)<39: continue','if p.distance_to(g.pos)<39 or (p.x< -490. and p.y>60 and p.y<252): continue'),
('car.speed=rng.randf_range(8,14)','car.speed=cruise'),
('for i in 38:', '''# Establish a clearly separated oncoming lane at the starting boulevard.
	var first=spawn(Vector2(-503.3,205),PI,1,PAINTS[1])
	first.traffic=true
	first.speed=10.5
	first.cruise=10.5
	spawn(Vector2(-491.9,224),0.,2,PAINTS[3])
	spawn(Vector2(-508.1,166),PI,1,PAINTS[2])
	for i in 32:'''),
('var d=forward(c.a).round()\n\tif c.lock>0:', '''var d=forward(c.a).round()
	var dist_to_stop=fposmod(-c.p.dot(d)-15.,100.)
	var stop=(g.city.frame_phase==0 and d.x!=0) or (g.city.frame_phase==1 and d.x==0)
	if stop and dist_to_stop<16. and dist_to_stop>c.speed*c.speed/28.-.37:
		c.speed=minf(c.speed,sqrt(maxf(0.,dist_to_stop-.33)*14.))
	elif c.lock>0:'''),
('func step(dt,t):\n\t_walkers', 'func step(dt,t):\n\tg.city.signals_step(t)\n\t_walkers'),
('var streaks=[]\n',''),('if c==g.vehicle: continue', 'if is_same(c,g.vehicle): continue'),
('c.node.visible=dist<211','if c.node.visible!=(dist<163):c.node.visible=dist<163'),
('if dist<211:', 'if dist<163:'),
('if (p+dir*82.).abs().max_axis_index()==0 and abs(p.x+dir.x*82)>500 or abs(p.y+dir.y*82)>500:dir=-dir','if abs(p.x+dir.x*82)>500 or abs(p.y+dir.y*82)>500:dir=-dir'),
('if not initial and g.pos.distance_to(w.p)<51:w.p+=dir*85.', 'if not initial and g.pos.distance_to(w.p)<51:w.p+=dir.orthogonal()*100.'),
('if d<4300:w.node.update_person(rate,t+w.speed)','if d<2500 or Engine.get_process_frames()%3==0:w.node.update_person(rate,t+w.speed)')])
edit('hud.gd',[
('txt("Loading Palm City…",640,450,17,SMOKE,regular,1)','''txt("Loading Palm City…",640,450,17,SMOKE,regular,1)
		bar(495,478,290,4,g.load_progress,SUN)'''),
('for i in 18:\n\t\tvar a=-r+i*r/9.','for i in 18:\n\t\tvar a=-r+i*r/9.'),
('W / S    Select       ENTER    Drive','W / S    Navigate       ENTER    Select')])
