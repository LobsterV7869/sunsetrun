extends RefCounted

# The facade, retail, marquee and awning patterns share one mipmapped atlas.
# All shops, lettering and window reflections are drawn once at startup.
const GLYPHS = {
	"A":[14,17,17,31,17,17,17], "B":[30,17,17,30,17,17,30],
	"C":[15,16,16,16,16,16,15], "D":[30,17,17,17,17,17,30],
	"E":[31,16,16,30,16,16,31], "F":[31,16,16,30,16,16,16],
	"G":[15,16,16,23,17,17,15], "H":[17,17,17,31,17,17,17],
	"I":[31,4,4,4,4,4,31], "J":[7,2,2,2,2,18,12],
	"K":[17,18,20,24,20,18,17], "L":[16,16,16,16,16,16,31],
	"M":[17,27,21,21,17,17,17], "N":[17,25,25,21,19,19,17],
	"O":[14,17,17,17,17,17,14], "P":[30,17,17,30,16,16,16],
	"Q":[14,17,17,17,21,18,13], "R":[30,17,17,30,20,18,17],
	"S":[15,16,16,14,1,1,30], "T":[31,4,4,4,4,4,4],
	"U":[17,17,17,17,17,17,14], "V":[17,17,17,17,17,10,4],
	"W":[17,17,17,21,21,21,10], "X":[17,17,10,4,10,17,17],
	"Y":[17,17,10,4,4,4,4], "Z":[31,1,2,4,8,16,31],
	"0":[14,17,19,21,25,17,14], "1":[4,12,4,4,4,4,14],
	"2":[14,17,1,6,8,16,31], "3":[30,1,1,14,1,1,30],
	"4":[2,6,10,18,31,2,2], "5":[31,16,16,30,1,1,30],
	"6":[14,16,16,30,17,17,14], "7":[31,1,2,2,4,4,8],
	"8":[14,17,17,14,17,17,14], "9":[14,17,17,15,1,1,14],
	" ":[0,0,0,0,0,0,0],
}
const SHOPS = ["GELATO", "SURF CO", "ARCADE", "TACOS", "COFFEE", "DINER", "SUSHI", "PIZZA", "MARKET", "LUNA", "RECORDS", "KICKS"]
const MARQUEES = ["PALM", "RIVIERA", "THE PIER", "CORAL", "BAYSIDE", "AZUL", "MIRAGE", "CASA SOL", 
	"ALTA", "UNION", "AXIS", "VISTA", "MERCURY", "VAULT", "AERO", "NOVA", 
	"FREIGHT", "DOCK 09", "TRANSIT", "BOX CO", "MOTORS", "PACIFIC", "SHIPPING", "PORT 17",
	"HOTEL","CAFE","ROYAL","MOTEL","DINER","PARK","AUTO","OPEN"]
const INKS = [Color("99335d"), Color("0d6773"), Color("373056"), Color("c54432"), Color("573845"), Color("c9495b"), Color("16495b"), Color("aa302f"), Color("246863"), Color("614464"), Color("183149"), Color("334158")]
const PAPER = [Color("ffeed4"), Color("a2f8e2"), Color("ff7fb8"), Color("fff280"), Color("ffe6b5"), Color("fff5d3"), Color("f9daaa"), Color("fffeb3"), Color("ffcb83"), Color("fff6c6"), Color("83eddc"), Color("ffe380")]
const WINDOW_COLORS = [Color("4076a1"),Color("51597d"),Color("367886"),Color("87596f"),Color("36738b"),Color("976175"),Color("43777f"),Color("496696"),Color("695476"),Color("466779"),Color("58687b"),Color("466779")]
const PANELS = [Color("213e64"),Color("37344f"),Color("b5d7d8"),Color("56394f"),Color("fffbe8"),Color("fff6eb"),Color("f9faf6"),Color("fcf8f5"),Color("faf2eb"),Color("edac88"),Color("d1d5d7"),Color("dbdfd9")]
const PASTELS = [Color("ffddc3"), Color("e5f3ff"), Color("ffc5b8"),Color("c3f4ef"), Color("f9d7ee"), Color("fff2c7"), Color("b9e4f5"), Color("f8f4ef")]
const TRIMS = [Color("e85864"), Color("2ba69f"), Color("ef924b"), Color("3188a4"), Color("fc7ba8"), Color("da5a41"), Color("329184"), Color("596098")]
const EDGES = [Color("ffefcf"),Color("ffeedf"),Color("e6f3eb"),Color("fdedcd")]
const SIGN_METAL = Color("293749")
const INSET = Color("263849")
const DIR = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]
const RIGHT = [Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT, Vector3.BACK]
const WHITE_UV = Rect2(1804,1864,224,152)
var _img: Image
var _rng := RandomNumberGenerator.new()
var _material := StandardMaterial3D.new()

