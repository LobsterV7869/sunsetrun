extends Node3D

const Models=preload("res://models.gd")
const PAINTS=[Color("fc3b24"),Color("12cecd"),Color("ffae24"),Color("f5eee1"),Color("874fe6"),Color("1e2942"),Color("ee4a89"),Color("65b543")]
const NAMES=["Comet GT","Vega RS","Overland","Interceptor"]
var models=Models.new()
var cars=[]
var cops=[]
var walkers=[]
var player
var rng:=RandomNumberGenerator.new()
var shadow_mesh
var g
var replenish=0.
var sparks=[]
var skids=[]
var crackle=0.
var pulse_mesh:MeshInstance3D
var pulse_t=0.

func setup(game):
	g=game
	rng.seed=45113
	shadow_mesh=QuadMesh.new()
	shadow_mesh.orientation=PlaneMesh.FACE_Y
	var sm=StandardMaterial3D.new()
	sm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var img=Image.create(32,32,false,Image.FORMAT_RGBA8)
	for i in 32:
		for j in 32:
			var v=Vector2(i-15.5,j-15.5).abs()/16.
			img.set_pixel(i,j,Color(.036,.02,.075,clampf((1.-pow(pow(v.x,4)+pow(v.y,4),.25))*3.,0.,1.)*.69))
	sm.albedo_texture=ImageTexture.create_from_image(img)
	shadow_mesh.material=sm
	for e in g.city.parked:
		# Keep vehicles clear of takeoff lanes.
		var skip=false
		for p in g.city.RAMPS:
			if p.distance_to(e[0])<19:skip=true
		if not skip and e[0].distance_to(g.pos)>17: spawn(e[0],e[1],e[2],PAINTS[rng.randi()%8])
	for i in 11:
		for sign_dir in [-1,1]:
			for axis in 2:
				var cruise=rng.randf_range(10.3,13.8)
				for j in 4:
					var a=(0. if sign_dir>0 else PI)+axis*PI*.5
					var d=forward(a).round()
					var p=d*(rng.randf_range(-465,-304)+j*251.)+d.orthogonal()*-(100.*(i-5)+3.3)
					if p.distance_to(g.pos)<39 or (p.x< -490. and p.y>60 and p.y<252): continue
					var car=spawn(p,a,1 if rng.randf()<.56 else rng.randi_range(0,2),PAINTS[rng.randi()%8])
					car.traffic=true
					car.speed=cruise
					car.cruise=car.speed
	# Establish a clearly separated oncoming lane at the starting boulevard.
	var first=spawn(Vector2(-503.3,205),PI,1,PAINTS[1])
	first.traffic=true
	first.speed=10.5
	first.cruise=10.5
	spawn(Vector2(-491.9,224),0.,2,PAINTS[3])
	spawn(Vector2(-508.1,166),PI,1,PAINTS[2])
	for i in 32:
		var person=models.person(1+i%11)
		add_child(person)
		add_shadow(person,Vector2(.91,.79))
		var w={"node":person,"p":Vector2.ZERO,"dir":Vector2.ZERO,"speed":rng.randf_range(1.,2.),"dist":0.}
		walkers.append(w)
		_reset_walk(w,true)
	player=models.person(0)
	add_child(player)
	player.visible=false
	add_shadow(player,Vector2(1.03,.78))
	for j in 56:
		var obj=MeshInstance3D.new()
		var mesh=BoxMesh.new()
		mesh.size=Vector3(.18,.013,1.)
		mesh.material=_flat(Color("332b3c"))
		obj.mesh=mesh
		obj.visible=false
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(obj)
		skids.append(obj)
	pulse_mesh=MeshInstance3D.new()
	var bolt=BoxMesh.new()
	bolt.size=Vector3(.068,.068,1)
	bolt.material=_flat(Color("72ffff"))
	pulse_mesh.mesh=bolt
	pulse_mesh.visible=false
	add_child(pulse_mesh)

static func _flat(color:Color):
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=color
	return m

