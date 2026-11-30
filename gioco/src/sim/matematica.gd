class_name SimMat
extends RefCounted
## Le funzioni matematiche come le calcola V8 (il motore JavaScript di Node e di Chrome), bit per bit.
## Servono alla parità con strumenti/routine/motore.js: GDScript usa la libm del sistema (glibc), che per seno, coseno e
## arcotangente dà spesso un risultato diverso nell'ultima cifra; V8 usa invece fdlibm, che qui è riportata pari pari
## (src/base/ieee754.cc di V8). Math.hypot di V8 non è sqrt(a² + b²): normalizza sul più grande (vedi ipot).
## Le costanti di fdlibm sono costruite dai loro bit: GDScript non legge in modo esatto i letterali con 21 cifre.

static var _b: PackedByteArray = PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])


## Math.hypot(a, b) di V8.
static func ipot(a: float, b: float) -> float:
	a = absf(a)
	b = absf(b)
	var m := a if a > b else b
	if m == 0.0:
		return 0.0
	var p := a / m
	var q := b / m
	return sqrt(p * p + q * q) * m


## Math.round di JavaScript: la metà va verso +∞.
static func arrotonda(x: float) -> float:
	var f := floorf(x)
	return f + 1.0 if x - f >= 0.5 else f


## Number.prototype.toFixed (quanto basta per il registro: numeri di qualche migliaio al massimo).
static func fisso(x: float, cifre: int) -> String:
	var neg := x < 0.0
	var v := absf(x)
	var scala := pow(10.0, cifre)
	var n := floorf(v * scala)
	if v * scala - n >= 0.5:
		n += 1.0
	var s := "%d" % int(n)
	if cifre > 0:
		while s.length() <= cifre:
			s = "0" + s
		s = s.substr(0, s.length() - cifre) + "." + s.substr(s.length() - cifre)
	if neg and n != 0.0:
		s = "-" + s
	return s


## Un double dalle sue due parole a 32 bit (alta, bassa), come le scrive fdlibm nei commenti.
static func _w(alta: int, bassa: int) -> float:
	var b := PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
	b.encode_u32(4, alta)
	b.encode_u32(0, bassa)
	return b.decode_double(0)


static func _alta(x: float) -> int:
	_b.encode_double(0, x)
	var h := _b.decode_u32(4)
	return h - 0x100000000 if h >= 0x80000000 else h


static func _bassa(x: float) -> int:
	_b.encode_double(0, x)
	return _b.decode_u32(0)


# ---------------------------------------------------------------- costanti di fdlibm

const _NPIO2_HW: Array[int] = [
	0x3FF921FB, 0x400921FB, 0x4012D97C, 0x401921FB, 0x401F6A7A, 0x4022D97C,
	0x4025FDBB, 0x402921FB, 0x402C463A, 0x402F6A7A, 0x4031475C, 0x4032D97C,
	0x40346B9C, 0x4035FDBB, 0x40378FDB, 0x403921FB, 0x403AB41B, 0x403C463A,
	0x403DD85A, 0x403F6A7A, 0x40407E4C, 0x4041475C, 0x4042106C, 0x4042D97C,
	0x4043A28C, 0x40446B9C, 0x404534AC, 0x4045FDBB, 0x4046C6CB, 0x40478FDB,
	0x404858EB, 0x404921FB,
]
static var _INVPIO2: float = _w(0x3FE45F30, 0x6DC9C883)
static var _PIO2_1: float = _w(0x3FF921FB, 0x54400000)
static var _PIO2_1T: float = _w(0x3DD0B461, 0x1A626331)
static var _PIO2_2: float = _w(0x3DD0B461, 0x1A600000)
static var _PIO2_2T: float = _w(0x3BA3198A, 0x2E037073)
static var _PIO2_3: float = _w(0x3BA3198A, 0x2E000000)
static var _PIO2_3T: float = _w(0x397B839A, 0x252049C1)
static var _S1: float = _w(0xBFC55555, 0x55555549)
static var _S2: float = _w(0x3F811111, 0x1110F8A6)
static var _S3: float = _w(0xBF2A01A0, 0x19C161D5)
static var _S4: float = _w(0x3EC71DE3, 0x57B1FE7D)
static var _S5: float = _w(0xBE5AE5E6, 0x8A2B9CEB)
static var _S6: float = _w(0x3DE5D93A, 0x5ACFD57C)
static var _C1: float = _w(0x3FA55555, 0x5555554C)
static var _C2: float = _w(0xBF56C16C, 0x16C15177)
static var _C3: float = _w(0x3EFA01A0, 0x19CB1590)
static var _C4: float = _w(0xBE927E4F, 0x809C52AD)
static var _C5: float = _w(0x3E21EE9E, 0xBDB4B1C4)
static var _C6: float = _w(0xBDA8FAE9, 0xBE8838D4)
static var _ATANHI: Array[float] = [_w(0x3FDDAC67, 0x0561BB4F), _w(0x3FE921FB, 0x54442D18), _w(0x3FEF730B, 0xD281F69B), _w(0x3FF921FB, 0x54442D18)]
static var _ATANLO: Array[float] = [_w(0x3C7A2B7F, 0x222F65E2), _w(0x3C81A626, 0x33145C07), _w(0x3C700788, 0x7AF0CBBD), _w(0x3C91A626, 0x33145C07)]
static var _AT: Array[float] = [
	_w(0x3FD55555, 0x5555550D), _w(0xBFC99999, 0x9998EBC4), _w(0x3FC24924, 0x920083FF), _w(0xBFBC71C6, 0xFE231671),
	_w(0x3FB745CD, 0xC54C206E), _w(0xBFB3B0F2, 0xAF749A6D), _w(0x3FB10D66, 0xA0D03D51), _w(0xBFADDE2D, 0x52DEFD9A),
	_w(0x3FA97B4B, 0x24760DEB), _w(0xBFA2B444, 0x2C6A6C2F), _w(0x3F90AD3A, 0xE322DA11),
]
static var _PI_O_2: float = _w(0x3FF921FB, 0x54442D18)
static var _PI: float = _w(0x400921FB, 0x54442D18)
static var _PI_LO: float = _w(0x3CA1A626, 0x33145C07)


