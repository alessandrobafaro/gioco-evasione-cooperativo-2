# Personaggi · il costruttore del corpo condiviso da M1 (detenuti), M2 (agente) e M3 (personaggi non giocanti).
# Non è un asset: il nome non comincia con lettera+numero, così genera.py non lo prende per un oggetto dell'elenco.
#
# Figurine-giocattolo: testa grande e tonda (alta 1,05–1,15 volte la larghezza, guance e cupola piene) appoggiata
# sulle spalle quasi senza collo, corpo a fagiolo o a pera (più largo alla pancia e ai fianchi che alle spalle), braccia
# corte e grosse con le mani a manopola (pollice staccato), gambe corte e tozze, scarpe grandi e tonde. La testa ha la
# stessa misura su corpi di altezze diverse, così i bassi hanno la testa più grande (Azzurro 1,45 m: 41 %). Faccia molto
# espressiva: occhi grandi col bianco e la pupilla piccola, palpebre e sopracciglia spesse che danno il carattere, naso
# tondo e grosso, bocca piccola. Gli abiti sono gusci sopra il corpo, con orli, colletti, bottoni e tasche in rilievo un
# po' esagerati: niente texture. Capelli, barbe e berretti seguono il cranio (Testa.calotta); i rasati sono dipinti.
#
# Ogni personaggio è UNA mesh (le parti fuse con C.unisci, più materiali), pronta per l'auto-rig di Mixamo:
#   - T-pose: braccia orizzontali e staccate dal corpo, palmi in giù, pollice in avanti; gambe un po' divaricate;
#   - origine a terra fra i piedi, sotto le caviglie; guarda verso -Y; la sua destra è verso -X;
#   - altezza = cima del cranio (capelli e cappello aggiungono qualche centimetro); di solito fra 1,45 e 1,80 m;
#   - occhi mai sotto 1,16 m (sopra un bancone da 0,90);
#   - braccia: dalla spalla alla punta della mano 0,52 m, con gomito e polso; inguine a 0,34–0,40 m, col ginocchio;
#   - ingombri: busto senza braccia ≤ 0,56 m, testa con capelli e orecchie ≤ 0,56 m (visiere e cappello da cuoco
#     qualche centimetro in più), profondità ≤ 0,50 m (condotti di 0,60 × 0,60).
#
# personaggio(nome, altezza, corporatura, pelle, capelli, faccia, abiti, accessori) → oggetto
#   corporatura: 'magra' (lungo e secco), 'media', 'robusta' (grosso e largo), 'tonda' (basso e tondo), 'donna',
#                'tosta' (donna bassa e robusta)
#   capelli:     (taglio, colore); taglio fra 'rasati', 'corti', 'pettinati', 'ricci', 'afro', 'calvo', 'raccolti',
#                'caschetto', 'coda' (coda di cavallo)
#   faccia:      dict(espressione, occhi, sopracciglia, sopracciglia_sottili, palpebre, sguardo, naso, bocca, barba, baffi,
#                occhiali, orecchie ('grandi'), mascella, peli, ciglia, labbra). espressione ('tranquillo', 'arrabbiato',
#                'furbo', 'preoccupato', 'allegro', 'severo', 'altezzoso', 'burbero', 'stanco', 'spaesato') sceglie
#                sopracciglia, palpebre, bocca e sguardo; le chiavi date a parte vincono.
#   abiti:       dict(sopra, sotto, scarpe, giacca, grembiule, cintura, cravatta, cappello) — vedi le funzioni qui sotto
#   accessori:   'stetoscopio', 'badge', 'badge_collo', 'radio', 'chiavi', 'borsa', 'borsa_attrezzi', 'occhiali_lavoro',
#                'orecchini', 'orologio', 'fazzoletto'
# Le misure di ogni personaggio costruito (testa, inguine, braccia, occhi) restano in MISURE[nome].
import math
import bmesh
from mathutils import Vector, Euler
import comune as C

C.colori({
    'm_bocca':          ('#8A4334', 0.70, 0),
    'm_pupilla':        ('#2A2421', 0.30, 0),
    'm_rasato':         ('#8B6B55', 0.90, 0),
    'm_rossetto':       ('#B4413F', 0.50, 0),
    # abiti propri dei detenuti: un colore dominante ciascuno
    'm_rosso':          ('#C8402F', 0.95, 0),
    'm_giallo':         ('#EDB531', 0.95, 0),
    'm_azzurro':        ('#7DB2E0', 0.90, 0),
    'm_verde':          ('#3D9A5B', 0.90, 0),
    'm_lana_arancio':   ('#F07F2B', 0.95, 0),
    'm_jeans':          ('#4A6B98', 0.90, 0),
    'm_grigio_tuta':    ('#5D636C', 0.95, 0),
    'm_nero_tuta':      ('#30333A', 0.95, 0),
    'm_beige':          ('#CDB287', 0.95, 0),
    'm_coppola':        ('#7D6A55', 0.95, 0),
    'm_cuoio':          ('#7A4A2C', 0.60, 0),
    'm_cuoio_nero':     ('#2A2A2D', 0.45, 0),
    'm_suola':          ('#ECE9E2', 0.80, 0),
    # divise
    'm_lavorante':      ('#97A1A8', 0.95, 0),
    'm_lavorante_scuro': ('#646E77', 0.95, 0),
    'm_blu_scuro':      ('#22374F', 0.70, 0),
    'm_azzurro_divisa': ('#A9C4DD', 0.80, 0),
    'm_bianco_stoffa':  ('#F6F5F0', 0.85, 0),
    'm_camice':         ('#F8F8F6', 0.80, 0),
    'm_quadri_cuoco':   ('#474C55', 0.90, 0),
    # personale civile e visitatori
    'm_camicia_bianca': ('#F1F2F4', 0.85, 0),
    'm_grigio_completo': ('#4C535E', 0.80, 0),
    'm_bordeaux':       ('#7E2F3A', 0.90, 0),
    'm_blu_cravatta':   ('#2F4F86', 0.60, 0),
    'm_arancio_tuta':   ('#E3762F', 0.90, 0),
    'm_rifrangente':    ('#D9DEE2', 0.30, 0),
    'm_lilla':          ('#B79AD0', 0.90, 0),
    'm_cammello':       ('#C79A63', 0.90, 0),
    'm_borsa_rossa':    ('#A8323A', 0.50, 0),
    'm_tela_attrezzi':  ('#3B4048', 0.85, 0),
})

TAU = math.tau
Z = Vector((0, 0, 1))
MISURE = {}

# ---------------------------------------------------------------- superfici
_conta = [0]


def _id(s):
    _conta[0] += 1
    return f'{s}_{_conta[0]}'


def _anello(c, u, v, ru, rv, seg, a0=None, a1=None, esp=2.0, pieghe=None):
    """Punti di un'ellisse (o superellisse) di centro c nel piano (u, v); angolo 0 lungo v.
    Con a0/a1 è un arco aperto (seg+1 punti)."""
    c, u, v = Vector(c), Vector(u), Vector(v)
    angoli = [TAU * i / seg for i in range(seg)] if a0 is None else [a0 + (a1 - a0) * i / seg for i in range(seg + 1)]
    out = []
    for a in angoli:
        s, k = math.sin(a), math.cos(a)
        if esp != 2.0:
            s, k = math.copysign(abs(s) ** (2 / esp), s), math.copysign(abs(k) ** (2 / esp), k)
        f = 1 + (pieghe[1] * math.cos(pieghe[0] * a) if pieghe else 0)
        out.append(c + u * (ru * s * f) + v * (rv * k * f))
    return out


def superficie(nome, anelli, mat, chiuso=True, tappi=(False, False)):
    """Pelle tesa fra anelli di punti (stessa lunghezza; un anello di un punto solo è un polo)."""
    bm = bmesh.new()
    vv = [[bm.verts.new(p) for p in a] for a in anelli]
    for A, B in zip(vv, vv[1:]):
        if len(A) == 1 and len(B) == 1:
            continue
        n = max(len(A), len(B))
        for i in range(n if chiuso else n - 1):
            j = (i + 1) % n
            if len(A) == 1:
                bm.faces.new((A[0], B[j], B[i]))
            elif len(B) == 1:
                bm.faces.new((A[i], A[j], B[0]))
            else:
                bm.faces.new((A[i], A[j], B[j], B[i]))
    if tappi[0] and len(vv[0]) > 2:
        bm.faces.new(vv[0][::-1])
    if tappi[-1] and len(vv[-1]) > 2:
        bm.faces.new(vv[-1])
    bm.normal_update()
    if all(e.is_manifold for e in bm.edges):
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    else:       # superficie aperta: normali verso fuori rispetto al baricentro
        c = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
        if sum(f.normal.dot(f.calc_center_median() - c) * f.calc_area() for f in bm.faces) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    return C._oggetto(_id(nome), bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def spessore(ob, s):
    m = ob.modifiers.new('Spessore', 'SOLIDIFY')
    m.thickness = s
    m.offset = -1
    m.use_even_offset = True
    return ob


def tubo_var(nome, punti, mat, seg=12, tappi=('tondo', 'tondo'), ref=(0, 0, 1), esp=2.0, chiuso=False):
    """Tubo a sezione variabile lungo una spezzata: punti = [(p, r)] o [(p, ru, rv)] (ellisse: rv lungo ref).
    tappi: 'tondo', 'piatto' o None. Il riferimento della sezione viaggia lungo il tubo senza torcersi."""
    P = [Vector(p[0]) for p in punti]
    R = [(p[1], p[2] if len(p) > 2 else p[1]) for p in punti]
    n = len(P)
    T = []
    for i in range(n):
        if chiuso:
            a, b = P[i - 1], P[(i + 1) % n]
        else:
            a, b = P[max(0, i - 1)], P[min(n - 1, i + 1)]
        T.append((b - a).normalized())
    r = Vector(ref)
    if abs(r.dot(T[0])) > 0.97:
        r = Vector((0, -1, 0)) if abs(T[0].y) < 0.9 else Vector((0, 0, 1))
    v = (r - T[0] * r.dot(T[0])).normalized()
    cornici = []
    for i in range(n):
        if i:
            v = T[i - 1].rotation_difference(T[i]) @ v
            v = (v - T[i] * v.dot(T[i])).normalized()
        cornici.append((v.cross(T[i]), v.copy()))
    anelli = [_anello(P[i], cornici[i][0], cornici[i][1], R[i][0], R[i][1], seg, esp=esp) for i in range(n)]
    if chiuso:
        anelli.append(anelli[0])
        return superficie(nome, anelli, mat)
    piatti = [False, False]
    for k, (i, verso) in enumerate(((0, -1), (n - 1, 1))):
        if tappi[k] == 'tondo':
            u_, v_ = cornici[i]
            ru, rv = R[i]
            fondo = []
            for ang in ((50,) if max(ru, rv) < 0.016 or seg <= 8 else (35, 65)):
                a = math.radians(ang)
                fondo.append(_anello(P[i] + T[i] * verso * max(ru, rv) * 0.8 * math.sin(a), u_, v_,
                                     ru * math.cos(a), rv * math.cos(a), seg, esp=esp))
            fondo.append([P[i] + T[i] * verso * max(ru, rv) * 0.8])
            anelli = fondo[::-1] + anelli if k == 0 else anelli + fondo
        elif tappi[k] == 'piatto':
            piatti[k] = True
    return superficie(nome, anelli, mat, tappi=tuple(piatti))


def loft_z(nome, sezioni, mat, seg=20, esp=2.0, tappi=(True, True), apertura=None, settore=None, pieghe=None):
    """Solido per sezioni orizzontali dal basso: sezioni = [(z, rx, ry, cx, cy), ...]; rx 0 fa un polo.
    apertura: semiampiezza in gradi dello spacco davanti (un numero o uno per sezione): guscio aperto.
    settore: (a0, a1) in gradi attorno al davanti (0 = -Y, 90 = +X): solo quella fetta, aperta."""
    anelli = []
    aperto = apertura is not None or settore is not None
    for i, s in enumerate(sezioni):
        z, rx, ry = s[:3]
        cx, cy = (s[3], s[4]) if len(s) > 3 else (0, 0)
        if rx <= 1e-6:
            anelli.append([Vector((cx, cy, z))])
            continue
        a0 = a1 = None
        if apertura is not None:
            g = math.radians(apertura[i] if isinstance(apertura, (list, tuple)) else apertura)
            a0, a1 = g, TAU - g
        elif settore is not None:
            a0, a1 = math.radians(settore[0]), math.radians(settore[1])
        anelli.append(_anello((cx, cy, z), (1, 0, 0), (0, -1, 0), rx, ry, seg, a0, a1, esp, pieghe))
    return superficie(nome, anelli, mat, chiuso=not aperto, tappi=(False, False) if aperto else tappi)


def ellissoide(nome, c, r, mat, seg=16, anelli=None, rot=(0, 0, 0), deforma=None):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=anelli or max(5, seg // 2 + 1), radius=1.0)
    R = Euler(rot).to_matrix()
    for v in bm.verts:
        p = Vector((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2]))
        if deforma:
            p = deforma(p)
        v.co = R @ p + Vector(c)
    return C._oggetto(_id(nome), bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def forma(nome, c, mappa, mat, seg=24, anelli=14):
    """Sfera unitaria portata su una superficie qualsiasi da mappa(p) (cranio, calotte): centro c."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=anelli, radius=1.0)
    for v in bm.verts:
        v.co = mappa(v.co) + Vector(c)
    return C._oggetto(_id(nome), bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def guscio(nome, c, r, mat, sp, tagli=(), togli=None, seg=18, anelli=12, deforma=None, rot=(0, 0, 0), mappa=None):
    """Calotta: ellissoide (o la superficie data da mappa) tagliato lungo dei piani (in coordinate locali), tolte le
    facce dove togli(p) è vero, con lo spessore sp verso dentro (capelli, berretti, barbe, palpebre)."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=anelli, radius=1.0)
    for v in bm.verts:
        if mappa:
            v.co = mappa(v.co)
        else:
            p = Vector((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2]))
            v.co = deforma(p) if deforma else p
    for co, no in tagli:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=Vector(co), plane_no=Vector(no).normalized())
    if togli:
        via = [f for f in bm.faces if togli(f.calc_center_median())]
        bmesh.ops.delete(bm, geom=via, context='FACES')
    R = Euler(rot).to_matrix()
    for v in bm.verts:
        v.co = R @ v.co + Vector(c)
    bm.normal_update()
    ob = C._oggetto(_id(nome), bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)
    return spessore(ob, sp)


