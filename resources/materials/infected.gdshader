shader_type spatial;
void fragment() {
	vec3 dye = COLOR.rgb;
	ALBEDO = pow(dye, vec3(2.2));
	ROUGHNESS = .84;
	float ember = step(.68,dye.r)*step(dye.b,.11);
	EMISSION = ember*vec3(5.,.75,.06);
}
