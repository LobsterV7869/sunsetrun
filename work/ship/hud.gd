extends Node2D
const INK=Color("101423")
const BLUE=Color("1e2938")
const PAPER=Color("fff8e5")
const SUN=Color("ffd052")
const CORAL=Color("ff614a")
const SEA=Color("55eadb")
const SMOKE=Color("bdcad5")
const SHADE=Color(.038,.056,.106,.89)
const MAP_RECT=Rect2(32,520,224,141)
const FULL_RECT=Rect2(81,72,576,576)
const PAINT_NAMES=["Tangerine","Lagoon","Mango","Pearl","Ultraviolet","Midnight","Flamingo","Lime"]
var g
var regular
var bold
var huge
var italic
var fade

func _ready():
	var font=FontFile.new()
	font.data=FileAccess.get_file_as_bytes("res://fonts/Rubik.ttf")
	var slant_font=FontFile.new()
	slant_font.data=FileAccess.get_file_as_bytes("res://fonts/RubikItalic.ttf")
	regular=_weight(font,510)
	bold=_weight(font,750)
	huge=_weight(slant_font,940)
	italic=_weight(slant_font,795)
	fade=GradientTexture2D.new()
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([0.,.19,.46,.68,1.])
	grad.colors=PackedColorArray([Color(.025,.04,.1,.95),Color(.032,.053,.117,.82),Color(.039,.052,.119,.28),Color(.04,.065,.116,0),Color(.04,.07,.105,0)])
	fade.gradient=grad
	fade.width=512
	fade.height=4

func _weight(f:FontFile,num:int):
	var v=FontVariation.new()
	v.base_font=f
	v.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):num}
	return v

func txt(s:String,x:float,y:float,sz:int,col:=PAPER,font=null,align:=0,shadow:=false):
	if font==null:font=regular
	var p=Vector2(x,y)
	if align!=0:
		var width=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
		p.x-=width*(.5 if align==1 else 1.)
	if shadow: draw_string_outline(font,p+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,5,Color(.025,.04,.08,.69))
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func slant(x,y,w,h,c,off:=9.):
	draw_colored_polygon([Vector2(x+off,y),Vector2(x+w,y),Vector2(x+w-off,y+h),Vector2(x,y+h)],c)

func chevron(x,y,s,c):
	draw_polyline([Vector2(x-s*.32,y-s*.6),Vector2(x+s*.28,y),Vector2(x-s*.32,y+s*.6)],c,3.3,true)

func _disk(x,y,r):
	for i in 18:
		var a=-r+i*r/9.
		var b=a+r/9.-clampf((i-6.)*.39,0.,r/10.)
		var u=sqrt(maxf(0.,r*r-a*a))
		var v=sqrt(maxf(0.,r*r-b*b))
		draw_colored_polygon([Vector2(x-u,y+a),Vector2(x+u,y+a),Vector2(x+v,y+b),Vector2(x-v,y+b)],SUN.lerp(CORAL,i/15.))

func logo():
	_disk(396,183,86.)
	for i in 3: slant(262-5*i,246+i*13,201-17*i,6,CORAL.lerp(SUN,.22*i),3.)
	txt("SUNSET",62,205,97,INK,huge)
	txt("SUNSET",58,198,97,PAPER,huge)
	txt("RUN",52,301,134,INK,huge)
	txt("RUN",48,293,134,SUN,huge)
	slant(70,95,32,5,CORAL,2.)
	txt("P A L M   C I T Y",112,103,15,PAPER,bold)

func _draw():
	if g.mode=="loading":
		rect(0,0,1280,720,INK)
		_disk(640,294,64)
		txt("SUNSET RUN",640,410,45,PAPER,huge,1)
		txt("Loading Palm City…",640,450,17,SMOKE,regular,1)
		bar(495,478,290,4,g.load_progress,SUN)
		return
	match g.mode:
		"play":play_ui()
		"settings","title","garage","pause":menu_ui()
		"map":large_map()
		"help":controls()
	if g.show_fps:txt("%d FPS   /   %s"%[Engine.get_frames_per_second(),g.QNAMES[g.quality_live]],640,23,13,PAPER,bold,1,true)