def anello(nome, c, R, r, mat, normale=(0, 0, 1), seg=12, seg_tubo=6):
    """Toro leggero di centro c, attorno alla normale data."""
    n = Vector(normale).normalized()
    a = n.orthogonal().normalized()
    b = n.cross(a)
    pts = [(Vector(c) + (a * math.cos(TAU * i / seg) + b * math.sin(TAU * i / seg)) * R, r) for i in range(seg)]
    return tubo_var(nome, pts, mat, seg=seg_tubo, chiuso=True)


def _sotto(co, no):
    """Predicato: il punto sta dal lato opposto alla normale del piano."""
    co, no = Vector(co), Vector(no).normalized()
    return lambda p: (p - co).dot(no) < 0


def _orienta(n):
    """Rotazione che porta il -Y locale sulla direzione n (per occhi e palpebre appoggiati alla faccia)."""
    n = Vector(n).normalized()
    return Euler((-math.asin(max(-1.0, min(1.0, n.z))), 0, math.atan2(n.x, -n.y)))


def _interp(prof, x):
    """Interpolazione lineare in una tabella [(x, y), ...] crescente in x (fuori: il valore dell'estremo)."""
    if x <= prof[0][0]:
        return prof[0][1]
    for (x0, y0), (x1, y1) in zip(prof, prof[1:]):
        if x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return prof[-1][1]


# ---------------------------------------------------------------- proporzioni
# f, p, s: quanto si allarga il fagiolo in basso (fianchi), in mezzo (pancia) e in alto (spalle); arti: grossezza di
# braccia e gambe; testa: larghezza della testa; testa_a: altezza della testa diviso la larghezza; gambe: inguine più
# alto o più basso
CORPORATURE = {
    'magra':   dict(f=0.80, p=0.76, s=0.88, arti=0.86, pancia=0.000, petto=0, testa=0.92, testa_a=1.15, gambe=0.04),
    'media':   dict(f=1.00, p=1.00, s=1.00, arti=1.00, pancia=0.000, petto=0, testa=1.00, testa_a=1.10, gambe=0.00),
    'robusta': dict(f=1.05, p=1.07, s=1.06, arti=1.16, pancia=0.012, petto=0, testa=1.015, testa_a=1.10, gambe=0.00),
    'tonda':   dict(f=1.08, p=1.08, s=0.90, arti=1.06, pancia=0.032, petto=0, testa=1.02, testa_a=1.12, gambe=-0.01),
    'donna':   dict(f=1.04, p=0.88, s=0.84, arti=0.88, pancia=0.000, petto=1, testa=0.95, testa_a=1.10, gambe=0.00),
    'tosta':   dict(f=1.07, p=1.02, s=0.94, arti=1.08, pancia=0.008, petto=1, testa=0.97, testa_a=1.08, gambe=-0.01),
}

# sezioni del fagiolo di un corpo medio, dall'inguine (t = 0) all'attaccatura del collo (t = 1), che sta dentro la testa:
# t, semilarghezza, semiprofondità, centro y
TRONCO = [
    (0.00, 0.130, 0.110, 0.000),
    (0.05, 0.205, 0.150, 0.000),
    (0.12, 0.238, 0.168, 0.000),
    (0.24, 0.252, 0.178, 0.000),
    (0.36, 0.250, 0.178, 0.000),
    (0.50, 0.238, 0.172, 0.000),
    (0.62, 0.218, 0.163, 0.000),
    (0.72, 0.196, 0.151, 0.002),
    (0.80, 0.174, 0.139, 0.004),
    (0.87, 0.150, 0.125, 0.006),
    (0.93, 0.120, 0.107, 0.008),
    (1.00, 0.086, 0.086, 0.010),
]

# quanto i capelli alzano la cima della testa (per appoggiarci i cappelli)
# quanto i capelli allargano la testa ai lati: il cranio si stringe perché testa e capelli restino sotto 0,56 m
LATO_CAPELLI = {'rasati': 0.0, 'corti': 0.016, 'pettinati': 0.046, 'ricci': 0.04, 'afro': 0.04, 'calvo': 0.016,
                'raccolti': 0.016, 'caschetto': 0.03, 'coda': 0.016}
MEZZA_TESTA = 0.279          # metà della larghezza massima della testa con capelli e orecchie
DIETRO_TESTA = 0.245         # fin dove possono arrivare dietro capelli e cappelli (con la faccia davanti: ≤ 0,50 m)

VOLUME = {'rasati': 0.006, 'corti': 0.02, 'pettinati': 0.04, 'ricci': 0.025, 'afro': 0.02, 'calvo': 0.004,
          'raccolti': 0.02, 'caschetto': 0.024, 'coda': 0.018}


class Corpo:
    def __init__(self, altezza, corporatura, pelle):
        cp = CORPORATURE[corporatura]
        self.cp = cp
        self.p = []
        self.H = H = altezza
        self.u = 1.0                                       # scala dei particolari (le misure sono vere, in metri)
        self.ar, self.pancia, self.petto = cp['arti'], cp['pancia'], cp['petto']
        self.pelle = pelle
        # testa tonda: larga 0,47–0,53 m senza le orecchie (con le orecchie al massimo 0,56), alta 1,05–1,15 volte
        # la larghezza; la stessa testa sta su corpi di altezze diverse, così il basso ha la testa più grande
        rx = 0.258 * cp['testa']
        hT = 2 * rx * cp['testa_a']
        self.rt = (rx, 0.207 * cp['testa'] ** 0.3, hT / 2)
        self.zc = H - hT / 2                               # centro della testa
        self.z_mento = H - hT
        self.z_top = self.z_mento + 0.05                   # attaccatura del collo, dentro la testa
        self.z_ing = min(0.40, max(0.34, 0.35 + 0.05 * (H - 1.55) + cp['gambe']))  # inguine: fondo del fagiolo
        self.z_vita = self.zt(0.32)                        # cintura
        # gambe: anca dentro il fagiolo, ginocchio, caviglia sopra la scarpa
        self.z_anca = self.z_ing + 0.06
        self.z_cav = 0.13
        self.z_gin = (self.z_ing + self.z_cav) / 2 + 0.008
        self.x_anca = 0.116 * (1 + (cp['f'] - 1) * 0.6)
        self.x_cav = self.x_anca + 0.02
        # braccia: asse orizzontale poco sotto la testa; spalla, gomito, polso, punta della mano (0,52 m in tutto)
        self.z_br = self.zt(0.76)
        self.x_sp = self.sez(self.z_br)[0] - 0.035
        L = 0.52
        self.x_go = self.x_sp + 0.36 * L
        self.x_po = self.x_go + 0.32 * L
        self.x_dita = self.x_po + 0.32 * L
        self.vol = 0.0
        self.mascella = 0.12
        self.davanti_abito = 0.008                         # di quanto la maglia sta fuori dal corpo

    def zt(self, t):
        """Quota della frazione t del fagiolo (0 = inguine, 1 = attaccatura del collo)."""
        return self.z_ing + t * (self.z_top - self.z_ing)

    # ---- misure del tronco
    def fattore(self, t):
        f, p, s = self.cp['f'], self.cp['p'], self.cp['s']
        return _interp([(0.2, f), (0.5, p), (0.85, s)], t)

    def sez(self, z):
        """Sezione del tronco alla quota z: (semilarghezza, semiprofondità, centro y)."""
        t = (z - self.z_ing) / (self.z_top - self.z_ing)
        tt = min(1.0, max(0.0, t))
        T = TRONCO
        i = 0
        while i < len(T) - 2 and tt > T[i + 1][0]:
            i += 1
        a, b = T[i], T[i + 1]
        w = (tt - a[0]) / (b[0] - a[0])
        fa = self.fattore(tt)
        rx = (a[1] * (1 - w) + b[1] * w) * fa
        if rx > 0.245:      # i più larghi si fermano presto: con gli abiti il busto resta sotto 0,56 m
            rx = 0.245 + (rx - 0.245) * 0.4
        ry = (a[2] * (1 - w) + b[2] * w) * (1 + (fa - 1) * 0.8)
        cy = a[3] * (1 - w) + b[3] * w
        g = math.exp(-((tt - 0.36) / 0.22) ** 2) * self.pancia
        rx += 0.15 * g
        ry += g
        cy -= 0.5 * g
        g2 = math.exp(-((tt - 0.66) / 0.08) ** 2) * self.petto
        ry += 0.022 * g2
        cy -= 0.018 * g2
        return rx, ry, cy

    def punto_tronco(self, z, ang, g=0.0):
        """Punto sulla superficie del tronco (più g) alla quota z e all'angolo ang (gradi, 0 = davanti, 90 = +X)."""
        rx, ry, cy = self.sez(z)
        a = math.radians(ang)
        return Vector(((rx + g) * math.sin(a), cy - (ry + g) * math.cos(a), z))

    def z_spalla(self, x):
        """Quota della spalla (la cima del fagiolo) all'ascissa x, nel piano y = cy."""
        z = self.z_top
        while z > self.z_br and self.sez(z)[0] < x:
            z -= 0.004
        return z

    def z_sopra(self, x, g=0.0):
        """Cima del corpo all'ascissa x (fagiolo, palla della spalla, braccio), più g."""
        x = abs(x)
        z = self.z_spalla(x) if x < self.sez(self.z_br)[0] else self.z_br
        rsp = self.r_braccio(self.x_sp) + 0.016
        cx = self.x_sp - 0.012
        if abs(x - cx) < rsp * 1.1:
            z = max(z, self.z_br + rsp * 0.95 * math.sqrt(1 - ((x - cx) / (rsp * 1.1)) ** 2))
        if x > self.x_sp:
            z = max(z, self.z_br + self.r_braccio(x) + 0.012)
        return z + g

    def x_gamba(self, z):
        t = (self.z_anca - z) / (self.z_anca - self.z_cav)
        return self.x_anca + (self.x_cav - self.x_anca) * t

    def r_gamba(self, z):
        """Raggio della gamba (con i pantaloni) alla quota z: coscia, ginocchio un po' stretto, polpaccio, caviglia."""
        k = (self.ar + self.cp['f']) / 2
        s = (z - self.z_cav) / (self.z_ing - self.z_cav)
        r = _interp([(0.0, 0.078), (0.25, 0.088), (0.50, 0.082), (0.75, 0.094), (1.0, 0.10)], s) * k
        if z > self.z_ing:      # in cima la coscia resta dentro il fagiolo
            r = min(r, self.sez(z)[0] - self.x_gamba(z) - 0.004)
        return r

    def r_braccio(self, x):
        x = abs(x)
        prof = [(self.x_sp - 0.04, 0.076), (self.x_sp + 0.4 * (self.x_go - self.x_sp), 0.075), (self.x_go, 0.058),
                (self.x_go + 0.40 * (self.x_po - self.x_go), 0.065), (self.x_po, 0.048)]
        return _interp(prof, x) * self.ar

    # ---- pezzi
    def add(self, *obs):
        self.p.extend(obs)

    def capo_tronco(self, nome, z0, z1, mat, g=0.008, svasa=0.0, apertura=None, settore=None, tappi=(True, True), sp=0.0, seg=22):
        """Guscio del tronco fra le quote z0 e z1, g fuori dalla pelle; svasa allarga l'orlo in basso."""
        zs = [z0] + [self.zt(t[0]) for t in TRONCO if z0 + 0.012 < self.zt(t[0]) < z1 - 0.012] + [z1]
        zs = sorted(set(zs + [(a + b) / 2 for a, b in zip(zs, zs[1:]) if b - a > 0.07]))
        sez = []
        aper = []
        for z in zs:
            rx, ry, cy = self.sez(z)
            e = g + svasa * max(0.0, 1 - (z - z0) / 0.10)
            sez.append((z, rx + e, ry + e, 0, cy))
            if callable(apertura):
                aper.append(apertura(z))
        ap = aper if callable(apertura) else apertura
        ob = loft_z(nome, sez, mat, seg=seg, tappi=tappi, apertura=ap, settore=settore)
        if sp:
            spessore(ob, sp)
        return ob

    def pezza(self, nome, z0, z1, a0, a1, mat, g, sp=0.006):
        """Toppa sulla superficie del tronco (tasche, abbottonature, strisce): fetta fra gli angoli a0 e a1."""
        n = max(2, int((z1 - z0) / 0.035) + 1)
        sez = []
        for i in range(n + 1):
            z = z0 + (z1 - z0) * i / n
            rx, ry, cy = self.sez(z)
            sez.append((z, rx + g, ry + g, 0, cy))
        seg = max(2, int(abs(a1 - a0) / 8))
        ob = loft_z(nome, sez, mat, seg=seg, settore=(a0, a1))
        return spessore(ob, sp)

    def bottone(self, z, ang, g, mat='plastica_bianca', r=0.013):
        """Bottone grosso, a lenticchia, appoggiato sul tronco."""
        p = self.punto_tronco(z, ang, g + 0.002)
        return ellissoide('bottone', p, (r, 0.006, r), mat, seg=8, anelli=4, rot=(0, 0, math.radians(ang)))

    def giro(self, nome, z, g, r, mat, seg=20, apertura=0.0, seg_tubo=8):
        """Cordone attorno al tronco alla quota z (girocollo, rotolo del cappuccio); aperto davanti di apertura gradi."""
        rx, ry, cy = self.sez(z)
        pts = []
        n = seg
        for i in range(n + (1 if apertura else 0)):
            a = math.radians(apertura + (360 - 2 * apertura) * i / n) if apertura else TAU * i / n
            pts.append((Vector(((rx + g) * math.sin(a), cy - (ry + g) * math.cos(a), z)), r))
        return tubo_var(nome, pts, mat, seg=seg_tubo, chiuso=not apertura)

    def manicotto(self, nome, s, x0, x1, extra, mat, tappi=('piatto', 'piatto'), dz=0.0, seg=12, extra1=None):
        """Tratto di braccio lungo X (lato s = +1 o -1) fra x0 e x1, che segue il profilo del braccio più extra
        (gomito e polso restano leggibili); extra1 è l'aggiunta in fondo, se diversa."""
        xs = [x0] + [x for x in (self.x_sp + 0.4 * (self.x_go - self.x_sp), self.x_go,
                                 self.x_go + 0.45 * (self.x_po - self.x_go)) if x0 + 0.02 < x < x1 - 0.02] + [x1]
        e1 = extra if extra1 is None else extra1
        pts = []
        for x in xs:
            t = (x - x0) / (x1 - x0)
            pts.append(((s * x, 0, self.z_br + dz), self.r_braccio(x) + extra + (e1 - extra) * t))
        return tubo_var(nome, pts, mat, seg=seg, tappi=tappi)

    def segmento_x(self, nome, s, x0, x1, r0, r1, mat, tappi=('piatto', 'piatto'), dz=0.0, seg=12, ru=None):
        """Tratto dritto lungo X fra x0 e x1, raggi da r0 a r1 (polsini, bande, cinturini)."""
        k0 = ru[0] / r0 if ru else 1
        k1 = ru[1] / r1 if ru else 1
        return tubo_var(nome, [((s * x0, 0, self.z_br + dz), r0 * k0, r0), ((s * x1, 0, self.z_br + dz), r1 * k1, r1)],
                        mat, seg=seg, tappi=tappi)