# ---------------------------------------------------------------- seno e coseno

## __ieee754_rem_pio2: riduce x in [-π/4, π/4]. Restituisce [n, y0, y1]; per |x| > 2^19·π/2 ripiega sulla libm (n = -999).
static func _rem_pio2(x: float) -> Array:
	var hx := _alta(x)
	var ix := hx & 0x7FFFFFFF
	if ix <= 0x3FE921FB:
		return [0, x, 0.0]
	var z: float
	var y0: float
	var y1: float
	if ix < 0x4002D97C:
		if hx > 0:
			z = x - _PIO2_1
			if ix != 0x3FF921FB:
				y0 = z - _PIO2_1T
				y1 = (z - y0) - _PIO2_1T
			else:
				z -= _PIO2_2
				y0 = z - _PIO2_2T
				y1 = (z - y0) - _PIO2_2T
			return [1, y0, y1]
		z = x + _PIO2_1
		if ix != 0x3FF921FB:
			y0 = z + _PIO2_1T
			y1 = (z - y0) + _PIO2_1T
		else:
			z += _PIO2_2
			y0 = z + _PIO2_2T
			y1 = (z - y0) + _PIO2_2T
		return [-1, y0, y1]
	if ix <= 0x413921FB:
		var t := absf(x)
		var n := int(t * _INVPIO2 + 0.5)
		var fn := float(n)
		var r := t - fn * _PIO2_1
		var w := fn * _PIO2_1T
		if n < 32 and ix != _NPIO2_HW[n - 1]:
			y0 = r - w
		else:
			var j := ix >> 20
			y0 = r - w
			var i := j - ((_alta(y0) >> 20) & 0x7FF)
			if i > 16:
				t = r
				w = fn * _PIO2_2
				r = t - w
				w = fn * _PIO2_2T - ((t - r) - w)
				y0 = r - w
				i = j - ((_alta(y0) >> 20) & 0x7FF)
				if i > 49:
					t = r
					w = fn * _PIO2_3
					r = t - w
					w = fn * _PIO2_3T - ((t - r) - w)
					y0 = r - w
		y1 = (r - y0) - w
		if hx < 0:
			return [-n, -y0, -y1]
		return [n, y0, y1]
	return [-999, x, 0.0]


static func _k_sin(x: float, y: float, iy: int) -> float:
	var ix := _alta(x) & 0x7FFFFFFF
	if ix < 0x3E400000 and int(x) == 0:
		return x
	var z := x * x
	var v := z * x
	var r := _S2 + z * (_S3 + z * (_S4 + z * (_S5 + z * _S6)))
	if iy == 0:
		return x + v * (_S1 + z * r)
	return x - ((z * (0.5 * y - v * r) - y) - v * _S1)


