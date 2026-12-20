extends Node3D

const Batch=preload("res://batch.gd")
const Architecture=preload("res://architecture.gd")
const PARKS=[Vector2i(-4,1),Vector2i(-2,-3),Vector2i(1,2),Vector2i(3,-4),Vector2i(-1,0),Vector2i(-3,4),Vector2i(0,-5)]
const WALL=528.
const PAVING=Color("bfae9f")
const WHITE=Color("fff3dd")
const IRON=Color("283449")
const GOLD=Color("ffbd51")
const RED=Color("ee5349")
var architecture=Architecture.new()
var boxes=[]
var lots={}
var parked=[]
var mat:=StandardMaterial3D.new()
var glow:=StandardMaterial3D.new()
var sun:=DirectionalLight3D.new()
var env:=Environment.new()
var rng:=RandomNumberGenerator.new()
var palm_models=[]
var lights=[]
var wheel:Node3D
var seats=[]
var frame_phase=-1
var sea:MeshInstance3D

func create(game):
	rng.seed=203522
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.94
	glow.vertex_color_use_as_albedo=true
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.cull_mode=BaseMaterial3D.CULL_DISABLED
	_lighting()
	_ground()
	for i in 6: _make_palm(i)
	_coast()
	for x in range(-5,6):
		for z in range(-5,6):
			_road(x,z)
			if x<5 and z<5: _block(x,z)
		game.load_progress=.11+.66*(x+5.)/10.
		game.hud.queue_redraw()
		await get_tree().process_frame
	_pier()

func _lighting():
	var world=WorldEnvironment.new()
	env.background_mode=Environment.BG_SKY
	var sky=Sky.new()
	var sky_mat=ShaderMaterial.new()
	sky_mat.shader=preload("res://sky.gdshader")
	sky.sky_material=sky_mat
	sky.radiance_size=Sky.RADIANCE_SIZE_64
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c9dcff")
	env.ambient_light_energy=.64
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled=true
	env.fog_light_color=Color("f5a8a1")
	env.fog_sky_affect=0.
	env.fog_density=.00195
	env.fog_sun_scatter=.16
	world.environment=env
	add_child(world)
	add_child(sun)
	sun.light_color=Color("ffdbaf")
	sun.light_energy=.83
	sun.look_at(Vector3(.65,-.7,.75),Vector3.UP)
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=90
	sun.shadow_opacity=.79
	sun.shadow_bias=.055
	sun.shadow_normal_bias=1.5
	sun.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY

var road_mat=ShaderMaterial.new()
func _ground():
	road_mat.shader=preload("res://road.gdshader")
	var bytes=PackedByteArray()
	bytes.resize(256*256)
	for j in bytes.size(): bytes[j]=rng.randi_range(0,255)
	var img=Image.create_from_data(256,256,false,Image.FORMAT_L8,bytes)
	img.generate_mipmaps()
	var noise_texture=ImageTexture.create_from_image(img)
	road_mat.set_shader_parameter("grain",noise_texture)
	env.sky.sky_material.set_shader_parameter("grain",noise_texture)
	var road=Batch.new()
	road.panel(Vector3.ZERO,1022.,1022.,Color.WHITE)
	road.finish(self,road_mat,0,false)
	var beach=Batch.new()
	beach.panel(Vector3(0,-.06,0),1160,1140,Color("f3ce96"))
	beach.panel(Vector3(0,-.24,0),1173,1152,Color("dfa685"))
	beach.panel(Vector3(0,-.4,0),1185,1164,Color("aff1df"))
	beach.panel(Vector3(0,-.48,0),1215,1196,Color("52cccb"))
	beach.panel(Vector3(0,-.54,0),3500,3500,Color("3397b0"))
	for i in 1000:
		var p=Vector3(rng.randf_range(-880,880),-.47,rng.randf_range(-880,880))
		if abs(p.x)>608 or abs(p.z)>599:
			beach.panel(p,rng.randf_range(1,14),rng.randf_range(.1,1.2),Color("84d1d1") if i%4 else WHITE)
	beach.finish(self,mat,0,false)
	var hills=Batch.new()
	for i in 48:
		var angle=i*.09-1.33
		var v=Vector3(sin(angle),0,-cos(angle))
		var radius=1000.
		var p=v*radius
		var outer=Vector3(v.z,0,-v.x)
		var peak=p+Vector3.UP*rng.randf_range(47.,188.)
		var color=Color("796788").lerp(Color("484773"),rng.randf())
		hills.tri(peak,p*.73+outer*216.,p*.69,color)
		hills.tri(peak,p*.69,p*.71-outer*230.,color.darkened(.22))
	hills.finish(self,mat,0,false)
	var sails=Batch.new()
	for i in 34:
		var b=Vector3(-rng.randf_range(620.,800.),0,rng.randf_range(-670,650))
		sails.box(b,Vector3(3,.96,10),IRON)
		sails.beam(b,b+Vector3.UP*17,.2,IRON)
		sails.tri(b+Vector3.UP*2,b+Vector3.UP*16,b+Vector3(0,2,-6),WHITE)
		sails.tri(b+Vector3.UP*2,b+Vector3.UP*12,b+Vector3(0,2,5),RED if i%2 else GOLD)
	sails.finish(self,mat,0,false)