# ---------------------------------------------------------------- testa e faccia
class Testa:
    """Cranio a uovo rovesciato: più largo all'altezza delle guance, cupola tonda in cima, mento pieno e un po'
    squadrato (sezioni a superellisse), nuca che rientra. I lineamenti si appoggiano con punto(x, z, sporgi);
    capelli, barbe e berretti sono calotte che seguono la stessa superficie (calotta)."""
    EH = 2.25           # esponente delle sezioni orizzontali (faccia un po' piatta davanti)
    EV_SU, EV_GIU = 2.15, 2.7   # profilo verticale: cupola tonda, mascella piena
    WM = -0.24          # quota (in frazioni di rz) dove la testa è più larga

    def __init__(self, k):
        self.k = k
        self.c = Vector((0, 0, k.zc))
        self.r = k.rt
        self.m = (k.mascella - 0.08) * 1.2       # restringe la mascella (negativo: guance piene)
        self.mt = 0.10                           # restringe la cupola
        rz = self.r[2]
        q = self.r[0] / 0.24
        self.q = q
        self.z_occhi = -0.06 * rz                # quote locali dei lineamenti (gli occhi mai sotto 1,16 m)
        if k.zc + self.z_occhi < 1.16:
            self.z_occhi = min(0.06 * rz, 1.16 - k.zc)
        self.z_naso = self.z_occhi - 0.085 * q
        self.z_bocca = self.z_occhi - 0.17 * q

    def _r(self, w):
        w = max(-1.0, min(1.0, w))
        ev = self.EV_SU if w > 0 else self.EV_GIU
        return max(0.0, 1 - abs(w) ** ev) ** (1 / ev)

    def _fx(self, w):
        if w >= self.WM:
            return 1 - self.mt * ((w - self.WM) / (1 - self.WM)) ** 2
        return 1 - self.m * ((self.WM - w) / (1 + self.WM)) ** 2

    def _fy(self, w, davanti):
        if w < 0:
            return 1 - (0.04 if davanti else 0.17) * min(1.0, -w) ** 2
        return 1.0

    def punto_az(self, az, w, t=0.0, sx=1.0):
        """Punto della testa (gonfiata di t) all'azimut az (gradi: 0 davanti, 90 verso +X) e alla quota w (-1..1)."""
        a = math.radians(az)
        s, c = math.sin(a), -math.cos(a)
        cx = math.copysign(abs(s) ** (2 / self.EH), s)
        cy = math.copysign(abs(c) ** (2 / self.EH), c)
        r = self._r(w)
        return Vector(((self.r[0] + t * sx) * r * cx * self._fx(w), (self.r[1] + t) * r * cy * self._fy(w, cy < 0),
                       (self.r[2] + t) * w))

    def mappa(self, t=0.0, sx=1.0):
        """Funzione che porta un punto della sfera unitaria sulla superficie della testa gonfiata di t."""
        def f(p):
            rho = math.hypot(p.x, p.y)
            az = math.degrees(math.atan2(p.x, -p.y)) if rho > 1e-9 else 0.0
            ev = self.EV_SU if p.z > 0 else self.EV_GIU
            w = math.copysign(abs(p.z) ** (2 / ev), p.z)
            return self.punto_az(az, w, t, sx)
        return f

    def y_davanti(self, x, z, t=0.0):
        rx, ry, rz = self.r[0] + t, self.r[1] + t, self.r[2] + t
        w = z / rz
        r = self._r(w)
        x0 = min(abs(x) / (rx * self._fx(w)), r * 0.999)
        y0 = (r ** self.EH - x0 ** self.EH) ** (1 / self.EH)
        return -y0 * ry * self._fy(w, True)

    def normale(self, x, z):
        h = 0.004
        dx = (self.y_davanti(x + h, z) - self.y_davanti(x - h, z)) / (2 * h)
        dz = (self.y_davanti(x, z + h) - self.y_davanti(x, z - h)) / (2 * h)
        return Vector((dx, -1, dz)).normalized()

    def punto(self, x, z, sporgi=0.0):
        """Punto sulla faccia (davanti) all'ascissa x e alla quota z locali, spostato di sporgi lungo la normale."""
        return self.c + Vector((x, self.y_davanti(x, z), z)) + self.normale(x, z) * sporgi

    def larghezza(self, z, t=0.0):
        w = z / (self.r[2] + t)
        return (self.r[0] + t) * self._r(w) * self._fx(w)

    def profondita(self, z, t=0.0):
        """Semiprofondità davanti alla quota z (verso -Y)."""
        w = z / (self.r[2] + t)
        return (self.r[1] + t) * self._r(w) * self._fy(w, True)

    def calotta(self, nome, mat, t, sp, w0, w1, a0=-180.0, a1=180.0, seg=40, n=10, sfuma=None):
        """Guscio sulla testa fra due linee: w0(az) sotto e w1(az) sopra (funzioni dell'azimut in gradi, o numeri;
        ±1 sono i poli), negli azimut da a0 ad a1. t (numero o funzione di az e w) è quanto sta fuori dalla pelle,
        sp lo spessore verso dentro; sfuma=(f, d): sul bordo di sotto t è solo la frazione f e torna intero dopo la
        frazione d della fascia. Serve per capelli, barbe e berretti con l'attaccatura che si vuole."""
        f0 = w0 if callable(w0) else (lambda a, v=w0: v)
        f1 = w1 if callable(w1) else (lambda a, v=w1: v)
        ft = t if callable(t) else (lambda a, w, v=t: v)
        giro = abs(a1 - a0) >= 359.9
        azs = [a0 + (a1 - a0) * i / seg for i in range(seg if giro else seg + 1)]
        anelli = []
        for j in range(n + 1):
            row = []
            for a in azs:
                th0, th1 = math.asin(max(-1.0, min(1.0, f0(a)))), math.asin(max(-1.0, min(1.0, f1(a))))
                th1 = max(th1, min(th0 + 0.03, math.pi / 2))
                w = math.sin(th0 + (th1 - th0) * j / n)
                tt = ft(a, w)
                if sfuma:
                    x = min(1.0, j / n / sfuma[1])
                    tt *= sfuma[0] + (1 - sfuma[0]) * x * x * (3 - 2 * x)
                row.append(self.c + self.punto_az(a, w, tt))
            if max((p - row[0]).length for p in row) < 1e-6:
                row = [row[0]]
            anelli.append(row)
        return spessore(superficie(_id(nome), anelli, mat, chiuso=giro), sp)


    def cranio(self, nome, pelle, dipinto=None, seg=30, n_giu=9, n_su=7):
        """Il cranio, da polo a polo. dipinto=(linea, materiale): sopra la linea w(az) le facce prendono l'altro
        colore (capelli rasati), senza gradino e quindi senza contorno."""
        linea = dipinto[0] if dipinto else (lambda a: 0.0)
        azs = [360.0 * i / seg for i in range(seg)]
        bm = bmesh.new()
        righe = []
        for j in range(n_giu + n_su + 1):
            if j in (0, n_giu + n_su):
                righe.append([bm.verts.new(self.c + Vector((0, 0, self.r[2] * (-1 if j == 0 else 1))))])
                continue
            row = []
            for a in azs:
                th1 = math.asin(max(-1.0, min(1.0, linea(a))))
                th = -math.pi / 2 + (th1 + math.pi / 2) * j / n_giu if j <= n_giu else th1 + (math.pi / 2 - th1) * (j - n_giu) / n_su
                row.append(bm.verts.new(self.c + self.punto_az(a, math.sin(th))))
            righe.append(row)
        for j, (A, B) in enumerate(zip(righe, righe[1:])):
            for i in range(seg):
                i1 = (i + 1) % seg
                if len(A) == 1:
                    f = bm.faces.new((A[0], B[i1], B[i]))
                elif len(B) == 1:
                    f = bm.faces.new((A[i], A[i1], B[0]))
                else:
                    f = bm.faces.new((A[i], A[i1], B[i1], B[i]))
                f.material_index = 1 if (dipinto and j >= n_giu) else 0
        bm.normal_update()
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        ob = C._oggetto(_id(nome), bm, pelle, (0, 0, 0), (0, 0, 0), 0, 1)
        if dipinto:
            ob.data.materials.append(C.materiale(dipinto[1]))
        return ob


def _linea(tab, simmetrica=True):
    """Linea sulla testa: tabella [(azimut, w), ...] per azimut da 0 a 180 (simmetrica) o da -180 a 180,
    interpolata dolce."""
    def f(a):
        a = (a + 180) % 360 - 180
        if simmetrica:
            a = abs(a)
        for (a0, v0), (a1_, v1) in zip(tab, tab[1:]):
            if a <= a1_:
                s = (a - a0) / (a1_ - a0)
                s = s * s * (3 - 2 * s)
                return v0 + (v1 - v0) * s
        return tab[-1][1]
    return f

ESPRESSIONI = {
    #              sopracciglia,  palpebre,      bocca,       sguardo (frazioni dell'occhio: destra/sinistra, su/giù)
    'tranquillo':  ('normali',     'normali',     'sorriso',   (0.0, 0.0)),
    'arrabbiato':  ('arrabbiate',  'arrabbiate',  'broncio',   (0.0, -0.05)),
    'furbo':       ('furbe',       'stanche',     'ghigno',    (0.32, -0.05)),
    'preoccupato': ('preoccupate', 'preoccupate', 'perplessa', (0.0, 0.12)),
    'allegro':     ('alte',        'felici',      'contento',  (0.0, 0.05)),
    'severo':      ('folte',       'arrabbiate',  'seria',     (-0.25, 0.0)),
    'altezzoso':   ('alte',        'stanche',     'seria',     (0.0, -0.25)),
    'burbero':     ('folte',       None,          'broncio',   (0.0, 0.0)),
    'stanco':      ('normali',     'stanche',     'perplessa', (0.0, -0.12)),
    'spaesato':    ('alte',        None,          'o',         (0.0, 0.22, 0.24)),   # gli occhi vanno ognuno per conto suo
}


def _testa(k, capelli, faccia, cappello=None):
    T = Testa(k)
    pelle = k.pelle
    taglio, col_cap = capelli
    peli = faccia.get('peli', col_cap)
    k.vol = VOLUME[taglio]
    dip = (_attaccatura(T, fronte=0.44), col_cap) if taglio == 'rasati' else None
    k.add(T.cranio('cranio', pelle, dip))
    # orecchie piccole e tonde, un po' staccate (la testa con le orecchie resta sotto 0,56 m); 'grandi': a sventola
    q = T.q
    grandi = faccia.get('orecchie') == 'grandi'
    for s in (-1, 1):
        ze = T.z_occhi - 0.035 * q
        if grandi:
            a_ = math.radians(32)
            fuori = 0.052 * math.sin(a_) + 0.018 * math.cos(a_)
            x = min(T.larghezza(ze) + 0.012, MEZZA_TESTA + 0.004 - fuori)
            k.add(ellissoide('orecchio', (s * x, 0.022, T.c.z + ze + 0.008), (0.018, 0.052, 0.085), pelle,
                             seg=12, anelli=8, rot=(0, 0, -s * a_)))
        else:
            x = min(T.larghezza(ze) + 0.003, MEZZA_TESTA - 0.018)
            k.add(ellissoide('orecchio', (s * x, 0.018, T.c.z + ze), (0.017, 0.034 * q, 0.05 * q), pelle,
                             seg=12, anelli=7, rot=(0, 0, s * math.radians(-12))))
    _occhi(k, T, faccia)
    _naso_bocca(k, T, faccia, peli)
    _capelli(k, T, taglio, col_cap, cappello)
    if faccia.get('occhiali'):
        _occhiali(k, T, faccia['occhiali'])
    return T