static func _k_cos(x: float, y: float) -> float:
	var ix := _alta(x) & 0x7FFFFFFF
	if ix < 0x3E400000 and int(x) == 0:
		return 1.0
	var z := x * x
	var r := z * (_C1 + z * (_C2 + z * (_C3 + z * (_C4 + z * (_C5 + z * _C6)))))
	if ix < 0x3FD33333:
		return 1.0 - (0.5 * z - (z * r - x * y))
	var qx: float
	if ix > 0x3FE90000:
		qx = 0.28125
	else:
		qx = _w(ix - 0x00200000, 0)
	var iz := 0.5 * z - qx
	var a := 1.0 - qx
	return a - (iz - (z * r - x * y))


## Math.sin di V8.
static func seno(x: float) -> float:
	var ix := _alta(x) & 0x7FFFFFFF
	if ix <= 0x3FE921FB:
		return _k_sin(x, 0.0, 0)
	if ix >= 0x7FF00000:
		return x - x
	var r := _rem_pio2(x)
	if r[0] == -999:
		return sin(x)
	match int(r[0]) & 3:
		0: return _k_sin(r[1], r[2], 1)
		1: return _k_cos(r[1], r[2])
		2: return -_k_sin(r[1], r[2], 1)
		_: return -_k_cos(r[1], r[2])


## Math.cos di V8.
static func coseno(x: float) -> float:
	var ix := _alta(x) & 0x7FFFFFFF
	if ix <= 0x3FE921FB:
		return _k_cos(x, 0.0)
	if ix >= 0x7FF00000:
		return x - x
	var r := _rem_pio2(x)
	if r[0] == -999:
		return cos(x)
	match int(r[0]) & 3:
		0: return _k_cos(r[1], r[2])
		1: return -_k_sin(r[1], r[2], 1)
		2: return -_k_cos(r[1], r[2])
		_: return _k_sin(r[1], r[2], 1)


# ---------------------------------------------------------------- arcotangente

static func atan_v8(x: float) -> float:
	var hx := _alta(x)
	var ix := hx & 0x7FFFFFFF
	var id: int
	if ix >= 0x44100000:
		return _ATANHI[3] + _ATANLO[3] if hx > 0 else -_ATANHI[3] - _ATANLO[3]
	if ix < 0x3FDC0000:
		if ix < 0x3E400000:
			return x
		id = -1
	else:
		x = absf(x)
		if ix < 0x3FF30000:
			if ix < 0x3FE60000:
				id = 0
				x = (2.0 * x - 1.0) / (2.0 + x)
			else:
				id = 1
				x = (x - 1.0) / (x + 1.0)
		else:
			if ix < 0x40038000:
				id = 2
				x = (x - 1.5) / (1.0 + 1.5 * x)
			else:
				id = 3
				x = -1.0 / x
	var z := x * x
	var w := z * z
	var s1 := z * (_AT[0] + w * (_AT[2] + w * (_AT[4] + w * (_AT[6] + w * (_AT[8] + w * _AT[10])))))
	var s2 := w * (_AT[1] + w * (_AT[3] + w * (_AT[5] + w * (_AT[7] + w * _AT[9]))))
	if id < 0:
		return x - x * (s1 + s2)
	z = _ATANHI[id] - ((x * (s1 + s2) - _ATANLO[id]) - x)
	return -z if hx < 0 else z


## Math.atan2(y, x) di V8.
static func atan2_v8(y: float, x: float) -> float:
	if is_nan(x) or is_nan(y):
		return x + y
	var hx := _alta(x)
	var lx := _bassa(x)
	var ix := hx & 0x7FFFFFFF
	var hy := _alta(y)
	var ly := _bassa(y)
	var iy := hy & 0x7FFFFFFF
	if ((hx - 0x3FF00000) | lx) == 0:
		return atan_v8(y)
	var m := (1 if hy < 0 else 0) | (2 if hx < 0 else 0)
	if (iy | ly) == 0:
		match m:
			0, 1: return y
			2: return _PI
			_: return -_PI
	if (ix | lx) == 0:
		return -_PI_O_2 if hy < 0 else _PI_O_2
	if is_inf(x) or is_inf(y):
		return atan2(y, x)
	var k := (iy - ix) >> 20
	var z: float
	if k > 60:
		z = _PI_O_2 + 0.5 * _PI_LO
		m &= 1
	elif hx < 0 and k < -60:
		z = 0.0
	else:
		z = atan_v8(absf(y / x))
	match m:
		0: return z
		1: return -z
		2: return _PI - (z - _PI_LO)
		_: return (z - _PI_LO) - _PI
