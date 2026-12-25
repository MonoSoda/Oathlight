// Boeen: gust.xy = Richtung, gust.z = wie weit die Front schon ist (Meter), gust.w = Staerke, 0 = windstill
global uniform vec4 gust;

float breeze(vec2 p) {
	float side = dot(p, vec2(-gust.y, gust.x));
	float back = gust.z - dot(p, gust.xy) + 5.0 * sin(side * 0.11) + 2.5 * sin(side * 0.29 + 1.7);
	return gust.w * smoothstep(0.0, 9.0, back) * smoothstep(38.0, 14.0, back);
}

// Verschiebung in den Raum des Modells, das gedreht und vergroessert sein kann
vec3 lean(mat4 model, float far) {
	vec3 w = vec3(gust.x, 0.0, gust.y) * far;
	return vec3(dot(model[0].xyz, w) / dot(model[0].xyz, model[0].xyz), 0.0, dot(model[2].xyz, w) / dot(model[2].xyz, model[2].xyz));
}
