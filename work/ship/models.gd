extends RefCounted
## Local-space, faceted models. Geometry is cached across spawns and instances.
## All headings face -Z. Wheels, suspension and animated limbs have their own pivots.

const DARK := Color("121328")
const RUBBER := Color("181827")
const GRILL := Color("0a0b18")
const STEEL := Color("79869e")
const CHROME := Color("deeaf6")
const RED := Color("fe153e")
const GOLD := Color("ffbd34")
const SKY := Color("657597")
const GLASS := Color("15263f")
const WHITE := Color("f2f3ed")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const LETTERS := {
	"S":[7,4,7,1,7], "U":[5,5,5,5,7], "N":[5,7,7,7,5], "R":[6,5,6,5,5],
	"P":[7,5,7,4,4], "O":[7,5,5,5,7], "L":[4,4,4,4,7], "I":[7,2,2,2,7],
	"C":[7,4,4,4,7], "E":[7,4,6,4,7], "7":[7,1,2,2,2], "8":[7,5,7,5,7],
	"A":[2,5,7,5,5], "9":[7,5,7,1,7], "1":[2,6,2,2,7], "0":[7,5,5,5,7]
}
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _i := PackedInt32Array()
var _c := PackedColorArray()
var _paint := StandardMaterial3D.new()
var _lit := StandardMaterial3D.new()
var _cache := {}

func _init() -> void:
	for material in [_paint, _lit]:
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.67
	_lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func _bake(illuminated: bool = false) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _v
	data[Mesh.ARRAY_NORMAL] = _n
	data[Mesh.ARRAY_COLOR] = _c
	data[Mesh.ARRAY_INDEX] = _i
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	mesh.surface_set_material(0, _lit if illuminated else _paint)
	_v.clear()
	_n.clear()
	_c.clear()
	_i.clear()
	return mesh

func _part(parent: Node3D, mesh: ArrayMesh, point: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = point
	parent.add_child(part)
	return part

# The last vector identifies the outside of each polygon, even when mirrored.
func _q(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, face: Vector3, far_col: Color = Color.TRANSPARENT) -> void:
	var norm := (b - a).cross(d - a).normalized()
	var rev := norm.dot(face) > 0.0
	if not rev:
		norm = -norm
	var k := _v.size()
	_v.append_array(PackedVector3Array([a,b,c,d]))
	_n.append_array(PackedVector3Array([norm,norm,norm,norm]))
	var c2 := col if far_col.a == 0.0 else far_col
	_c.append_array(PackedColorArray([col,col,c2,c2]))
	if rev:
		_i.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))
	else:
		_i.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3]))

func _rect(p: Vector3, w: Vector3, h: Vector3, col: Color, face: Vector3) -> void:
	var a := p - (w+h)*0.5
	_q(a,a+w,a+w+h,a+h,col,face)

func _box(p: Vector3, size: Vector3, col: Color, basis: Basis = Basis.IDENTITY) -> void:
	var x := basis.x * size.x
	var y := basis.y * size.y
	var z := basis.z * size.z
	for s in [-1.0,1.0]:
		_rect(p+x*(s*0.5),z,y,col,x*s)
		_rect(p+y*(s*0.5),x,z,col,y*s)
		_rect(p+z*(s*0.5),x,y,col,z*s)

# Stamped lettering shares the same material as the surrounding bodywork.
func _stamp(word: String, center: Vector3, right: Vector3, up: Vector3, col: Color, face: Vector3) -> void:
	var origin := center - right * (2.0*word.length() - 1.0) + up*2
	for j in word.length():
		var mask: Array = LETTERS[word[j]]
		for row in 5:
			var start := -1
			for bit in 4:
				if bit < 3 and int(mask[row]) & (4 >> bit):
					if start == -1:
						start = bit
				elif start >= 0:
					var p := origin + right*(4*j+0.5*(start+bit-1)) - up*row
					_rect(p,right*(bit-start),up,col,face)
					start = -1

class Vehicle extends Node3D:
	var wheels: Array[Node3D] = []
	var brakes: Node3D
	var red: Node3D
	var blue: Node3D
	var body: Node3D
	var radius: float
	var spin := 0.0
	func update_car(speed_mps: float, steer: float, braking: bool, t: float, dt: float) -> void:
		if red:
			red.visible = fmod(t*3.3,1.0) < 0.5
			blue.visible = not red.visible
		if brakes:
			brakes.visible = braking
		if wheels.is_empty():
			return
		var ease := minf(dt*9.0,1.0)
		var weight := minf(absf(speed_mps)*0.065,1.0)
		body.rotation.z = lerpf(body.rotation.z, steer*weight*0.035, ease)
		body.rotation.x = lerpf(body.rotation.x, -weight*0.036 if braking else 0.0, ease)
		spin = fmod(spin - speed_mps*dt/radius,TAU)
		for wheel in wheels:
			wheel.rotation = Vector3(spin,-steer*0.43 if wheel.position.z < 0.0 else 0.0,0)