def _sul_davanti(c, r, R, dx, dz, dentro=0.0):
    """Punto sul davanti dell'ellissoide (centro c, semiassi r, matrice R) alle coordinate locali dx, dz."""
    q = max(0.0, 1 - (dx / r[0]) ** 2 - (dz / r[2]) ** 2)
    return Vector(c) + R @ Vector((dx, -r[1] * math.sqrt(q) + dentro, dz))


PALPEBRE = {  # quota del taglio (frazione dell'occhio) e pendenza in gradi (positiva: più bassa verso il naso)
    'normali': (0.62, 0), 'arrabbiate': (0.28, 26), 'preoccupate': (0.38, -24), 'stanche': (0.26, -6),
    'felici': (0.32, -14)}

SOPRACCIGLIA = {  # alzata (frazioni dell'occhio) dentro, in mezzo, fuori; spessore
    'normali': ((0.05, 0.18, 0.02), 1.0), 'folte': ((-0.12, -0.04, 0.0), 1.3), 'sottili': ((0.10, 0.25, 0.05), 0.55),
    'arrabbiate': ((-0.50, -0.12, 0.22), 1.15), 'alte': ((0.45, 0.62, 0.32), 1.0),
    'preoccupate': ((0.48, 0.30, -0.22), 1.0)}


def _occhi(k, T, faccia):
    q = T.q
    g = {'normali': 1.0, 'grandi': 1.12, 'piccoli': 0.86}[faccia.get('occhi', 'normali')]
    ex, ed, ez = 0.043 * q * g, 0.023 * q, 0.054 * q * g
    xe, ze = 0.076 * q, T.z_occhi
    esp = ESPRESSIONI[faccia.get('espressione', 'tranquillo')]
    pal = faccia.get('palpebre', esp[1])
    if pal is True:
        pal = 'stanche'
    sg = tuple(faccia.get('sguardo', esp[3])) + (0.0,)
    sgx, sgz, div = sg[:3]
    for s in (-1, 1):
        n = T.normale(s * xe, ze)
        rot = _orienta(n)
        R = rot.to_matrix()
        c = T.punto(s * xe, ze, -ed * 0.4)
        k.add(ellissoide('occhio', c, (ex, ed, ez), 'bianco_occhi', seg=14, anelli=8, rot=rot))
        # pupilla piccola, appena verso il naso; lo sguardo la sposta
        px = (-s * 0.10 + sgx + s * div) * ex
        pz = (sgz - 0.06) * ez
        k.add(ellissoide('pupilla', _sul_davanti(c, (ex, ed, ez), R, px, pz, 0.003), (0.0155 * q, 0.007, 0.0185 * q),
                         'm_pupilla', seg=10, anelli=6, rot=rot))
        if faccia.get('ciglia'):            # tre ciglia all'angolo esterno dell'occhio
            for dx, dz in ((0.45, 0.85), (0.75, 0.62), (0.95, 0.3)):
                p0 = _sul_davanti(c, (ex, ed, ez), R, s * dx * ex, dz * ez, 0.0)
                p1 = p0 + Vector((s * 0.014, -0.004, 0.01))
                k.add(tubo_var('ciglio', [(p0, 0.0035), (p1, 0.0025)], 'm_pupilla', seg=5))
        if pal:     # palpebra di sopra: un guscio color pelle che copre l'occhio fino al taglio
            h, a = PALPEBRE[pal]
            r = (ex + 0.004, ed + 0.004, ez + 0.004)
            ta = math.tan(math.radians(a))
            if pal == 'felici':     # occhi sorridenti: la guancia sale da sotto, più alta verso fuori
                co, no = (0, 0, -h * ez), (-ta * s, 0, -1)
            else:
                co, no = (0, 0, h * ez), (-ta * s, 0, 1)
            sopra = _sotto(co, no)
            k.add(guscio('palpebra', c, r, k.pelle, 0.004, [(co, no), ((0, 0.25 * ed, 0), (0, 1, 0))],
                         lambda p: sopra(p) or p.y > 0.25 * ed, seg=14, anelli=9, rot=rot))
    # sopracciglia spesse: la forma dà il carattere
    tipo = faccia.get('sopracciglia', esp[0])
    peli = faccia.get('peli_sopracciglia', faccia.get('peli'))
    zb = ze + ez + 0.02 * q
    for s in (-1, 1):
        if tipo == 'furbe':         # una alta e una aggrottata
            alz, sp = ((0.20, 0.42, 0.24), 1.05) if s > 0 else SOPRACCIGLIA['arrabbiate']
        else:
            alz, sp = SOPRACCIGLIA[tipo]
        pts = []
        for dx, a in zip((-0.75, 0.0, 0.85), alz):
            x = s * (xe + dx * ex)
            z = zb + a * ez
            sporgi = 0.007 + 0.014 * min(1.0, max(0.0, (ze + ez + 0.01 - z) / (0.4 * ez)))
            sp_ = sp * (0.6 if faccia.get('sopracciglia_sottili') else 1.0)
            pts.append((T.punto(x, z, sporgi), 0.0145 * q * sp_ * (0.85 if dx else 1.0), 0.011))
        k.add(tubo_var('sopracciglio', pts, peli, seg=8, ref=(0, -1, 0)))


def _naso_bocca(k, T, faccia, peli):
    q = T.q
    naso = faccia.get('naso', 'tondo')
    zn = T.z_naso
    if naso == 'lungo':
        k.add(ellissoide('naso', T.punto(0, zn - 0.006, 0.014), (0.034 * q, 0.042 * q, 0.056 * q), k.pelle, seg=14,
                         rot=(math.radians(-24), 0, 0)))
    else:
        r = {'tondo': 0.046, 'grosso': 0.056, 'piccolo': 0.033}[naso] * q
        k.add(ellissoide('naso', T.punto(0, zn, r * 0.12), (r, r * 0.76, r * 0.88), k.pelle, seg=16))
    esp = ESPRESSIONI[faccia.get('espressione', 'tranquillo')]
    # barba, baffi
    barba = faccia.get('barba')
    sporgi = 0.003
    if barba:
        t = {'piena': 0.026, 'corta': 0.010, 'pizzetto': 0.02}[barba]
        rz = T.r[2]
        if barba == 'pizzetto':
            sopra = _linea([(0, (T.z_bocca - 0.028 * q) / rz), (30, (T.z_bocca - 0.06 * q) / rz)])
            k.add(T.calotta('barba', peli, t, t + 0.012, -0.97, sopra, a0=-30, a1=30, seg=12, n=6))
        else:
            # copre guance, mento e mascella fino alle basette; il bordo alto passa sotto il naso
            w_or = (T.z_occhi - 0.035 * q) / rz
            sopra = _linea([(0, (zn - 0.045 * q) / rz), (20, (zn - 0.03 * q) / rz), (45, (T.z_occhi - 0.075 * q) / rz),
                            (62, w_or - 0.02), (80, w_or - 0.02)])
            sotto = _linea([(0, -0.97), (48, -0.97), (80, -0.58)])
            spess = lambda a, w: t * (1 - 0.45 * min(1.0, abs(a) / 75) ** 2)
            k.add(T.calotta('barba', peli, spess, t + 0.014, sotto, sopra, a0=-80, a1=80, seg=28, n=10))
        sporgi = t + 0.003
    baffi = faccia.get('baffi')
    if baffi or barba == 'piena':
        r = (0.021 if baffi == 'folti' else 0.015) * q
        zb = zn - 0.052 * q
        pts = [(T.punto(-0.062 * q, zb - 0.022 * q, sporgi - 0.004), r * 0.55),
               (T.punto(-0.034 * q, zb - 0.004 * q, sporgi + 0.002), r),
               (T.punto(0.0, zb + 0.004 * q, sporgi + 0.004), r * 0.9),
               (T.punto(0.034 * q, zb - 0.004 * q, sporgi + 0.002), r),
               (T.punto(0.062 * q, zb - 0.022 * q, sporgi - 0.004), r * 0.55)]
        k.add(tubo_var('baffi', pts, peli, seg=10, ref=(0, -1, 0)))
    # bocca piccola
    bocca = faccia.get('bocca', esp[2])
    zb = T.z_bocca
    mat = faccia.get('labbra', 'm_bocca')
    forme = {
        'sorriso':   [(-0.032, 0.010), (-0.015, 0.0), (0.0, -0.003), (0.015, 0.0), (0.032, 0.010)],
        'contento':  [(-0.038, 0.016), (-0.02, -0.003), (0.0, -0.008), (0.02, -0.003), (0.038, 0.016)],
        'seria':     [(-0.024, 0.0), (0.0, 0.0), (0.024, 0.0)],
        'broncio':   [(-0.028, -0.012), (-0.012, 0.0), (0.012, 0.0), (0.028, -0.012)],
        'ghigno':    [(-0.028, -0.004), (0.0, 0.0), (0.018, 0.005), (0.032, 0.015)],
        'perplessa': [(-0.026, 0.004), (-0.009, -0.003), (0.01, 0.002), (0.026, -0.006)],
        'o':         None,
    }[bocca]
    if forme is None:       # bocca a O, piccola e scura
        n = T.normale(0, zb)
        k.add(ellissoide('bocca', T.punto(0, zb, sporgi + 0.002), (0.014 * q, 0.007, 0.018 * q), mat, seg=12, anelli=6,
                         rot=_orienta(n)))
        return
    pts = [(T.punto(x * q, zb + dz * q, sporgi + 0.002), 0.0075 * q) for x, dz in forme]
    k.add(tubo_var('bocca', pts, mat, seg=8, ref=(0, -1, 0)))


def _dentro(c, p, r):
    """Centro p (relativo a c) di una pallina di raggio r spostato verso l'asse perché resti dentro la testa
    consentita: |x| + r ≤ MEZZA_TESTA, y + r ≤ DIETRO_TESTA."""
    p = Vector(p)
    lim = MEZZA_TESTA - r
    if abs(p.x) > lim:
        p.x = math.copysign(lim, p.x)
    if c.y + p.y > DIETRO_TESTA - r:
        p.y = DIETRO_TESTA - r - c.y
    return c + p


def _attaccatura(T, fronte=0.46, nuca=-0.52, basette=True):
    """Attaccatura dei capelli: fronte alta, tempie, basette davanti alle orecchie, sopra le orecchie, nuca."""
    rz = T.r[2]
    w_or = (T.z_occhi - 0.035 * T.q) / rz           # centro dell'orecchio
    tab = [(0, fronte), (30, fronte - 0.03), (52, fronte - 0.08), (68, fronte - 0.14), (76, fronte - 0.18)]
    tab += [(79, w_or + 0.02), (86, w_or + 0.02)] if basette else [(84, w_or + 0.14)]
    tab += [(90, w_or + 0.19), (106, w_or + 0.19), (128, -0.30), (180, nuca)]
    return _linea(tab)


