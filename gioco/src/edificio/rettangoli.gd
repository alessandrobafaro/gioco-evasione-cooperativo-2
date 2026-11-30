extends RefCounted
## Rettangoli di pianta (Rect2 in metri, x verso est, y verso sud): sottrazioni per bucare solai e muri.


## rects meno buco: ogni rettangolo toccato dal buco si spezza in (al più) quattro pezzi.
static func sottrai(rects: Array, buco: Rect2) -> Array:
	var out: Array = []
	for r: Rect2 in rects:
		if not r.intersects(buco) or r.intersection(buco).get_area() < 1e-6:
			out.append(r)
			continue
		var i := r.intersection(buco)
		# fascia sopra e sotto il buco (per tutta la larghezza), poi i due lati
		if i.position.y > r.position.y + 1e-4:
			out.append(Rect2(r.position.x, r.position.y, r.size.x, i.position.y - r.position.y))
		if i.end.y < r.end.y - 1e-4:
			out.append(Rect2(r.position.x, i.end.y, r.size.x, r.end.y - i.end.y))
		if i.position.x > r.position.x + 1e-4:
			out.append(Rect2(r.position.x, i.position.y, i.position.x - r.position.x, i.size.y))
		if i.end.x < r.end.x - 1e-4:
			out.append(Rect2(i.end.x, i.position.y, r.end.x - i.end.x, i.size.y))
	return out


static func sottrai_tutti(rects: Array, buchi: Array) -> Array:
	var out := rects
	for b: Rect2 in buchi:
		out = sottrai(out, b)
	return out


## Rettangolo da [x, y, w, h].
static func da_array(a: Array) -> Rect2:
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))


## Rettangolo da due angoli qualsiasi.
static func da_angoli(x1: float, y1: float, x2: float, y2: float) -> Rect2:
	return Rect2(minf(x1, x2), minf(y1, y2), absf(x2 - x1), absf(y2 - y1))


## Il punto (x, y) sta dentro il rettangolo ristretto di `m` per lato?
static func contiene(r: Rect2, x: float, y: float, m: float = 0.0) -> bool:
	return x > r.position.x + m and x < r.end.x - m and y > r.position.y + m and y < r.end.y - m
