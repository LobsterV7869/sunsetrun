shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D grain: filter_linear_mipmap,repeat_enable;
varying vec2 pos;
void vertex() { pos=VERTEX.xz; }
void fragment(){
    float a=texture(grain,pos*.063).r-.5;
    float b=texture(grain,pos*.004).r-.5;
    vec2 road=abs(mod(pos+50.,100.)-50.);
    float r=min(road.x,road.y);
    float edge=smoothstep(8.,10.6,r);
    float tracks=abs(fract((r-.8)/4.5)-.5);
    float wear=smoothstep(.16,.22,tracks)*(1.-smoothstep(.26,.32,tracks));
    ALBEDO=vec3(.285,.294,.356)*(1.+a*.22+b*.115-.27*edge-.045*wear);
}
