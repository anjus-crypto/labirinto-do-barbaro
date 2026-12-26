extends RefCounted
## Geometria dos golpes. O mesmo cálculo decide o acerto e desenha a marca no chão.
## forma.t: cone{raio,graus} | linha{comp,larg} | circ{raio} | anel{ri,re}


static func pega(forma: Dictionary, origem: Vector2, dir: Vector2, alvo: Vector2, raio_alvo: float) -> bool:
	var v := alvo - origem
	var d := v.length()
	match String(forma["t"]):
		"cone":
			if d > float(forma["raio"]) + raio_alvo:
				return false
			if d <= raio_alvo * 0.8:
				return true
			var folga := asin(clampf(raio_alvo / maxf(d, 0.01), 0.0, 1.0)) * 0.6
			return absf(dir.angle_to(v)) <= deg_to_rad(float(forma["graus"])) * 0.5 + folga
		"linha":
			var ao_longo := v.dot(dir)
			var lado := absf(v.dot(dir.orthogonal()))
			return ao_longo >= -raio_alvo and ao_longo <= float(forma["comp"]) + raio_alvo and lado <= float(forma["larg"]) * 0.5 + raio_alvo * 0.7
		"circ":
			return d <= float(forma["raio"]) + raio_alvo * 0.6
		"anel":
			return d >= float(forma["ri"]) - raio_alvo * 0.2 and d <= float(forma["re"]) + raio_alvo * 0.4
	return false


## Um pilar entre os dois pontos esconde o alvo.
static func coberto(a: Vector2, b: Vector2, pilares: Array) -> bool:
	for p in pilares:
		if not p["vivo"]:
			continue
		var perto := Geometry2D.get_closest_point_to_segment(p["pos"], a, b)
		if perto.distance_to(p["pos"]) < float(p["raio"]) * 0.9:
			return true
	return false
