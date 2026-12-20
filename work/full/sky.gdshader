shader_type sky;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform bool cloud_detail=false;
void sky(){
    vec3 d = normalize(EYEDIR);
    vec3 s = normalize(vec3(-.345, .177, -.94));
    float l = max(0.,dot(s,d));
    float h = max(.0,d.y);
    vec3 col = mix(vec3(1.,.738,.566),vec3(.995,.556,.529),smoothstep(.0,.12,h));
    col = mix(col,vec3(.295,.67,.881),smoothstep(.088,.45,h));
    col = mix(col,vec3(.093,.406,.733),smoothstep(.38,.98,h));
    col += vec3(.162,.195,.07)*pow(l,6.) + vec3(.27,.29,.12)*pow(l,38.);
    float dist = length(d-s);
    col += vec3(.08,.09,.17)*exp(-max(0.,dist-.075)*21.);
    col = mix(col,vec3(1.,1.,.868),1.-smoothstep(.079,.082,dist));
    vec2 uv=d.xz/max(.045,h+.04)*vec2(.009,.024);
    float f=textureLod(grain,uv,0.).r*.63+textureLod(grain,uv*2.12,0.).r*.37;
    if(cloud_detail){
        f=f*.81+.13*textureLod(grain,uv*4.4,0.).r+.06*textureLod(grain,uv*9.1,0.).r;
    }
    float cloud=smoothstep(.52,.78,f)*smoothstep(.055,.28,h)*(1.-smoothstep(.52,.86,h));
    vec3 tint=mix(vec3(.85,.52,.60),vec3(1.,.88,.74),smoothstep(.55,.78,f));
    col=mix(col,tint,cloud*.61*smoothstep(.085,.25,dist));
    COLOR=col;
}