func car(kind: int, paint: Color, detailed: bool = true) -> Node3D:
	kind = clampi(kind,0,3)
	var node := Vehicle.new()
	var suv := kind == 2
	var cop := kind == 3
	var radius := 0.393 if suv else 0.346
	var axle := 1.43 if suv else 1.37
	var track := 0.906 if suv else 0.875
	node.radius = radius
	paint = Color("26293a") if cop else paint
	var key := "body%d%s%s" % [kind,paint.to_html(),detailed]
	if not _cache.has(key):
		_bodywork(kind,paint,detailed,radius,axle)
		_cabin(kind,paint,detailed)
		_trim(kind,paint,detailed)
		if not detailed:
			for s in [-1.0,1.0]:
				for z in [-axle,axle]:
					_wheel(s,radius,Vector3(track*s,radius,z),false)
		_cache[key] = _bake()
	node.body = _part(node,_cache[key])
	if detailed:
		for s in [-1.0,1.0]:
			var wkey := "wheel%s%s" % [s,suv]
			if not _cache.has(wkey):
				_wheel(s,radius,Vector3.ZERO,true)
				_cache[wkey] = _bake()
			for z in [-axle,axle]:
				node.wheels.append(_part(node,_cache[wkey],Vector3(track*s,radius,z)))
		var bkey := "brakes%d" % kind
		if not _cache.has(bkey):
			_tails(kind,true,true)
			_cache[bkey] = _bake(true)
		node.brakes = _part(node.body,_cache[bkey])
		node.brakes.visible = false
	if cop:
		if not _cache.has("red"):
			_box(Vector3(-0.32,1.638,0.12),Vector3(0.54,0.106,0.28),Color("ff1f38"))
			_box(Vector3(-0.32,1.638,0.12),Vector3(0.55,0.047,0.289),Color("ffc391"))
			_cache.red = _bake(true)
			_box(Vector3(0.32,1.638,0.12),Vector3(0.54,0.106,0.28),Color("1262ff"))
			_box(Vector3(0.32,1.638,0.12),Vector3(0.55,0.047,0.289),Color("9af9ff"))
			_cache.blue = _bake(true)
		node.red = _part(node.body,_cache.red)
		node.blue = _part(node.body,_cache.blue)
		node.blue.visible = false
	return node

# Longitudinal sections give the cars real wheel openings and a rising belt line.
func _bodywork(kind: int, paint: Color, detail: bool, radius: float, axle: float) -> void:
	var wedge := kind == 0
	var suv := kind == 2
	var cop := kind == 3
	var wide := 1.04 if suv else 1.0
	var height := 1.075 if suv else (0.862 if wedge else 0.95)
	var sill := 0.305 if suv else 0.195
	var arch := radius+0.054
	var recess := paint.darkened(0.19)
	var edge := paint.lightened(0.12)
	var rows := [[-2.32,wide-0.165,height-(0.277 if wedge else 0.113),sill+0.063],
			[-2.135,wide-0.037,height-(0.155 if wedge else 0.035),sill]]
	for a in [-axle,axle]:
		rows.append([a-arch-0.015,wide,height,sill])
		for j in 9:
			var angle := PI*j/8.0
			rows.append([a-cos(angle)*arch,wide,height,radius+sin(angle)*arch])
		rows.append([a+arch+0.015,wide,height,sill])
	rows.append([2.14,wide-0.019,height,sill])
	rows.append([2.30,wide-0.122,height-0.04,sill+0.02])
	for k in rows.size()-1:
		var lo: Array = rows[k]
		var hi: Array = rows[k+1]
		var a := Vector3(lo[1]-0.112,lo[2],lo[0])
		var b := Vector3(hi[1]-0.112,hi[2],hi[0])
		_q(Vector3(-a.x,a.y,a.z),a,b,Vector3(-b.x,b.y,b.z),paint,Y)
		var door: bool = cop and lo[0] > -1.0 and hi[0] < 1.0
		for s in [-1.0,1.0]:
			var side := Vector3(s,0,0)
			var ta := a * Vector3(s,1,1)
			var tb := b * Vector3(s,1,1)
			var ua := ta + Vector3(0.112*s,-0.077,0)
			var ub := tb + Vector3(0.112*s,-0.077,0)
			var da := Vector3(ua.x,lo[3],lo[0])
			var db := Vector3(ub.x,hi[3],hi[0])
			_q(ta,ua,ub,tb,WHITE if door else edge,side+Y)
			_q(ua,da,db,ub,WHITE if door else paint,side)
			_q(da,da-side*0.285,db-side*0.285,db,GRILL,-Y)
			if detail and (lo[3] >= radius or hi[3] >= radius):
				var lip := DARK if suv else recess
				_q(da+side*0.001,da+Vector3(0.011*s,0.028,0),db+Vector3(0.011*s,0.028,0),db+side*0.001,lip,side)
	for row in [rows[0],rows.back()]:
		var wz: float = row[1]
		var zc: float = row[0]
		var h: float = row[2]
		var low: float = row[3]
		var face := Z * signf(zc)
		_rect(Vector3(0,(low+h-0.077)*0.5,zc),X*wz*2,Y*(h-0.077-low),paint,face)
		_q(Vector3(-wz,h-0.077,zc),Vector3(wz,h-0.077,zc),Vector3(wz-0.112,h,zc),Vector3(-wz+0.112,h,zc),paint,face)
	_box(Vector3(0,sill+0.13,0),Vector3(1.466,0.32,4.50),RUBBER)
	for s in [-1.0,1.0]:
		var x: float = s*wide
		_box(Vector3(x,sill+0.028,0),Vector3(0.09,0.075,1.97),DARK if suv or cop else recess)
		if wedge:
			_q(Vector3(x*1.002,0.332,-0.63),Vector3(x*1.002,0.34,0.91),Vector3(x*1.002,0.707,0.86),Vector3(x*1.002,0.57,0.25),GRILL,X*s)
			for j in range(1,5):
				var t := j*0.185
				_q(Vector3(x*1.004,0.331+t*0.22,lerpf(-0.62,0.25,t)),Vector3(x*1.004,0.34+t*0.36,0.91),Vector3(x*1.004,0.36+t*0.36,0.91),Vector3(x*1.004,0.353+t*0.22,lerpf(-0.62,0.25,t)),paint,X*s)
		else:
			_rect(Vector3(x*1.004,sill+0.16,0),Z*1.94,Y*0.065,DARK,X*s)
			if cop:
				_stamp("POLICE",Vector3(x*1.006,0.618,0),-Z*(0.061*s),Y*0.052,DARK,X*s)
				_rect(Vector3(x*1.007,0.432,0),Z*1.87,Y*0.043,GOLD,X*s)
			if detail and kind != 1:
				_rect(Vector3(x*1.005,height-0.174,0.05),Z*0.015,Y*0.317,recess,X*s)
				_box(Vector3(x*1.01,height-0.15,0.70),Vector3(0.038,0.036,0.17),DARK)
		_box(Vector3(x*1.006,height-0.142,0.44 if wedge or kind == 1 else -0.132),Vector3(0.038,0.036,0.17),DARK)
		_box(Vector3(s*(wide-0.022),height+0.066,-0.777),Vector3(0.258,0.047,0.079),DARK)
		_box(Vector3(s*(wide+0.084),height+0.128,-0.775),Vector3(0.199,0.115,0.131),paint)
		if detail:
			_rect(Vector3(s*(wide+0.084),height+0.128,-0.708),X*0.163,Y*0.081,SKY,Z)