func add_shadow(node:Node3D,dims:Vector2):
	var sh=MeshInstance3D.new()
	sh.mesh=shadow_mesh
	sh.scale=Vector3(dims.x,1,dims.y)
	sh.position.y=.039
	sh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sh.visibility_range_end=90
	node.add_child(sh)
	return sh

static func forward(a:float)->Vector2:
	return Vector2(sin(a),-cos(a))

static func v3(p:Vector2,h:float=0.)->Vector3:
	return Vector3(p.x,h,p.y)

func ground(p:Vector2):
	var f=(p-((p*.01).round()*100.)).abs()
	return .169 if min(f.x,f.y)>10.45 or max(abs(p.x),abs(p.y))>510.45 else .0

func spawn(p:Vector2,a:float,kind:int,col:Color,hero:=false):
	var node=models.car(kind,col,hero)
	add_child(node)
	var sh=add_shadow(node,Vector2(2.65,5.56))
	var car={"node":node,"p":p,"a":a,"speed":0.,"kind":kind,"paint":col,"traffic":false,"cruise":0.,"stun":0.,"lock":0.,"police":false,"shadow":sh,"hero":hero,"hp":100.}
	node.position=v3(p,ground(p))
	node.rotation.y=-a
	cars.append(car)
	return car

func remove_car(c):
	cars.erase(c)
	cops.erase(c)
	c.node.queue_free()

func clear_cops():
	for c in cops.duplicate(): remove_car(c)

func closest(p:Vector2,limit:=5.1):
	var best=null
	for c in cars:
		if c==g.vehicle or c.police and c.stun<=0: continue
		var dist=p.distance_to(c.p)
		if dist<limit and abs(c.speed)<16: best=c; limit=dist
	return best

func _reset_walk(w,initial:=false):
	var base=(g.pos*.01).round()*100.
	var p=base+Vector2(rng.randi_range(-1,1),rng.randi_range(-1,1))*100.
	p=p.clamp(Vector2(-500,-500),Vector2(500,500))
	var dir=forward(rng.randi_range(0,3)*PI*.5).round()
	if abs(p.x+dir.x*82)>500 or abs(p.y+dir.y*82)>500:dir=-dir
	p+=dir.orthogonal()*(13.15 if rng.randf()<.5 else -13.15)
	w.dir=dir
	w.dist=rng.randf_range(14,84)
	w.p=p+dir*w.dist
	if not initial and g.pos.distance_to(w.p)<51:w.p+=dir.orthogonal()*100.
	w.node.position=v3(w.p,.17)
	w.node.rotation.y=-atan2(w.dir.x,-w.dir.y)

func _walkers(dt,t):
	for w in walkers:
		var d=g.pos.distance_squared_to(w.p)
		if d>45500 or max(abs(w.p.x),abs(w.p.y))>519:
			_reset_walk(w)
		w.node.visible=d<12000
		var rate=w.speed if d>39 or g.vehicle==null else 5.9
		w.p+=w.dir*rate*dt
		w.dist+=rate*dt
		if w.dist>85:
			w.dir=-w.dir
			w.dist=15.
			w.node.rotation.y=-atan2(w.dir.x,-w.dir.y)
		if d<12000:
			w.node.position=v3(w.p,.17)
			if d<2500 or Engine.get_process_frames()%3==0:w.node.update_person(rate,t+w.speed)
		if d<3.3 and g.vehicle!=null:
			w.p+=w.dir*3.5
			if abs(g.speed)>10 and g.heat==0:g.wanted(1)

func deploy():
	var a=g.yaw
	var p=g.pos-forward(a)*rng.randf_range(47.,72.)
	if cops.size()>0:p+=forward(a).orthogonal()*rng.randf_range(-62,62)
	p=street(p)
	var c=spawn(p,atan2(g.pos.x-p.x,p.y-g.pos.y),3,Color.WHITE)
	c.police=true
	c.speed=13.
	cops.append(c)

