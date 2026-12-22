extends RefCounted
## A lit screen that steps through frames of a kit's picture sheet by itself.
## The map editor's copy comes from tools/build.py --sync.
static var shader:Shader

static func add(mesh:ArrayMesh,p:Array,texture:Texture2D):
	var o:Dictionary=p[12]
	if not shader:
		shader=Shader.new()
		shader.code="""shader_type spatial;
render_mode unshaded;
uniform sampler2D sheet:source_color,filter_linear_mipmap;
uniform vec2 cells=vec2(2.);
uniform float rate=1.;
void fragment(){
	float n=mod(floor(TIME*rate),cells.x*cells.y);
	vec2 cell=vec2(mod(n,cells.x),floor(n/cells.x));
	// Inset each cell so filtering cannot reach the next picture.
	vec2 uv=(cell+clamp(UV,vec2(.004),vec2(.996)))/cells;
	ALBEDO=textureLod(sheet,uv,0.).rgb*(.97+.03*sin(UV.y*420.));
}
"""
	var quad:=QuadMesh.new()
	quad.size=Vector2(p[5],p[6])
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(quad,0,Transform3D(Basis(Vector3.UP,deg_to_rad(p[8])),Vector3(p[2],p[3],p[4])))
	st.commit(mesh)
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("sheet",texture)
	mat.set_shader_parameter("cells",Vector2(o.cells[0],o.cells[1]))
	mat.set_shader_parameter("rate",o.get("rate",1.))
	mesh.surface_set_material(mesh.get_surface_count()-1,mat)