func _cabin(kind: int, paint: Color, detail: bool) -> void:
	var wedge := kind == 0
	var suv := kind == 2
	var cop := kind == 3
	var bottom := 1.069 if suv else (0.857 if wedge else 0.947)
	var roof := [1.235,1.395,1.787,1.50][kind] as float
	var front := [-1.265,-1.11,-1.17,-1.143][kind] as float
	var rear := [1.46,1.56,2.203,1.57][kind] as float
	var rf := [-0.287,-0.355,-0.653,-0.498][kind] as float
	var rr := [0.477,0.71,2.064,0.777][kind] as float
	var width := 0.926 if suv else 0.855
	var top := 0.835 if suv else 0.688
	var roof_paint := WHITE if cop else paint
	_box(Vector3(0,roof-0.008,(rf+rr)*0.5),Vector3(top*2+0.03,0.052,rr-rf+0.044),roof_paint)
	for s in [-1.0,1.0]:
		var a := Vector3(s*width,bottom,front)
		var b := Vector3(s*top,roof,rf)
		var c := Vector3(s*top,roof,rr)
		var d := Vector3(s*width,bottom,rear)
		_q(a,d,c,b,DARK,X*s)
		var offset := Vector3(s*0.002,0,0)
		var bl := a.lerp(d,0.037) + offset
		var br := d.lerp(a,0.125 if wedge else 0.059) + offset
		var tl := b.lerp(c,0.054) + offset
		var tr := c.lerp(b,0.123 if wedge else 0.073) + offset
		_q(bl.lerp(tl,0.047),br.lerp(tr,0.047),tr.lerp(br,0.057),tl.lerp(bl,0.057),GLASS,X*s,Color("495779"))
		_q(a+offset,a+offset*2+Z*0.094,b+offset*2+Z*0.056,b+offset,paint,X*s)
		_q(d+offset,d+offset*2-Z*(0.321 if wedge else 0.146),c+offset*2-Z*0.095,c+offset,paint,X*s)
		var post := 0.748 if wedge else (0.355 if suv else 0.495)
		_q(a.lerp(d,post)+2*offset,a.lerp(d,post)+2*offset+Z*0.075,b.lerp(c,post)+2*offset+Z*0.075,b.lerp(c,post)+2*offset,DARK,X*s)
		if suv:
			_rect(Vector3(s*0.887,(roof+bottom)*0.5,1.185),Z*0.09,Vector3(-s*0.09,0.715,0),DARK,X*s)
			_box(Vector3(s*0.71,roof+0.08,0.705),Vector3(0.074,0.098,2.35),DARK)
		# Canted windshield and rear glass with bright sky along the upper edge.
		var p := d if s>0 else a
		var q := c if s>0 else b
		var ma := Vector3(-p.x,p.y,p.z)
		var mb := Vector3(-q.x,q.y,q.z)
		var outward: Vector3 = Z*s
		_q(p,ma,mb,q,GLASS,outward,SKY)
		for mirror in [-1.0,1.0]:
			var f := Vector3(mirror,1,1)
			var inner: Vector3 = X*(s*mirror*0.064)
			var l := p*f + outward*0.003
			var h := q*f + outward*0.003
			_q(l,l-inner,h-inner,h,paint,outward)
		if detail:
			_q(p.lerp(q,0.86)+outward*0.004,ma.lerp(mb,0.86)+outward*0.004,mb+outward*0.004,q+outward*0.004,Color("36465f"),outward)
		if wedge and s > 0:
			for j in 7:
				var f := (j+0.21)/7.2
				var g := f+0.077
				var delta := Vector3(0,0.014,0.011)
				_q(p.lerp(q,f)+delta,ma.lerp(mb,f)+delta,ma.lerp(mb,g)+delta,q.lerp(p,1.0-g)+delta,RUBBER,outward)
	if cop:
		_box(Vector3(0,1.566,0.12),Vector3(1.237,0.073,0.303),DARK)
		_box(Vector3(-0.32,1.634,0.12),Vector3(0.53,0.098,0.27),Color("961628"))
		_box(Vector3(0.32,1.634,0.12),Vector3(0.53,0.098,0.27),Color("193fba"))
		_stamp("91",Vector3(0,1.522,-0.21),X*0.092,Z*-0.079,DARK,Y)
	if suv:
		for z in [-0.03,1.44]:
			_box(Vector3(0,roof+0.118,z),Vector3(1.565,0.069,0.08),STEEL)