func _init():
	_rng.seed = 499021
	_img = Image.create(2048,2048,false,Image.FORMAT_RGB8)
	_img.fill(Color.WHITE)
	for tile in 12:
		for row in 7:
			for column in 8:
				_paint_window(tile,row,column)
	for tile in 16:
		_paint_shop(tile,256*(tile%8),1344+128*(tile>>3))
	for tile in 32:
		_paint_sign(tile,256*(tile%8),1600+64*(tile>>3))
	for tile in 3:
		_paint_lobby(tile,1024+256*tile,1856)
	for tile in 4:
		for stripe in 16:
			var c: Color = EDGES[tile%4] if stripe%2==0 else TRIMS[tile]
			var x:=256*tile+16*stripe
			_rect(x,1856,16,160,c)
			_rect(x,1980,16,4,c.darkened(.1))
			_rect(x,1984,16,20,c.darkened(.16))
			_rect(x,2004,16,8,c.darkened(.24))
	_img.generate_mipmaps()
	_material.albedo_texture = ImageTexture.create_from_image(_img)
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.roughness = 0.84
	_material.metallic_specular = 0.2
	_material.albedo_color = Color("e2e2eb")
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_img = null

func _rect(x:int,y:int,w:int,h:int,c:Color):
	_img.fill_rect(Rect2i(x,y,w,h),c)
	
func _word(name:String,x:int,y:int,sx:int,sy:int,spacing:int,color: Color,slant:bool=false):
	var width:=name.length()*(5*sx+spacing)-spacing
	var col:=x-(width>>1)
	for letter in name:
		var bits: Array=GLYPHS[letter]
		for i in 7:
			for k in 5:
				if bits[i]&(16>>k):
					_rect(col+k*sx+(3-i if slant else 0),y+i*sy,sx+1,sy,color)
		col+=5*sx+spacing

func _paint_window(tile:int,row:int,col:int):
	var x: int=(tile%4)*512+col*64
	var y: int=(tile>>2)*448+row*64
	var paint:Color=PANELS[tile]
	var glass:Color=WINDOW_COLORS[tile]
	var night:=_rng.randf()<.085
	_rect(x,y,64,64,paint)
	if tile==9:
		for j in 11:
			_rect(x,y+j*6,64,1,Color("dc987d"))
			for bx in 3:
				_rect(x+bx*20+4+(j%2)*9,y+j*6,1,6,Color("dc987d"))
	elif tile>=10:
		for j in 8:
			_rect(x+j*8,y,3,64,paint.darkened(.12))
			_rect(x+j*8,y,1,64,paint.lightened(.15))
		if tile==11:
			_rect(x,y,64,4,Color("939aa3"))
			return
	var mx:int=[2,4,0,2,10,9,5,10,10,10,2][tile]
	var my:int=[4,2,16,6,7,8,8,9,7,7,4][tile]
	var w:=64-2*mx
	var h:int=[54,58,36,52,41,37,48,35,44,42,30][tile]
	if tile>3:
		_rect(x+mx-2,y+my-2,w+4,h+5,paint.darkened(.28))
		_rect(x+mx-2,y+my+h,w+4,4,Color("f2f1e6"))
		_rect(x+mx-2,y+my+h+4,w+4,2,paint.darkened(.17))
	if tile==2:
		_rect(x,y+8,64,7,Color("92b5ba"))
	if tile==4 or tile==7:
		_rect(x,y+56,64,4,Color("81c9c2") if tile==4 else Color("e39581"))
		_rect(x,y+60,64,2,paint.darkened(.18))
	x+=mx
	y+=my
	var colshift: float=_rng.randf_range(0.0,.18)
	var pane:=glass.lightened(colshift+.10*(1-row/6.0))
	var frame:=glass.darkened(.53)
	var sky:=Color("ffd4ad") if tile in [1,3,5,8] else Color("cce8f6")
	if night:
		pane=Color("fcb17e").lightened(colshift)
		sky=Color("fffbbf")
	_rect(x,y,w,h,frame)
	_rect(x+2,y+2,w-4,h-4,pane.lerp(sky,.22))
	_rect(x+2,y+3,w-4,h*4>>3,pane)
	# A low skyline of stepped reflections, interrupted by the mullions.
	for i in 4:
		var hh:=_rng.randi_range(3,h*2>>3)
		var px: int=x+2+((w-4)*i>>2)
		_rect(px,y+h-2-hh,(w-4)>>2,hh,pane.darkened(_rng.randf_range(.08,.24)))
	if _rng.randf()<.38:
		for j in range(0,h-6,3):
			_rect(x+4+(j*(w-14))/(h-5),y+3+j,6,3,pane.lerp(sky,.28))
	if tile in [5,7,8,9] and _rng.randf()<.45:
		var drape:=_rng.randi_range(5,24)
		_rect(x+2,y+3,w-4,drape,Color("bebbaf"))
		for j in range(3,drape,4):
			_rect(x+2,y+j,w-4,1,Color("e2dec9"))
	if tile!=0 and tile!=3:
		_rect(x+(w>>1)-1,y,2,h,frame)
	if tile==1 or tile>=4:
		_rect(x,y+(h>>2),w,2,frame)
	if tile==6 or tile==8:
		_rect(x-3,y+h-15,w+6,2,INSET)
		for j in range(1,w,5):
			_rect(x+j,y+h-14,1,14,INSET)
		_rect(x-4,y+h-3,w+8,6,paint)
		_rect(x-4,y+h+3,w+8,3,paint.darkened(.25))

