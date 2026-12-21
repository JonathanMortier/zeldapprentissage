// La mer et les rivières : un dégradé bleu qui ondule, avec des reflets qui scintillent.
// Calculé par la carte graphique : ne coûte presque rien au processeur du téléphone.
shader_type canvas_item;

uniform vec4 deep : source_color = vec4(0.16, 0.47, 0.74, 1.0);
uniform vec4 shallow : source_color = vec4(0.29, 0.66, 0.86, 1.0);
uniform vec4 glint : source_color = vec4(0.88, 0.97, 1.0, 1.0);

varying vec2 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec2 p = world;
	float swell = sin(p.x * 0.011 + TIME * 0.6) * sin(p.y * 0.017 - TIME * 0.45);
	swell += 0.5 * sin((p.x + p.y * 2.0) * 0.006 + TIME * 0.3);
	vec4 color = mix(deep, shallow, clamp(0.45 + swell * 0.25, 0.0, 1.0));
	// Petites vagues : des traits clairs, en diagonale comme la vue isométrique.
	float lines = sin((p.y * 2.0 + p.x) * 0.045 + sin(p.x * 0.013 + TIME) * 2.0 + TIME * 1.2);
	float wave = smoothstep(0.93, 0.99, lines) * (0.55 + 0.45 * sin(p.x * 0.03 - TIME * 1.7));
	color = mix(color, glint, wave * 0.55);
	COLOR = color;
}