func _tails(kind: int, detail: bool, lit: bool) -> void:
	var z := 2.342 if lit else 2.337
	var hue := Color("ff5029") if lit else Color("ff1545")
	for s in [-1.0,1.0]:
		match kind:
			0:
				var bands := 2 if detail else 1
				for j in bands:
					var y := 0.59+0.075*j if detail else 0.614
					var h := 0.049 if detail else 0.086
					_q(Vector3(0.21*s,y,z),Vector3(0.82*s,y,z),Vector3(0.846*s,y+h,z),Vector3(0.18*s,y+h,z),hue,Z)
					if detail:
						_rect(Vector3(0.523*s,y+h*0.7,z+0.001),X*0.605,Y*(h*0.28),Color("ffdfb4") if lit else Color("ff7968"),Z)
				if not lit:
					_rect(Vector3(0.757*s,0.544,z),X*0.161,Y*0.023,GOLD,Z)
			1:
				for x in [0.547,0.756]:
					_disc(Vector3(x*s,0.69,z),X,Y,0.088,0.0,hue,12)
					_disc(Vector3(x*s,0.69,z+0.001),X,Y,0.049,0.0,Color("ffc371") if lit else Color("6a1731"),12)
			2:
				_rect(Vector3(0.806*s,0.813,z),X*0.155,Y*0.328,hue,Z)
				_rect(Vector3(0.806*s,0.805,z+0.002),X*0.155,Y*0.042,WHITE,Z)
			3:
				_rect(Vector3(0.633*s,0.713,z),X*0.39,Y*0.145,hue,Z)
				_rect(Vector3(0.477*s,0.713,z+0.002),X*0.044,Y*0.145,WHITE,Z)
	if lit:
		_rect(Vector3(0,[1.02,0.955,1.12,0.955][kind],[2.282,2.29,2.205,2.29][kind]),X*0.352,Y*0.026,hue,Z)