func _paint_shop(tile:int,x:int,y:int):
	if tile>=12:
		_rect(x,y,256,128,Color("d4c7b8"))
		_rect(x+15,y+7,226,121,INSET)
		var shutter: Color=[Color("959fa5"),Color("646b78"),Color("769799"),Color("ac6557")][tile-12]
		for i in 17:
			_rect(x+19,y+10+i*7,218,6,shutter)
			_rect(x+19,y+10+i*7,218,1,shutter.lightened(.19))
		_rect(x+30,y+24,85,46,INSET)
		_word("0"+str(tile-11),x+72,y+29,6,5,5,Color("ffd970"))
		for col in 2:
			for j in 6:
				_rect(x+7+234*col,y+68+j*10,8,10,Color("e8b649") if j%2==0 else Color("272e3a"))
		return
	var logo: Color=PAPER[tile]
	var trim: Color=INKS[tile]
	var glass: Color=Color("205066") if tile%2==0 else Color("473d59")
	_rect(x,y,256,128,trim)
	_rect(x+2,y+1,252,33,trim.lightened(.08))
	_rect(x+2,y+1,252,2,logo)
	_rect(x+2,y+33,252,2,logo)
	_word(SHOPS[tile],x+129,y+9,4,3,6,trim.darkened(.51),tile%3==0)
	_word(SHOPS[tile],x+127,y+7,4,3,6,logo,tile%3==0)
	_rect(x,y+36,256,92,INSET)
	for col in 3:
		var ox:=x+5+col*83
		_rect(ox,y+39,79,77,glass)
		_rect(ox,y+42,79,14,glass.lightened(.32))
		_rect(ox,y+56,79,2,INSET)
		_rect(ox+6,y+61,67,2,Color("ffc794"))
		if col!=1:
			_rect(ox,y+96,79,18,glass.darkened(.35))
			for j in 6:
				var h:=_rng.randi_range(5,23)
				_rect(ox+6+j*12,y+96-h,8,h,TRIMS[_rng.randi_range(0,7)].darkened(.15))
			_rect(ox,y+116,80,12,trim.lightened(.17))
			if (tile+col)%3==0:
				_rect(ox+6,y+68,23,21,logo)
				_rect(ox+8,y+70,19,14,trim)
				_rect(ox+10,y+73,15,3,logo)
				_rect(ox+13,y+79,9,2,logo)
			elif tile%2==1:
				for k in 3:
					_rect(ox+6,y+64+k*15,68,3,trim.lightened(.14))
		else:
			_rect(ox,y+65,79,56,glass.darkened(.27))
			_rect(ox+38,y+57,3,62,INSET)
			for j in 2:
				_rect(ox+32+j*13,y+90,2,15,Color("eedfcc"))
			_rect(ox+47,y+75,25,10,trim)
			_rect(ox+51,y+78,17,3,logo)
			_rect(ox+3,y+120,73,5,Color("8a9296"))
		if (tile+col)%4==0:
			for j in 35:
				_rect(ox+50-j,y+42+j*2,6,2,Color("86a9b4").lerp(glass,.56))
				_rect(ox+61-j,y+42+j*2,3,2,Color("86a9b4").lerp(glass,.54))
		_rect(ox,y+58,79,2,trim)