func button_rect(i):
	match g.mode:
		"title":return Rect2(64,348+54*i,314,47)
		"garage":return Rect2(64,230+74*i,417,62)
		"pause":return Rect2(64,182+57*i,357,48)
		_:return Rect2(64,194+63*i,438,53)

func menu_ui():
	draw_texture_rect(fade,Rect2(0,0,1280,720),false)
	var title=g.mode=="title"
	var garage=g.mode=="garage"
	var settings=g.mode=="settings"
	if title:logo()
	else:
		rect(0,0,1280,720,Color(.026,.039,.091,.15 if garage else .42))
		slant(69,66,32,5,CORAL,2.)
		txt("SUNSET RUN",114,74,16,PAPER,italic)
		txt("GARAGE" if garage else "SETTINGS" if settings else "PAUSED",62,151,70,PAPER,huge)
	if garage:
		txt("$%s"%g.cash,72,193,25,SEA,italic)
		txt("Engine level  %d / 3"%g.tuning,464,192,17,SMOKE,regular,2)
	for i in g.buttons().size():
		var label=g.buttons()[i]
		var r=button_rect(i)
		var here=i==g.menu
		var ink=INK if here else PAPER
		var x=r.position.x
		var y=r.get_center().y
		if here:
			slant(x,r.position.y,r.size.x,r.size.y,SUN)
			slant(x-9,r.position.y,13,r.size.y,CORAL)
		elif not title:slant(x,r.position.y,r.size.x,r.size.y,SHADE)
		txt(label,x+24,y+8,24 if title else 22,ink,italic if here else bold)
		if settings:
			var info=[g.QNAMES[g.quality],"On" if g.get_window().mode!=Window.MODE_WINDOWED else "Off","Off" if g.muted else "On","On" if g.show_fps else "Off","",""][i]
			txt(info,r.end.x-30,y+7,20,ink,bold,2)
			if i>3 and here:chevron(r.end.x-33,y,13,ink)
		elif garage:
			var info=[g.Streets.NAMES[g.car_pick],PAINT_NAMES[g.garage_row],"Max level" if g.tuning==3 else "$%s"%[500*(g.tuning+1)],""][i]
			txt(info,r.end.x-53,y+7,20,ink,bold,2)
			if i==1:draw_circle(Vector2(271,y),10,g.Streets.PAINTS[g.garage_row],true,-1,true)
			if i<2 or i==3 and here:chevron(r.end.x-28,y,11,ink)
		elif here:chevron(r.end.x-30,y,14,ink)
	if garage:
		for i in 8:
			draw_circle(Vector2(89+45*i,550),14,g.Streets.PAINTS[i],true,-1,true)
			if i==g.garage_row:draw_arc(Vector2(89+45*i,550),18,0,TAU,30,PAPER,2.5,true)
		var msg="Paint owned" if (g.owned & (1<<g.garage_row)) else "Unlock paint for $250"
		txt(g.toast if g.toast!="" else msg,71,609,19,SEA,bold)
	if title:
		txt("W / S    Navigate       ENTER    Select",69,671,15,SMOKE,bold)
		txt("OCEAN DRIVE",1224,669,17,PAPER,italic,2,true)
		slant(1235,656,11,13,SUN,4)
	else:
		txt("←  →    Change       ENTER    Select       ESC    Back" if garage or settings else "ENTER    Select       ESC    Resume",68,669,16,SMOKE,bold)

func controls():
	rect(0,0,1280,720,Color(.031,.044,.09,.945))
	txt("CONTROLS",76,121,61,PAPER,huge)
	var data=[["BEHIND THE WHEEL",["Drive / brake / steer","W A S D  or  arrows"],["Nitro","Shift"],["Handbrake / drift","Space"],["Look back","Hold C"],["Change view","V"],["Horn","H"],["Cycle radio","B"],["Garage / recover","G  /  R"]],["ON FOOT & GENERAL",["Enter / exit car","E  or  F"],["Move / sprint","W A S D  /  Shift"],["Jump","Space"],["Disable car with pulse","Click  or  Q"],["Look around","Mouse"],["City map","M"],["Pause / resume","Esc  or  P"],["Fullscreen / FPS","F11  /  F3"]]]
	for j in 2:
		var x=80+578*j
		txt(data[j][0],x,185,18,SUN,bold)
		for i in 8:
			var y=235+i*48
			rect(x,y+13,513,1,Color(.55,.63,.71,.28))
			txt(data[j][i+1][0],x,y,20,PAPER,regular)
			txt(data[j][i+1][1],x+500,y,20,SEA,bold,2)
	txt("ESC    Back",81,665,17,SMOKE,bold)