func _make_palm(index:int):
	var b=Batch.new()
	var h=rng.randf_range(8.2,14.)
	var bend=rng.randf_range(-1.4,1.4)
	var top=Vector3(bend,h,-bend*.31)
	for j in 7:
		var a=j/7.
		var k=(j+1)/7.
		var c=Vector3(bend*a*a,a*h,-bend*.31*a*a)
		var e=Vector3(bend*k*k,k*h,-bend*.31*k*k)
		b.beam(c,e,.47-a*.23,Color("856250") if j%2 else Color("aa7958"))
	b.box(top-Vector3.UP*.4,Vector3(.65,1,.68),Color("644844"))
	for j in 14:
		var angle=j*2.4+index
		var v=Vector3(cos(angle),0,sin(angle))
		var w=Vector3(-v.z,0,v.x)
		var length=rng.randf_range(2.75,4.6)*(1.-j*.021)
		var up=Vector3.UP
		var c=top+v*length*.4+up*(.5+j*.092)
		var d=top+v*length*.79+up*(j*.15-.37)
		var end=top+v*length+up*(j*.24-2.35)
		var color=Color("11605b").lerp(Color("79b843"),j/15.)
		for side in [-1.,1.]:
			var e=c+w*side*.5-up*.18
			var f=d+w*side*.37-up*.24
			var tint=color.lightened(.065) if side>0 else color.darkened(.09)
			b.tri(top,c,e,tint)
			b.quad(e,c,d,f,tint)
			b.tri(d,end,f,tint)
			b.tri(e,d,f+v*.33-up*.42,tint)
	var instance=b.finish(self,mat)
	palm_models.append(instance.mesh)
	instance.free()

func _palm(p:Vector3,i:int):
	var inst=MeshInstance3D.new()
	inst.mesh=palm_models[posmod(i,6)]
	inst.rotation.y=i*1.27
	inst.position=p
	inst.visibility_range_end=305
	add_child(inst)

func _coast():
	for edge in 4:
		var rot=Basis(Vector3.UP,PI*.5*edge)
		for i in range(-5,5):
			var b=Batch.new()
			var center=rot*Vector3(-520,0,i*100+50)
			b.box(center+rot*Vector3(.1,.04,0),Vector3(19,.24,100),PAVING,rot)
			b.box(center+rot*Vector3(-7.9,.39,0),Vector3(.53,.67,100),WHITE,rot)
			b.box(center+rot*Vector3(-7.9,.77,0),Vector3(.68,.1,100),Color("c78667"),rot)
			for j in 6:
				var foot=center+rot*Vector3(5,0,j*16.-41.)
				_palm(foot,i+j+edge)
				b.box(foot+Vector3.UP*.17,Vector3(2.4,.1,2.4),Color("946956"))
				if j%2==0:
					var o=foot+rot*Vector3(-7,0,0)
					b.box(o+Vector3.UP*.59,Vector3(.84,.19,2.8),Color("be7552"),rot)
					b.box(o+rot*Vector3(.38,.95,0),Vector3(.12,.66,2.8),Color("d48457"),rot)
					for k in [-1,1]: b.box(o+rot*Vector3(0,.34,k),Vector3(.6,.46,.12),IRON,rot)
			if edge!=1:
				for j in 10:
					var a=center+rot*Vector3(-rng.randf_range(16,43),0,rng.randf_range(-47,47))
					var c=[RED,GOLD,Color("30afb7"),Color("ef658f")][j%4]
					b.beam(a,a+Vector3.UP*2.6,.085,WHITE)
					for k in 8:
						var t=k*PI*.25
						b.tri(a+Vector3.UP*3.1,a+Vector3(cos(t)*2,2.43,sin(t)*2),a+Vector3(cos(t+.7854)*2,2.43,sin(t+.7854)*2),c if k%2 else WHITE)
					b.box(a+Vector3(1,0,1),Vector3(1,.05,2.4),c)
			b.finish(self,mat,325)
	for x in [-1,1]:
		for z in [-1,1]:
			var b=Batch.new()
			b.box(Vector3(520*x,.04,520*z),Vector3(19,.24,19),PAVING)
			b.finish(self,mat)