func _paint_lobby(tile:int,x:int,y:int):
	# An Art Deco lobby, a dark-glass atrium and apartment entry.
	var paint:Color=[Color("f6dfbf"),Color("253753"),Color("bb6b4e")][tile]
	var pane:Color=[Color("377786"),Color("425e80"),Color("2f3947")][tile]
	var accent:Color=[Color("dd6963"),Color("ebcb8b"),Color("ecdfc7")][tile]
	_rect(x,y,256,128,paint)
	_rect(x,y+112,256,16,paint.darkened(.32))
	for i in 2:
		var a:=x+9+i*174
		_rect(a-3,y+16,71,81,accent)
		_rect(a,y+19,65,75,INSET)
		for j in 2:
			_rect(a+3+j*31,y+22,28,68,pane)
			_rect(a+3+j*31,y+24,28,25,pane.lightened(.21))
			_rect(a+3+j*31,y+49,28,2,INSET)
			_rect(a+3+j*31,y+76,28,14,pane.darkened(.2))
		for j in 9:
			_rect(a+14+4*j,y+58-4*j,8,4,pane.lightened(.27))
	_rect(x+82,y+10,92,118,paint.darkened(.23))
	_rect(x+86,y+15,84,113,INSET)
	for i in 2:
		var a:=x+89+i*40
		_rect(a,y+44,38,81,accent)
		_rect(a+3,y+47,32,67,pane.darkened(.21))
		_rect(a+6,y+48,26,24,pane.lightened(.17))
		_rect(a+6,y+76,26,31,pane)
		_rect(a+(30 if i==0 else 6),y+83,2,18,accent)
	_word(["LOBBY","PLAZA","LOFTS"][tile],x+128,y+23,2,2,4,accent)
	for j in 2:
		_rect(x,y+2+j*4,256,2,accent)

func _paint_sign(tile:int,x:int,y:int):
	var ink:Color=INKS[(tile*5+1)%12]
	var paper:Color=PAPER[(tile*5+1)%12]
	_rect(x,y,256,64,ink)
	_rect(x+3,y+3,250,58,paper)
	_rect(x+5,y+5,246,54,ink)
	if tile<24:
		var scl:=5 if MARQUEES[tile].length()<8 else 4
		_word(MARQUEES[tile],x+130,y+17,scl,5,9,ink.darkened(.55),tile%2==0)
		_word(MARQUEES[tile],x+128,y+14,scl,5,9,paper,tile%2==0)
	else:
		# Vertical blades use the same atlas row, rotated 90 degrees in the UVs.
		for i in 29:
			_rect(x+14+i*8,y+7,3,3,paper)
			_rect(x+14+i*8,y+54,3,3,paper)
		var offset:int=128-(MARQUEES[tile].length()*23)+8
		for letter in MARQUEES[tile]:
			var bits:Array=GLYPHS[letter]
			for j in 7:
				for k in 5:
					if bits[j]&(16>>k):
						_rect(x+offset+5*j,y+43-7*k,5,7,paper)
			offset+=46

# Local +Z is the street frontage. A complete building has one body mesh and
# one short-range mesh for shop canopies, trim and projecting marquee blades.
var _v:=PackedVector3Array()
var _n:=PackedVector3Array()
var _c:=PackedColorArray()
var _uv:=PackedVector2Array()
var _ix:=PackedInt32Array()

