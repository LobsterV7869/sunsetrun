shader_type sky;
void sky(){
    vec3 d = normalize(EYEDIR);
    vec3 s = normalize(vec3(-.345, .177, -.94));
    float l = max(0.,dot(s,d));
    float h = max(.0,d.y);
    vec3 col = mix(vec3(1.,.738,.566),vec3(.995,.631,.566),smoothstep(.0,.12,h));
    col = mix(col,vec3(.392,.736,.909),smoothstep(.088,.45,h));
    col = mix(col,vec3(.093,.406,.733),smoothstep(.38,.98,h));
    col += vec3(.162,.195,.07)*pow(l,6.) + vec3(.27,.29,.12)*pow(l,38.);
    float dist = length(d-s);
    col += vec3(.08,.09,.17)*exp(-max(0.,dist-.075)*21.);
    col = mix(col,vec3(1.,1.,.868),1.-smoothstep(.079,.082,dist));
    COLOR=col;
}