func _trim(kind: int, paint: Color, detail: bool) -> void:
	var wedge := kind == 0
	var suv := kind == 2
	var cop := kind == 3
	var vent := paint.darkened(0.39)
	var f := -2.348
	var rear := 2.314
	var yplate := [0.394,0.61,0.729,0.55][kind] as float
	if wedge:
		# Splitter, hood vents, engine grille and swept rear wing.
		_box(Vector3(0,0.204,-2.217),Vector3(1.893,0.093,0.302),DARK)
		_box(Vector3(0,0.27,-2.206),Vector3(1.842,0.076,0.264),paint)
		_box(Vector3(0,0.371,-2.31),Vector3(1.631,0.146,0.07),GRILL)
		_box(Vector3(0,0.629,2.29),Vector3(1.762,0.248,0.085),GRILL)
		_box(Vector3(0,0.253,2.23),Vector3(1.826,0.124,0.208),DARK)
		_rect(Vector3(0,0.651,2.334),X*0.181,Y*0.014,CHROME,Z)
		_rect(Vector3(0,0.623,2.334),X*0.096,Y*0.013,CHROME,Z)
		_rect(Vector3(0,0.867,1.81),X*1.331,Z*0.607,GRILL,Y)
		for j in 7:
			_box(Vector3(0,0.881,1.564+0.082*j),Vector3(1.307,0.023,0.036),Color("33374d"))
		_box(Vector3(0,1.025,2.149),Vector3(1.99,0.064,0.235),paint,Basis(X,-0.062))
		_box(Vector3(0,0.995,2.239),Vector3(1.95,0.032,0.094),DARK)
		for s in [-1.0,1.0]:
			_box(Vector3(s*0.617,0.919,2.083),Vector3(0.053,0.20,0.122),DARK,Basis(X,0.51))
			_box(Vector3(s*0.99,1.023,2.14),Vector3(0.035,0.117,0.301),paint,Basis(X,-0.092))
			_box(Vector3(s*0.47,0.37,-2.34),Vector3(0.053,0.158,0.039),paint)
			_rect(Vector3(0.619*s,0.502,f),X*0.439,Y*0.096,DARK,-Z)
			_rect(Vector3(0.618*s,0.502,f-0.003),X*0.402,Y*0.061,WHITE,-Z)
			_rect(Vector3(0.745*s,0.355,f-0.004),X*0.111,Y*0.057,GOLD,-Z)
			var angle := Basis(X,-0.484)
			_box(Vector3(s*0.619,0.792,-1.968),Vector3(0.389,0.041,0.281),vent,angle)
			_box(Vector3(s*0.619,0.801,-1.968),Vector3(0.357,0.04,0.251),paint,angle)
			if detail:
				_rect(Vector3(0.316*s,0.864,-1.576),X*0.215,Z*0.335,GRILL,Y)
				for j in 4:
					_rect(Vector3(0.316*s,0.866,-1.69+0.073*j),X*0.214,Z*0.025,vent,Y)
				for x in [0.343,0.445]:
					_box(Vector3(x*s,0.207,2.239),Vector3(0.024,0.128,0.26),Color("333647"))
	else:
		var fy := 0.744 if suv else 0.68
		_box(Vector3(0,fy-0.036,-2.306),Vector3(1.713,0.319 if suv else 0.233,0.078),GRILL)
		_box(Vector3(0,fy-0.325,-2.223),Vector3(1.875,0.156,0.241),DARK if suv or cop else paint)
		_box(Vector3(0,fy-0.316,f),Vector3(1.12,0.086,0.027),GRILL)
		for j in range(-1,2):
			_rect(Vector3(0,fy-0.033+j*0.064,f-0.002),X*0.842,Y*0.026,STEEL,-Z)
		for s in [-1.0,1.0]:
			_rect(Vector3(0.641*s,fy-0.021,f),X*0.369,Y*0.131,WHITE,-Z)
			_rect(Vector3(0.79*s,fy-0.021,f-0.002),X*0.061,Y*0.131,GOLD,-Z)
			if cop:
				_box(Vector3(0.414*s,0.532,-2.396),Vector3(0.071,0.61,0.131),RUBBER)
				_rect(Vector3(0.26*s,fy-0.021,f-0.005),X*0.101,Y*0.063,RED if s>0 else Color.BLUE,-Z)
		if suv:
			_box(Vector3(0,0.395,2.225),Vector3(1.935,0.185,0.217),DARK)
			_box(Vector3(0,0.793,2.31),Vector3(1.491,0.13,0.042),STEEL)
			for s in [-1.0,1.0]:
				_box(Vector3(0.806*s,0.813,2.299),Vector3(0.216,0.403,0.068),DARK)
		else:
			_box(Vector3(0,0.679,2.29),Vector3(1.721,0.246,0.085),GRILL)
			_box(Vector3(0,0.307,2.22),Vector3(1.811,0.152,0.217),DARK if cop else vent)
			_box(Vector3(0,0.957,2.201),Vector3(1.705,0.065,0.166),paint)
			if cop:
				_stamp("POLICE",Vector3(0,0.961,1.89),X*0.065,-Z*0.086,WHITE,Y)
				_box(Vector3(0.592,1.251,1.927),Vector3(0.022,0.627,0.022),DARK,Basis(X,0.276))
	_tails(kind,detail,false)
	_box(Vector3(0,yplate,rear),Vector3(0.501,0.182,0.062),DARK)
	_rect(Vector3(0,yplate,2.348),X*0.473,Y*0.152,Color("ffeac4"),Z)
	if detail:
		_rect(Vector3(0,yplate+0.057,2.349),X*0.467,Y*0.021,Color("eb4041"),Z)
		_stamp("SUNRUN" if not cop else "P091",Vector3(0,yplate-0.011,2.351),X*0.017,Y*0.019,DARK,Z)
		for s in [-1.0,1.0]:
			for x in ([0.604,0.745] if wedge else [0.695]):
				var p := Vector3(x*s,0.332 if not suv else 0.358,2.342)
				_disc(p,X,Y,0.067,0.0,GRILL,10)
				_disc(p+Z*0.001,X,Y,0.067,0.05,STEEL,10)

func _disc(p: Vector3, right: Vector3, up: Vector3, radius: float, inner: float, col: Color, count: int) -> void:
	var dir := right.cross(up)
	var last := right
	for j in range(1,count+1):
		var a := TAU*j/count
		var v := right*cos(a) + up*sin(a)
		_q(p+last*radius,p+v*radius,p+v*inner,p+last*inner,col,dir)
		last = v

func _wheel(s: float, radius: float, p: Vector3, detail: bool) -> void:
	var count := 18 if detail else 10
	var side := X*s
	var rim := 0.7*radius
	var cap := p + side*0.145
	var last := Y
	for j in range(1,count+1):
		var a := TAU*j/count
		var v := Y*cos(a) + Z*sin(a)
		var q := p+v*radius
		var r := p+last*radius
		_q(r-side*0.14,r+side*0.119,q+side*0.119,q-side*0.14,RUBBER,v)
		_q(r+side*0.119,cap+last*(radius-0.024),cap+v*(radius-0.024),q+side*0.119,Color("2f2e3b"),v+side)
		last = v
	_disc(cap,Y,Z*s,radius-0.024,0.0,RUBBER,count)
	_disc(cap+side*0.002,Y,Z*s,rim,rim-0.022,STEEL,count)
	_disc(cap+side*0.004,Y,Z*s,rim*0.31,0.0,STEEL,count)
	if detail:
		_disc(cap+side*0.006,Y,Z*s,rim*0.206,0.0,DARK,count)
		_disc(cap+side*0.008,Y,Z*s,rim*0.09,0.0,GOLD,8)
	for j in 5:
		var a := TAU*j/5.0
		var spoke := Y*cos(a) + Z*sin(a)
		var perp := Y*sin(a) - Z*cos(a)
		var c := cap+side*0.005
		_q(c+spoke*0.059-perp*0.026,c+spoke*0.059+perp*0.031,c+spoke*rim+perp*0.017,c+spoke*rim-perp*0.027,CHROME if detail else STEEL,side)
		if detail:
			_q(c+spoke*0.075+perp*0.032,c+spoke*0.091+perp*0.042,c+spoke*rim+perp*0.07,c+spoke*rim+perp*0.05,STEEL,side)