func _panel(p:Vector3, r:Vector3, up:Vector3, tint:Color, uv:Rect2=WHITE_UV, turn:bool=false):
	var i:=_v.size()
	var a:=uv.position / 2048.0
	var b:=uv.end / 2048.0
	var norm:=r.cross(up).normalized()
	_v.append_array([p-r+up,p+r+up,p+r-up,p-r-up])
	_n.append_array([norm,norm,norm,norm])
	_c.append_array([tint,tint,tint,tint])
	if turn:
		_uv.append_array([Vector2(a.x,b.y),a,Vector2(b.x,a.y),b])
	else:
		_uv.append_array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)])
	_ix.append_array([i,i+1,i+2,i+2,i+3,i])

func _body(p:Vector3,w:float,h:float,d:float,tint:Color, bottom:bool=true):
	var a:=Vector3.RIGHT*(w*.5)
	var b:=Vector3.BACK*(d*.5)
	var c:=Vector3.UP*(h*.5)
	_panel(p+b,a,c,tint)
	_panel(p+a,-b,c,tint)
	_panel(p-b,-a,c,tint)
	_panel(p-a,b,c,tint)
	_panel(p+c,a,-b,tint)
	if bottom: _panel(p-c,a,b,tint.darkened(.15))

func _finish(parent:Node3D, pos:Vector2, facing:int, detail:bool):
	if _v.is_empty(): return
	var mesh:=ArrayMesh.new()
	var array:=[]
	array.resize(Mesh.ARRAY_MAX)
	array[Mesh.ARRAY_VERTEX]=_v
	array[Mesh.ARRAY_NORMAL]=_n
	array[Mesh.ARRAY_COLOR]=_c
	array[Mesh.ARRAY_TEX_UV]=_uv
	array[Mesh.ARRAY_INDEX]=_ix
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,array)
	mesh.surface_set_material(0,_material)
	var mi:=MeshInstance3D.new()
	mi.mesh=mesh
	mi.position=Vector3(pos.x,.16,pos.y)
	mi.rotation.y=facing*PI*.5
	if detail:
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end=108.0
		mi.visibility_range_end_margin=5.0
	parent.add_child(mi)
	_v.clear()
	_n.clear()
	_c.clear()
	_uv.clear()
	_ix.clear()

func _storefront(dist:int,style:int,side:int,n:int,count:int) -> int:
	if dist==3:
		return 12+(style+n+side)%4
	if n==(count>>1) and (side==0 or side==2):
		return 16+dist
	if dist==1 and (side==0 or side==2):
		return 21
	if side==2 or ((style+side+n)%5==0 and dist==2):
		return 12+(style+n)%4
	if (n+style+side)%4==1 or (dist==2 and (n+style+side)%2==1):
		return 20+dist
	return (style+n*5+side*4)%12

func _shop_floor(w:float,h:float,d:float,dist:int,style:int,local:Color):
	for j in 4:
		var normal:Vector3=DIR[j]
		var right:Vector3=RIGHT[j]
		var width:=w if j%2==0 else d
		var depth:=d if j%2==0 else w
		var count:=maxi(roundi(width/(9.7 if dist!=3 else 10.4)),2)
		var step:=width/count
		for n in count:
			var tile:=_storefront(dist,style,j,n,count)
			var p:=normal*(depth*.5)+right*(step*(n+.5)-width*.5)+Vector3.UP*(h*.5)
			var uv:=Rect2((tile%8)*256+1,1345+(tile>>3)*128,254,126)
			if tile>=20:
				var face:int=[7,1,9][tile-20]
				uv=Rect2((face%4)*512+1,(face>>2)*448+1,126,61)
			elif tile>=16:
				uv=Rect2(1025+(tile-16)*256,1857,254,126)
			_panel(p,right*(step*.5),Vector3.UP*(h*.5),Color.WHITE,uv)
	_panel(Vector3.UP*h,Vector3.RIGHT*(w*.5),Vector3.FORWARD*(d*.5),local.darkened(.2))

