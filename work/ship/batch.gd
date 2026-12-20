extends RefCounted

var verts := PackedVector3Array()
var norms := PackedVector3Array()
var colors := PackedColorArray()
var ids := PackedInt32Array()

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	var n=(c-a).cross(b-a).normalized()
	var i=verts.size()
	verts.append_array([a,b,c,d])
	norms.append_array([n,n,n,n])
	colors.append_array([col,col,col,col])
	ids.append_array([i,i+1,i+2,i,i+2,i+3])

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
	var n=(c-a).cross(b-a).normalized()
	var i=verts.size()
	verts.append_array([a,b,c])
	norms.append_array([n,n,n])
	colors.append_array([col,col,col])
	ids.append_array([i,i+1,i+2])

func panel(p:Vector3,w:float,h:float,col:Color):
	var a=Vector3(w,0,0)*.5
	var b=Vector3(0,0,h)*.5
	quad(p-a-b,p+a-b,p+a+b,p-a+b,col)

func box(p:Vector3,size:Vector3,col:Color,rot:=Basis.IDENTITY):
	var a=rot.x*size.x*.5
	var b=rot.z*size.z*.5
	var c=rot.y*size.y*.5
	quad(p+c-a-b,p+c+a-b,p+c+a+b,p+c-a+b,col)
	quad(p-c-a+b,p-c+a+b,p-c+a-b,p-c-a-b,col)
	quad(p+c-a-b,p+c-a+b,p-c-a+b,p-c-a-b,col)
	quad(p+c+a+b,p+c+a-b,p-c+a-b,p-c+a+b,col)
	quad(p+c-a+b,p+c+a+b,p-c+a+b,p-c-a+b,col)
	quad(p+c+a-b,p+c-a-b,p-c-a-b,p-c+a-b,col)

func beam(a:Vector3,b:Vector3,width:float,col:Color,depth:=0.):
	var dir=(b-a).normalized()
	var side=dir.cross(Vector3.UP if abs(dir.y)<.999 else Vector3.RIGHT).normalized()
	box((a+b)*.5,Vector3(width,(b-a).length(),depth if depth>0. else width),col,Basis(side,dir,side.cross(dir)))

func finish(parent:Node3D,material:Material, distance:=0.,shadow:=true)->MeshInstance3D:
	var mesh=ArrayMesh.new()
	var surface=[]
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX]=verts
	surface[Mesh.ARRAY_NORMAL]=norms
	surface[Mesh.ARRAY_COLOR]=colors
	surface[Mesh.ARRAY_INDEX]=ids
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	mesh.surface_set_material(0,material)
	var inst=MeshInstance3D.new()
	inst.mesh=mesh
	inst.visibility_range_end=distance
	if not shadow: inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	return inst
