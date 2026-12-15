extends CanvasLayer
## Escuridão do Labirinto e das noites da cidade.
##
## No escuro você quase não enxerga. Aos poucos os olhos se acostumam: abre-se
## um círculo ao seu redor onde dá para ver, mas sem cores, num tom azulado.
## Tochas e lanternas mostram tudo com cor, só que a luz forte desfaz a
## adaptação: ao sair dela, você fica cego de novo por um tempo.
## Monstros fora da sua visão aparecem só como olhos brilhando no escuro.

const MAX_LIGHTS := 24
# segundos para os olhos se acostumarem, por raça
const ADAPT_TIME := {"anao": 2.5, "fera": 3.5, "fada": 4.5, "draconico": 5.5, "barbaro": 7.0, "humano": 8.0}

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 view_size = vec2(1280.0, 720.0);
uniform vec2 eye_pos = vec2(640.0, 360.0);
uniform float vision = 60.0;
uniform float adapt = 0.0;
uniform float ambient = 0.0;
uniform float strength = 1.0;
uniform int light_count = 0;
uniform vec3 lights[24];
uniform vec3 night_tint = vec3(0.5, 0.66, 1.0);
uniform int wall_count = 0;
uniform vec2 occ_pos = vec2(640.0, 360.0);
uniform vec4 walls[80];

// O segmento do olho até o pixel atravessa alguma parede antes de chegar?
bool blocked(vec2 a, vec2 b) {
	vec2 d = b - a;
	vec2 inv = 1.0 / (d + vec2(step(abs(d.x), 0.0001) * 0.0001, step(abs(d.y), 0.0001) * 0.0001));
	for (int i = 0; i < 80; i++) {
		if (i >= wall_count) { break; }
		vec4 w = walls[i];
		if (b.x >= w.x && b.x <= w.z && b.y >= w.y && b.y <= w.w) { continue; }   // o pixel é a própria parede
		vec2 t1 = (w.xy - a) * inv;
		vec2 t2 = (w.zw - a) * inv;
		float tmin = max(min(t1.x, t2.x), min(t1.y, t2.y));
		float tmax = min(max(t1.x, t2.x), max(t1.y, t2.y));
		if (tmax >= max(tmin, 0.0) && tmin > 0.0 && tmin < 0.999) { return true; }
	}
	return false;
}