func _tier(x:float,z:float,w:float,d:float,base:float,h:float,tile:int,tint:Color,roof:Color):
	var mid:=Vector3(x,base,z)
	var rows:=maxi(1,roundi(h/(3.55 if tile<4 else 3.4)))
	var height:=h/rows
	var uw:=3.35 if tile<4 else 4.15
	for j in 4:
		var width:=w if j%2==0 else d
		var depth:=d if j%2==0 else w
		var right:Vector3=RIGHT[j]
		var outward:Vector3=DIR[j]
		var count:=maxi(1,roundi(width/uw))
		var step:=width/count
		for k in range(0,rows,7):
			var num:=mini(rows-k,7)
			var shade:Color=tint
			if tile<4:
				shade=tint.lerp(Color("a289a6"),.34*(1.-(k+num)/float(rows)))
			for n in range(0,count,8):
				var units:=mini(count-n,8)
				var start:=mid+outward*(depth*.5)+right*((n+units*.5)*step-width*.5)+Vector3.UP*((k+num*.5)*height)
				var uv:=Rect2((tile%4)*512+1,(tile>>2)*448+1,units*64-2,num*64-2)
				_panel(start,right*(step*units*.5),Vector3.UP*(height*num*.5),shade,uv)
	_panel(mid+Vector3.UP*h,Vector3.RIGHT*(w*.5),Vector3.FORWARD*(d*.5),roof)

func _marquee(x:float,y:float,z:float,w:float,h:float,tile:int):
	_body(Vector3(x,y,z+.13),w+.2,h+.2,.26,SIGN_METAL)
	_panel(Vector3(x,y,z+.293),Vector3.RIGHT*w*.5,Vector3.UP*h*.5,Color.WHITE,Rect2((tile%8)*256+1,1601+(tile>>3)*64,254,62))

func _blade(x:float,y:float,z:float,h:float,tile:int):
	var width:=minf(1.14,h*.24)
	var pos:=Vector3(x,y,z+width*.5+.04)
	_body(pos,.38,h+.12,width+.08,SIGN_METAL)
	var region:=Rect2((tile%8)*256+1,1601+(tile>>3)*64,254,62)
	for side in [-1.,1.]:
		_panel(pos+Vector3.RIGHT*(side*.207),Vector3.FORWARD*(width*side*.5),Vector3.UP*h*.5,Color.WHITE,region,true)
	_panel(pos+Vector3.BACK*(width*.5+.054),Vector3.RIGHT*.18,Vector3.UP*h*.5,PAPER[tile%12])

func _shops_detail(w:float,d:float,h:float,style:int,dist:int,paint:Color):
	for j in 4:
		var front:Vector3=DIR[j]
		var right:Vector3=RIGHT[j]
		var width:=w if j%2==0 else d
		var depth:=d if j%2==0 else w
		var count:=maxi(roundi(width/(9.7 if dist!=3 else 10.4)),2)
		var step:=width/count
		var offset:=front*(depth*.5)
		for k in count:
			var p:=offset+right*(step*(k+.5)-width*.5)
			var outer:=p-right*(step*.5)+front*.24
			_panel(outer+Vector3.UP*(h*.5),right*.25,Vector3.UP*(h*.5),paint)
			_panel(outer+Vector3.UP*(h*.5)-front*.125+right*.25,-front*.125,Vector3.UP*(h*.5),paint)
			_panel(outer+Vector3.UP*(h*.5)-front*.125-right*.25,front*.125,Vector3.UP*(h*.5),paint)
			var tile:=_storefront(dist,style,j,k,count)
			if tile<12 and (k+style+j)%3!=0:
				var style_x:int=(k*3+style+j)%4
				var top:=p+Vector3.UP*(h*.717)
				var bottom:=top+front*1.19-Vector3.UP*.46
				_panel((top+bottom)*.5,right*(step*.5-.31),(top-bottom)*.5,Color.WHITE,Rect2(style_x*256+1,1858,254,123))
				_panel(bottom-Vector3.UP*.122,right*(step*.5-.31),Vector3.UP*.125,Color.WHITE,Rect2(style_x*256+1,1983,254,26))
				_panel((top+bottom)*.5-Vector3.UP*.018,right*(step*.5-.31),(bottom-top)*.5,TRIMS[style_x].lightened(.18))
			elif tile>=16 and tile<20:
				var awning:=p+Vector3.UP*(h*.666)+front*.59
				_panel(awning,right*1.97,-front*.61,paint)
				_panel(awning-Vector3.UP*.13+front*.61,right*1.97,Vector3.UP*.14,TRIMS[style%8])
				_panel(awning-Vector3.UP*.26,right*1.97,front*.61,paint.darkened(.21))
			elif tile<12:
				_panel(p+Vector3.UP*(h*.73)+front*.31,right*(step*.5-.3),-front*.32,paint)
				_panel(p+Vector3.UP*(h*.73-.1)+front*.63,right*(step*.5-.3),Vector3.UP*.11,paint)