func _road(x:int,z:int):
	var p=Vector3(x*100.,0,z*100.)
	var b=Batch.new()
	var light=Batch.new()
	var reverse=Batch.new()
	for axis in 2:
		var v=Vector3.RIGHT if axis else Vector3.BACK
		var w=Vector3.BACK if axis else Vector3.RIGHT
		var last=x==5 if axis else z==5
		var first=x==-5 if axis else z==-5
		for side in [-1,1]:
			if (last and side==1) or (first and side==-1):continue
			for j in 15:
				var h=p+v*side*12.35+w*(j-7)*1.25+Vector3.UP*.022
				b.panel(h,.59 if not axis else 2.7,2.7 if not axis else .59,WHITE)
		if last: continue
		for s in [-1.,1.]:
			var o=p+v*50+w*s*.19+Vector3.UP*.018
			b.panel(o,72 if axis else .135,.135 if axis else 72,GOLD)
			b.panel(o+w*s*9.38,72 if axis else .13,.13 if axis else 72,WHITE)
			for j in 9:
				b.panel(o+w*s*5.15+v*(j*8-32),3.55 if axis else .17,.17 if axis else 3.55,WHITE)
			for j in 2:
				var pole=p+v*(25+j*50)+w*s*11.45
				var arm=pole+Vector3.UP*7
				b.beam(pole,arm,.16,IRON)
				b.beam(arm,arm-w*s*2.4+Vector3.UP*.8,.13,IRON)
				b.box(arm-w*s*2.6+Vector3.UP*.78,Vector3(.48,.2,.99) if axis else Vector3(.99,.2,.48),IRON)
				b.box(arm-w*s*2.6+Vector3.UP*.664,Vector3(.39,.05,.88) if axis else Vector3(.88,.05,.39),Color("fff3ab"))
	# Traffic signal masts on diagonal corners
	for s in [-1.,1.]:
		var base=p+Vector3(11.67*s,0,11.67*s)
		var head=base+Vector3.UP*6.4
		b.beam(base,head,.21,IRON)
		for dir in [Vector3.RIGHT,Vector3.BACK]:
			var q=head-dir*s*6.
			b.beam(head,q,.16,IRON)
			b.box(q+Vector3.UP*-.64,Vector3(.59,1.59,.59),IRON)
			var face=(Vector3.BACK if dir==Vector3.RIGHT else Vector3.RIGHT)*-s
			for j in 3:
				var dot_pos=q+Vector3.UP*(-.14-j*.48)+face*.31
				var red_lens=[Color("ff534b"),Color("372532"),Color("1a2e33")][j]
				var green_lens=[Color("372532"),Color("342c29"),Color("46ffb6")][j]
				var dim=Vector3(.314,.314,.314)
				light.box(dot_pos,dim,red_lens if dir==Vector3.BACK else green_lens)
				reverse.box(dot_pos,dim,green_lens if dir==Vector3.BACK else red_lens)
	b.finish(self,mat,238)
	var a=light.finish(self,glow,121,false)
	var c=reverse.finish(self,glow,121,false)
	c.visible=false
	lights.append([a,c])