func _map_pos(p,anchor,ref,scale_factor):
	return anchor+(p-ref)*scale_factor

func _map_arrow(p,angle,sz,col):
	var dir=g.Streets.forward(angle)
	var w=dir.orthogonal()
	draw_colored_polygon([p+dir*sz,p-dir*sz*.7+w*sz*.69,p-dir*sz*.32,p-dir*sz*.7-w*sz*.69],col)

func _line_clip(r,a,b,col,width):
	if a.distance_to(b)<.02:return
	for axis in [0,1]:
		if (a[axis]<r.position[axis] and b[axis]<r.position[axis]) or (a[axis]>r.end[axis] and b[axis]>r.end[axis]):return
		if a[axis]<r.position[axis] or a[axis]>r.end[axis]:
			a=a.lerp(b,(clampf(a[axis],r.position[axis],r.end[axis])-a[axis])/(b[axis]-a[axis]))
		if b[axis]<r.position[axis] or b[axis]>r.end[axis]:
			b=b.lerp(a,(clampf(b[axis],r.position[axis],r.end[axis])-b[axis])/(a[axis]-b[axis]))
	draw_line(a,b,col,width,true)

func radar(full=false):
	var r=FULL_RECT if full else MAP_RECT
	var origin=Vector2.ZERO if full else g.pos
	var anchor=r.get_center()
	var s=.54 if full else .76
	var area=r.grow(-5)
	draw_rect(r.grow(4),INK)
	draw_rect(r,Color("204352"))
	var land=Rect2(_map_pos(Vector2(-528,-528),anchor,origin,s),Vector2.ONE*1056*s)
	var clip=r.intersection(land)
	draw_rect(clip,Color("303b4a"))
	var street_col=Color("647487")
	for i in range(-5,6):
		var offset=(Vector2.ONE*i*100.-origin)*s
		var w=10 if full else 13
		var a=Rect2(anchor.x+offset.x-w*.5,clip.position.y,w,clip.size.y)
		var b=Rect2(clip.position.x,anchor.y+offset.y-w*.5,clip.size.x,w)
		if clip.intersects(a):draw_rect(clip.intersection(a),street_col)
		if clip.intersects(b):draw_rect(clip.intersection(b),street_col)
	for key in g.City.PARKS:
		var park=Rect2(_map_pos(Vector2(key)*100+Vector2.ONE*12,anchor,origin,s),Vector2(76,76)*s)
		if r.intersects(park):draw_rect(park.intersection(r),Color("378378"))
	if full:
		for pair in [[Vector2(-418,-348),"COAST"],[Vector2(0,-435),"NORTH HILLS"],[Vector2(28,-150),"DOWNTOWN"],[Vector2(-185,150),"MIDTOWN"],[Vector2(211,368),"PORT AZURE"]]:
			txt(pair[1],anchor.x+pair[0].x*s,anchor.y+pair[0].y*s,12,PAPER,bold,1,true)
	for ramp in g.City.RAMPS:
		var j=_map_pos(ramp,anchor,origin,s)
		if area.has_point(j):
			draw_polyline([j+Vector2(-4,3),j-Vector2(0,3),j+Vector2(4,3)],SEA,2.3,true)
	for i in g.tokens:
		var p=_map_pos(g.CHIPS[i],anchor,origin,s)
		if area.has_point(p):
			draw_circle(p,4.5,INK)
			draw_circle(p,3.1,SUN,false,2.,true)
	var target=g.active_target()
	if target!=null:
		var path=g.Streets.route(g.pos,target)
		var a=_map_pos(path[0],anchor,origin,s)
		for j in range(1,path.size()):
			var b=_map_pos(path[j],anchor,origin,s)
			_line_clip(r,a,b,SUN,4.)
			a=b
		var goal=a.clamp(area.position,area.end)
		draw_circle(goal,7,INK)
		draw_circle(goal,5,SUN)
	for car in g.streets.cops:
		var p=_map_pos(car.p,anchor,origin,s)
		if area.has_point(p):draw_circle(p,4.1,CORAL if fmod(g.t,.5)<.25 else Color("55adff"))
	if g.vehicle==null:
		for car in g.streets.cars:
			var p=_map_pos(car.p,anchor,origin,s)
			if area.has_point(p) and not car.traffic and not car.police:
				draw_rect(Rect2(p-Vector2(2,2),Vector2(5,5)),PAPER)
	var you=_map_pos(g.pos,anchor,origin,s)
	_map_arrow(you,g.yaw,15,INK)
	_map_arrow(you,g.yaw,10,SEA)
	if not full:
		draw_circle(Vector2(r.end.x-16,r.position.y+17),11,INK)
		txt("N",r.end.x-16,r.position.y+21,12,PAPER,bold,1)