func _fire_escape(x:float,z:float,ground:float,h:float):
	var count:=maxi(roundi((h-.23)/3.4),1)
	var rise:=(h-.23)/count
	var metal:=Color("35404a")
	for j in count:
		var landing:=Vector3(x,ground+.23+j*rise+.48,z+.51)
		var rail:=landing+Vector3(0,.89,.52)
		_panel(landing,Vector3.RIGHT*2.3,Vector3.FORWARD*.51,metal)
		_panel(landing,Vector3.RIGHT*2.3,Vector3.BACK*.51,metal)
		_panel(landing+Vector3.BACK*.52,Vector3.RIGHT*2.3,Vector3.UP*.1,metal)
		_panel(rail,Vector3.RIGHT*2.3,Vector3.UP*.067,metal)
		for k in 6:
			_panel(rail+Vector3(k*.91-2.275,-.45,0),Vector3.RIGHT*.037,Vector3.UP*.44,metal)
		if j<count-1:
			var incline:=Vector3(1.62 if j%2==0 else -1.62,rise*.5,0)
			var center:=landing+Vector3(0,rise*.5,.54)
			var normal:=Vector3(incline.y,-incline.x,0).normalized()*.11
			_panel(center,normal,incline,metal)
			_panel(center+Vector3.UP*.81,normal*.4,incline,metal)