def _capelli(k, T, taglio, col, cappello=None):
    rx, ry, rz = T.r
    c = T.c
    q = T.q
    if taglio == 'calvo':
        # ferro di cavallo: dietro e sui lati, sopra le orecchie; la cima è pelata
        w_or = (T.z_occhi - 0.035 * q) / rz
        sotto = _attaccatura(T, basette=False)
        sopra = _linea([(86, w_or + 0.25), (98, w_or + 0.36), (120, 0.16), (180, 0.20)])
        k.add(T.calotta('capelli', col, 0.014, 0.02, sotto, sopra, a0=86, a1=274, seg=24, n=5, sfuma=(0.5, 0.4)))
        return
    if taglio == 'rasati':      # dipinti sul cranio (vedi _testa)
        return
    t = {'rasati': 0.004, 'corti': 0.014, 'pettinati': 0.024, 'ricci': 0.02, 'afro': 0.03, 'raccolti': 0.014,
         'caschetto': 0.026, 'coda': 0.014}[taglio]
    if taglio == 'caschetto':
        # caschetto: copre le orecchie e scende fino alla mascella, libera la faccia sotto la frangia
        w_g = T.z_bocca / rz
        sotto = _linea([(0, 0.34), (36, 0.34), (52, w_g), (180, w_g - 0.06)])
        k.add(T.calotta('capelli', col, t, t + 0.012, sotto, 1.0, seg=40, n=10))
        k.add(ellissoide('frangia', c + Vector((0, -0.62 * ry, 0.56 * rz)), (0.17 * q, 0.07, 0.06), col, seg=16,
                         rot=(math.radians(-26), 0, 0)))
        return
    sotto = _attaccatura(T, fronte={'afro': 0.40, 'rasati': 0.44}.get(taglio, 0.46), basette=taglio not in ('raccolti', 'coda'))
    if taglio == 'pettinati':
        # riga da una parte (destra) e un'onda grossa e tonda sulla fronte, verso sinistra
        base = _attaccatura(T)
        tab = [(-180, base(180)), (-100, base(100)), (-62, base(62)), (-50, 0.30), (-34, 0.50), (-10, 0.42),
               (14, 0.30), (34, 0.24), (50, 0.18), (62, base(62)), (100, base(100)), (180, base(180))]
        sotto = _linea(tab, simmetrica=False)
        def spess(a, w):
            # dalla riga in poi i capelli si gonfiano in un'onda che va verso sinistra; a destra restano pettinati giù
            dopo = min(1.0, max(0.0, (a + 40) / 12))
            su = min(1.0, max(0.0, (w - 0.15) / 0.3)) * min(1.0, max(0.0, (0.97 - w) / 0.3))   # niente punta in cima
            onda = 0.07 * dopo * math.exp(-((a - 12) / 55) ** 2) * su
            ciuffi = 0.022 * math.exp(-((abs(a) - 104) / 24) ** 2 - ((w - 0.06) / 0.22) ** 2)
            return t + onda + ciuffi
        k.add(T.calotta('capelli', col, spess, t + 0.012, sotto, 1.0, seg=44, n=10, sfuma=(0.3, 0.25)))
        # tre ciocche tonde ai lati, sopra e dietro le orecchie, che rompono la sagoma del casco
        for s_ in (-1, 1):
            for az, w, rr in ((100, 0.20, 0.036), (122, 0.04, 0.04), (144, 0.16, 0.036)):
                p = T.punto_az(s_ * az, w, t + 0.012)
                k.add(ellissoide('ciocca', _dentro(c, p, rr), (rr * 0.85, rr, rr * 0.9), col, seg=10, anelli=6,
                                 rot=(0, 0, math.radians(s_ * (az - 90)))))
        return
    if taglio == 'corti':
        spess = lambda a, w: t + 0.022 * math.exp(-(a / 40) ** 2 - ((w - 0.64) / 0.22) ** 2)
        k.add(T.calotta('capelli', col, spess, t + 0.012, sotto, 1.0, seg=36, n=8, sfuma=(0.35, 0.3)))
        return
    if taglio == 'afro':
        spess = (lambda a, w: 0.016) if cappello else (lambda a, w: 0.016 + 0.03 * max(0.0, w))
        k.add(T.calotta('capelli', col, spess, 0.03, sotto, 1.0, seg=28, n=6, sfuma=(0.5, 0.3)))
    else:
        k.add(T.calotta('capelli', col, t, t + 0.012, sotto, 1.0, seg=28, n=6, sfuma=(0.4, 0.3)))
    if taglio == 'ricci':
        # riccioli: palline grosse sparse sulla calotta, sopra e dietro, più fitte in cima
        for anello_, (el, quanti) in enumerate(((84, 3), (58, 7), (30, 8), (2, 7))):
            for i in range(quanti):
                az = 360 * (i + 0.5 * (anello_ % 2)) / quanti
                w = math.sin(math.radians(el))
                if w < sotto(az) + 0.08 or (w < 0.45 and abs((az + 180) % 360 - 180) < 40):
                    continue            # niente riccioli sotto l'attaccatura e sulla fronte
                if cappello and (el > 30 or (el > 10 and abs((az + 180) % 360 - 180) < 120)):
                    continue            # sotto un cappello: solo il giro basso e dietro
                p = T.punto_az(az, w, t)
                n = (p - T.punto_az(az, w, 0.0)).normalized()
                rr = (0.056 + 0.01 * ((i * 7 + anello_ * 3) % 3) / 2) * q
                k.add(ellissoide('riccio', _dentro(c, p + n * 0.004, rr), (rr, rr, rr), col, seg=8, anelli=6))
    elif taglio == 'afro':
        # nuvola: grosse palle sopra, dietro e ai lati, che fanno la sagoma tonda e mossa (senza passare 0,52 m)
        for el, quanti, rr in ((76, 3, 0.075), (46, 8, 0.07), (24, 8, 0.066), (4, 7, 0.058)):
            for i in range(quanti):
                az = 360 * (i + 0.5) / quanti + (17 if el in (46, 4) else 0)
                if abs((az + 180) % 360 - 180) < 52 and el < 60:
                    continue            # la fronte resta libera
                if cappello and el > 30:
                    continue
                p = T.punto_az(az, math.sin(math.radians(el)), t - 0.01)
                k.add(ellissoide('nuvola', _dentro(c, p, rr * q), (rr * q,) * 3, col, seg=9, anelli=6))
    elif taglio == 'coda':
        # coda di cavallo bassa (spunta sotto il berretto), girata un po' verso la spalla sinistra
        az0, w0 = 180, 0.18
        p0 = c + T.punto_az(az0, w0, t - 0.01)
        pts = [(p0, 0.034, 0.026)]
        for az, w, r in ((160, -0.08, 0.044), (132, -0.38, 0.042), (114, -0.66, 0.032), (106, -0.84, 0.018)):
            q_ = T.punto_az(az, w, t + 0.012 + r * 0.6)
            pts.append((_dentro(c, q_, r * 0.75), r * 1.15, r * 0.7))
        k.add(tubo_var('coda', pts, col, seg=10, tappi=('tondo', 'tondo'), ref=(0, 1, 0)))
        k.add(anello('elastico', p0 + (pts[1][0] - p0) * 0.3, 0.026, 0.008, 'm_borsa_rossa',
                     normale=(pts[1][0] - p0), seg=12, seg_tubo=6))
    elif taglio == 'raccolti':
        k.add(ellissoide('chignon', c + Vector((0, ry + 0.045, 0.32 * rz)), (0.075, 0.062, 0.07), col, seg=14))
        k.add(C.toro(_id('elastico'), 0.048, 0.01, c + Vector((0, ry + 0.008, 0.31 * rz)), 'm_borsa_rossa',
                     rot=(math.radians(70), 0, 0), seg=16))
        k.add(ellissoide('frangia', c + Vector((-0.04 * q, -0.6 * ry, 0.70 * rz)), (0.13 * q, 0.07, 0.05), col, seg=14,
                         rot=(math.radians(-30), 0, math.radians(12))))

def _occhiali(k, T, tipo):
    """Occhiali grossi, un po' esagerati: montatura spessa attorno agli occhi, ponte e stanghette."""
    q = T.q
    mat = 'plastica_nera' if tipo == 'quadri' else 'ferro_scuro'
    r = (0.0045 if tipo == 'tondi' else 0.0075) * q
    xe, ze = 0.076 * q, T.z_occhi
    sc = (1.30, 1.0) if tipo == 'quadri' else (1.1, 1.1)
    R0 = 0.05 * q
    y = T.y_davanti(xe, ze) + T.c.y - 0.03 * q
    for s in (-1, 1):
        cent = Vector((s * xe, y, T.c.z + ze))
        e = 3.4 if tipo == 'quadri' else 2.0
        pts = []
        for i in range(16):
            a = TAU * i / 16
            ca, sa = math.cos(a), math.sin(a)
            pts.append((cent + Vector((R0 * sc[0] * math.copysign(abs(ca) ** (2 / e), ca), 0,
                                       R0 * sc[1] * math.copysign(abs(sa) ** (2 / e), sa))), r))
        k.add(tubo_var('lente', pts, mat, seg=6, chiuso=True))
        # stanghetta fino all'orecchio
        xs = s * (xe + R0 * sc[0])
        k.add(tubo_var('stanghetta', [((xs, y + 0.004, T.c.z + ze + 0.01), r * 0.8),
                                      ((s * (T.larghezza(ze) + 0.006), -0.02, T.c.z + ze + 0.006), r * 0.8),
                                      ((s * (T.larghezza(ze) + 0.004), 0.025, T.c.z + ze - 0.02), r * 0.8)], mat, seg=6))
    k.add(tubo_var('ponte', [((-xe + R0 * sc[0] * 0.95, y, T.c.z + ze + 0.008), r), ((0, y - 0.006, T.c.z + ze + 0.016), r),
                             ((xe - R0 * sc[0] * 0.95, y, T.c.z + ze + 0.008), r)], mat, seg=6))


# ---------------------------------------------------------------- cappelli
def _cappello(k, T, tipo, colore=None):
    rx, ry, rz = T.r
    v = k.vol
    c = T.c
    q = T.q
    if tipo == 'lana':
        col = colore or 'm_lana_arancio'
        co, no = (0, -ry, 0.46 * rz), (0, 0.22 * rz, 2 * ry)
        k.add(guscio('berretto', c, None, col, 0.022, [(co, no)], _sotto(co, no), seg=24, anelli=16,
                     mappa=T.mappa(v + 0.012)))
        co2 = (co[0], co[1], co[2] + 0.07)
        sopra = _sotto(co2, no)
        sot = _sotto(co, no)
        k.add(guscio('risvolto', c, None, col, 0.024, [(co, no), (co2, no)], lambda p: sot(p) or not sopra(p),
                     seg=24, anelli=18, mappa=T.mappa(v + 0.024)))
        k.add(ellissoide('pompon', c + Vector((0, 0.01, rz + v + 0.05)), (0.06, 0.06, 0.055), col, seg=14))
    elif tipo == 'coppola':
        col = colore or 'm_coppola'
        z0 = 0.56 * rz
        r = (min(T.larghezza(z0) + 0.035, MEZZA_TESTA), min(T.profondita(z0) + 0.035, DIETRO_TESTA - 0.005), 0.15 * q)
        k.add(guscio('coppola', c + Vector((0, -0.004, z0 + v)), r, col, 0.02, [((0, 0, -0.035), Z)],
                     lambda p_: p_.z < -0.035, seg=24, anelli=14, rot=(math.radians(-9), 0, 0)))
        zv = z0 + v - 0.032
        k.add(ellissoide('visiera', c + Vector((0, -(T.profondita(zv) + 0.012), zv)), (0.135 * q, 0.042, 0.016),
                         col, seg=16, rot=(math.radians(20), 0, 0)))
        k.add(ellissoide('bottone_coppola', c + Vector((0, -0.024, z0 + v + 0.11 * q)), (0.018, 0.018, 0.011), col, seg=8))
    elif tipo == 'baseball':
        col = colore or 'stoffa_grigia'
        co, no = (0, 0, 0.30 * rz), (0, 0.12, 1)
        k.add(guscio('cappellino', c, None, col, 0.018, [(co, no)], _sotto(co, no), seg=24, anelli=16,
                     mappa=T.mappa(v + 0.014)))
        zv = 0.31 * rz + v
        k.add(ellissoide('visiera', c + Vector((0, -(T.profondita(zv) + 0.016), zv)), (0.16 * q, 0.056, 0.015), col,
                         seg=18, rot=(math.radians(36), 0, 0)))
        k.add(ellissoide('bottone', c + Vector((0, 0, rz + v + 0.014)), (0.018, 0.018, 0.01), col, seg=8))
    elif tipo == 'agente':
        col = colore or 'blu_agenti'
        z0 = 0.52 * rz                    # bordo basso della fascia (quota locale)
        a, b = T.larghezza(z0) + v + 0.012, T.profondita(z0) + v + 0.012
        cz = c.z + z0
        zc = c.z + rz + v + 0.035         # cima della cupola, sopra il cranio
        aa = min(a + 0.05, 0.29)
        # fascia scura, cupola blu che si allarga subito e sporge davanti, visiera nera lucida
        k.add(loft_z('fascia', [(cz, a, b, 0, 0.0), (cz + 0.06, a + 0.003, b + 0.003, 0, 0.0)], 'm_blu_scuro', seg=26))
        h = zc - (cz + 0.055)
        k.add(loft_z('cupola', [(cz + 0.055, a + 0.003, b + 0.003, 0, 0.0),
                                (cz + 0.055 + 0.35 * h, aa - 0.012, b + 0.02, 0, -0.01),
                                (zc - 0.03, aa, b + 0.024, 0, -0.01),
                                (zc - 0.008, aa - 0.026, b + 0.008, 0, -0.01),
                                (zc, 0, 0, 0, -0.01)], col, seg=26))
        k.add(ellissoide('visiera', (0, -(b - 0.004), cz + 0.004), (0.15 * q, 0.04, 0.013), 'm_cuoio_nero', seg=18,
                         rot=(math.radians(26), 0, 0)))
        # soggolo dorato sopra la visiera, coi due bottoncini (niente stemmi)
        pts = []
        for i in range(7):
            ang = math.radians(-60 + 120 * i / 6)
            pts.append(((a + 0.009) * math.sin(ang), -(b + 0.009) * math.cos(ang), cz + 0.024))
        k.add(tubo_var('soggolo', [(p, 0.0065) for p in pts], 'ottone', seg=6))
        for s in (0, 6):
            k.add(ellissoide('bottoncino', pts[s], (0.012,) * 3, 'ottone', seg=8))
    elif tipo == 'cuoco':
        col = colore or 'm_bianco_stoffa'
        z0 = 0.56 * rz + v * 0.4          # la fascia sta alta sul cranio: lo sbuffo si allarga a fungo
        a, b = T.larghezza(z0) + v + 0.012, T.profondita(z0) + v + 0.012
        cz = c.z + z0
        k.add(loft_z('fascia', [(cz, a, b), (cz + 0.075, a + 0.004, b + 0.004)], col, seg=26))
        # sbuffo pieghettato, alto e gonfio a fungo, con la cima tonda: come le visiere può passare di qualche
        # centimetro la larghezza della testa (fino a 0,59 m); profondo al massimo 0,49
        em = max(0.03, 0.276 - a)         # quanto si gonfia lo sbuffo (con le pieghe al massimo 0,59 m)
        sb = [(0.065, 0.0), (0.11, 0.35), (0.18, 0.62), (0.25, 0.86), (0.31, 1.0), (0.35, 0.92), (0.38, 0.62),
              (0.398, 0.25), (0.404, None)]
        k.add(loft_z('sbuffo', [(cz + zz, a + e * em, min(b + e * em * 0.6, 0.226)) if e is not None else (cz + zz, 0, 0)
                                for zz, e in sb], col, seg=36, pieghe=(8, 0.07)))