const RAMPS=[Vector2(-407,153),Vector2(193,354),Vector2(93,-45),Vector2(-207,-148),Vector2(493,-362),Vector2(293,155)]
func _block(x:int,z:int):
	var key=Vector2i(x,z)
	var center=Vector2(x*100+50,z*100+50)
	var mid=Vector3(center.x,0,center.y)
	var b=Batch.new()
	var park=PARKS.has(key)
	b.box(mid+Vector3.UP*.06,Vector3(79,.2,79),PAVING)
	for side in [-1.,1.]:
		for axis in [Vector3.RIGHT,Vector3.BACK]:
			var w=Vector3(axis.z,0,axis.x)
			var base=mid+axis*39.23*side
			b.box(base+Vector3.UP*.08,Vector3(.53,.21,78.93) if axis.x else Vector3(78.93,.21,.53),WHITE)
			for n in [-1,1]:
				b.box(base+w*33*n+Vector3.UP*.09,Vector3(.58,.21,12.57) if axis.x else Vector3(12.57,.21,.58),RED)
			for k in 13:
				b.panel(base-axis*side*2.4+w*(k*6-36)+Vector3.UP*.167,4.6 if axis.x else .048,.048 if axis.x else 4.6,Color("a8938a"))
			if side==1 and rng.randf()<.45 or x==-5 and side==-1 and axis.x:
				for k in [-1,1]:
					var plant=base-axis*side*1.6+w*k*14
					_palm(plant,x+z+k)
					b.box(plant+Vector3.UP*.16,Vector3(2,.11,2),Color("936a50"))
			if rng.randf()<.24:
				var car=base+axis*side*2.55+w*19
				parked.append([Vector2(car.x,car.z),atan2(-axis.z*side,-axis.x*side),rng.randi_range(0,2)])
	for ramp in RAMPS:
		if int(ramp.x-93)==x*100 and floori(ramp.y/100)==z:
			var a=Vector3(ramp.x,.04,ramp.y+5)
			var c=Vector3(ramp.x,3.35,ramp.y-5)
			var w=Vector3.RIGHT*2.7
			b.quad(a-w,a+w,c+w,c-w,IRON)
			for j in 6:
				var p=a.lerp(c,.16*j)+Vector3.UP*.018
				var d=p+(c-a)*.061
				b.quad(p-w,p+w,d+w,d-w,GOLD)
			for s in [-1,1]:
				b.tri(a+w*s,c+w*s,c+w*s-Vector3.UP*3.3,RED)
			b.quad(c-w,c+w,c+w-Vector3.UP*3.35,c-w-Vector3.UP*3.35,IRON)
	if park:
		for i in [-1.,1.]:
			for j in [-1.,1.]:
				var pad=mid+Vector3(i*20,.16,j*20)
				b.box(pad,Vector3(29,.08,29),Color("7faf62"))
				for k in [-1.,1.]:
					_palm(pad+Vector3(k*9,0,i*7),x+z+int(k))
					b.box(pad+Vector3(0,.34,k*12),Vector3(16,.65,1.1),Color("368065"))
		b.box(mid+Vector3.UP*.33,Vector3(11,.4,11),WHITE)
		b.box(mid+Vector3.UP*.55,Vector3(9,.1,9),Color("55bad4"))
		for k in 5:
			var a=Vector3(cos(k*1.2566),0,sin(k*1.2566))
			b.beam(mid+a*3,mid-a*2+Vector3.UP*(10+k),.84,RED if k%2 else GOLD)
		_register(key,mid,Vector2(11,11))
		b.finish(self,mat)
		return
	b.finish(self,mat)
	var district=0 if x<=-4 else 3 if (z>=3 or x==4) else 1 if (x>=-2 and x<=1 and z>=-3 and z<=0) else 2
	var split=Vector2(rng.randf_range(-6,6),rng.randf_range(-6,6))
	for side in [-1,1]:
		for row in [-1,1]:
			var size=Vector2(31-side*split.x,31-row*split.y)
			var p=center+Vector2(side*(34.5-size.x*.5),row*(34.5-size.y*.5))
			var height:float
			match district:
				0: height=rng.randf_range(7.,22.)
				1: height=rng.randf_range(28.,103.)
				2: height=rng.randf_range(8.,33.)
				_: height=rng.randf_range(6.,15.)
			var facing=(3 if side==-1 else 1) if (rng.randf()>.53 or x==-5 and side==-1) else (0 if row==1 else 2)
			architecture.build(self,p,size,height,facing,district,rng.randi())
			_register(key,Vector3(p.x,0,p.y),size)