# Character models use chamfered contours for a soft silhouette at low poly count.
func _ring(row: Array) -> PackedVector3Array:
	var y: float = row[0]
	var x: float = row[1]*0.5
	var d: float = row[2]*0.5
	var z: float = row[3]
	var cut := minf(x,d)*0.52
	return PackedVector3Array([Vector3(x-cut,y,z-d),Vector3(x,y,z-d+cut),
		Vector3(x,y,z+d-cut),Vector3(x-cut,y,z+d),Vector3(-x+cut,y,z+d),
		Vector3(-x,y,z+d-cut),Vector3(-x,y,z-d+cut),Vector3(-x+cut,y,z-d)])

func _loft(rows: Array, col: Color) -> void:
	var prev := _ring(rows[0])
	for j in rows.size():
		var current := prev if j == 0 else _ring(rows[j])
		if j > 0:
			for k in 8:
				var n := (k+1)%8
				var toward := Vector3(sin((k+1)*PI/4),0,-cos((k+1)*PI/4))
				_q(prev[k],prev[n],current[n],current[k],col,toward)
		if j == 0 or j == rows.size()-1:
			var face := Y if j > 0 else -Y
			for k in 3:
				_q(current[k],current[k+1],current[6-k],current[7-k],col,face)
		prev = current

class Walker extends Node3D:
	var upper: Node3D
	var arms: Array[Node3D] = []
	var legs: Array[Node3D] = []
	var knees: Array[Node3D] = []
	var elbows: Array[Node3D] = []
	var phase := 0.0
	var last := -1.0
	var intensity := 0.0
	var sprint := 0.0
	var charge := 0.0
	var flare: Node3D

	func pulse() -> void:
		charge = 0.43

	func update_person(speed_mps: float, t: float) -> void:
		var dt := clampf(t-last,0.0,0.15)
		last = t
		var speed := absf(speed_mps)
		var amount := minf(dt*14.0,1.0)
		intensity = lerpf(intensity,minf(speed/1.65,1.0),amount)
		sprint = lerpf(sprint,clampf((speed-2.1)/3.8,0.0,1.0),amount)
		phase = fmod(phase + dt*minf(13.1,3.5+2.35*speed),TAU)
		var active := intensity > 0.001
		var motion := sin(phase) if active else 0.0
		var swing := motion*intensity
		var stride := 0.396*intensity + 0.318*sprint
		var support := 0.865 + 0.074*sprint*motion*motion
		var aim := clampf(charge*5.1,0.0,1.0)
		charge = maxf(0.0,charge-dt)
		upper.rotation = Vector3(-0.19*sprint,lerpf(0.19*swing,0.105,aim),-0.041*swing)
		if flare:
			flare.visible = charge>0.18
		for n in 2:
			var sign_side := 1.0 if n == 0 else -1.0
			var drive := cos(phase)*sign_side if active else 0.0
			var hip := stride*motion*sign_side + 0.137*sprint
			var ankle := hip
			legs[n].rotation.x = hip
			arms[n].rotation.x = -swing*sign_side*(0.42+0.32*sprint) - 0.13 - 0.25*sprint
			arms[n].rotation.z = -sign_side*(0.048 + 0.066*sprint)
			if not knees.is_empty():
				var bend := -0.052*intensity - maxf(drive*0.89-motion*sign_side*0.70,0.0)*(intensity*0.414+sprint*0.91)
				knees[n].rotation.x = bend
				ankle += bend
				elbows[n].rotation.x = 0.227 + 0.22*intensity + 0.972*sprint + 0.125*drive*intensity
				legs[n].rotation.z = -sign_side*0.056*(1.0-intensity)
				if n == 1 and aim > 0.0:
					arms[n].rotation.x = lerpf(arms[n].rotation.x,1.071+0.19*sprint,aim)
					arms[n].rotation.z = lerpf(arms[n].rotation.z,0.19,aim)
					arms[n].rotation.y = aim*0.015
					elbows[n].rotation.x = lerpf(elbows[n].rotation.x,0.128,aim)
				else:
					arms[n].rotation.y = 0.0
			# Place the longest leg's heel or toe on the ground. During sprinting
			# the stride passes through a short airborne phase instead.
			var sole := maxf(0.082*sin(ankle),-0.198*sin(ankle))
			support = maxf(support,0.429*cos(hip)+0.496*cos(ankle)+sole)
		upper.position.y = support+0.005*sin(t*3.4)*(1.0-intensity)
		legs[0].position.y = support
		legs[1].position.y = support