# ---------------------------------------------------------------- abiti
def _sopra(k, d):
    """Maglia, camicia, felpa, casacca, giacca da cuoco o della divisa: tronco, maniche, collo e particolari.
    d = dict(colore, maniche ('corte', 'gomito', 'lunghe', 'nessuna'), collo ('giro', 'colletto', 'cappuccio', 'zip',
    'coreana', 'polo'), orlo ('fuori', 'dentro', 'corto', 'lungo'), fascia, polsini, tasca ('marsupio', 'petto', 'due',
    'divisa'), bottoni (n, 'doppio'), zip, righe, spalline, larga)"""
    col = d['colore']
    g = k.davanti_abito + d.get('larga', 0)
    orlo = d.get('orlo', 'fuori')
    z0 = {'fuori': k.zt(0.10), 'dentro': k.z_vita - 0.01, 'corto': k.zt(0.22), 'lungo': k.zt(0.03)}.get(orlo, k.zt(0.10))
    svasa = 0.012 if orlo in ('fuori', 'lungo') and not d.get('fascia') else 0.0
    k.add(k.capo_tronco('maglia', z0, k.z_top, col, g=g, svasa=svasa))
    gb = g + svasa
    if d.get('fascia'):
        k.add(k.capo_tronco('fascia', z0 - 0.006, z0 + 0.055, d.get('fascia_colore', col), g=g + 0.01))
        gb = g + 0.01
    # maniche
    man = d.get('maniche', 'lunghe')
    for s in (-1, 1):
        rsp = k.r_braccio(k.x_sp) + g + 0.008
        if man != 'nascoste':
            k.add(ellissoide('spalla', (s * (k.x_sp - 0.012), 0, k.z_br), (rsp * 1.1, rsp, rsp * 0.95), col, seg=12,
                             anelli=7))
        _manica(k, s, man, col, g, d)
    # collo
    _collo(k, d.get('collo', 'giro'), col, g, d)
    # chiusure e tasche
    zc = k.z_mento - 0.01
    if d.get('zip'):
        k.add(k.pezza('zip', z0 + 0.005, zc, -3.5, 3.5, d.get('zip_colore', 'ferro_medio'), g + 0.002, 0.007))
        k.add(C.box(_id('cursore'), (0.022, 0.012, 0.04), k.punto_tronco(zc - 0.06, 0, g + 0.01), d.get('zip_colore', 'ferro_medio'),
                    smussa=0.004))
    bott = d.get('bottoni')
    if bott == 'doppio':
        for t in (0.46, 0.60, 0.74):
            for a in (-18, 18):
                k.add(k.bottone(k.zt(t), a, g + 0.008, d.get('bottoni_colore', 'plastica_bianca')))
        # lembo sovrapposto della giacca da cuoco
        k.add(k.pezza('lembo', z0 + 0.01, zc, -30, 6, col, g + 0.002, 0.008))
    elif bott:
        z1 = k.zt(0.86)
        zz = max(z0, k.z_vita) + 0.05
        k.add(k.pezza('abbottonatura', zz - 0.04, zc, -5.5, 5.5, col, g + 0.002, 0.007))
        for i in range(bott):
            k.add(k.bottone(z1 - (z1 - zz) * i / max(1, bott - 1), 0, g + 0.008, d.get('bottoni_colore', 'plastica_bianca')))
    tasca = d.get('tasca')
    if tasca == 'marsupio':
        k.add(k.pezza('tasca', k.zt(0.17), k.zt(0.40), -40, 40, col, gb + 0.004, 0.014))
        for s in (-1, 1):       # le bocche della tasca, ai lati
            k.add(k.pezza('bocca_tasca', k.zt(0.19), k.zt(0.37), s * 36, s * 41, 'm_nero_tuta', gb + 0.012, 0.004))
    if tasca in ('petto', 'due', 'divisa'):
        lati = (1, -1) if tasca in ('due', 'divisa') else (1,)
        for s in lati:
            a0, a1 = (12, 42) if s > 0 else (-42, -12)
            k.add(k.pezza('tasca', k.zt(0.55), k.zt(0.70), a0, a1, col, g + 0.003, 0.01))
            if tasca == 'divisa':
                k.add(k.pezza('patta', k.zt(0.68), k.zt(0.74), a0 - 1.5, a1 + 1.5, col, g + 0.01, 0.012))
                k.add(k.bottone(k.zt(0.705), (a0 + a1) / 2, g + 0.02, 'ottone', r=0.01))
    if d.get('spalline'):
        for s in (-1, 1):
            pts = []
            x0 = k.sez(k.z_mento)[0] + 0.02
            for i in range(5):
                x = x0 + (k.x_sp + 0.07 - x0) * i / 4
                pts.append(((s * x, 0.0, k.z_sopra(x, g + 0.008)), 0.032, 0.008))
            k.add(tubo_var('spallina', pts, col, seg=8, tappi=('tondo', 'piatto'), ref=(0, 0, 1)))
            k.add(ellissoide('bottone_spallina', Vector(pts[0][0]) + Vector((s * 0.015, 0, 0.008)), (0.011,) * 3, 'ottone', seg=8))
    if d.get('bande') and man == 'lunghe':
        for s in (-1, 1):
            x = k.x_go + 0.06
            r = k.r_braccio(x) + 0.012 + g + 0.004
            k.add(k.segmento_x('banda', s, x - 0.022, x + 0.022, r, r, d['bande']))
    righe = d.get('righe')
    if righe and man != 'nascoste':
        for s in (-1, 1):
            pts = []
            for i in range(5):
                x = k.x_sp + 0.02 + (k.x_po - k.x_sp - 0.06) * i / 4
                pts.append(((s * x, 0, k.z_br + k.r_braccio(x) + 0.012 + g), 0.016, 0.005))
            k.add(tubo_var('riga', pts, righe, seg=8, tappi=('piatto', 'piatto')))


def _manica(k, s, man, col, g, d):
    xs = k.x_sp - 0.03
    larga = 0.010 + g
    pol = d.get('polsini', col)
    if man == 'nessuna':
        x_pelle = k.x_sp - 0.03
    elif man == 'nascoste':         # sotto una giacca: solo il polso che spunta e la mano
        x_pelle = k.x_po - 0.06
    elif man == 'corte':
        x1 = k.x_sp + 0.85 * (k.x_go - k.x_sp)
        k.add(k.manicotto('manica', s, xs, x1, larga, col, extra1=larga + 0.008))
        k.add(k.segmento_x('orlo_manica', s, x1 - 0.026, x1, k.r_braccio(x1) + larga + 0.014, k.r_braccio(x1) + larga + 0.014, col))
        x_pelle = x1 - 0.04
    elif man == 'gomito':
        x1 = k.x_go + 0.03
        k.add(k.manicotto('manica', s, xs, x1, larga, col))
        r = k.r_braccio(x1) + larga + 0.014
        k.add(k.segmento_x('risvolto', s, x1 - 0.05, x1, r, r, col))
        x_pelle = x1 - 0.04
    else:
        x1 = k.x_po - 0.004
        k.add(k.manicotto('manica', s, xs, x1 - 0.03, larga, col))
        r = k.r_braccio(x1) + larga + 0.006
        k.add(k.segmento_x('polsino', s, x1 - 0.055, x1, r, r, pol))
        x_pelle = x1 - 0.03
    k.add(k.manicotto('braccio', s, x_pelle, k.x_po + 0.015, 0.0, k.pelle))
    _mano(k, s, d.get('guanti', k.pelle))


def _mano(k, s, mat):
    """Mano a manopola tonda, palmo in giù, col pollice staccato in avanti; finisce a x_dita."""
    m = k.ar ** 0.4
    x, z = k.x_po, k.z_br - 0.004
    L = k.x_dita - x
    rt = 0.056 * m                            # semilarghezza in punta: il tappo tondo sporge di 0,8 × rt
    xt = x + L - 0.8 * rt
    pts = [((s * (x - 0.01), 0, z), 0.040 * m, 0.034 * m), ((s * (x + 0.22 * L), 0, z), 0.062 * m, 0.046 * m),
           ((s * (x + 0.50 * L), 0, z - 0.002), 0.068 * m, 0.047 * m), ((s * xt, 0, z - 0.004), rt, 0.041 * m)]
    k.add(tubo_var('mano', pts, mat, seg=14, tappi=('piatto', 'tondo')))
    k.add(tubo_var('pollice', [((s * (x + 0.16 * L), -0.035 * m, z + 0.006), 0.027 * m),
                               ((s * (x + 0.28 * L), -0.076 * m, z + 0.002), 0.026 * m),
                               ((s * (x + 0.38 * L), -0.092 * m, z - 0.002), 0.024 * m)], mat, seg=10))


def _collo(k, collo, col, g, d):
    """Colletti grossi alla base della testa (il collo vero è nascosto dalla testa)."""
    zc = k.z_mento + 0.005
    cc = d.get('collo_colore', col)
    if collo == 'giro':
        k.add(k.giro('girocollo', zc - 0.012, g + 0.006, 0.016, cc, seg=20))
    elif collo in ('colletto', 'polo'):
        # fascia attorno al collo, aperta davanti, e le due punte grosse ripiegate sul petto
        rx, ry, cy = k.sez(zc)
        k.add(spessore(loft_z('colletto', [(zc - 0.03, rx + g + 0.016, ry + g + 0.016, 0, cy),
                                           (zc + 0.03, rx + g + 0.004, ry + g + 0.004, 0, cy + 0.004)], cc, seg=20, apertura=26), 0.01))
        for s in (-1, 1):
            p0 = k.punto_tronco(zc - 0.008, s * 30, g + 0.014)
            p1 = k.punto_tronco(zc - 0.10, s * 10, g + 0.012)
            k.add(tubo_var('punta_colletto', [(p0, 0.04, 0.006), ((p0 + p1) / 2, 0.032, 0.006), (p1, 0.012, 0.006)],
                           cc, seg=8, tappi=('piatto', 'tondo'), ref=(0, -1, 0)))
        if collo == 'polo':
            k.add(k.pezza('listino', k.zt(0.70), zc, -6, 6, col, g + 0.002, 0.007))
            for t in (0.78, 0.86):
                k.add(k.bottone(k.zt(t), 0, g + 0.008, 'plastica_bianca', r=0.01))
    elif collo in ('zip', 'coreana'):
        rx, ry, cy = k.sez(zc)
        k.add(spessore(loft_z('collo_alto', [(zc - 0.04, rx + g + 0.018, ry + g + 0.018, 0, cy),
                                             (zc + 0.035, rx + g + 0.008, ry + g + 0.008, 0, cy + 0.004)], cc, seg=20,
                              apertura=0.01), 0.01))
    elif collo == 'cappuccio':
        # cappuccio abbassato: un rotolo grosso attorno al collo e il sacco appoggiato sulla schiena, coi cordini
        k.add(k.giro('rotolo', zc - 0.005, g + 0.022, 0.034, col, seg=14, apertura=42, seg_tubo=10))
        rx, ry, cy = k.sez(k.zt(0.80))
        k.add(ellissoide('sacco', (0, cy + ry + 0.012, k.zt(0.74)), (0.15 * k.cp['s'], 0.045, 0.13), col, seg=16,
                         rot=(math.radians(-14), 0, 0)))
        for s in (-1, 1):
            p0 = k.punto_tronco(zc - 0.02, s * 30, g + 0.02)
            p1 = k.punto_tronco(k.zt(0.62), s * 14, g + 0.008)
            k.add(tubo_var('cordino', [(p0, 0.0065), ((p0 + p1) / 2 + Vector((0, -0.006, 0)), 0.0065), (p1, 0.0065)], 'm_suola', seg=6))
            k.add(ellissoide('puntale', p1 + Vector((0, -0.002, -0.016)), (0.009, 0.009, 0.018), 'm_suola', seg=8))


def _sotto_abito(k, d):
    """Pantaloni: d = dict(colore, tipo ('lunghi', 'tuta', 'corti'), riga, risvolto, bande)."""
    col = d['colore']
    k.add(k.capo_tronco('bacino', k.z_ing, k.z_vita + 0.045, col, g=0.005))
    tipo = d.get('tipo', 'lunghi')
    zs = [k.zt(0.14), k.zt(0.06), k.z_ing - 0.03, (k.z_ing + k.z_gin) / 2, k.z_gin, (k.z_gin + k.z_cav) / 2 + 0.02, k.z_cav + 0.01]
    z_orlo = 0.10 if tipo != 'tuta' else 0.115
    for s in (-1, 1):
        if tipo == 'corti':
            zz = [k.z_ing + 0.05, k.z_ing - 0.03, k.z_gin + 0.06]
            pts = [((s * k.x_gamba(z), 0, z), k.r_gamba(z) + 0.012 * (z < k.z_ing)) for z in zz]
            k.add(tubo_var('gamba', pts, col, seg=16, tappi=('piatto', 'piatto'), ref=(0, -1, 0)))
            pts = [((s * k.x_gamba(z), 0, z), k.r_gamba(z) * 0.84) for z in (k.z_gin + 0.08, k.z_gin, (k.z_gin + k.z_cav) / 2, k.z_cav - 0.03)]
            k.add(tubo_var('gamba_nuda', pts, k.pelle, seg=14, tappi=('piatto', 'piatto'), ref=(0, -1, 0)))
            continue
        pts = [((s * k.x_gamba(z), 0, z), k.r_gamba(z)) for z in zs]
        pts.append(((s * k.x_gamba(z_orlo), 0, z_orlo), k.r_gamba(z_orlo) * (0.9 if tipo == 'tuta' else 1.04)))
        k.add(tubo_var('gamba', pts, col, seg=16, tappi=('tondo', 'piatto'), ref=(0, -1, 0)))
        if tipo == 'tuta':      # elastico alla caviglia
            zz = (z_orlo, z_orlo + 0.04)
            k.add(tubo_var('elastico', [((s * k.x_gamba(z), 0, z), k.r_gamba(z) * 0.9 + 0.006) for z in zz], col, seg=16,
                           tappi=('piatto', 'piatto'), ref=(0, -1, 0)))
        else:                   # orlo
            zz = (z_orlo, z_orlo + 0.03)
            k.add(tubo_var('orlo', [((s * k.x_gamba(z), 0, z), k.r_gamba(z_orlo) * 1.04 + 0.007) for z in zz], d.get('orlo_colore', col),
                           seg=16, tappi=('piatto', 'piatto'), ref=(0, -1, 0)))
        if d.get('bande'):
            for zb in (k.z_gin - 0.06, k.z_gin - 0.13):
                zz = (zb - 0.022, zb + 0.022)
                k.add(tubo_var('banda', [((s * k.x_gamba(z), 0, z), k.r_gamba(z) + 0.006) for z in zz], d['bande'], seg=16,
                               tappi=('piatto', 'piatto'), ref=(0, -1, 0)))
        if d.get('riga'):
            # riga sul fianco esterno
            zz = [k.z_ing - 0.035, k.z_gin + 0.06, k.z_gin, (k.z_gin + k.z_cav) / 2, z_orlo + 0.05]
            pts = [((s * (k.x_gamba(z) + k.r_gamba(z) + 0.001), 0, z), 0.005, 0.017) for z in zz]
            k.add(tubo_var('riga', pts, d['riga'], seg=8, tappi=('piatto', 'piatto'), ref=(0, -1, 0)))


