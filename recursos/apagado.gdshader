shader_type canvas_item;
// Peça da nave "apagadinha": cor = 0 deixa cinza e meio transparente,
// cor = 1 mostra a peça com as cores de verdade. O HUD anima de 0 até 1
// quando a dupla encontra a peça (ela vai "colorindo").

uniform float cor : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 c = COLOR;
	float cinza = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 apagado = vec3(cinza) * 0.45 + vec3(0.22, 0.25, 0.34);
	COLOR = vec4(mix(apagado, c.rgb, cor), c.a * mix(0.75, 1.0, cor));
}