func _register(key:Vector2i,p:Vector3,size:Vector2):
	var rect=Rect2(Vector2(p.x,p.z)-size*.5,size)
	boxes.append(rect)
	if not lots.has(key): lots[key]=[]
	lots[key].append(rect)

func _pier():
	var b=Batch.new()
	var base=Vector3(-554,0,112)
	b.box(base+Vector3(.0,.52,0),Vector3(45,1.2,70),Color("ac644b"))
	b.box(base+Vector3(-65,.58,0),Vector3(100,1.2,14),Color("99513e"))
	for i in 10:
		for j in [-1.,1.]:
			b.box(base+Vector3(-16.-i*10,1,j*7),Vector3(.52,3,.52),WHITE)
	for side in [-1.,1.]:
		for axis in [-1.,1.]:
			b.beam(base+Vector3(side*6,0,axis*14),base+Vector3(side*2,28,0),1.2,RED)
	b.finish(self,mat)
	wheel=Node3D.new()
	add_child(wheel)
	wheel.position=base+Vector3.UP*28
	wheel.rotation.y=-.4
	b=Batch.new()
	b.beam(Vector3(-5,0,0),Vector3(5,0,0),2.2,RED)
	for i in 24:
		var a=TAU*i/24.
		var p=Vector3(0,cos(a),sin(a))*23.
		var q=Vector3(0,cos(a+TAU/24),sin(a+TAU/24))*23.
		for side in [-1,1]:
			var w=Vector3.RIGHT*side*2.
			b.beam(p+w,q+w,.51,WHITE)
			b.beam(p*.89+w,q*.89+w,.29,RED)
			b.beam(p+w,q*.89+w,.23,WHITE)
			if i%2: b.beam(w,p+w,.14,WHITE)
		b.beam(p+Vector3.LEFT*2,p+Vector3.RIGHT*2,.36,GOLD)
		var seat=Batch.new()
		var tint=[Color("48c2c8"),RED,GOLD,Color("ff6a98")][i%4]
		seat.box(Vector3(0,-2,0),Vector3(3.5,1.5,2.4),tint)
		seat.box(Vector3(0,-1,0),Vector3(3,.96,2.2),IRON)
		seat.box(Vector3(0,-.45,0),Vector3(3.6,.3,2.65),WHITE)
		var obj=seat.finish(wheel,mat,358)
		obj.position=p
		seats.append(obj)
	b.finish(wheel,mat,500)

func signals_step(t:float):
	var phase=int(t/8.)%2
	if phase!=frame_phase:
		frame_phase=phase
		for pair in lights:
			pair[phase].visible=true
			pair[1-phase].visible=false

func animate(t:float):
	var alpha=t*.065
	wheel.rotation.x=alpha
	for seat in seats: seat.rotation.x=-alpha

func solid(p:Vector2, r:float)->bool:
	if max(abs(p.x),abs(p.y))>WALL-r: return true
	var key=Vector2i(floori(p.x*.01),floori(p.y*.01))
	if lots.has(key):
		for rect:Rect2 in lots[key]:
			if rect.grow(r).has_point(p): return true
	return false

func resolve(p:Vector2,r:float)->Vector2:
	p=p.clamp(Vector2.ONE*(r-WALL),Vector2.ONE*(WALL-r))
	var key=Vector2i(floori(p.x*.01),floori(p.y*.01))
	if lots.has(key):
		for bounds:Rect2 in lots[key]:
			var rect=bounds.grow(r)
			if rect.has_point(p):
				var left=p-rect.position
				var right=rect.end-p
				var m=min(left.x,left.y,right.x,right.y)
				if m==left.x: p.x=rect.position.x-.001
				elif m==left.y: p.y=rect.position.y-.001
				elif m==right.x: p.x=rect.end.x+.001
				else: p.y=rect.end.y+.001
	return p

static func district(p:Vector2):
	if p.x< -340: return "Ocean Drive"
	if p.y>315 or p.x>395: return "Port Azure"
	if p.y< -315: return "North Hills"
	if p.x>=-192 and p.x<=202 and p.y<93: return "Downtown"
	return "Midtown"