def _scarpe(k, d):
    """Scarpe grandi e tonde, a ciabattone: d = dict(colore, suola, lacci, tipo ('ginnastica', 'scarpe', 'scarponi',
    'zoccoli'))."""
    col = d.get('colore', 'm_cuoio')
    tipo = d.get('tipo', 'scarpe')
    suola = d.get('suola', {'ginnastica': 'm_suola', 'scarponi': 'gomma_nera', 'zoccoli': 'gomma_nera'}.get(tipo, 'm_cuoio_nero'))
    hs = {'ginnastica': 0.034, 'scarponi': 0.038, 'scarpe': 0.022, 'zoccoli': 0.032}[tipo]
    alto = 1.2 if tipo == 'scarponi' else 1.0
    for s in (-1, 1):
        x = s * k.x_cav
        pts = [((x, 0.05, hs + 0.058 * alto), 0.068, 0.058 * alto),
               ((x, 0.012, hs + 0.072 * alto), 0.083, 0.074 * alto),
               ((x, -0.075, hs + 0.06), 0.095, 0.066),
               ((x, -0.15, hs + 0.058), 0.09, 0.064)]
        k.add(tubo_var('scarpa', pts, col, seg=14, tappi=('tondo', 'tondo'), ref=(0, 0, 1)))
        # suola: segue la pianta della scarpa, piatta sotto e coi fianchi tondi
        hz = (hs + 0.008) / 2
        k.add(tubo_var('suola', [((x, 0.08, hz), 0.066, hz), ((x, 0.02, hz), 0.085, hz), ((x, -0.075, hz), 0.099, hz),
                                 ((x, -0.16, hz), 0.092, hz)], suola, seg=10, esp=5.0, tappi=('tondo', 'tondo'), ref=(0, 0, 1)))
        if tipo == 'ginnastica':
            # lacci grossi
            for i in range(3):
                y = -0.02 - 0.03 * i
                k.add(C.box(_id('laccio'), (0.074, 0.013, 0.013), (x, y - 0.005, hs + 0.128 - 0.016 * i), d.get('lacci', 'm_suola'),
                            smussa=0.003, seg=1, rot=(math.radians(-26), 0, 0)))
        if tipo == 'scarponi':
            k.add(tubo_var('collare_scarpone', [((x, 0.015, hs + 0.125), 0.072, 0.07), ((x, 0.015, hs + 0.15), 0.072, 0.07)],
                           col, seg=14, tappi=('piatto', 'piatto'), ref=(0, -1, 0)))


def _cintura(k, col, fibbia='ferro_medio'):
    z = k.z_vita + 0.012
    k.add(k.capo_tronco('cintura', z - 0.025, z + 0.025, col, g=0.016, seg=24))
    p = k.punto_tronco(z, 0, 0.022)
    k.add(C.box(_id('fibbia'), (0.08, 0.016, 0.058), p, fibbia, smussa=0.006, seg=1))
    return z


def _cravatta(k, col, g):
    zc = k.z_mento - 0.01
    p = k.punto_tronco(zc - 0.012, 0, g + 0.014)
    k.add(ellissoide('nodo', p, (0.028, 0.016, 0.03), col, seg=12))
    pts = []
    for i, t in enumerate((None, 0.74, 0.55, 0.36)):
        z = zc - 0.035 if t is None else k.zt(t)
        pts.append((k.punto_tronco(z, 0, g + 0.01), 0.026 + 0.012 * i, 0.006))
    k.add(tubo_var('cravatta', pts, col, seg=8, tappi=('piatto', 'tondo'), ref=(0, -1, 0)))


def _giacca(k, d):
    """Capo aperto davanti sopra la maglia: d = dict(tipo ('camice', 'giacca', 'gilet', 'cardigan', 'cappotto'), colore)."""
    tipo = d['tipo']
    col = d['colore']
    g = k.davanti_abito + 0.018
    zt_ = k.z_top
    zc = k.z_mento - 0.005
    if tipo == 'gilet':
        za = k.zt(0.52)
        ap = lambda z: 0 if z < za else min(46, (z - za) / (zc - za) * 46)
        k.add(k.capo_tronco('gilet', k.zt(0.20), zt_ - 0.004, col, g=g - 0.004, apertura=ap, sp=0.012, seg=24))
        k.add(k.capo_tronco('gilet_orlo', k.zt(0.195), k.zt(0.26), col, g=g + 0.004, seg=24))
        for t in (0.30, 0.40, 0.50):
            k.add(k.bottone(k.zt(t), 0, g + 0.006, d.get('bottoni_colore', 'm_cuoio_nero'), r=0.011))
        return
    orlo = {'camice': k.z_gin + 0.01, 'giacca': k.zt(0.0), 'cardigan': k.z_ing - 0.05, 'cappotto': k.z_gin + 0.03}[tipo]
    chiusa = {'camice': k.zt(0.40), 'giacca': k.zt(0.36), 'cardigan': k.zt(0.40), 'cappotto': k.zt(0.58)}[tipo]
    aperto_sotto = {'camice': 22, 'giacca': 16, 'cardigan': 16, 'cappotto': 8}[tipo]
    aperto_su = {'camice': 44, 'giacca': 42, 'cardigan': 42, 'cappotto': 36}[tipo]

    def apertura(z):
        if z <= chiusa:
            t = (chiusa - z) / max(0.01, chiusa - orlo)
            return 5 + (aperto_sotto - 5) * t
        t = (z - chiusa) / (zt_ - chiusa)
        return 5 + (aperto_su - 5) * t ** 1.2

    # sezioni: sopra il fondo del fagiolo lo segue, sotto si allarga a campana attorno alle gambe
    zb = k.zt(0.16)
    zs = [orlo, (orlo + zb) / 2, zb] + [k.zt(t[0]) for t in TRONCO[3:]] + [zt_ + 0.002]
    zs = sorted({round(z, 4) for z in zs if orlo <= z <= zt_ + 0.003})
    sez = []
    for z in zs:
        rx, ry, cy = k.sez(min(max(z, zb), zt_))
        if z < zb:
            t = (zb - z) / max(0.01, zb - orlo)
            rx += 0.01 * t
            ry += 0.012 * t
            if z < k.z_ing:
                rx = max(rx, k.x_gamba(z) + k.r_gamba(z) + 0.02)
                ry = max(ry, k.r_gamba(z) + 0.05)
        e = g + (0.004 if z > k.zt(0.85) else 0)
        ry_ = min(ry + e, 0.25 + cy, 0.24 - cy)
        sez.append((z, min(rx + e, 0.268), ry_, 0, cy))
    ob = loft_z(tipo, sez, col, seg=20, apertura=[apertura(s[0]) for s in sez])
    k.add(spessore(ob, 0.012))
    # maniche lunghe un po' larghe
    for s in (-1, 1):
        rsp = k.r_braccio(k.x_sp) + g + 0.01
        k.add(ellissoide('spalla_giacca', (s * (k.x_sp - 0.012), 0, k.z_br + 0.002), (rsp * 1.1, rsp, rsp * 0.97), col, seg=12,
                         anelli=7))
        x1 = k.x_po - 0.03
        k.add(k.manicotto('manica_giacca', s, k.x_sp - 0.03, x1, g + 0.014, col, extra1=g + 0.018))
        r = k.r_braccio(x1) + g + 0.024
        k.add(k.segmento_x('polsino_giacca', s, x1 - 0.03, x1, r, r, d.get('polsini', col)))
    # baveri grossi lungo lo spacco, dal collo al punto di chiusura
    for s in (-1, 1):
        pts = []
        for i in range(5):
            z = chiusa + (zc - chiusa) * i / 4
            a = s * (apertura(z) + 7)
            q_ = k.punto_tronco(z, a, g + 0.012)
            q_.y = max(q_.y, -0.252)        # sulla pancia del tondo il bavero non deve passare la profondità
            pts.append((q_, (0.024 + 0.022 * math.sin(math.pi * min(1, i / 3.2))), 0.006))
        k.add(tubo_var('bavero', pts, d.get('bavero', col), seg=6, tappi=('tondo', 'tondo'), ref=(0, -1, 0)))
    # collo dietro
    rx, ry, cy = k.sez(zc)
    k.add(spessore(loft_z('collo_giacca', [(zc - 0.04, rx + g + 0.02, ry + g + 0.02, 0, cy + 0.006),
                                           (zc + 0.03, rx + g + 0.006, ry + g + 0.006, 0, cy + 0.01)], d.get('bavero', col),
                                          seg=20, apertura=62), 0.012))
    # tasche
    if tipo in ('camice', 'cappotto', 'cardigan'):
        for s in (-1, 1):
            zz = (orlo + zb) / 2 + 0.03 if tipo != 'cardigan' else k.zt(0.10)
            rx, ry, cy = k.sez(zb)
            p = Vector((s * rx * 0.55, cy - min(ry + g + 0.024, 0.236), zz))
            k.add(C.box(_id('tasca_bassa'), (0.12, 0.014, 0.12), p, col, smussa=0.008, seg=1, rot=(0, 0, s * math.radians(16))))
    if tipo in ('camice', 'giacca'):
        p = k.punto_tronco(k.zt(0.62), 30, g + 0.014)
        k.add(C.box(_id('taschino'), (0.085, 0.012, 0.065), p, col, smussa=0.005, seg=1, rot=(0, 0, math.radians(26))))
        if tipo == 'camice':
            k.add(C.cil(_id('penna'), 0.008, 0.075, p + Vector((-0.014, -0.006, 0.035)), 'plastica_blu'))
        else:
            k.add(ellissoide('pochette', p + Vector((0.004, -0.005, 0.034)), (0.028, 0.008, 0.02), d.get('pochette', 'm_camicia_bianca'), seg=10))
    if tipo in ('giacca', 'cappotto', 'cardigan'):
        for z in ((chiusa, chiusa - 0.09) if tipo == 'giacca' else (chiusa, chiusa - 0.1, chiusa - 0.2)):
            k.add(k.bottone(z, 7, g + 0.012, d.get('bottoni_colore', 'm_cuoio_nero'), r=0.014))


def _grembiule(k, d):
    """d = dict(tipo ('vita', 'pettorina'), colore)."""
    col = d['colore']
    tipo = d['tipo']
    g = k.davanti_abito + 0.03
    z1 = k.z_vita + 0.03 if tipo == 'vita' else k.zt(0.74)
    z0 = k.z_gin - 0.02
    zb = k.zt(0.16)
    zs = [z0, (z0 + k.z_ing) / 2, k.z_ing, zb] + [k.zt(t[0]) for t in TRONCO[3:]] + [k.z_vita, z1]
    zs = sorted({round(z, 4) for z in zs if z0 <= z <= z1})
    sez = []
    for z in zs:
        rx, ry, cy = k.sez(max(z, zb))
        if z < zb:
            rx = max(rx, k.x_gamba(z) + k.r_gamba(z))
            ry = max(ry, k.r_gamba(z) + 0.03)
        sez.append((z, min(rx + g, 0.272), min(ry + g, 0.252 + cy), 0, cy))
    # sotto la vita il telo avvolge il davanti delle gambe; la pettorina, più stretta, è un secondo pezzo
    basso = [s for s in sez if s[0] <= k.z_vita + 0.031]
    k.add(spessore(loft_z('grembiule', basso, col, seg=18, settore=(-70, 70)), 0.01))
    if tipo == 'pettorina':
        alto = [s for s in sez if s[0] >= k.z_vita - 0.001]
        k.add(spessore(loft_z('pettorina', alto, col, seg=10, settore=(-38, 38)), 0.01))
        # spallacci dietro il collo
        for s in (-1, 1):
            p0 = k.punto_tronco(k.zt(0.73), s * 34, g + 0.004)
            p1 = k.punto_tronco(k.z_mento, s * 60, 0.016)
            p2 = k.punto_tronco(k.z_mento - 0.01, s * 140, 0.016)
            p3 = k.punto_tronco(k.z_vita + 0.02, s * 160, 0.024)
            k.add(tubo_var('spallaccio', [(p0, 0.018, 0.005), (p1, 0.018, 0.005), (p2, 0.018, 0.005),
                                          (p3, 0.018, 0.005)], col, seg=8, tappi=('piatto', 'piatto'), ref=(0, 0, 1)))
        k.add(k.pezza('tasca_pettorina', k.zt(0.50), k.zt(0.64), -24, 24, col, g + 0.012, 0.01))
    # laccio in vita
    k.add(k.capo_tronco('laccio', k.z_vita, k.z_vita + 0.035, col, g=min(g - 0.008, 0.272 - k.sez(k.z_vita + 0.035)[0]), seg=24))


