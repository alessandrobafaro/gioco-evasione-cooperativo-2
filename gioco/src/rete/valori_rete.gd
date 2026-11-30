extends RefCounted
## Controlli su quello che arriva dalla rete (e su quello che i moduli chiedono di spedire): solo dati semplici, di
## dimensione limitata. Niente oggetti, Callable, NodePath, RID; niente numeri infiniti o NaN; niente annidamenti
## profondi. Si usa con preload, come gli altri script di questo modulo.

const MAX_PROFONDITA := 8
const MAX_TESTO := 4096             # caratteri di una stringa
const MAX_CHIAVE := 256             # caratteri di una chiave di Dictionary
const MAX_BYTE := 1 << 20           # byte di un PackedByteArray
## quanti valori in tutto (contando quelli dentro Array e Dictionary) per i vari usi
const LIMITE_STATO := 20000         # un valore di Rete.stato
const LIMITE_RICHIESTA := 2000      # argomenti di chiedi / annuncia
const LIMITE_GIOCATORE := 256       # lo stato_rete() di un Giocatore
const LIMITE_SERVER := 1000000      # quello che manda il server tutto insieme (benvenuto, anagrafe)
const MAX_NOME := 20


## true se `v` è fatto solo di tipi semplici e in tutto non supera `limite` valori.
static func semplice(v: Variant, limite: int = LIMITE_RICHIESTA) -> bool:
	var conto := [limite]
	return _controlla(v, 0, conto)


## Nome di un'azione o di un evento: StringName o String breve, non vuota.
static func nome_valido(n: Variant) -> bool:
	return (n is StringName or n is String) and not String(n).is_empty() and String(n).length() <= 128


## Chiave di Rete.stato: stringa non vuota e breve.
static func chiave_valida(k: Variant) -> bool:
	return k is String and not k.is_empty() and k.length() <= 200


## Nome di un giocatore come lo si mostra: senza caratteri di controllo, spazi in fila ridotti, al massimo MAX_NOME.
static func pulisci_nome(n: String) -> String:
	var s := ""
	for c in n:
		var u := c.unicode_at(0)
		if u < 32 or (u >= 127 and u < 160) or u == 0x2028 or u == 0x2029 or (u >= 0x200B and u <= 0x200F):
			continue
		if c == " " and s.ends_with(" "):
			continue
		s += c
	return s.strip_edges().substr(0, MAX_NOME).strip_edges()


## Uguali davvero: stesso tipo e stesso contenuto (1 e 1.0 sono diversi).
static func uguali(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) and a == b


## Una copia che chi la riceve può modificare senza toccare l'originale.
static func copia(v: Variant) -> Variant:
	if v is Array or v is Dictionary:
		return v.duplicate(true)
	return v


static func _controlla(v: Variant, profondita: int, conto: Array) -> bool:
	conto[0] -= 1
	if conto[0] < 0 or profondita > MAX_PROFONDITA:
		return false
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_VECTOR2I, TYPE_VECTOR3I, TYPE_VECTOR4I, TYPE_RECT2I:
			return true
		TYPE_FLOAT:
			return is_finite(v)
		TYPE_STRING, TYPE_STRING_NAME:
			return String(v).length() <= MAX_TESTO
		TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4, TYPE_QUATERNION, TYPE_RECT2, TYPE_TRANSFORM2D, TYPE_BASIS, \
		TYPE_TRANSFORM3D, TYPE_AABB, TYPE_PLANE:
			return v.is_finite()
		TYPE_COLOR:
			return is_finite(v.r) and is_finite(v.g) and is_finite(v.b) and is_finite(v.a)
		TYPE_PACKED_BYTE_ARRAY:
			return v.size() <= MAX_BYTE
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY:
			conto[0] -= v.size()
			return conto[0] >= 0
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			conto[0] -= v.size()
			if conto[0] < 0:
				return false
			for x in v:
				if not is_finite(x):
					return false
			return true
		TYPE_PACKED_STRING_ARRAY:
			conto[0] -= v.size()
			if conto[0] < 0:
				return false
			for x in v:
				if x.length() > MAX_TESTO:
					return false
			return true
		TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_VECTOR4_ARRAY, TYPE_PACKED_COLOR_ARRAY:
			conto[0] -= v.size()
			if conto[0] < 0:
				return false
			for x in v:
				if not _controlla(x, profondita + 1, [1]):
					return false
			return true
		TYPE_ARRAY:
			for x in v:
				if not _controlla(x, profondita + 1, conto):
					return false
			return true
		TYPE_DICTIONARY:
			for k in v:
				var tk := typeof(k)
				if tk == TYPE_STRING or tk == TYPE_STRING_NAME:
					if String(k).length() > MAX_CHIAVE:
						return false
				elif tk != TYPE_INT:
					return false
				if not _controlla(v[k], profondita + 1, conto):
					return false
			return true
	return false
