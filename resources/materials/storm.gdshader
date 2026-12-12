shader_type sky;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.7, 289.1))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
		mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),f.x),f.y);
}

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y,0.);
	vec2 p = d.xz*vec2(2.,4.) / (h+.1);
	float clouds = cloud(p)*.56 + cloud(p*2.18)*.27 + cloud(p*5.2)*.13 + cloud(p*14.)*.04;
	float dist = length(d-normalize(vec3(.35,.71,.61)));
	float disc = 1.-smoothstep(.012,.014,dist);
	vec3 sky = mix(vec3(.022,.052,.068), vec3(.002,.006,.017),smoothstep(0.,.68,h));
	sky += vec3(.49,.74,.84)*(disc*2.1+.15*exp(-dist*10.));
	COLOR = mix(sky,vec3(.009,.018,.029),.86*smoothstep(.34,.76,clouds)*smoothstep(0.,.14,h));
}