func large_map():
	rect(0,0,1280,720,Color(.027,.04,.078,.958))
	radar(true)
	txt("PALM CITY",714,145,65,PAPER,huge)
	txt(g.City.district(g.pos),718,187,25,SEA,bold)
	rect(718,215,435,2,Color(.5,.55,.68,.32))
	txt("JOB %02d  /  05"%(g.job+1) if g.job>=0 else "FREE RIDE",718,269,16,SUN,bold)
	txt(g.objective(),718,308,21,PAPER,bold)
	if g.active_target()!=null:txt("%d m away"%g.active_target().distance_to(g.pos),718,341,19,SMOKE)
	var data=["Your location","GPS route","Sun tokens    %d / %d"%[g.CHIPS.size()-g.tokens.size(),g.CHIPS.size()],"Stunt ramp","Patrol car"]
	for i in 5:
		var y=404+i*37
		var p=Vector2(732,y-6)
		if i==0:_map_arrow(p,0,10,SEA)
		if i==1:rect(723,y-8,18,4,SUN)
		if i==2:draw_circle(p,6,SUN,false,2.5,true)
		if i==3:draw_polyline([p+Vector2(-6,4),p-Vector2(0,4),p+Vector2(6,4)],SEA,3.,true)
		if i==4:draw_circle(p,6,CORAL)
		txt(data[i],762,y,18,PAPER)
	txt("Click a street to set a waypoint" if g.job<0 else "In free ride, click a street to set a waypoint",718,633,16,SMOKE)
	txt("ESC    Back",1224,63,16,PAPER,bold,2)

func bar(x,y,w,h,f,col):
	rect(x,y,w,h,Color("495268"))
	rect(x,y,w*clampf(f,0.,1.),h,col)

func diamond(p:Vector2,r,col):
	draw_colored_polygon([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r],col)

func destination_pin():
	var dest=g.active_target()
	if dest==null:return
	var dist=dest.distance_to(g.pos)
	var world=g.Streets.v3(dest,4.5)
	var loc=g.cam.unproject_position(world)
	if g.cam.is_position_behind(world):
		loc=Vector2(1236 if (dest-g.pos).dot(-g.Streets.forward(g.cam_angle).orthogonal())>0 else 44,342)
	loc=loc.clamp(Vector2(43,163),Vector2(1237,437))
	if dist<15:loc.y=262
	var xx=loc.x
	var yy=loc.y
	var title="%d m"%ceili(dist)
	if dist<16 and g.job==2 and g.stage==0 and g.vehicle!=null:title="E   Exit"
	if dist<16 and g.job==3 and g.stage==2 and g.heat>0:title="Evade"
	var width=bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+17
	rect(xx-width*.5,yy-48,width,23,SHADE)
	txt(title,xx,yy-31,15,PAPER,bold,1)
	diamond(loc,16,INK)
	diamond(loc,13,SUN)
	diamond(loc,5,INK)