static func street(p:Vector2)->Vector2:
	p=p.clamp(Vector2(-500,-500),Vector2(500,500))
	var grid=(p*.01).round()*100.
	if abs(grid.x-p.x)<abs(grid.y-p.y): p.x=grid.x
	else: p.y=grid.y
	return p

# Generate a shortest street route between the two nearest road segments.
static func route(start:Vector2,goal:Vector2):
	var a=street(start)
	var b=street(goal)
	var choices=[]
	if is_equal_approx(a.x,b.x) or is_equal_approx(a.y,b.y):return [start,a,b,goal]
	var vertical_a=is_equal_approx(a.x,round(a.x*.01)*100.)
	var vertical_b=is_equal_approx(b.x,round(b.x*.01)*100.)
	if vertical_a!=vertical_b:
		var corner=Vector2(a.x,b.y) if vertical_a else Vector2(b.x,a.y)
		return [start,a,corner,b,goal]
	if vertical_a:
		var z=roundf((a.y+b.y)*.005)*100.
		return [start,a,Vector2(a.x,z),Vector2(b.x,z),b,goal]
	var x=roundf((a.x+b.x)*.005)*100.
	return [start,a,Vector2(x,a.y),Vector2(x,b.y),b,goal]

func _pursue(c,dt,dist):
	var target=g.pos
	if dist>26:
		for waypoint in route(c.p,g.pos):
			if c.p.distance_to(waypoint)>9.:
				target=waypoint
				break
	var d=target-c.p
	var err=wrapf(atan2(d.x,-d.y)-c.a,-PI,PI)
	c.a+=clampf(err,-dt*3.21,dt*3.21)
	var desired=min(17.+g.heat*3.4+minf(10.,abs(g.speed)*.28),dist*1.5+7.)
	if abs(err)>.65: desired=7.
	c.speed=move_toward(c.speed,desired,dt*11.)
	var guess=c.p+forward(c.a)*c.speed*dt
	c.p=g.city.resolve(guess,1.42)
	if c.p.distance_to(guess)>.04:
		c.speed=3.
		c.a+=signf(err+.001)*dt*3.4
	c.node.rotation.y=-c.a
	c.node.update_car(c.speed,0.,false,g.t,dt)

func _traffic(c,dt):
	var d=forward(c.a).round()
	var dist_to_stop=fposmod(-c.p.dot(d)-15.,100.)
	var stop=(g.city.frame_phase==0 and d.x!=0) or (g.city.frame_phase==1 and d.x==0)
	if stop and dist_to_stop<16. and dist_to_stop>c.speed*c.speed/28.-.37:
		c.speed=minf(c.speed,sqrt(maxf(0.,dist_to_stop-.33)*14.))
	elif c.lock>0:
		c.speed=move_toward(c.speed,0.,dt*14.)
	else:
		c.speed=move_toward(c.speed,c.cruise,dt*4.)
	c.p+=d*c.speed*dt
	if abs(c.p.x)>505 and d.x!=0: c.p.x=-signf(c.p.x)*504.
	if abs(c.p.y)>505 and d.y!=0: c.p.y=-signf(c.p.y)*504.

func _contact(c,dist):
	if g.alt>1.52 or g.mode!="play":return
	if g.vehicle==null:
		if dist<1.95:
			if c.traffic: c.lock=1.4
			g.pos=g.city.resolve(c.p+c.p.direction_to(g.pos)*2.03,.43)
		return
	var v=forward(g.yaw)
	var d=forward(c.a)
	var normal=g.pos-c.p
	var reach=2.02+1.15*abs(v.dot(normal.normalized()))+1.15*abs(d.dot(normal.normalized()))
	if dist>reach:return
	normal=normal.normalized()
	var hit=(v*g.speed-d*c.speed).dot(-normal)
	g.pos=g.city.resolve(g.pos+normal*(reach-dist+.005),1.49)
	if c.traffic:c.lock=1.45
	if hit>1.:
		if hit>7. and g.impact<=0:
			g.crash(minf(19.,hit*.55))
			if hit>16 and not c.police: g.wanted(1)
		g.speed+=hit*normal.dot(v)*.62
		g.slide+=normal.dot(-v.orthogonal())*hit*.31
		if c.police:c.speed*=.38