# ---------------------------------------------------------------- accessori
def _accessori(k, T, lista, g):
    zv = k.z_vita + 0.012
    zc = k.z_mento - 0.01
    for a in lista:
        if a == 'stetoscopio':
            pts = [k.punto_tronco(k.zt(0.52), 16, g + 0.03), k.punto_tronco(k.zt(0.70), 22, g + 0.03),
                   k.punto_tronco(zc, 40, g + 0.03), Vector((0.07, 0.10, zc + 0.03)),
                   Vector((-0.07, 0.10, zc + 0.03)), k.punto_tronco(zc, -40, g + 0.03),
                   k.punto_tronco(k.zt(0.70), -22, g + 0.03), k.punto_tronco(k.zt(0.58), -18, g + 0.03)]
            k.add(tubo_var('stetoscopio', [(p, 0.010) for p in pts], 'plastica_nera', seg=8))
            k.add(C.cil(_id('campana'), 0.032, 0.018, pts[0] + Vector((0, -0.006, -0.026)), 'inox', asse='Y', seg=14))
            for s in (-1, 1):
                q = pts[-1] + Vector((s * 0.022, 0, -0.045))
                k.add(tubo_var('auricolare', [(pts[-1], 0.006), (q, 0.006)], 'inox', seg=6))
                k.add(ellissoide('olivetta', q, (0.011,) * 3, 'plastica_nera', seg=8))
        elif a in ('badge', 'badge_collo'):
            if a == 'badge':
                p = k.punto_tronco(k.zt(0.56), -28, g + 0.03)
            else:
                p = k.punto_tronco(k.zt(0.52), 0, g + 0.034)
                for s in (-1, 1):
                    q0 = k.punto_tronco(zc, s * 36, g + 0.014)
                    q1 = k.punto_tronco(k.zt(0.72), s * 14, g + 0.022)
                    k.add(tubo_var('cordino_badge', [(q0, 0.006), (q1, 0.006), (p + Vector((s * 0.012, 0, 0.055)), 0.006)],
                                   'plastica_blu', seg=6))
            k.add(C.box(_id('badge'), (0.075, 0.01, 0.10), p, 'targhetta', smussa=0.005, seg=1))
            k.add(C.box(_id('badge_fascia'), (0.077, 0.012, 0.026), p + Vector((0, 0, 0.036)), 'plastica_blu', smussa=0))
            k.add(C.box(_id('badge_foto'), (0.028, 0.012, 0.032), p + Vector((-0.015, 0, -0.006)), 'azzurro', smussa=0))
        elif a == 'radio':
            # radio grossa sul fianco destro, con l'antenna gommata e il display
            ang = -40
            p = k.punto_tronco(zv - 0.02, ang, 0.05)
            rot = (0, 0, math.radians(ang))
            k.add(C.box(_id('radio'), (0.075, 0.05, 0.15), p, 'plastica_nera', smussa=0.014, seg=2, rot=rot))
            k.add(C.cil(_id('antenna'), 0.011, 0.09, p + Vector((0.012, 0, 0.115)), 'gomma_nera', seg=10))
            k.add(ellissoide('punta_antenna', p + Vector((0.012, 0, 0.16)), (0.013,) * 3, 'gomma_nera', seg=10, anelli=5))
            k.add(C.cil(_id('manopola'), 0.013, 0.02, p + Vector((-0.016, 0, 0.083)), 'gomma_nera', seg=10))
            dirf = Vector((math.sin(math.radians(ang)), -math.cos(math.radians(ang)), 0))
            k.add(C.box(_id('display'), (0.045, 0.012, 0.032), p + dirf * 0.025 + Vector((0, 0, 0.03)), 'schermo_verde',
                        smussa=0, rot=rot))
        elif a == 'chiavi':
            # mazzo grosso sul fianco sinistro: anello, moschettone e tre chiavi
            ang = 50
            p = k.punto_tronco(zv, ang, 0.03)
            dirx = Vector((math.cos(math.radians(ang)), -math.sin(math.radians(ang)), 0))
            k.add(anello('anello_chiavi', p + Vector((0, 0, -0.045)), 0.038, 0.0065, 'acciaio_anello',
                         normale=(math.sin(math.radians(ang)), -math.cos(math.radians(ang)), 0), seg=14))
            k.add(C.box(_id('moschettone'), (0.016, 0.016, 0.05), p, 'acciaio_anello', smussa=0.004, seg=1))
            for dx, ry_ in ((-0.03, 18), (0.0, -4), (0.03, -22)):
                q = p + dirx * dx + Vector((0, 0, -0.115))
                k.add(C.box(_id('chiave'), (0.022, 0.008, 0.09), q, 'ottone', smussa=0.002, seg=1,
                            rot=(0, math.radians(ry_), math.radians(ang))))
                k.add(C.cil(_id('testa_chiave'), 0.022, 0.01, q + Vector((0, 0, 0.05)), 'ottone', asse='Y', seg=10))
        elif a in ('borsa', 'borsa_attrezzi'):
            grande = a == 'borsa_attrezzi'
            col = 'm_tela_attrezzi' if grande else 'm_borsa_rossa'
            # tracolla dalla spalla destra al fianco sinistro, davanti e dietro
            zb = k.zt(0.10 if grande else 0.22)
            xb = min(k.sez(zb + 0.08)[0] + (0.05 if grande else 0.035), 0.275 - (0.062 if grande else 0.036))
            for lato in (1, -1):
                pts = []
                for i in range(7):
                    t = i / 6
                    z = zc - 0.02 + (zb + 0.14 - zc) * t
                    a0 = -55 if lato > 0 else -125
                    a1 = 70 if lato > 0 else 110
                    pts.append(k.punto_tronco(z, a0 + (a1 - a0) * t, g + (0.016 if grande else 0.012)))
                for p_ in pts:
                    p_.x = max(-0.262, min(0.262, p_.x))
                pts[0] = Vector((-k.x_sp + 0.05, 0.0, k.z_spalla(k.x_sp - 0.05) + 0.03))
                pts[-1] = Vector((xb, 0.0, zb + 0.12))
                k.add(tubo_var('tracolla', [(p, 0.024, 0.006) if grande else (p, 0.015, 0.005) for p in pts],
                               'm_cuoio_nero' if grande else col, seg=6, tappi=('piatto', 'piatto')))
            if grande:
                k.add(C.box(_id('borsa'), (0.12, 0.34, 0.2), (xb, 0.01, zb), col, smussa=0.04, seg=3))
                k.add(C.box(_id('bordo_borsa'), (0.125, 0.345, 0.032), (xb, 0.01, zb + 0.07), 'gomma_nera', smussa=0.012))
                k.add(C.cil(_id('manico_martello'), 0.014, 0.2, (xb + 0.02, -0.08, zb + 0.14), 'legno_chiaro', smussa=0.004))
                k.add(C.box(_id('testa_martello'), (0.035, 0.1, 0.035), (xb + 0.02, -0.08, zb + 0.245), 'ferro_scuro', smussa=0.006))
                k.add(C.cil(_id('cacciavite'), 0.016, 0.08, (xb - 0.02, 0.06, zb + 0.12), 'plastica_gialla', smussa=0.004))
                k.add(C.cil(_id('punta_cacciavite'), 0.006, 0.06, (xb - 0.02, 0.06, zb + 0.18), 'inox'))
                k.add(C.cil(_id('chiave_inglese'), 0.009, 0.14, (xb - 0.015, -0.01, zb + 0.12), 'inox', smussa=0.003))
                k.add(C.box(_id('testa_chiave_inglese'), (0.035, 0.014, 0.045), (xb - 0.015, -0.01, zb + 0.2), 'inox', smussa=0.004))
            else:
                k.add(C.box(_id('borsa'), (0.07, 0.24, 0.17), (xb, 0.0, zb), col, smussa=0.03, seg=3))
                k.add(C.box(_id('patta_borsa'), (0.076, 0.245, 0.07), (xb, 0.0, zb + 0.055), col, smussa=0.02, seg=3))
                k.add(C.box(_id('chiusura_borsa'), (0.08, 0.03, 0.024), (xb, 0.0, zb + 0.03), 'ottone', smussa=0.004))
        elif a == 'occhiali_lavoro':
            # occhialoni protettivi alzati sulla fronte, con l'elastico attorno alla testa
            rx, ry, rz = T.r
            zo = 0.42 * rz
            p = T.c + Vector((0, -(T.profondita(zo) + k.vol + 0.002), zo))
            k.add(ellissoide('occhialoni', p, (0.13 * T.q, 0.03, 0.038), 'vetro_lente', seg=16, rot=(math.radians(-38), 0, 0)))
            pts = []
            for i in range(18):
                a_ = TAU * i / 18
                zl = zo + 0.06 * rz * (1 - math.cos(a_)) * -0.5 + 0.0
                pts.append((T.c + Vector(((T.larghezza(zl) + k.vol + 0.006) * math.sin(a_),
                                          -(T.profondita(zl) + k.vol + 0.004) * math.cos(a_), zl)),
                            0.008, 0.014))
            k.add(tubo_var('elastico_occhialoni', pts, 'gomma_nera', seg=6, chiuso=True))
        elif a == 'orecchini':
            for s in (-1, 1):
                ze = T.z_occhi - 0.09 * T.q
                k.add(ellissoide('orecchino', (s * (T.larghezza(ze) + 0.008), 0.016, T.c.z + ze), (0.013,) * 3, 'ottone', seg=8))
        elif a == 'orologio':
            x = k.x_po - 0.03
            r = k.r_braccio(x) + 0.006
            k.add(k.segmento_x('cinturino', 1, x - 0.015, x + 0.015, r, r, 'm_cuoio'))
            k.add(C.cil(_id('quadrante'), 0.024, 0.012, (x, 0, k.z_br + r + 0.004), 'inox', smussa=0.003, seg=14))
        elif a == 'fazzoletto':
            p = k.punto_tronco(zc - 0.03, 0, 0.035)
            k.add(ellissoide('fazzoletto', p, (0.05, 0.025, 0.045), 'stoffa_rossa', seg=10))


# ---------------------------------------------------------------- il personaggio
def personaggio(nome, altezza=1.65, corporatura='media', pelle='pelle_2', capelli=('corti', 'capelli_castani'),
                faccia=None, abiti=None, accessori=()):
    """Costruisce un personaggio intero e lo fonde in un'unica mesh (vedi il commento in testa al file)."""
    k = Corpo(altezza, corporatura, pelle)
    # il cranio si stringe se i capelli sono gonfi ai lati (l'altezza della testa resta quella della corporatura)
    lato = max(LATO_CAPELLI[capelli[0]], 0.05 if (faccia or {}).get('orecchie') == 'grandi' else 0.0)
    k.rt = (min(k.rt[0], MEZZA_TESTA - lato), k.rt[1], k.rt[2])
    faccia = dict(faccia or {})
    abiti = dict(abiti or {})
    faccia.setdefault('peli', capelli[1])
    if 'mascella' in faccia:
        k.mascella = faccia['mascella']
    T = _testa(k, capelli, faccia, abiti.get('cappello'))
    if abiti.get('cappello'):
        cap = abiti['cappello']
        _cappello(k, T, *(cap if isinstance(cap, tuple) else (cap,)))
    sopra = dict(abiti.get('sopra', dict(colore='stoffa_grigia')))
    if abiti.get('giacca') and abiti['giacca']['tipo'] != 'gilet':
        sopra['maniche'] = 'nascoste'
    _sopra(k, sopra)
    _sotto_abito(k, abiti.get('sotto', dict(colore='m_jeans')))
    if abiti.get('cintura'):
        _cintura(k, abiti['cintura'])
    _scarpe(k, abiti.get('scarpe', {}))
    g = k.davanti_abito + sopra.get('larga', 0)
    if abiti.get('cravatta'):
        _cravatta(k, abiti['cravatta'], g)
    if abiti.get('giacca'):
        _giacca(k, abiti['giacca'])
        g += 0.02
    if abiti.get('grembiule'):
        _grembiule(k, abiti['grembiule'])
    _accessori(k, T, accessori, g)
    ob = C.unisci(nome, k.p, (0, 0, 0), angolo_liscio=50)
    # per i corpi niente normali pesate sulle facce grandi: con pochi poligoni appiattirebbero teste e riccioli
    ob.modifiers.remove(ob.modifiers['Normali'])
    MISURE[nome] = dict(altezza=altezza, testa=2 * k.rt[2], mento=k.z_mento, occhi=k.zc + T.z_occhi, inguine=k.z_ing,
                        ginocchio=k.z_gin, braccia=k.z_br, spalla=k.x_sp, gomito=k.x_go, polso=k.x_po, dita=k.x_dita)
    return ob


def triangoli(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


# ---------------------------------------------------------------- divise condivise
def abiti_agente():
    """Divisa blu generica dell'agente penitenziario (niente stemmi né scritte): giacca con spalline e tasche
    a patta, pantaloni blu scuro con la riga, cinturone nero, berretto con visiera."""
    return dict(
        sopra=dict(colore='blu_agenti', maniche='lunghe', collo='colletto', collo_colore='m_azzurro_divisa', orlo='dentro',
                   bottoni=5, bottoni_colore='ottone', tasca='divisa', spalline=True),
        sotto=dict(colore='m_blu_scuro', riga='m_azzurro_divisa'),
        cintura='m_cuoio_nero',
        scarpe=dict(colore='m_cuoio_nero', tipo='scarpe'),
        cappello='agente',
    ), ['radio', 'chiavi']