func _wanted():
	if g.heat==0:return
	for i in 3:
		var center=Vector2(1144+i*37,99)
		var points=PackedVector2Array()
		for j in 10:points.append(center+Vector2.UP.rotated(j*PI/5.)*(16 if j%2==0 else 7.7))
		draw_colored_polygon(points,CORAL if i<g.heat else INK)
		draw_polyline(points,PAPER,1.45,true)
	var msg="ESCAPING" if g.escape>0 else "BUSTING" if g.capture>0 else "WANTED"
	txt(msg,1114,104,16,PAPER,bold,2,true)
	if g.escape>0 or g.capture>0:
		bar(1025,124,209,6,maxf(g.escape,g.capture),SEA if g.escape>0 else CORAL)

func play_ui():
	var driving=g.vehicle!=null
	var active=g.job>=0
	var title="%02d   /   %s"%[g.job+1,g.JOBS[g.job][0].to_upper()] if active else "FREE RIDE"
	var label=g.objective()
	var long_side=maxf(287.,regular.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+60.)
	slant(27,27,long_side,73,SHADE,11)
	slant(28,27,16,73,SUN,11)
	txt(title,57,56,18,SUN,italic)
	txt(label,54,83,18,PAPER)
	if active and g.countdown>0.:
		slant(28,102,124,34,CORAL if g.countdown<18 else SUN,5)
		txt("%02d:%02d"%[floori(g.countdown/60.),int(g.countdown)%60],88,127,22,INK,italic,1)
	slant(1080,26,174,47,SHADE)
	txt("$%s"%g.cash,1226,59,29,SEA,huge,2)
	_wanted()
	radar()
	rect(28,665,232,28,SHADE)
	txt(g.City.district(g.pos),40,685,17,PAPER,italic)
	txt("M   MAP",248,684,12,SMOKE,bold,2)
	destination_pin()
	if driving:
		slant(1021,565,234,125,SHADE,21)
		var km=roundi(abs(g.speed)*3.6)
		txt("%03d"%km,1166,632,64,PAPER,huge,2)
		txt("KM/H",1223,629,16,SMOKE,bold,2)
		txt("R" if g.speed<-.12 else "D",1222,604,17,SUN,italic,2)
		txt("N2O",1052,654,13,SEA,bold)
		bar(1093,645,122,7,g.nitro,SEA)
		txt("CAR",1048,676,13,PAPER,bold)
		bar(1089,667,122,7,g.vehicle.hp*.01,CORAL if g.vehicle.hp<36 else SUN)
		if g.sound.station()!="Off":txt("FM   /   "+g.sound.station(),1235,549,16,PAPER,italic,2,true)
	else:
		var p=Vector2(640,347)
		draw_circle(p,3,INK)
		draw_circle(p,2,PAPER)
		draw_arc(p,9,0,TAU,32,PAPER,1.5,true)
		var c=g.streets.closest(g.pos)
		if c!=null:
			slant(509,496,262,39,SHADE)
			txt("E    Enter "+g.Streets.NAMES[c.kind],640,523,19,PAPER,bold,1)
		slant(1047,623,197,64,SHADE)
		txt("EMP PULSE",1071,653,19,PAPER,italic)
		bar(1070,666,145,6,1.-g.pulse_cd/1.1,SEA)
	if g.intro>0.:
		var line="WASD  Drive     SHIFT  Boost     E  Exit     B  Radio     ESC  Menu" if driving else "SHIFT  Sprint     SPACE  Jump     CLICK  Pulse     E  Enter car"
		var length=bold.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+41
		slant(640-length*.5,644,length,40,SHADE)
		txt(line,640,670,15,PAPER,bold,1)
	if g.toast_t>0.:
		var w=maxf(216.,maxf(italic.get_string_size(g.toast,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x,regular.get_string_size(g.toast_reward,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)+50.)
		slant(640-w*.5,56,w,73 if g.toast_reward!="" else 49,SHADE)
		txt(g.toast,640,90,28,PAPER,italic,1)
		if g.toast_reward!="":txt(g.toast_reward,640,115,16,SUN,regular,1)