func step(dt,t):
	g.city.signals_step(t)
	_walkers(dt,t)
	var nearest=INF
	for c in cars:
		if is_same(c,g.vehicle): continue
		var dist=g.pos.distance_to(c.p)
		if c.node.visible!=(dist<163):c.node.visible=dist<163
		c.lock=maxf(0.,c.lock-dt)
		c.stun=maxf(0.,c.stun-dt)
		if c.stun>0: c.speed=0.
		elif c.police:
			_pursue(c,dt,dist)
			nearest=minf(nearest,dist)
		elif c.traffic: _traffic(c,dt)
		if dist<163:
			c.node.position=v3(c.p,ground(c.p))
			if dist<5.: _contact(c,dist)
	if g.heat>0:
		_police(dt,nearest)
	pulse_t-=dt
	pulse_mesh.visible=pulse_t>0.
	for i in range(sparks.size()-1,-1,-1):
		var e=sparks[i]
		e.life-=dt
		e.node.position+=e.vel*dt
		e.vel.y-=13.*dt
		if e.life<0:
			e.node.queue_free()
			sparks.remove_at(i)

func _police(dt,nearest):
	if g.heat==0:return
	replenish-=dt
	if replenish<=0 and cops.size()<g.heat+1 and g.escape<.35:
		deploy()
		replenish=4.
	if nearest<5.6 and abs(g.speed)<3.8:
		g.capture+=dt/3.6
		if g.capture>=1.:
			g.fail("Busted")
			return
	else:g.capture=maxf(0.,g.capture-dt*.36)
	if nearest>48. and g.grace<=0.:
		g.escape+=dt*.151
		if g.escape>=1.:
			g.clear_heat()
			g.notify("Lost the patrol",2)
	else:g.escape=maxf(0.,g.escape-dt*.33)

func pulse():
	if player.has_method("pulse"):player.pulse()
	var d=forward(g.cam_angle)
	var target=null
	var dist=54.
	for c in cars:
		var v=c.p-g.pos
		if v.dot(d)>0 and absf(v.cross(d))<1.9+v.length()*.072 and v.length()<dist:
			target=c
			dist=v.length()
	var start=v3(g.pos-d.orthogonal()*.32,1.24+g.alt)
	var end=v3(g.pos+d*dist,1.3)
	if target!=null:
		end=v3(target.p,1.23)
		target.stun=9.
		target.speed=0.
		g.wanted(1)
		effect(end,Color("62edff"),13)
		g.notify("Vehicle disabled",1.3)
	pulse_mesh.position=(start+end)*.5
	pulse_mesh.look_at(end)
	pulse_mesh.scale.z=end.distance_to(start)
	pulse_t=.14
	g.sound.cue("pulse")

func effect(p:Vector3,col:Color,num:int):
	var mesh=BoxMesh.new()
	mesh.size=Vector3(.085,.095,.18)
	mesh.material=_flat(col)
	for i in num:
		var node=MeshInstance3D.new()
		node.mesh=mesh
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		node.position=p
		var vel=Vector3(rng.randf_range(-5.,5.),rng.randf_range(1.,5.),rng.randf_range(-5.,5.))
		node.look_at(p+vel)
		sparks.append({"node":node,"vel":vel,"life":rng.randf_range(.09,.39)})

func marks(dt):
	crackle-=dt
	if crackle>0:return
	crackle=.039
	var d=forward(g.yaw)
	for s in [-.78,.78]:
		var node=skids.pop_front()
		skids.append(node)
		var pos=g.pos-d*1.4+d.orthogonal()*s
		node.visible=true
		node.position=v3(pos,ground(pos)+.029)
		node.rotation.y=-g.yaw
		node.scale.z=abs(g.speed)*.063