func person(style: int) -> Node3D:
	var hero := style == 0
	var id := 0 if hero else 1 + posmod(style-1,12)
	var key := "person%d" % id
	var person_node := Walker.new()
	if not _cache.has(key):
		var skin := [Color("bf754e"),Color("f7bb8e"),Color("784634"),Color("df9560"),Color("facba7"),Color("915847")][id%6] as Color
		var coat := [Color("263255"),Color("f89039"),Color("328e90"),Color("bd355d"),Color("ddddd8"),Color("fab43e"),Color("4c5090"),Color("c2373a"),Color("4e6981"),Color("e87988"),Color("347d63"),Color("299ab9"),Color("76486b")][id] as Color
		var pants := [Color("242439"),Color("2c426b"),Color("3d3144"),Color("485579"),Color("384756")][id%5] as Color
		var hair := [Color("261929"),Color("46231f"),Color("201827"),Color("221724"),Color("d68c3d")][id%5] as Color
		_torso(id,skin,coat,pants,hair)
		var pieces := {"chest": _bake()}
		_arm(hero,skin,coat)
		pieces["arm"] = _bake()
		_leg(hero,pants)
		pieces["leg"] = _bake()
		if hero:
			_forearm(skin)
			pieces["forearm"] = _bake()
			_forearm(skin)
			_loft([[-0.289,0.154,0.15,0],[-0.133,0.188,0.184,0]],DARK)
			_box(Vector3(0.058,-0.231,-0.066),Vector3(0.108,0.173,0.092),STEEL)
			_box(Vector3(0.058,-0.29,-0.066),Vector3(0.114,0.081,0.104),GLASS)
			_box(Vector3(0.058,-0.302,-0.066),Vector3(0.118,0.033,0.109),Color("2cbbcc"))
			pieces["bracer"] = _bake()
			_box(Vector3(0.058,-0.307,-0.066),Vector3(0.133,0.061,0.126),Color("8effff"))
			_box(Vector3(0.058,-0.206,-0.066),Vector3(0.113,0.035,0.102),Color("63faff"))
			pieces["light"] = _bake(true)
			_shin(pants)
			pieces["shin"] = _bake()
		_cache[key] = pieces
	var parts: Dictionary = _cache[key]
	person_node.upper = Node3D.new()
	person_node.add_child(person_node.upper)
	_part(person_node.upper,parts.chest,-Y*0.925)
	for s in [-1.0,1.0]:
		var arm := _part(person_node.upper,parts.arm,Vector3(0.238*s,0.493,0.0))
		person_node.arms.append(arm)
		var leg := _part(person_node,parts.leg,Vector3(0.104*s,0.925,0.0))
		person_node.legs.append(leg)
		if hero:
			var elbow := _part(arm,parts.forearm if s<0 else parts.bracer,Vector3(0,-0.282,0))
			person_node.elbows.append(elbow)
			if s > 0:
				person_node.flare = _part(elbow,parts.light)
			person_node.knees.append(_part(leg,parts.shin,Vector3(0,-0.429,0)))
	if not hero:
		person_node.scale = Vector3.ONE*(0.924+(id%5)*0.025)
		person_node.phase = id*1.884
	person_node.update_person(0.0,0.0)
	return person_node

func _torso(style: int, skin: Color, coat: Color, pants: Color, hair: Color) -> void:
	var hero := style == 0
	var red := Color("ec4752")
	_loft([[0.878,0.333,0.17,0.008],[0.959,0.378,0.232,0.0],[1.059,0.32,0.199,0]],pants)
	_loft([[0.989,0.357,0.214,0.0],[1.086,0.396,0.259,0],[1.385,0.457,0.26,0],[1.467,0.414,0.217,0],[1.502,0.225,0.182,0]],coat)
	_loft([[1.448,0.146,0.136,0.002],[1.578,0.138,0.127,0.002]],skin.darkened(0.07))
	_loft([[1.515,0.122,0.139,-0.037],[1.582,0.185,0.212,-0.012],[1.694,0.202,0.233,-0.012],[1.773,0.173,0.191,-0.01]],skin)
	_loft([[1.675,0.212,0.243,-0.009],[1.747,0.237,0.247,-0.012],[1.798,0.181,0.189,-0.012]],hair)
	_box(Vector3(0,1.649,0.075),Vector3(0.142,0.134,0.065),hair)
	for s in [-1.0,1.0]:
		_box(Vector3(0.094*s,1.624,0.005),Vector3(0.032,0.055,0.049),skin)
		_rect(Vector3(0.038*s,1.637,-0.132),X*0.019,Y*0.011,hair,-Z)
		_rect(Vector3(0.04*s,1.659,-0.132),X*0.039,Y*0.009,hair,-Z)
	_rect(Vector3(0,1.554,-0.121),X*0.052,Y*0.005,skin.darkened(0.32),-Z)
	_box(Vector3(0,1.61,-0.126),Vector3(0.025,0.028,0.022),skin)
	if style%3 == 1:
		_loft([[1.441,0.245,0.097,0.083],[1.712,0.24,0.135,0.073]],hair)
		if style%2 == 0:
			_loft([[1.768,0.115,0.146,0.064],[1.848,0.137,0.118,0.056],[1.882,0.089,0.082,0.056]],hair)
	if style%4 == 0:
		var cap := DARK if hero else coat
		_loft([[1.69,0.248,0.266,-0.011],[1.749,0.246,0.263,-0.011],[1.799,0.198,0.201,-0.012],[1.822,0.105,0.138,-0.012]],cap)
		_box(Vector3(0,1.69,-0.175),Vector3(0.19,0.017,0.129),cap,Basis(X,-0.084))
		_rect(Vector3(0,1.725,0.124),X*0.071,Y*0.023,GOLD,Z)
	if hero:
		for s in [-1.0,1.0]:
			_box(Vector3(0.051*s,1.645,-0.135),Vector3(0.083,0.037,0.016),GLASS)
			_box(Vector3(0.091*s,1.65,-0.083),Vector3(0.012,0.015,0.109),DARK)
			_rect(Vector3(0.051*s,1.653,-0.145),X*0.071,Y*0.005,SKY,-Z)
		_box(Vector3(0,1.652,-0.135),Vector3(0.021,0.01,0.015),GOLD)
		_loft([[0.987,0.366,0.236,0],[1.052,0.395,0.259,0]],DARK)
		_loft([[1.003,0.378,0.246,0],[1.016,0.391,0.252,0]],red)
		_loft([[1.456,0.217,0.21,0],[1.531,0.231,0.218,0]],DARK)
		_loft([[1.503,0.234,0.219,0],[1.519,0.234,0.224,0]],red)
		_rect(Vector3(0,1.216,-0.133),X*0.015,Y*0.343,DARK,-Z)
		_rect(Vector3(0,1.216,-0.134),X*0.005,Y*0.343,STEEL,-Z)
		_rect(Vector3(0.094,1.32,-0.132),X*0.069,Y*0.049,WHITE,-Z)
		_stamp("7",Vector3(0.094,1.32,-0.133),-X*0.009,Y*0.008,red,-Z)
		# Stripe-by-stripe sunset and diagonal lightning bolt on the jacket back.
		for n in 11:
			var y := n*0.021 - 0.105
			var width := 2.0*sqrt(0.119*0.119-y*y)
			_rect(Vector3(0,1.25+y,0.132),X*width,Y*(0.010+n*0.001),red.lerp(GOLD,n*0.1),Z)
		for shade in [true,false]:
			var v := Vector3(-0.014,0,0.133) if shade else Vector3(0,0,0.135)
			var tint := DARK if shade else WHITE
			_q(v+Vector3(0.028,1.39,0),v+Vector3(0.104,1.39,0),v+Vector3(-0.007,1.232,0),v+Vector3(-0.088,1.232,0),tint,Z)
			_q(v+Vector3(-0.061,1.268,0),v+Vector3(0.082,1.268,0),v+Vector3(0.045,1.232,0),v+Vector3(-0.088,1.232,0),tint,Z)
			_q(v+Vector3(0.008,1.245,0),v+Vector3(0.056,1.245,0),v+Vector3(-0.075,1.108,0),v+Vector3(-0.081,1.108,0),tint,Z)