void fragment() {
	vec2 p = UV * view_size;
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 night = mix(vec3(lum), c, 0.18) * night_tint;
	bool hidden = wall_count > 0 && blocked(occ_pos, p);
	float L = 0.0;
	for (int i = 0; i < 24; i++) {
		if (i >= light_count) { break; }
		float d = distance(p, lights[i].xy);
		L = max(L, 1.0 - smoothstep(lights[i].z * 0.2, lights[i].z, d));
	}
	float V = 1.0 - smoothstep(vision * 0.4, vision, distance(p, eye_pos));
	float bright = mix(0.25, 0.85, adapt);
	if (hidden) { V = 0.0; L = 0.0; }
	vec3 res = mix(night * ambient, night * bright, V);
	vec3 warm = c * vec3(1.1, 0.92, 0.72) + vec3(0.09, 0.045, 0.0) * L;
	res = mix(res, warm, L);
	COLOR = vec4(mix(c, res, strength), 1.0);
}
"""

var main: Node
var rect: ColorRect
var mat: ShaderMaterial
var eyes: Node2D
var adapt := 0.0
var vision := 70.0
var strength := 0.0
var was_dark := false
var told_adapted := false
var lit_now := false


func build() -> void:
	layer = 1
	rect = ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	mat = ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	add_child(rect)
	eyes = Node2D.new()
	eyes.draw.connect(_draw_eyes)
	add_child(eyes)
	visible = false


## Quão escuro está aqui (0 = dia claro, 1 = breu). E quanto se vê ao longe.
func _darkness() -> Array:
	if main.mode == "labyrinth":
		return [1.0, 0.0]
	if main.mode == "city":
		var h: float = main.hour()
		var n := 0.0
		if h < 5.0 or h >= 20.5:
			n = 1.0
		elif h < 6.5:
			n = 1.0 - (h - 5.0) / 1.5
		elif h >= 19.0:
			n = (h - 19.0) / 1.5
		return [clampf(n, 0.0, 1.0), 0.16]
	return [0.0, 0.0]


func _process(delta: float) -> void:
	if main == null or not is_instance_valid(main.player):
		return
	var dk: Array = _darkness()
	var target_strength: float = dk[0]
	if not main.player.visible or main.state in ["title", "config", "race", "guide", "dead"]:
		target_strength = 0.0
	strength = move_toward(strength, target_strength, delta * 2.0)
	visible = strength > 0.01
	var dark := target_strength > 0.6
	if dark and not was_dark:
		adapt = 0.0
		told_adapted = false
		if main.mode == "labyrinth":
			main.float_text(main.player.global_position + Vector2(0, -90), "Escuro... seus olhos ainda não se acostumaram.", Color(0.7, 0.75, 0.95), 16)
	was_dark = dark
	if not visible:
		adapt = 0.0
		return

	var ct: Transform2D = main.get_viewport().get_canvas_transform()
	var vs: Vector2 = main.get_viewport().get_visible_rect().size
	var lights := PackedVector3Array()
	lit_now = false
	var pp: Vector2 = main.player.global_position
	for l in main.light_sources():
		var wp: Vector2 = l[0]
		var r: float = l[1]
		var strong: bool = l.size() < 3 or l[2]
		if strong and wp.distance_to(pp) < r * 0.45:
			lit_now = true
		var sp: Vector2 = ct * wp
		if sp.x < -r or sp.y < -r or sp.x > vs.x + r or sp.y > vs.y + r:
			continue
		if lights.size() < MAX_LIGHTS:
			lights.append(Vector3(sp.x, sp.y, r))
	while lights.size() < MAX_LIGHTS:
		lights.append(Vector3(-9999, -9999, 1))

	var t_adapt: float = ADAPT_TIME.get(main.player.base_race(), 8.0)
	if lit_now:
		adapt = move_toward(adapt, 0.0, delta / 1.5)     # a luz forte ofusca
		told_adapted = false
	else:
		adapt = move_toward(adapt, 1.0, delta / t_adapt)
	if adapt >= 0.98 and not told_adapted and main.state == "playing" and dark:
		told_adapted = true
		main.float_text(pp + Vector2(0, -90), "Seus olhos se acostumaram ao escuro.", Color(0.6, 0.75, 1.0), 15)
	var min_v := 70.0 if main.mode == "labyrinth" else 140.0
	var max_v := 300.0 if main.mode == "labyrinth" else 440.0
	vision = lerpf(min_v, max_v, adapt * adapt * (3.0 - 2.0 * adapt))

	# paredes que bloqueiam a visão (só no Labirinto), em coordenadas de tela
	var wl: Array = []
	if main.mode == "labyrinth":
		var eye_w: Vector2 = pp
		var cand: Array = []
		for r in main.pillars:
			var sr: Rect2 = Rect2(ct * r.position, r.size * ct.get_scale())
			if sr.end.x < 0 or sr.end.y < 0 or sr.position.x > vs.x or sr.position.y > vs.y:
				continue
			cand.append([r.get_center().distance_squared_to(eye_w), sr])
		cand.sort_custom(func(a, b): return a[0] < b[0])
		for i in mini(cand.size(), 80):
			var sr: Rect2 = cand[i][1].grow(-1.5)
			wl.append(Vector4(sr.position.x, sr.position.y, sr.end.x, sr.end.y))
	var wcount := wl.size()
	while wl.size() < 80:
		wl.append(Vector4(-9999, -9999, -9998, -9998))
	mat.set_shader_parameter("occ_pos", ct * pp)   # centro do corpo: nunca fica dentro de uma parede
	mat.set_shader_parameter("wall_count", wcount)
	mat.set_shader_parameter("walls", PackedVector4Array(wl))
	mat.set_shader_parameter("view_size", vs)
	mat.set_shader_parameter("eye_pos", ct * (pp + Vector2(0, -20)))
	mat.set_shader_parameter("vision", vision)
	mat.set_shader_parameter("adapt", adapt)
	mat.set_shader_parameter("ambient", dk[1])
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("light_count", lights.size())
	mat.set_shader_parameter("lights", lights)
	eyes.queue_redraw()


## Olhos brilhando: monstros que você ainda não consegue ver.
func _draw_eyes() -> void:
	if main.mode != "labyrinth" or strength < 0.5:
		return
	var ct: Transform2D = main.get_viewport().get_canvas_transform()
	var pp: Vector2 = main.player.global_position
	var t := Time.get_ticks_msec() * 0.001
	var lights: Array = main.light_sources()
	for e in main.get_tree().get_nodes_in_group("enemies"):
		if e.spawn_t > 0.0:
			continue
		if not main.line_clear(pp + Vector2(0, -20), e.global_position):
			continue   # atrás de uma parede, nem os olhos aparecem
		var d: float = e.global_position.distance_to(pp + Vector2(0, -20))
		if d < vision * 0.75:
			continue
		var in_light := false
		for l in lights:
			if e.global_position.distance_to(l[0]) < float(l[1]) * 0.6:
				in_light = true
				break
		if in_light:
			continue
		var h: float = 30.0
		match String(e.kind):
			"rastejante":
				h = 10.0
			"brutamontes":
				h = 78.0
			"guardiao":
				h = 130.0
			_:
				h = 62.0
		var face: Vector2 = (pp - e.global_position).normalized()
		if face.y < -0.5 and absf(face.x) < 0.5:
			continue   # de costas para você, os olhos não aparecem
		var base: Vector2 = ct * (e.global_position + Vector2(0, e.radius * 0.7 - h))
		var blink := 1.0 if fmod(t + float(e.get_instance_id() % 13), 4.0) > 0.15 else 0.0
		var a := (0.55 + 0.25 * sin(t * 3.0 + e.get_instance_id())) * blink
		var col := Color(1.0, 0.85, 0.3, a) if e.kind == "rastejante" else Color(1.0, 0.25, 0.15, a)
		var gap := 7.0 if e.kind == "guardiao" else 3.0
		eyes.draw_circle(base + Vector2(-gap, 0), 4.0, Color(col, a * 0.25))
		eyes.draw_circle(base + Vector2(gap, 0), 4.0, Color(col, a * 0.25))
		eyes.draw_rect(Rect2(base + Vector2(-gap - 1, -1), Vector2(2, 2)), col)
		eyes.draw_rect(Rect2(base + Vector2(gap - 1, -1), Vector2(2, 2)), col)