func build(parent:Node3D, center:Vector2, size:Vector2, height:float, facing:int, district:int, seed_num:int) -> void:
	_rng.seed=seed_num
	var w:=size.x if facing%2==0 else size.y
	var d:=size.y if facing%2==0 else size.x
	var style:=_rng.randi_range(0,119)
	var paint:Color=PASTELS[style%8]
	var trim:Color=TRIMS[(style+_rng.randi_range(0,3))%8]
	var edge:Color=EDGES[style%4]
	var roof:=Color("8a8284")
	var g:=minf(height*.54,4.18 if district!=3 else 4.95)
	var h:=height-g
	var side:=1.0 if _rng.randf()>.5 else -1.0
	var tile:=_rng.randi_range(4,7)
	_shop_floor(w,g,d,district,style,roof)
	_body(Vector3(0,g+.12,0),w+1.06,.29,d+1.06,edge)
	if district==0:
		# Ocean Drive. Stepped hotel crowns, contrasting sun ledges and fins.
		var offset:=w*(.23 if style%4!=0 else .14)*side
		_tier(0,0,w,d,g+.25,h-.25,tile,paint,roof)
		_body(Vector3(0,height+.12,0),w+1.31,.37,d+1.31,edge)
		_body(Vector3(0,height+.46,0),w+.44,.34,d+.44,trim)
		if h>7.5:
			_body(Vector3(0,g+.25+(h-.25)*.5,0),w+.64,.23,d+.64,edge)
		_body(Vector3(offset,height+1.05,0),w*.42,2.08,d*.65,paint,false)
		_body(Vector3(offset,height+2.28,0),w*.43,.41,d*.66,edge)
		if style%3!=0:
			_body(Vector3(offset,g+h*.5+1,d*.5-.9),3.12,h+1.53,2.48,paint)
			for wing in [-1.,0.,1.]:
				var extra:=3.0-absf(wing)*1.06
				_body(Vector3(offset+wing*.69,g+(h+extra)*.5+.25,d*.5+.4),.33,h+extra-.31,.41,trim)
		else:
			_body(Vector3(offset,height+.91,d*.4),w*.36,1.84,d*.2+.12,paint)
			_marquee(offset,height+.92,d*.5+.07,minf(8.3,w*.33),1.59,style%8)
	elif district==1:
		# Business core. Staggered podiums and lit stepped crowns.
		tile=style%4
		var inset:=_rng.randf_range(1.55,3.8)
		var x:=inset*.34*side
		var t:=w-inset*2.
		var deep:=d-inset*1.6
		var pod:=minf(h*.28,_rng.randf_range(7.,13.))
		_tier(0,0,w,d,g+.22,pod-.22,(tile+1)%4,Color.WHITE,roof)
		_body(Vector3(0,g+pod+.16,0),w+1.06,.47,d+1.06,edge)
		_tier(x,0,t,deep,g+pod+.24,h-pod-.24,tile,Color.WHITE,roof)
		var rail:Color=Color("536078") if style%3==0 else paint
		_body(Vector3(x,height+.36,0),t+.9,.78,deep+.9,rail)
		if style%3!=1 or style%2==0:
			_tier(x,0,t*.73,deep*.73,height+.68,3.74,(tile+3)%4,Color.WHITE,roof)
			_body(Vector3(x,height+4.55,0),t*.76,.38,deep*.76,rail)
		for i in [-1.,1.]:
			for j in [-1.,1.]:
				_body(Vector3(x+i*(t*.5-.29),g+pod+(h-pod)*.5+.39,j*(deep*.5-.28)),1.17,h-pod+.58,1.17,rail)
		if style%2==0:
			_body(Vector3(x,height+5.,0),t*.35,1.9,deep*.38,SIGN_METAL)
			_body(Vector3(x,height+9.5,0),.44,8.75,.44,edge)
			_body(Vector3(x,height+14.,0),.58,.74,.58,trim)
		else:
			_tier(x+side*t*.33,0,t*.32,deep*1.06,g+pod+.19,h-pod+4.61,(tile+1)%4,Color.WHITE,roof)
		_marquee(0,g+pod-1.67,d*.5+.05,minf(12.5,w*.54),2.45,8+style%8)
	elif district==2:
		tile=8 if style%3==0 else 9 if style%3==1 else 6
		_tier(0,0,w,d,g+.23,h-.23,tile,paint,roof)
		_body(Vector3(0,height+.22,0),w+.84,.55,d+.84,edge)
		_body(Vector3(0,height+.62,0),w+.12,.37,d+.12,paint)
		_body(Vector3(-w*.24*side,height+1.61,-d*.14),w*.28,2.44,d*.49,Color("ac9286"),false)
		_body(Vector3(-w*.24*side,height+2.89,-d*.14),w*.3,.27,d*.52,edge)
		if style%2==1:
			_body(Vector3(w*.18*side,height+1.24,d*.23),w*.23,.98,d*.16,SIGN_METAL,false)
			_body(Vector3(w*.18*side,height+1.78,d*.23),w*.24,.24,d*.18,Color("a8a790"))
		if h>11.:
			_body(Vector3(0,g+h*.49,0),w+.69,.32,d+.69,edge)
	else:
		# Harbor depots. Numbered roll-up doors and clerestory roof monitors.
		trim=[Color("a63832"),Color("2c6375"),Color("e0873e"),Color("495795")][style%4]
		_tier(0,0,w,d,g+.22,h-.22,10 if h>3. else 11,paint,roof)
		_body(Vector3(0,height+.05,0),w+1.48,.49,d+1.48,trim)
		_tier(0,0,w*.5,d*.88,height+.19,1.85,10,paint,roof)
		_body(Vector3(0,height+2.12,0),w*.54,.33,d*.9,INSET)
		_marquee(w*.13*side,height-.51,d*.5+.73,minf(11.,w*.61),2.12,16+style%8)
	_finish(parent,center,facing,false)
	_shops_detail(w,d,g,style,district,edge)
	_body(Vector3(0,g+.38,0),w+.68,.21,d+.68,trim)
	if district==0:
		var blade_h:=minf(5.65,height-3.7)
		_blade(-side*(w*.5-1.32),3.63+blade_h*.5,d*.5+.02,blade_h,24+style%5)
		if style%3!=0:
			_marquee(-side*w*.138,height-1.65,d*.5+.03,minf(w*.289,9.8),1.65,style%8)
		_body(Vector3(0,height-.29,0),w+.77,.19,d+.77,trim)
		_body(Vector3(0,height-.64,0),w+.53,.09,d+.53,trim)
	elif district==1:
		_blade(-side*w*.39,6.73,d*.5+.02,5.83,29 if style%2 else 25)
	elif district==2:
		if style%3==1:
			_fire_escape(-side*w*.22,d*.5,g,h)
		if style%3!=0:
			_blade(side*(w*.5-1.22),6.14,d*.5+.02,4.52,24+style%8)
		_body(Vector3(0,height-.29,0),w+.65,.23,d+.65,trim)
	else:
		for i in [-1.,1.]:
			for j in [-1.,1.]:
				_body(Vector3(i*(w*.5-.26),height*.5,j*(d*.5-.25)),.92,height,.93,trim)
	_finish(parent,center,facing,true)
