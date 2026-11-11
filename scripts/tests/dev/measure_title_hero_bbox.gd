extends SceneTree

const PLATE := "res://assets/ui/title/title_bg.png"

func _init() -> void:
	_measure(Vector2i(1280, 720))
	_measure(Vector2i(1920, 1080))
	_measure(Vector2i(2520, 1080))
	quit(0)


func _measure(vp: Vector2i) -> void:
	var image := Image.load_from_file(ProjectSettings.globalize_path(PLATE))
	var plate := image.get_size()
	var scale := maxf(float(vp.x) / float(plate.x), float(vp.y) / float(plate.y))
	var sw := float(plate.x) * scale
	var sh := float(plate.y) * scale
	var ox := (sw - float(vp.x)) * 0.5
	var oy := (sh - float(vp.y)) * 0.5
	var minx := INF
	var miny := INF
	var maxx := -INF
	var maxy := -INF
	for py in image.get_height():
		for px in image.get_width():
			var c := image.get_pixel(px, py)
			if c.a < 0.5:
				continue
			var vx := float(px) * scale - ox
			var vy := float(py) * scale - oy
			if vx < 0.0 or vy < 0.0 or vx >= float(vp.x) or vy >= float(vp.y):
				continue
			if vy < float(vp.y) * 0.22:
				continue
			if vy > float(vp.y) * 0.86:
				continue
			if vx < float(vp.x) * 0.13 or vx > float(vp.x) * 0.63:
				continue
			var sat := maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))
			var mound := sat >= 0.09 and c.r > c.b and (c.g > c.r * 0.65 or c.r > c.g * 1.05)
			var sprout := c.g > c.r and c.g > c.b and sat >= 0.05
			if not mound and not sprout:
				continue
			minx = minf(minx, vx)
			miny = minf(miny, vy)
			maxx = maxf(maxx, vx)
			maxy = maxf(maxy, vy)
	print("HERO_%dx%d rect=%s,%s,%s,%s" % [vp.x, vp.y, minx, miny, maxx - minx, maxy - miny])
