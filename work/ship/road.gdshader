shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D grain: filter_linear_mipmap,repeat_enable;
uniform float detail=0.;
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
    vec3 dir=normalize((INV_VIEW_MATRIX*vec4(-VIEW,0.)).xyz);
    float sheen=pow(max(0.,dot(dir,normalize(vec3(-.345,-.177,-.94)))),36.);
    float pits=0.;
    if(detail>0.){
        pits=(texture(grain,pos*.28).r-.5)*.19;
        if(detail>1.5){
            float line=abs(fract((pos.x+pos.y+b*.31)/17.)-.5);
            pits-=.14*(1.-smoothstep(.0005,.0025,line))*(1.-smoothstep(12.,45.,length(VERTEX)));
        }
    }
    ALBEDO=vec3(.248,.26,.324)*(1.+a*.27+b*.135-.29*edge-.082*wear+pits);
    EMISSION=vec3(1.,.59,.32)*sheen*(.128+.084*b+.11*a)+vec3(.065,.068,.105)*pow(1.-abs(dir.y),5.);
}