func _arm(hero: bool, skin: Color, coat: Color) -> void:
	if hero:
		_loft([[-0.327,0.132,0.145,0],[-0.112,0.171,0.178,0],[0.022,0.174,0.187,0],[0.061,0.112,0.135,0]],Color("ffe3b8"))
		for n in 2:
			_loft([[-0.175+n*0.04,0.174,0.185,0],[-0.145+n*0.04,0.175,0.188,0]],Color("e4474b") if n else DARK)
	else:
		_loft([[-0.199,0.137,0.16,0],[0.01,0.161,0.171,0],[0.05,0.089,0.123,0]],coat)
		_loft([[-0.57,0.079,0.088,-0.065],[-0.299,0.115,0.111,0.015],[-0.18,0.119,0.125,0]],skin)
		_box(Vector3(0,-0.604,-0.071),Vector3(0.085,0.124,0.108),skin)

func _forearm(skin: Color) -> void:
	_loft([[-0.234,0.122,0.129,0],[-0.096,0.154,0.161,0],[0.042,0.139,0.144,0]],Color("ffe3b8"))
	_loft([[-0.279,0.099,0.109,0],[-0.219,0.131,0.133,0]],DARK)
	_loft([[-0.259,0.121,0.127,0],[-0.244,0.126,0.13,0]],RED)
	_loft([[-0.399,0.071,0.072,-0.024],[-0.347,0.096,0.118,-0.012],[-0.268,0.088,0.108,0]],skin)
	_box(Vector3(0,-0.322,-0.063),Vector3(0.071,0.074,0.042),skin)

func _leg(hero: bool, pants: Color) -> void:
	if hero:
		_loft([[-0.463,0.159,0.171,0],[-0.152,0.198,0.221,0],[0.041,0.198,0.216,0]],pants)
		_box(Vector3(0,-0.255,0.001),Vector3(0.209,0.171,0.137),pants.lightened(0.06))
		_box(Vector3(0,-0.202,0.001),Vector3(0.214,0.051,0.14),pants.lightened(0.09))
	else:
		_loft([[-0.842,0.112,0.122,0],[-0.429,0.154,0.159,-0.019],[0.048,0.193,0.208,0]],pants)
		_box(Vector3(0,-0.866,-0.045),Vector3(0.134,0.118,0.257),WHITE)

func _shin(pants: Color) -> void:
	_loft([[-0.394,0.118,0.137,0],[-0.268,0.15,0.167,0],[-0.156,0.169,0.173,0],[0.034,0.161,0.176,0]],pants)
	_loft([[-0.39,0.131,0.149,0],[-0.325,0.144,0.162,0]],DARK)
	_loft([[-0.496,0.147,0.281,-0.058],[-0.458,0.155,0.29,-0.058]],WHITE)
	_loft([[-0.456,0.151,0.278,-0.056],[-0.407,0.151,0.264,-0.053],[-0.347,0.138,0.165,0]],Color("f6ebd1"))
	_rect(Vector3(0,-0.427,0.087),X*0.081,Y*0.043,RED,Z)
	for s in [-1.0,1.0]:
		_rect(Vector3(0.077*s,-0.429,-0.039),Z*0.139,Y*0.027,RED,X*s)
