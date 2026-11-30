# Personaggi · il costruttore del corpo condiviso da M1 (detenuti), M2 (agente) e M3 (personaggi non giocanti).
# Non è un asset: il nome non comincia con lettera+numero, così genera.py non lo prende per un oggetto dell'elenco.
#
# Cartone: testa grande (circa 1/5 dell'altezza), mani a manopola con il pollice, piedi grossi, faccia semplice
# (occhi, sopracciglia, naso, orecchie, bocca) e capelli a volumi. Gli abiti sono gusci sopra il corpo, con orli,
# colletti e tasche in rilievo: niente texture.
#
# Ogni personaggio è UNA mesh (le parti fuse con C.unisci, più materiali), pronta per l'auto-rig di Mixamo:
#   - T-pose: braccia orizzontali e staccate dal corpo, palmi in giù, pollice in avanti; gambe un po' divaricate;
#   - origine a terra fra i piedi, sotto le caviglie; guarda verso -Y; la sua destra è verso -X;
#   - altezza = cima del cranio (capelli e cappello possono aggiungere qualche centimetro).
#
# personaggio(nome, altezza, corporatura, pelle, capelli, faccia, abiti, accessori) → oggetto
#   corporatura: 'magra', 'media', 'robusta', 'tonda' (con la pancia), 'donna'
#   capelli:     (taglio, colore); taglio fra 'rasati', 'corti', 'pettinati', 'ricci', 'afro', 'calvo', 'raccolti', 'caschetto'
#   faccia:      dict(occhi, sopracciglia, naso, bocca, barba, baffi, occhiali, mascella, peli)
#   abiti:       dict(sopra, sotto, scarpe, giacca, grembiule, cintura, cravatta, cappello) — vedi le funzioni qui sotto
#   accessori:   'stetoscopio', 'badge', 'badge_collo', 'radio', 'chiavi', 'borsa', 'borsa_attrezzi', 'occhiali_lavoro',
#                'orecchini', 'orologio', 'fazzoletto'
import math
import bmesh
from mathutils import Vector, Euler
import comune as C

C.colori({
    'm_bocca':          ('#8A4334', 0.70, 0),
    'm_pupilla':        ('#2A2421', 0.30, 0),
    'm_rasato':         ('#4B3E37', 0.90, 0),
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


def guscio(nome, c, r, mat, sp, tagli=(), togli=None, seg=18, anelli=12, deforma=None, rot=(0, 0, 0)):
    """Calotta: ellissoide tagliato lungo dei piani (in coordinate locali), tolte le facce dove togli(p) è vero,
    con lo spessore sp verso dentro (capelli, berretti, barbe)."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=anelli, radius=1.0)
    for v in bm.verts:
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


# ---------------------------------------------------------------- proporzioni
CORPORATURE = {
    #           spalle tronco fianchi arti pancia petto collo
    'magra':   (0.88, 0.86, 0.92, 0.84, 0.000, 0, 0.88),
    'media':   (1.00, 1.00, 1.00, 1.00, 0.000, 0, 1.00),
    'robusta': (1.22, 1.20, 1.10, 1.26, 0.025, 0, 1.30),
    'tonda':   (1.02, 1.10, 1.12, 1.05, 0.060, 0, 1.05),
    'donna':   (0.86, 0.84, 1.08, 0.84, 0.000, 1, 0.86),
}

# sezioni del tronco di un corpo medio alto 1,75 m: quota, semilarghezza, semiprofondità, centro y, chi le allarga
TRONCO = [
    (0.700, 0.120, 0.090, 0.000, 'f'),
    (0.735, 0.158, 0.112, 0.000, 'f'),
    (0.800, 0.172, 0.120, 0.000, 'f'),
    (0.880, 0.168, 0.118, 0.000, 'f'),
    (0.960, 0.160, 0.114, 0.000, 't'),
    (1.050, 0.166, 0.118, 0.000, 't'),
    (1.140, 0.180, 0.124, 0.000, 't'),
    (1.220, 0.194, 0.122, 0.000, 's'),
    (1.275, 0.190, 0.110, 0.004, 's'),
    (1.315, 0.148, 0.090, 0.008, 's'),
    (1.340, 0.085, 0.066, 0.010, 's'),
]

# quanto i capelli alzano la cima della testa (per appoggiarci i cappelli)
VOLUME = {'rasati': 0.006, 'corti': 0.018, 'pettinati': 0.03, 'ricci': 0.045, 'afro': 0.05, 'calvo': 0.004,
          'raccolti': 0.018, 'caschetto': 0.02}


class Corpo:
    def __init__(self, altezza, corporatura, pelle):
        self.p = []
        self.u = u = altezza / 1.75
        sp, tr, fi, ar, pa, pe, co = CORPORATURE[corporatura]
        self.f = {'s': sp, 't': tr, 'f': fi}
        self.ar, self.pancia, self.petto, self.kcollo = ar, pa, pe, co
        self.pelle = pelle
        self.ut = ut = u * 1.09                            # la testa è un po' più grande del vero, da cartone
        self.rt = (0.138 * ut, 0.148 * ut, 0.170 * ut)    # semiassi del cranio
        self.zc = altezza - self.rt[2]                     # centro della testa
        self.z_br = 1.255 * u                              # asse delle braccia
        self.x_sp = 0.19 * u * sp                          # spalla, gomito, polso
        self.x_go = self.x_sp + 0.25 * u
        self.x_po = self.x_go + 0.23 * u
        self.z_vita = 0.96 * u
        self.z_anca, self.x_anca = 0.80 * u, 0.09 * u * fi
        self.z_cav, self.x_cav = 0.11 * u, 0.145 * u * fi  # caviglia
        self.z_top = TRONCO[-1][0] * u                     # cima del tronco
        self.vol = 0.0
        self.mascella = 0.18
        self.davanti_abito = 0.008                         # di quanto la maglia sta fuori dal corpo

    # ---- misure del tronco
    def sez(self, z):
        """Sezione del tronco alla quota z: (semilarghezza, semiprofondità, centro y)."""
        zz = z / self.u
        T = TRONCO
        i = 0
        while i < len(T) - 2 and zz > T[i + 1][0]:
            i += 1
        a, b = T[i], T[i + 1]
        t = min(1.0, max(0.0, (zz - a[0]) / (b[0] - a[0])))
        fa, fb = self.f[a[4]], self.f[b[4]]
        rx = (a[1] * fa * (1 - t) + b[1] * fb * t) * self.u
        dy = lambda f: 1 + (f - 1) * 0.8
        ry = (a[2] * dy(fa) * (1 - t) + b[2] * dy(fb) * t) * self.u
        cy = (a[3] * (1 - t) + b[3] * t) * self.u
        g = math.exp(-((zz - 1.0) / 0.13) ** 2) * self.pancia * self.u
        rx += 0.5 * g
        ry += g
        cy -= 0.9 * g
        g2 = math.exp(-((zz - 1.15) / 0.05) ** 2) * self.petto * self.u
        ry += 0.022 * g2
        cy -= 0.018 * g2
        return rx, ry, cy

    def punto_tronco(self, z, ang, g=0.0):
        """Punto sulla superficie del tronco (più g) alla quota z e all'angolo ang (gradi, 0 = davanti, 90 = +X)."""
        rx, ry, cy = self.sez(z)
        a = math.radians(ang)
        return Vector(((rx + g) * math.sin(a), cy - (ry + g) * math.cos(a), z))

    def x_gamba(self, z):
        t = (self.z_anca - z) / (self.z_anca - self.z_cav)
        return self.x_anca + (self.x_cav - self.x_anca) * t

    def r_gamba(self, z):
        """Raggio della gamba (con i pantaloni) alla quota z."""
        k = (self.ar + self.f['f']) / 2 * self.u
        zz = z / self.u
        prof = [(0.10, 0.066), (0.28, 0.072), (0.44, 0.074), (0.62, 0.085), (0.82, 0.094)]
        r = prof[-1][1] * k
        for (z0, r0), (z1, r1) in zip(prof, prof[1:]):
            if zz <= z1:
                t = max(0.0, (zz - z0) / (z1 - z0))
                r = (r0 + (r1 - r0) * t) * k
                break
        if zz > 0.70:       # in cima la coscia resta dentro il bacino, sennò buca la maglia sui fianchi
            r = min(r, self.sez(max(z, 0.735 * self.u))[0] - self.x_gamba(z) - 0.008 * self.u)
        return r

    def r_braccio(self, x):
        x = abs(x)
        k = self.ar * self.u
        if x <= self.x_go:
            t = max(0.0, (x - self.x_sp) / (self.x_go - self.x_sp))
            return (0.056 + (0.047 - 0.056) * t) * k
        t = min(1.0, (x - self.x_go) / (self.x_po - self.x_go))
        return (0.047 + (0.038 - 0.047) * t) * k

    # ---- pezzi
    def add(self, *obs):
        self.p.extend(obs)

    def capo_tronco(self, nome, z0, z1, mat, g=0.008, svasa=0.0, apertura=None, settore=None, tappi=(True, True), sp=0.0, seg=20):
        """Guscio del tronco fra le quote z0 e z1, g fuori dalla pelle; svasa allarga l'orlo in basso."""
        zs = [z0] + [t[0] * self.u for t in TRONCO if z0 + 0.01 < t[0] * self.u < z1 - 0.01] + [z1]
        sez = []
        aper = []
        for z in zs:
            rx, ry, cy = self.sez(z)
            e = g + svasa * max(0.0, 1 - (z - z0) / (0.12 * self.u))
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
        n = max(2, int((z1 - z0) / 0.04) + 1)
        sez = []
        for i in range(n + 1):
            z = z0 + (z1 - z0) * i / n
            rx, ry, cy = self.sez(z)
            sez.append((z, rx + g, ry + g, 0, cy))
        seg = max(2, int(abs(a1 - a0) / 8))
        ob = loft_z(nome, sez, mat, seg=seg, settore=(a0, a1))
        return spessore(ob, sp)

    def bottone(self, z, ang, g, mat='plastica_bianca', r=0.009):
        p = self.punto_tronco(z, ang, g + 0.002)
        a = math.radians(ang)
        ob = C.cil(_id('bottone'), r * self.u, 0.008, p, mat, asse='Y', seg=8)
        ob.rotation_euler = (math.pi / 2, 0, a)
        return ob

    def segmento_x(self, nome, s, x0, x1, r0, r1, mat, tappi=('piatto', 'piatto'), dz=0.0, seg=12, ru=None):
        """Tratto di braccio lungo X (lato s = +1 o -1) fra x0 e x1, raggi da r0 a r1."""
        k0 = ru[0] / r0 if ru else 1
        k1 = ru[1] / r1 if ru else 1
        return tubo_var(nome, [((s * x0, 0, self.z_br + dz), r0 * k0, r0), ((s * x1, 0, self.z_br + dz), r1 * k1, r1)],
                        mat, seg=seg, tappi=tappi)


# ---------------------------------------------------------------- testa e faccia
class Testa:
    def __init__(self, k):
        self.k = k
        self.c = Vector((0, 0, k.zc))
        self.r = k.rt
        self.m = k.mascella

    def deforma(self, p, r=None):
        """Mascella più stretta e nuca che rientra: si applica al cranio e ai gusci che lo seguono."""
        r = r or self.r
        if p.z >= 0:
            return p
        f = min(1.0, -p.z / r[2]) ** 2
        return Vector((p.x * (1 - self.m * f), p.y * (1 - (0.10 if p.y < 0 else 0.30) * f), p.z))

    def deforma_con(self, r):
        return lambda p: self.deforma(p, r)

    def punto(self, x, z, sporgi=0.0):
        """Punto sulla faccia (davanti) all'ascissa x e alla quota z locali, spostato di sporgi lungo la normale."""
        rx, ry, rz = self.r
        f = min(1.0, -z / rz) ** 2 if z < 0 else 0
        sx, sy = 1 - self.m * f, 1 - 0.10 * f
        x0 = x / sx
        q = max(0.0, 1 - (x0 / rx) ** 2 - (z / rz) ** 2)
        y0 = -ry * math.sqrt(q)
        n = Vector((x0 / rx ** 2, y0 / ry ** 2, z / rz ** 2)).normalized()
        return self.c + Vector((x, y0 * sy, z)) + n * sporgi

    def larghezza(self, z):
        rz = self.r[2]
        f = min(1.0, -z / rz) ** 2 if z < 0 else 0
        return self.r[0] * math.sqrt(max(0.0, 1 - (z / rz) ** 2)) * (1 - self.m * f)


def _testa(k, capelli, faccia, cappello=None):
    T = Testa(k)
    u = k.ut
    rx, ry, rz = T.r
    pelle = k.pelle
    taglio, col_cap = capelli
    peli = faccia.get('peli', col_cap)
    k.vol = VOLUME[taglio] * u
    # collo e cranio
    k.add(tubo_var('collo', [((0, 0.004, k.z_top - 0.05 * u), 0.052 * u * k.kcollo), ((0, 0.01, k.zc - 0.07 * u), 0.05 * u * k.kcollo)],
                   pelle, seg=14, tappi=('piatto', 'piatto')))
    k.add(ellissoide('cranio', T.c, T.r, pelle, seg=20, anelli=12, deforma=T.deforma))
    # orecchie
    for s in (-1, 1):
        ze = -0.02 * u
        k.add(ellissoide('orecchio', (s * (T.larghezza(ze) + 0.004 * u), 0.012 * u, T.c.z + ze), (0.016 * u, 0.03 * u, 0.044 * u), pelle,
                         seg=10, rot=(0, s * math.radians(-12), 0)))
    _occhi(k, T, faccia)
    _naso_bocca(k, T, faccia, peli)
    _capelli(k, T, taglio, col_cap, cappello)
    if faccia.get('occhiali'):
        _occhiali(k, T, faccia['occhiali'])
    return T


def _occhi(k, T, faccia):
    u = k.ut
    tipo = faccia.get('occhi', 'normali')
    g = {'normali': 1.0, 'grandi': 1.15, 'piccoli': 0.85}[tipo]
    ze, xe = 0.0, 0.054 * u
    for s in (-1, 1):
        c = T.punto(s * xe, ze * u, -0.012 * u)
        k.add(ellissoide('occhio', c, (0.027 * u * g, 0.02 * u, 0.034 * u * g), 'bianco_occhi', seg=10))
        pc = T.punto(s * (xe - 0.004 * u), ze * u - 0.003 * u, -0.002 * u)
        k.add(ellissoide('pupilla', pc, (0.0135 * u * g, 0.011 * u, 0.018 * u * g), 'm_pupilla', seg=8))
        if faccia.get('ciglia'):            # tre ciglia all'angolo esterno dell'occhio
            for i, (dx, dz) in enumerate(((0.012, 0.03), (0.022, 0.024), (0.029, 0.014))):
                p0 = T.punto(s * (xe + dx * u * g), ze * u + dz * u * g, -0.002 * u)
                p1 = p0 + Vector((s * 0.012 * u, -0.004 * u, 0.008 * u))
                k.add(tubo_var('ciglio', [(p0, 0.003 * u), (p1, 0.002 * u)], 'm_pupilla', seg=4))
        if faccia.get('palpebre'):          # palpebre un po' calate: aria stanca o furba
            k.add(ellissoide('palpebra', T.punto(s * xe, 0.016 * u, -0.006 * u), (0.031 * u * g, 0.022 * u, 0.018 * u), k.pelle, seg=12))
    # sopracciglia
    tipo = faccia.get('sopracciglia', 'normali')
    spesso = {'normali': 0.009, 'folte': 0.014, 'sottili': 0.006, 'arrabbiate': 0.011, 'alte': 0.009, 'preoccupate': 0.009}[tipo]
    di, dm, do = {'arrabbiate': (-0.016, 0.0, 0.006), 'alte': (0.012, 0.018, 0.008), 'preoccupate': (0.012, 0.004, -0.008)}.get(tipo, (0, 0.004, -0.002))
    peli = faccia.get('peli_sopracciglia', faccia.get('peli'))
    zb = 0.055 * u
    for s in (-1, 1):
        pts = [(T.punto(s * 0.024 * u, zb + di * u, 0.006 * u), spesso * u * 0.9, spesso * u * 0.75),
               (T.punto(s * 0.052 * u, zb + 0.006 * u + dm * u, 0.007 * u), spesso * u * 1.1, spesso * u * 0.85),
               (T.punto(s * 0.08 * u, zb + do * u, 0.006 * u), spesso * u * 0.8, spesso * u * 0.65)]
        k.add(tubo_var('sopracciglio', pts, peli, seg=8, ref=(0, -1, 0)))


def _naso_bocca(k, T, faccia, peli):
    u = k.ut
    naso = faccia.get('naso', 'tondo')
    if naso == 'lungo':
        k.add(ellissoide('naso', T.punto(0, -0.035 * u, 0.006 * u), (0.022 * u, 0.03 * u, 0.04 * u), k.pelle, seg=12, rot=(math.radians(-15), 0, 0)))
    else:
        r = {'tondo': 0.026, 'grosso': 0.035, 'piccolo': 0.02}[naso] * u
        k.add(ellissoide('naso', T.punto(0, -0.04 * u, 0.008 * u), (r, r * 0.9, r * 0.92), k.pelle, seg=12))
    # barba, baffi
    barba = faccia.get('barba')
    sporgi = 0.004 * u
    if barba:
        t = {'piena': 0.016, 'corta': 0.006, 'pizzetto': 0.014}[barba] * u
        rb = (T.r[0] + t * 0.6, T.r[1] + t, T.r[2] + t * 0.9)
        if barba == 'pizzetto':
            togli = lambda p: not (p.z < -0.105 * u and abs(p.x) < 0.05 * u and p.y < 0)
            tagli = [((0, 0, -0.105 * u), Z), ((0.05 * u, 0, 0), (1, 0, 0)), ((-0.05 * u, 0, 0), (1, 0, 0))]
        else:
            # copre guance, mento e mascella; sotto il mento si chiude verso il collo
            # bordo alto: sotto i baffi in mezzo, sale sulle guance fino alle basette
            zt = -0.088 * u
            # il bordo è fatto di tre piani: dritto sotto i baffi, poi sale verso le basette
            x0, x1, dz = 0.03 * u, 0.115 * u, 0.08 * u
            bordo = lambda x: zt + dz * min(1.0, max(0.0, (abs(x) - x0) / (x1 - x0)))
            togli = lambda p: p.z > bordo(p.x) + 1e-5 or p.y > 0.03 * u
            tagli = [((0, 0, zt), Z), ((x0, 0, zt), (-dz, 0, x1 - x0)), ((-x0, 0, zt), (dz, 0, x1 - x0)),
                     ((0, 0, zt + dz), Z), ((0, 0.03 * u, 0), (0, 1, 0))]
        k.add(guscio('barba', T.c, rb, peli, t + 0.01 * u, tagli, togli, seg=20, anelli=14, deforma=T.deforma_con(rb)))
        sporgi = t + 0.004 * u
    baffi = faccia.get('baffi')
    if baffi or barba == 'piena':
        r = (0.016 if baffi == 'folti' else 0.011) * u
        zb = -0.072 * u
        pts = [(T.punto(-0.048 * u, zb - 0.014 * u, sporgi - 0.004 * u), r * 0.7),
               (T.punto(-0.022 * u, zb, sporgi + 0.002 * u), r),
               (T.punto(0.022 * u, zb, sporgi + 0.002 * u), r),
               (T.punto(0.048 * u, zb - 0.014 * u, sporgi - 0.004 * u), r * 0.7)]
        k.add(tubo_var('baffi', pts, peli, seg=10, ref=(0, -1, 0)))
    # bocca
    bocca = faccia.get('bocca', 'sorriso')
    zb = -0.098 * u
    mat = faccia.get('labbra', 'm_bocca')
    forme = {
        'sorriso':  [(-0.042, 0.014), (-0.02, 0.002), (0.0, 0.0), (0.02, 0.002), (0.042, 0.014)],
        'contento': [(-0.05, 0.022), (-0.025, 0.002), (0.0, -0.004), (0.025, 0.002), (0.05, 0.022)],
        'seria':    [(-0.034, 0.0), (0.0, 0.0), (0.034, 0.0)],
        'ghigno':   [(-0.036, -0.002), (0.0, 0.0), (0.026, 0.006), (0.044, 0.018)],
        'perplessa': [(-0.032, 0.004), (0.0, -0.002), (0.032, -0.006)],
    }[bocca]
    pts = [(T.punto(x * u, zb + dz * u, sporgi + 0.002 * u), 0.0065 * u) for x, dz in forme]
    k.add(tubo_var('bocca', pts, mat, seg=8, ref=(0, -1, 0)))


def _capelli(k, T, taglio, col, cappello=None):
    u = k.ut
    rx, ry, rz = T.r
    c = T.c
    if taglio == 'calvo':
        # ferro di cavallo: dietro e sui lati, sopra le orecchie; la cima è pelata
        t = 0.012 * u
        r = (rx + t, ry + t, rz + t)
        tagli = [((0, 0, 0.035 * u), (0, -0.25, 1)), ((0, -0.03 * u, 0), (0, 1, 0)), ((0, 0, -0.11 * u), Z),
                 ((0, 0, -0.005 * u), Z)]
        alto = _sotto((0, 0, 0.035 * u), (0, -0.25, 1))
        togli = lambda p: not alto(p) or p.y < -0.03 * u or p.z < -0.11 * u or (p.z < -0.005 * u and abs(p.y - 0.01 * u) < 0.05 * u)
        k.add(guscio('capelli', c, r, col, t + 0.008 * u, tagli, togli, deforma=T.deforma_con(r)))
        return
    t = {'rasati': 0.006, 'corti': 0.014, 'pettinati': 0.02, 'ricci': 0.02, 'afro': 0.032, 'raccolti': 0.014,
         'caschetto': 0.02}[taglio] * u
    zf, zb = {'rasati': (0.085, -0.10), 'afro': (0.075, -0.09), 'caschetto': (0.07, -0.14)}.get(taglio, (0.085, -0.11))
    zf, zb = zf * u, zb * u
    r = (rx + t, ry + t, rz + t)
    cc = c.copy()
    if taglio == 'afro':
        r = (rx + t, ry + t * 0.9, rz + t * 1.1)
        cc = c + Vector((0, 0.008 * u, 0.006 * u))
    no = (0, zf - zb, 2 * ry)
    co = (0, -ry, zf)
    linea = _sotto(co, no)
    zo, y0o, y1o = -0.005 * u, -0.04 * u, 0.055 * u        # finestra delle orecchie
    tagli = [(co, no), ((0, 0, zo), Z), ((0, y0o, 0), (0, 1, 0)), ((0, y1o, 0), (0, 1, 0))]
    if taglio == 'caschetto':
        # caschetto: copre le orecchie e scende fino alla mascella, libera la faccia
        tagli = [((0, 0, -0.13 * u), Z), ((0, -0.045 * u, 0), (0, 1, 0)), ((0, 0, 0.065 * u), Z)]
        togli = lambda p: p.z < -0.13 * u or (p.y < -0.045 * u and p.z < 0.065 * u)
    else:
        togli = lambda p: linea(p) or (p.z < zo and y0o < p.y < y1o)
    leggero = taglio in ('ricci', 'rasati')       # sotto i riccioli o rasato basta una calotta più semplice
    k.add(guscio('capelli', cc, r, col, t + 0.012 * u, tagli, togli, deforma=T.deforma_con(r),
                 seg=14 if taglio == 'ricci' else 16 if leggero else 18, anelli=9 if taglio == 'ricci' else 10 if leggero else 12))
    # volumi in più (sotto un cappello restano solo quelli che spuntano dietro e ai lati)
    if cappello and taglio in ('corti', 'pettinati'):
        return
    if taglio == 'corti':
        k.add(ellissoide('ciuffo', c + Vector((0.02 * u, -0.085 * u, rz * 0.62)), (0.085 * u, 0.06 * u, 0.04 * u), col, seg=14,
                         rot=(math.radians(-25), 0, math.radians(-10))))
    elif taglio == 'pettinati':
        k.add(ellissoide('onda_davanti', c + Vector((-0.025 * u, -0.095 * u, rz * 0.66)), (0.10 * u, 0.06 * u, 0.045 * u), col, seg=14,
                         rot=(math.radians(-32), 0, math.radians(8))))
    elif taglio == 'ricci':
        # riccioli: palline sparse sulla calotta, sopra e dietro, più fitte in cima
        for anello, (el, quanti) in enumerate(((82, 2), (52, 6), (20, 6), (-12, 5))):
            for i in range(quanti):
                az = TAU * (i + 0.5 * (anello % 2)) / quanti
                if el < 40 and -0.95 < math.cos(az) * -1 and math.cos(az) > 0.25 and el < 30:
                    continue            # niente riccioli sulla fronte bassa
                e = math.radians(el)
                d = Vector((math.cos(e) * math.sin(az), -math.cos(e) * math.cos(az), math.sin(e)))
                p = Vector((d.x * (rx + t), d.y * (ry + t), d.z * (rz + t)))
                if el < 0 and p.y < 0.02 * u:
                    continue
                if cappello and el > 40:
                    continue
                rr = (0.047 + 0.008 * ((i * 7 + anello * 3) % 3) / 2) * u
                k.add(ellissoide('riccio', c + p + d * 0.004 * u, (rr, rr, rr), col, seg=8))
    elif taglio == 'afro':
        # nuvola: grosse palle sopra, dietro e ai lati, che fanno la sagoma tonda e mossa
        for el, quanti, rr in ((75, 3, 0.068), (40, 7, 0.064), (8, 6, 0.058)):
            for i in range(quanti):
                az = TAU * (i + 0.5) / quanti + (0.3 if el == 40 else 0)
                e = math.radians(el)
                d = Vector((math.cos(e) * math.sin(az), -math.cos(e) * math.cos(az), math.sin(e)))
                if d.y < -0.35 and el < 60:
                    continue            # la fronte resta libera
                if cappello and el > 20:
                    continue
                p = Vector((d.x * (rx + t), d.y * (ry + t), d.z * (rz + t)))
                k.add(ellissoide('nuvola', cc + p, (rr * u,) * 3, col, seg=8))
    elif taglio == 'raccolti':
        k.add(ellissoide('chignon', c + Vector((0, ry + 0.04 * u, 0.07 * u)), (0.065 * u, 0.055 * u, 0.06 * u), col, seg=14))
        k.add(C.toro(_id('elastico'), 0.04 * u, 0.008 * u, c + Vector((0, ry + 0.006 * u, 0.065 * u)), 'm_borsa_rossa',
                     rot=(math.radians(70), 0, 0), seg=16))
        k.add(ellissoide('frangia', c + Vector((-0.03 * u, -0.10 * u, rz * 0.58)), (0.095 * u, 0.05 * u, 0.04 * u), col, seg=14,
                         rot=(math.radians(-30), 0, math.radians(12))))
    elif taglio == 'caschetto':
        k.add(ellissoide('frangia', c + Vector((0, -0.105 * u, rz * 0.5)), (0.12 * u, 0.05 * u, 0.045 * u), col, seg=16,
                         rot=(math.radians(-28), 0, 0)))


def _occhiali(k, T, tipo):
    u = k.ut
    mat = 'plastica_nera' if tipo == 'quadri' else 'ferro_scuro'
    r = (0.003 if tipo == 'tondi' else 0.0055) * u
    xe = 0.056 * u
    sc = (1.2, 0.85) if tipo == 'quadri' else (1.0, 1.0)
    y = T.punto(xe, 0, 0).y - 0.018 * u
    for s in (-1, 1):
        cent = Vector((s * xe, y, T.c.z))
        e = 3.2 if tipo == 'quadri' else 2.0
        pts = []
        for i in range(14):
            a = TAU * i / 14
            ca, sa = math.cos(a), math.sin(a)
            pts.append((cent + Vector((0.032 * u * sc[0] * math.copysign(abs(ca) ** (2 / e), ca), 0,
                                       0.032 * u * sc[1] * math.copysign(abs(sa) ** (2 / e), sa))), r))
        k.add(tubo_var('lente', pts, mat, seg=5, chiuso=True))
        # stanghetta fino all'orecchio
        xs = s * (xe + 0.032 * u * sc[0])
        k.add(tubo_var('stanghetta', [((xs, y + 0.004 * u, T.c.z + 0.008 * u), r * 0.9), ((s * (T.r[0] + 0.006 * u), 0.0, T.c.z + 0.005 * u), r * 0.9),
                                      ((s * (T.r[0] + 0.004 * u), 0.03 * u, T.c.z - 0.02 * u), r * 0.9)], mat, seg=6))
    k.add(tubo_var('ponte', [((-xe + 0.03 * u * sc[0], y, T.c.z + 0.006 * u), r), ((0, y - 0.004 * u, T.c.z + 0.012 * u), r),
                             ((xe - 0.03 * u * sc[0], y, T.c.z + 0.006 * u), r)], mat, seg=6))


# ---------------------------------------------------------------- cappelli
def _cappello(k, T, tipo, colore=None):
    u = k.ut
    rx, ry, rz = T.r
    v = k.vol
    c = T.c
    if tipo == 'lana':
        col = colore or 'm_lana_arancio'
        r = (rx + v + 0.014 * u, ry + v + 0.014 * u, rz + v + 0.03 * u)
        co, no = (0, -ry, 0.075 * u), (0, 0.09, 2 * ry / u)
        k.add(guscio('berretto', c, r, col, 0.02 * u, [(co, no)], _sotto(co, no), seg=22, anelli=14))
        r2 = (r[0] + 0.012 * u, r[1] + 0.012 * u, r[2] + 0.012 * u)
        co2 = (co[0], co[1], co[2] + 0.055 * u)
        sopra = _sotto(co2, no)
        sot = _sotto(co, no)
        k.add(guscio('risvolto', c, r2, col, 0.022 * u, [(co, no), (co2, no)], lambda p: sot(p) or not sopra(p), seg=22, anelli=16))
        k.add(ellissoide('pompon', c + Vector((0, 0.01 * u, r[2] + 0.025 * u)), (0.045 * u, 0.045 * u, 0.04 * u), col, seg=12))
    elif tipo == 'coppola':
        col = colore or 'm_coppola'
        k.add(ellissoide('coppola', c + Vector((0, -0.012 * u, rz * 0.58 + v)), (rx + 0.03 * u, ry + 0.045 * u, 0.085 * u), col, seg=20,
                         rot=(math.radians(-10), 0, 0)))
        k.add(ellissoide('visiera', c + Vector((0, -(ry + 0.035 * u), rz * 0.47 + v)), (0.10 * u, 0.05 * u, 0.013 * u), col, seg=16,
                         rot=(math.radians(14), 0, 0)))
        k.add(ellissoide('bottone_coppola', c + Vector((0, -0.02 * u, rz * 0.58 + v + 0.075 * u)), (0.012 * u, 0.012 * u, 0.008 * u), col, seg=8))
    elif tipo == 'baseball':
        col = colore or 'stoffa_grigia'
        r = (rx + v + 0.012 * u, ry + v + 0.012 * u, rz + v + 0.012 * u)
        co, no = (0, 0, 0.055 * u), (0, 0.12, 1)
        k.add(guscio('cappellino', c, r, col, 0.016 * u, [(co, no)], _sotto(co, no), seg=22, anelli=14))
        k.add(ellissoide('visiera', c + Vector((0, -(ry + 0.065 * u), 0.075 * u + v)), (0.095 * u, 0.095 * u, 0.01 * u), col, seg=16,
                         rot=(math.radians(16), 0, 0)))
        k.add(ellissoide('bottone', c + Vector((0, 0, r[2])), (0.014 * u, 0.014 * u, 0.008 * u), col, seg=8))
    elif tipo == 'agente':
        col = colore or 'blu_agenti'
        a, b = rx + v + 0.008 * u, ry + v + 0.008 * u
        z0 = 0.055 * u + v * 0.5
        # fascia scura, cupola blu un po' più larga e rialzata davanti, visiera nera lucida
        k.add(loft_z('fascia', [(c.z + z0, a, b), (c.z + z0 + 0.06 * u, a + 0.004 * u, b + 0.004 * u)], 'm_blu_scuro', seg=22))
        cup = loft_z('cupola', [(c.z + z0 + 0.055 * u, a + 0.004 * u, b + 0.004 * u, 0, 0),
                                (c.z + z0 + 0.10 * u, a + 0.03 * u, b + 0.045 * u, 0, -0.008 * u),
                                (c.z + z0 + 0.125 * u, a + 0.036 * u, b + 0.055 * u, 0, -0.012 * u),
                                (c.z + z0 + 0.138 * u, a + 0.02 * u, b + 0.035 * u, 0, -0.012 * u),
                                (c.z + z0 + 0.142 * u, 0, 0, 0, -0.012 * u)], col, seg=22)
        k.add(cup)
        k.add(ellissoide('visiera', (0, -(b + 0.02 * u), c.z + z0 + 0.004 * u), (0.118 * u, 0.08 * u, 0.011 * u), 'm_cuoio_nero', seg=14,
                         rot=(math.radians(26), 0, 0)))
        # soggolo dorato sopra la visiera, coi due bottoncini (niente stemmi)
        pts = []
        for i in range(7):
            ang = math.radians(-50 + 100 * i / 6)
            pts.append(((a + 0.008 * u) * math.sin(ang), -(b + 0.008 * u) * math.cos(ang), c.z + z0 + 0.02 * u))
        k.add(tubo_var('soggolo', [(p, 0.0045 * u) for p in pts], 'ottone', seg=6))
        for s in (0, 6):
            k.add(ellissoide('bottoncino', pts[s], (0.008 * u,) * 3, 'ottone', seg=8))
    elif tipo == 'cuoco':
        col = colore or 'm_bianco_stoffa'
        a, b = rx + v + 0.012 * u, ry + v + 0.012 * u
        z0 = c.z + 0.05 * u + v * 0.4
        k.add(loft_z('fascia', [(z0, a, b), (z0 + 0.075 * u, a + 0.004 * u, b + 0.004 * u)], col, seg=24))
        # sbuffo pieghettato, più largo della fascia, con la cima tonda
        sb = [(0.07, 0.0), (0.11, 0.045), (0.17, 0.08), (0.23, 0.092), (0.27, 0.075), (0.293, 0.04), (0.30, None)]
        k.add(loft_z('sbuffo', [(z0 + zz * u, a + e * u, b + e * u) if e is not None else (z0 + zz * u, 0, 0) for zz, e in sb],
                     col, seg=30, pieghe=(10, 0.06)))


# ---------------------------------------------------------------- abiti
def _sopra(k, d):
    """Maglia, camicia, felpa, casacca, giacca da cuoco o della divisa: tronco, maniche, collo e particolari.
    d = dict(colore, maniche ('corte', 'gomito', 'lunghe', 'nessuna'), collo ('giro', 'colletto', 'cappuccio', 'zip',
    'coreana', 'polo'), orlo ('fuori', 'dentro', 'corto' o una quota), fascia, polsini, tasca ('marsupio', 'petto', 'due',
    'divisa'), bottoni (n, 'doppio'), zip, righe, spalline, larga)"""
    u = k.u
    col = d['colore']
    g = k.davanti_abito * u + d.get('larga', 0) * u
    orlo = d.get('orlo', 'fuori')
    z0 = {'fuori': 0.80 * u, 'dentro': k.z_vita - 0.01 * u, 'corto': 0.86 * u, 'lungo': 0.74 * u}.get(orlo, orlo if not isinstance(orlo, str) else 0.8 * u)
    svasa = 0.012 * u if orlo in ('fuori', 'lungo') and not d.get('fascia') else 0.0
    k.add(k.capo_tronco('maglia', z0, k.z_top, col, g=g, svasa=svasa))
    gb = g + svasa
    if d.get('fascia'):
        k.add(k.capo_tronco('fascia', z0 - 0.005 * u, z0 + 0.05 * u, d.get('fascia_colore', col), g=g + 0.008 * u))
        gb = g + 0.008 * u
    # maniche
    man = d.get('maniche', 'lunghe')
    for s in (-1, 1):
        rsp = 0.064 * u * k.ar + g
        if man != 'nascoste':
            k.add(ellissoide('spalla', (s * (k.x_sp - 0.012 * u), 0, k.z_br + 0.006 * u), (rsp * 1.05, rsp, rsp * 1.02), col, seg=10))
        _manica(k, s, man, col, g, d)
    # collo
    collo = d.get('collo', 'giro')
    _collo(k, collo, col, g, d)
    # chiusure e tasche
    zt = k.z_top
    if d.get('zip'):
        k.add(k.pezza('zip', z0 + 0.005 * u, zt - 0.02 * u, -2.5, 2.5, d.get('zip_colore', 'ferro_medio'), g + 0.002 * u, 0.006 * u))
    bott = d.get('bottoni')
    if bott == 'doppio':
        for z in (1.02, 1.1, 1.18):
            for a in (-16, 16):
                k.add(k.bottone(z * u, a, g, d.get('bottoni_colore', 'plastica_bianca')))
        # lembo sovrapposto della giacca da cuoco
        k.add(k.pezza('lembo', z0 + 0.01 * u, zt - 0.03 * u, -26, 4, col, g + 0.002 * u, 0.008 * u))
    elif bott:
        z1 = zt - 0.05 * u
        zz = max(z0, k.z_vita - 0.02 * u) + 0.04 * u
        k.add(k.pezza('abbottonatura', zz - 0.03 * u, zt - 0.02 * u, -4.5, 4.5, col, g + 0.002 * u, 0.006 * u))
        for i in range(bott):
            k.add(k.bottone(z1 - (z1 - zz) * i / max(1, bott - 1), 0, g + 0.006 * u, d.get('bottoni_colore', 'plastica_bianca')))
    tasca = d.get('tasca')
    if tasca == 'marsupio':
        k.add(k.pezza('tasca', 0.85 * u, 0.98 * u, -38, 38, col, gb + 0.004 * u, 0.012 * u))
    if tasca in ('petto', 'due', 'divisa'):
        lati = (1, -1) if tasca in ('due', 'divisa') else (1,)
        for s in lati:
            a0, a1 = (14, 40) if s > 0 else (-40, -14)
            k.add(k.pezza('tasca', 1.08 * u, 1.18 * u, a0, a1, col, g + 0.003 * u, 0.008 * u))
            if tasca == 'divisa':
                k.add(k.pezza('patta', 1.165 * u, 1.205 * u, a0 - 1, a1 + 1, col, g + 0.008 * u, 0.01 * u))
                k.add(k.bottone(1.18 * u, (a0 + a1) / 2, g + 0.012 * u, 'ottone', r=0.007))
    if d.get('spalline'):
        for s in (-1, 1):
            p0 = Vector((s * 0.08 * u, 0.004 * u, k.z_top - 0.02 * u))
            p1 = Vector((s * (k.x_sp + 0.01 * u), 0.0, k.z_br + 0.064 * u * k.ar + g))
            k.add(tubo_var('spallina', [(p0, 0.018 * u, 0.006 * u), (p1, 0.022 * u, 0.006 * u)], col, seg=8, tappi=('tondo', 'piatto')))
            k.add(ellissoide('bottone_spallina', p0 + Vector((s * 0.012 * u, 0, 0.006 * u)), (0.007 * u,) * 3, 'ottone', seg=8))
    if d.get('bande') and man == 'lunghe':
        for s in (-1, 1):
            x = k.x_go + 0.07 * u
            r = k.r_braccio(x) + 0.012 * u + g + 0.004 * u
            k.add(k.segmento_x('banda', s, x - 0.02 * u, x + 0.02 * u, r, r, d['bande']))
    righe = d.get('righe')
    if righe and man != 'nascoste':
        for s in (-1, 1):
            pts = []
            for i in range(5):
                x = k.x_sp + 0.02 * u + (k.x_po - k.x_sp - 0.06 * u) * i / 4
                pts.append(((s * x, 0, k.z_br + k.r_braccio(x) + 0.012 * u + g), 0.012 * u, 0.004 * u))
            k.add(tubo_var('riga', pts, righe, seg=8, tappi=('piatto', 'piatto')))


def _manica(k, s, man, col, g, d):
    u = k.u
    rb = k.r_braccio
    xs = k.x_sp - 0.02 * u
    larga = 0.012 * u + g
    pol = d.get('polsini', col)
    if man == 'nessuna':
        x_pelle = k.x_sp - 0.02 * u
    elif man == 'nascoste':         # sotto una giacca: solo il polso che spunta e la mano
        x_pelle = k.x_po - 0.06 * u
    elif man == 'corte':
        x1 = k.x_sp + 0.15 * u
        k.add(k.segmento_x('manica', s, xs, x1, rb(xs) + larga, rb(x1) + larga + 0.006 * u, col, tappi=('piatto', 'piatto')))
        k.add(k.segmento_x('orlo_manica', s, x1 - 0.022 * u, x1, rb(x1) + larga + 0.011 * u, rb(x1) + larga + 0.011 * u, col))
        x_pelle = x1 - 0.04 * u
    elif man == 'gomito':
        x1 = k.x_go + 0.03 * u
        k.add(k.segmento_x('manica', s, xs, x1, rb(xs) + larga, rb(x1) + larga, col))
        k.add(tubo_var('risvolto', [((s * (x1 - 0.045 * u), 0, k.z_br), rb(x1) + larga + 0.012 * u),
                                    ((s * x1, 0, k.z_br), rb(x1) + larga + 0.012 * u)], col, seg=12, tappi=('piatto', 'piatto')))
        x_pelle = x1 - 0.04 * u
    else:
        x1 = k.x_po - 0.004 * u
        k.add(k.segmento_x('manica', s, xs, x1 - 0.03 * u, rb(xs) + larga, rb(x1) + larga, col))
        k.add(k.segmento_x('polsino', s, x1 - 0.05 * u, x1, rb(x1) + larga + 0.004 * u, rb(x1) + larga + 0.004 * u, pol))
        x_pelle = x1 - 0.03 * u
    xm = k.x_po + 0.012 * u
    k.add(k.segmento_x('braccio', s, x_pelle, xm, rb(x_pelle), rb(xm), k.pelle, tappi=('piatto', 'piatto')))
    _mano(k, s, d.get('guanti', k.pelle))


def _mano(k, s, mat):
    """Mano a manopola, palmo in giù, col pollice in avanti."""
    u = k.u
    m = k.ar ** 0.5 * u
    x, z = k.x_po, k.z_br - 0.004 * u
    pts = [((s * (x - 0.005 * u), 0, z), 0.036 * m, 0.03 * m), ((s * (x + 0.035 * u), 0, z), 0.048 * m, 0.031 * m),
           ((s * (x + 0.09 * u), 0, z - 0.002 * u), 0.051 * m, 0.028 * m), ((s * (x + 0.13 * u), 0, z - 0.004 * u), 0.045 * m, 0.024 * m)]
    k.add(tubo_var('mano', pts, mat, seg=12, tappi=('piatto', 'tondo')))
    k.add(tubo_var('pollice', [((s * (x + 0.03 * u), -0.03 * m, z + 0.002 * u), 0.02 * m),
                               ((s * (x + 0.052 * u), -0.058 * m, z - 0.004 * u), 0.019 * m),
                               ((s * (x + 0.075 * u), -0.072 * m, z - 0.008 * u), 0.017 * m)], mat, seg=8))


def _collo(k, collo, col, g, d):
    u = k.u
    zt = k.z_top
    rc = 0.052 * u * k.kcollo
    if collo == 'giro':
        k.add(anello('girocollo', (0, 0.006 * u, zt - 0.004 * u), rc + 0.016 * u, 0.011 * u, d.get('collo_colore', col), seg=14, seg_tubo=5))
    elif collo in ('colletto', 'polo'):
        cc = d.get('collo_colore', col)
        # fascia attorno al collo, aperta davanti, e le due punte ripiegate sul petto
        k.add(spessore(loft_z('colletto', [(zt - 0.02 * u, rc + 0.02 * u, rc + 0.02 * u, 0, 0.006 * u),
                                           (zt + 0.035 * u, rc + 0.012 * u, rc + 0.012 * u, 0, 0.008 * u)], cc, seg=18, apertura=28), 0.008 * u))
        for s in (-1, 1):
            p0 = k.punto_tronco(zt - 0.012 * u, s * 40, g + 0.004 * u)
            p0.z = zt + 0.004 * u
            p1 = k.punto_tronco(zt - 0.06 * u, s * 13, g + 0.006 * u)
            k.add(tubo_var('punta_colletto', [(p0, 0.028 * u, 0.005 * u), ((p0 + p1) / 2, 0.022 * u, 0.005 * u), (p1, 0.009 * u, 0.005 * u)],
                           cc, seg=8, tappi=('piatto', 'tondo'), ref=(0, -1, 0)))
        if collo == 'polo':
            k.add(k.pezza('listino', 1.18 * u, zt - 0.02 * u, -5, 5, col, g + 0.002 * u, 0.006 * u))
            for z in (1.21, 1.26):
                k.add(k.bottone(z * u, 0, g + 0.006 * u, 'plastica_bianca', r=0.007))
    elif collo in ('zip', 'coreana'):
        cc = d.get('collo_colore', col)
        k.add(spessore(loft_z('collo_alto_in', [(zt - 0.025 * u, rc + 0.024 * u, rc + 0.024 * u, 0, 0.006 * u),
                                                (zt + 0.045 * u, rc + 0.016 * u, rc + 0.016 * u, 0, 0.008 * u)], cc, seg=18,
                                               apertura=0.01), 0.008 * u))
    elif collo == 'cappuccio':
        # cappuccio abbassato: un rotolo attorno al collo e il sacco appoggiato sulla schiena, coi cordini
        pts = []
        for i in range(9):
            a = math.radians(-130 + 260 * i / 8)
            pts.append(((rc + 0.03 * u) * math.sin(a) * 1.25, (rc + 0.03 * u) * -math.cos(a) * 1.0 + 0.01 * u, zt + 0.004 * u + 0.01 * u * abs(math.cos(a))))
        pts = [(Vector(p), 0.03 * u) for p in pts][::-1]
        k.add(tubo_var('rotolo', [(p, r) for p, r in pts], col, seg=10, ref=(0, 0, 1)))
        rx, ry, cy = k.sez(1.25 * u)
        k.add(ellissoide('sacco', (0, cy + ry + 0.03 * u, 1.235 * u), (0.125 * u * k.f['s'], 0.065 * u, 0.11 * u), col, seg=12,
                         rot=(math.radians(-14), 0, 0)))
        for s in (-1, 1):
            p0 = k.punto_tronco(zt - 0.02 * u, s * 12, g + 0.006 * u)
            p1 = k.punto_tronco(1.16 * u, s * 10, g + 0.006 * u)
            k.add(tubo_var('cordino', [(p0, 0.005 * u), ((p0 + p1) / 2 + Vector((0, -0.004 * u, 0)), 0.005 * u), (p1, 0.005 * u)], 'm_suola', seg=6))
            k.add(ellissoide('puntale', p1 + Vector((0, 0, -0.012 * u)), (0.007 * u, 0.007 * u, 0.014 * u), 'm_suola', seg=8))


def _sotto_abito(k, d):
    """Pantaloni: d = dict(colore, tipo ('lunghi', 'tuta', 'corti'), riga, risvolto)."""
    u = k.u
    col = d['colore']
    k.add(k.capo_tronco('bacino', TRONCO[0][0] * u, k.z_vita + 0.04 * u, col, g=0.004 * u))
    tipo = d.get('tipo', 'lunghi')
    zs = [k.z_anca + 0.01 * u, 0.70 * u, 0.62 * u, 0.44 * u, 0.28 * u, 0.13 * u]
    z_orlo = 0.095 * u if tipo != 'tuta' else 0.115 * u
    for s in (-1, 1):
        if tipo == 'corti':
            zz = [k.z_anca + 0.03 * u, 0.62 * u, 0.50 * u]
            pts = [((s * k.x_gamba(z), 0, z), k.r_gamba(z) + 0.01 * u * (z < 0.6 * u)) for z in zz]
            k.add(tubo_var('gamba', pts, col, seg=14, tappi=('piatto', 'piatto'), ref=(0, -1, 0)))
            pts = [((s * k.x_gamba(z), 0, z), k.r_gamba(z) * 0.82) for z in (0.52 * u, 0.44 * u, 0.28 * u, 0.13 * u, 0.09 * u)]
            k.add(tubo_var('gamba_nuda', pts, k.pelle, seg=12, tappi=('piatto', 'piatto'), ref=(0, -1, 0)))
            continue
        pts = [((s * k.x_gamba(z), 0, z), k.r_gamba(z)) for z in zs]
        if tipo == 'tuta':
            pts[-1] = ((s * k.x_gamba(0.15 * u), 0, 0.15 * u), k.r_gamba(0.15 * u) * 0.92)
        pts.append(((s * k.x_gamba(z_orlo), 0, z_orlo), k.r_gamba(z_orlo) * (0.88 if tipo == 'tuta' else 1.0)))
        k.add(tubo_var('gamba', pts, col, seg=12, tappi=('piatto', 'piatto'), ref=(0, -1, 0)))
        if tipo == 'tuta':      # elastico alla caviglia
            zz = (z_orlo, z_orlo + 0.035 * u)
            k.add(tubo_var('elastico', [((s * k.x_gamba(z), 0, z), k.r_gamba(z) * 0.84 + 0.004 * u) for z in zz], col, seg=14,
                           tappi=('piatto', 'piatto'), ref=(0, -1, 0)))
        else:                   # orlo
            zz = (z_orlo, z_orlo + 0.025 * u)
            k.add(tubo_var('orlo', [((s * k.x_gamba(z), 0, z), k.r_gamba(z_orlo) + 0.006 * u) for z in zz], d.get('orlo_colore', col), seg=14,
                           tappi=('piatto', 'piatto'), ref=(0, -1, 0)))
        if d.get('bande'):
            for zb in (0.25 * u, 0.33 * u):
                zz = (zb - 0.02 * u, zb + 0.02 * u)
                k.add(tubo_var('banda', [((s * k.x_gamba(z), 0, z), k.r_gamba(z) + 0.005 * u) for z in zz], d['bande'], seg=12,
                               tappi=('piatto', 'piatto'), ref=(0, -1, 0)))
        if d.get('riga'):
            # riga sul fianco esterno
            zz = [k.z_anca + 0.02 * u, 0.62 * u, 0.44 * u, 0.28 * u, z_orlo + 0.05 * u]
            pts = [((s * (k.x_gamba(z) + k.r_gamba(z) * (0.88 if z < 0.2 * u and tipo == 'tuta' else 1.0) + 0.002 * u), 0, z), 0.004 * u, 0.013 * u)
                   for z in zz]
            k.add(tubo_var('riga', pts, d['riga'], seg=8, tappi=('piatto', 'piatto'), ref=(0, -1, 0)))


def _scarpe(k, d):
    """d = dict(colore, suola, tipo ('ginnastica', 'scarpe', 'scarponi', 'zoccoli'))."""
    u = k.u
    col = d.get('colore', 'm_cuoio')
    tipo = d.get('tipo', 'scarpe')
    suola = d.get('suola', {'ginnastica': 'm_suola', 'scarponi': 'gomma_nera', 'zoccoli': 'gomma_nera'}.get(tipo, 'm_cuoio_nero'))
    hs = {'ginnastica': 0.032, 'scarponi': 0.036, 'scarpe': 0.02, 'zoccoli': 0.03}[tipo] * u
    alto = 1.25 if tipo == 'scarponi' else 1.0
    lp = 1.0
    for s in (-1, 1):
        x = s * k.x_cav
        pts = [((x, 0.075 * u, hs + 0.045 * u * alto), 0.048 * u, 0.05 * u * alto),
               ((x, 0.03 * u, hs + 0.052 * u * alto), 0.058 * u, 0.062 * u * alto),
               ((x, -0.06 * u, hs + 0.032 * u), 0.062 * u, 0.045 * u),
               ((x, -0.15 * u * lp, hs + 0.024 * u), 0.06 * u, 0.034 * u * (1.2 if tipo == 'zoccoli' else 1)),
               ((x, -0.195 * u * lp, hs + 0.02 * u), 0.05 * u, 0.027 * u * (1.2 if tipo == 'zoccoli' else 1))]
        k.add(tubo_var('scarpa', pts, col, seg=10, tappi=('tondo', 'tondo'), ref=(0, 0, 1)))
        # suola: segue la pianta della scarpa, piatta sotto e coi fianchi tondi
        hz = (hs + 0.006 * u) / 2
        k.add(tubo_var('suola', [((x, 0.11 * u, hz), 0.05 * u, hz), ((x, 0.04 * u, hz), 0.062 * u, hz), ((x, -0.06 * u, hz), 0.067 * u, hz),
                                 ((x, -0.16 * u, hz), 0.064 * u, hz), ((x, -0.21 * u, hz), 0.05 * u, hz)], suola, seg=8, esp=5.0,
                       tappi=('tondo', 'tondo'), ref=(0, 0, 1)))
        if tipo == 'ginnastica':
            # lacci
            for i in range(3):
                y = -0.02 * u - 0.03 * u * i
                k.add(C.box(_id('laccio'), (0.05 * u, 0.008 * u, 0.008 * u), (x, y, hs + 0.077 * u - 0.012 * u * i), d.get('lacci', 'm_suola'),
                            smussa=0, rot=(math.radians(-22), 0, 0)))
        if tipo == 'scarponi':
            k.add(tubo_var('collare_scarpone', [((x, 0.035 * u, hs + 0.105 * u), 0.054 * u, 0.06 * u), ((x, 0.035 * u, hs + 0.125 * u), 0.054 * u, 0.06 * u)],
                           col, seg=12, tappi=('piatto', 'piatto'), ref=(0, -1, 0)))


def _cintura(k, col, fibbia='ferro_medio'):
    u = k.u
    z = k.z_vita + 0.01 * u
    k.add(k.capo_tronco('cintura', z - 0.02 * u, z + 0.02 * u, col, g=0.012 * u, seg=24))
    p = k.punto_tronco(z, 0, 0.018 * u)
    k.add(C.box(_id('fibbia'), (0.06 * u, 0.014 * u, 0.045 * u), p, fibbia, smussa=0.004 * u, seg=1))
    return z


def _cravatta(k, col, g):
    u = k.u
    zt = k.z_top
    p = k.punto_tronco(zt - 0.02 * u, 0, g + 0.008 * u)
    k.add(ellissoide('nodo', p, (0.02 * u, 0.012 * u, 0.022 * u), col, seg=10))
    pts = []
    for i, z in enumerate((zt - 0.035 * u, 1.18 * u, 1.08 * u, 1.0 * u)):
        q = k.punto_tronco(z, 0, g + 0.006 * u)
        pts.append((q, (0.02 + 0.007 * i) * u, 0.005 * u))
    k.add(tubo_var('cravatta', pts, col, seg=8, tappi=('piatto', 'tondo'), ref=(0, -1, 0)))


def _giacca(k, d):
    """Capo aperto davanti sopra la maglia: d = dict(tipo ('camice', 'giacca', 'gilet', 'cardigan', 'cappotto'), colore)."""
    u = k.u
    tipo = d['tipo']
    col = d['colore']
    g = (k.davanti_abito + 0.016) * u
    zt = k.z_top
    if tipo == 'gilet':
        ap = lambda z: 0 if z < 1.08 * u else min(44, (z - 1.08 * u) / (zt - 1.08 * u) * 44)
        k.add(k.capo_tronco('gilet', 0.88 * u, zt - 0.004 * u, col, g=g - 0.004 * u, apertura=ap, sp=0.012 * u, seg=24))
        k.add(k.capo_tronco('gilet_orlo', 0.875 * u, 0.915 * u, col, g=g + 0.004 * u, seg=24))
        return
    orlo = {'camice': 0.48, 'giacca': 0.70, 'cardigan': 0.62, 'cappotto': 0.52}[tipo] * u
    chiusa = {'camice': 1.02, 'giacca': 0.98, 'cardigan': 1.0, 'cappotto': 1.1}[tipo] * u
    aperto_sotto = {'camice': 20, 'giacca': 14, 'cardigan': 16, 'cappotto': 8}[tipo]
    aperto_su = {'camice': 40, 'giacca': 38, 'cardigan': 40, 'cappotto': 34}[tipo]

    def apertura(z):
        if z <= chiusa:
            t = (chiusa - z) / max(0.01, chiusa - orlo)
            return 5 + (aperto_sotto - 5) * t
        t = (z - chiusa) / (zt - chiusa)
        return 5 + (aperto_su - 5) * t ** 1.3

    # sezioni: sopra il cavallo segue il tronco, sotto avvolge le gambe
    zs = [orlo, 0.60 * u, 0.70 * u] + [t[0] * u for t in TRONCO[2:]] + [zt + 0.002 * u]
    zs = sorted({round(z, 4) for z in zs if orlo <= z <= zt + 0.003 * u})
    sez = []
    for z in zs:
        rx, ry, cy = k.sez(min(max(z, 0.80 * u), zt))
        if z < 0.80 * u:
            xg = k.x_gamba(z) + k.r_gamba(z) + 0.035 * u
            t = (0.80 * u - z) / (0.80 * u - orlo)
            rx = max(rx, xg - g) + 0.01 * u * t
            ry = max(ry, k.r_gamba(z) + 0.05 * u)
        e = g + (0.004 * u if z > 1.2 * u else 0)
        sez.append((z, rx + e, ry + e, 0, cy))
    ob = loft_z(tipo, sez, col, seg=16, apertura=[apertura(s[0]) for s in sez])
    k.add(spessore(ob, 0.012 * u))
    # maniche lunghe un po' larghe
    for s in (-1, 1):
        rsp = 0.064 * u * k.ar + g
        k.add(ellissoide('spalla_giacca', (s * (k.x_sp - 0.012 * u), 0, k.z_br + 0.008 * u), (rsp * 1.05, rsp, rsp * 1.02), col, seg=10))
        x1 = k.x_po - 0.03 * u
        rb = k.r_braccio
        k.add(k.segmento_x('manica_giacca', s, k.x_sp - 0.02 * u, x1, rb(k.x_sp) + g + 0.012 * u, rb(x1) + g + 0.014 * u, col,
                           tappi=('piatto', 'piatto')))
        k.add(k.segmento_x('polsino_giacca', s, x1 - 0.025 * u, x1, rb(x1) + g + 0.018 * u, rb(x1) + g + 0.018 * u, d.get('polsini', col)))
    # baveri lungo lo spacco, dal collo al punto di chiusura
    for s in (-1, 1):
        pts = []
        for i in range(5):
            z = chiusa + (zt - 0.01 * u - chiusa) * i / 4
            a = s * (apertura(z) + 6)
            pts.append((k.punto_tronco(z, a, g + 0.01 * u), (0.022 + 0.012 * i / 4) * u, 0.005 * u))
        k.add(tubo_var('bavero', pts, d.get('bavero', col), seg=6, tappi=('tondo', 'tondo'), ref=(0, -1, 0)))
    # collo dietro
    rc = 0.052 * u * k.kcollo
    k.add(spessore(loft_z('collo_giacca', [(zt - 0.03 * u, rc + 0.04 * u, rc + 0.035 * u, 0, 0.012 * u),
                                           (zt + 0.03 * u, rc + 0.028 * u, rc + 0.026 * u, 0, 0.014 * u)], d.get('bavero', col),
                                          seg=18, apertura=60), 0.01 * u))
    # tasche
    if tipo in ('camice', 'cappotto', 'cardigan'):
        for s in (-1, 1):
            zz = 0.62 * u if tipo != 'cardigan' else 0.70 * u
            p = Vector((s * (k.x_gamba(zz) + 0.02 * u), -(k.r_gamba(zz) + 0.05 * u + g + 0.01 * u), zz))
            if tipo == 'cardigan':
                p = k.punto_tronco(0.82 * u, s * 32, g + 0.012 * u)
                p.z = zz
            k.add(C.box(_id('tasca_bassa'), (0.11 * u, 0.012 * u, 0.12 * u), p, col, smussa=0.006 * u, seg=1, rot=(0, 0, s * math.radians(14))))
    if tipo in ('camice', 'giacca'):
        p = k.punto_tronco(1.13 * u, 32, g + 0.012 * u)
        k.add(C.box(_id('taschino'), (0.075 * u, 0.01 * u, 0.06 * u), p, col, smussa=0.004 * u, seg=1, rot=(0, 0, math.radians(28))))
        if tipo == 'camice':
            k.add(C.cil(_id('penna'), 0.006 * u, 0.06 * u, p + Vector((-0.012 * u, -0.004 * u, 0.03 * u)), 'plastica_blu'))
        else:
            k.add(ellissoide('pochette', p + Vector((0.004 * u, -0.003 * u, 0.03 * u)), (0.02 * u, 0.006 * u, 0.014 * u), d.get('pochette', 'm_camicia_bianca'), seg=8))
    if tipo in ('giacca', 'cappotto', 'cardigan'):
        for z in ((chiusa, chiusa - 0.08 * u) if tipo == 'giacca' else (chiusa, chiusa - 0.1 * u, chiusa - 0.2 * u)):
            k.add(k.bottone(z, 6, g + 0.012 * u, d.get('bottoni_colore', 'm_cuoio_nero'), r=0.01))


def _grembiule(k, d):
    """d = dict(tipo ('vita', 'pettorina'), colore)."""
    u = k.u
    col = d['colore']
    tipo = d['tipo']
    g = (k.davanti_abito + 0.03) * u
    z1 = k.z_vita + 0.03 * u if tipo == 'vita' else 1.21 * u
    z0 = 0.42 * u
    zs = [z0, 0.52 * u, 0.62 * u, 0.70 * u, 0.80 * u, 0.88 * u, k.z_vita, 1.06 * u, 1.14 * u, 1.21 * u]
    zs = [z for z in zs if z <= z1] + ([z1] if zs[-1] > z1 else [])
    zs = sorted(set(zs))
    sez = []
    for z in zs:
        rx, ry, cy = k.sez(max(z, 0.80 * u))
        if z < 0.80 * u:
            rx = max(rx, k.x_gamba(z) + k.r_gamba(z))
            ry = max(ry, k.r_gamba(z) + 0.02 * u)
        sez.append((z, rx + g, ry + g, 0, cy))
    # sotto la vita il telo avvolge il davanti delle gambe; la pettorina, più stretta, è un secondo pezzo
    basso = [s for s in sez if s[0] <= k.z_vita + 0.031 * u]
    ob = loft_z('grembiule', basso, col, seg=18, settore=(-70, 70))
    k.add(spessore(ob, 0.01 * u))
    if tipo == 'pettorina':
        alto = [s for s in sez if s[0] >= k.z_vita - 0.001 * u]
        k.add(spessore(loft_z('pettorina', alto, col, seg=10, settore=(-36, 36)), 0.01 * u))
        # spallacci dietro il collo
        for s in (-1, 1):
            p0 = k.punto_tronco(1.2 * u, s * 32, g + 0.004 * u)
            p1 = k.punto_tronco(k.z_top - 0.005 * u, s * 55, 0.012 * u)
            p2 = k.punto_tronco(k.z_top - 0.01 * u, s * 140, 0.012 * u)
            p3 = k.punto_tronco(k.z_vita + 0.02 * u, s * 160, 0.02 * u)
            k.add(tubo_var('spallaccio', [(p0, 0.014 * u, 0.004 * u), (p1, 0.014 * u, 0.004 * u), (p2, 0.014 * u, 0.004 * u),
                                          (p3, 0.014 * u, 0.004 * u)], col, seg=8, tappi=('piatto', 'piatto'), ref=(0, 0, 1)))
        k.add(k.pezza('tasca_pettorina', 1.06 * u, 1.15 * u, -22, 22, col, g + 0.012 * u, 0.008 * u))
    # laccio in vita
    k.add(k.capo_tronco('laccio', k.z_vita + 0.0 * u, k.z_vita + 0.03 * u, col, g=g - 0.008 * u, seg=24))


# ---------------------------------------------------------------- accessori
def _accessori(k, T, lista, g):
    u = k.u
    zv = k.z_vita + 0.01 * u
    for a in lista:
        if a == 'stetoscopio':
            pts = [k.punto_tronco(1.06 * u, 14, g + 0.03 * u), k.punto_tronco(1.18 * u, 20, g + 0.03 * u),
                   k.punto_tronco(k.z_top - 0.01 * u, 42, g + 0.025 * u), Vector((0.05 * u, 0.075 * u, k.z_top + 0.02 * u)),
                   Vector((-0.05 * u, 0.075 * u, k.z_top + 0.02 * u)), k.punto_tronco(k.z_top - 0.01 * u, -42, g + 0.025 * u),
                   k.punto_tronco(1.18 * u, -20, g + 0.03 * u), k.punto_tronco(1.1 * u, -16, g + 0.03 * u)]
            k.add(tubo_var('stetoscopio', [(p, 0.008 * u) for p in pts], 'plastica_nera', seg=8))
            k.add(C.cil(_id('campana'), 0.024 * u, 0.014 * u, pts[0] + Vector((0, -0.004 * u, -0.02 * u)), 'inox', asse='Y', seg=12))
            for s in (-1, 1):
                q = pts[-1] + Vector((s * 0.018 * u, 0, -0.035 * u))
                k.add(tubo_var('auricolare', [(pts[-1], 0.005 * u), (q, 0.005 * u)], 'inox', seg=6))
                k.add(ellissoide('olivetta', q, (0.008 * u,) * 3, 'plastica_nera', seg=6))
        elif a in ('badge', 'badge_collo'):
            if a == 'badge':
                p = k.punto_tronco(1.08 * u, -26, g + 0.028 * u)
            else:
                p = k.punto_tronco(1.08 * u, 0, g + 0.03 * u)
                for s in (-1, 1):
                    q0 = k.punto_tronco(k.z_top - 0.01 * u, s * 40, g + 0.012 * u)
                    q1 = k.punto_tronco(1.2 * u, s * 14, g + 0.02 * u)
                    k.add(tubo_var('cordino_badge', [(q0, 0.005 * u), (q1, 0.005 * u), (p + Vector((s * 0.01 * u, 0, 0.045 * u)), 0.005 * u)],
                                   'plastica_blu', seg=6))
            k.add(C.box(_id('badge'), (0.06 * u, 0.008 * u, 0.085 * u), p, 'targhetta', smussa=0.004 * u, seg=1))
            k.add(C.box(_id('badge_fascia'), (0.062 * u, 0.01 * u, 0.022 * u), p + Vector((0, 0, 0.03 * u)), 'plastica_blu', smussa=0))
            k.add(C.box(_id('badge_foto'), (0.022 * u, 0.01 * u, 0.026 * u), p + Vector((-0.012 * u, 0, -0.004 * u)), 'azzurro', smussa=0))
        elif a == 'radio':
            p = k.punto_tronco(zv, -62, 0.05 * u)
            k.add(C.box(_id('radio'), (0.06 * u, 0.04 * u, 0.12 * u), p + Vector((0, 0, -0.02 * u)), 'plastica_nera', smussa=0.01 * u, seg=2,
                        rot=(0, 0, math.radians(-62))))
            k.add(C.cil(_id('antenna'), 0.008 * u, 0.07 * u, p + Vector((0.01 * u, 0, 0.07 * u)), 'gomma_nera', seg=8))
            k.add(C.cil(_id('manopola'), 0.01 * u, 0.016 * u, p + Vector((-0.012 * u, 0, 0.046 * u)), 'gomma_nera'))
            k.add(C.box(_id('display'), (0.035 * u, 0.012 * u, 0.025 * u), p + Vector((0, 0, 0.0)) + Vector((-0.02 * u * math.sin(math.radians(62)), -0.02 * u * math.cos(math.radians(62)), 0.012 * u)),
                        'schermo_verde', smussa=0, rot=(0, 0, math.radians(-62))))
        elif a == 'chiavi':
            p = k.punto_tronco(zv, 58, 0.03 * u)
            k.add(anello('anello_chiavi', p + Vector((0, 0, -0.035 * u)), 0.03 * u, 0.005 * u, 'acciaio_anello', normale=(math.cos(math.radians(58)), -math.sin(math.radians(58)), 0)))
            k.add(C.box(_id('moschettone'), (0.012 * u, 0.012 * u, 0.04 * u), p, 'acciaio_anello', smussa=0))
            for i, (dx, rz_) in enumerate(((-0.022, 18), (0.0, -4), (0.022, -22))):
                q = p + Vector((dx * u * math.cos(math.radians(58)), -dx * u * math.sin(math.radians(58)), -0.09 * u))
                ch = C.box(_id('chiave'), (0.016 * u, 0.006 * u, 0.075 * u), q, 'ottone', smussa=0, rot=(0, math.radians(rz_), math.radians(58)))
                k.add(ch)
                k.add(C.cil(_id('testa_chiave'), 0.016 * u, 0.008 * u, q + Vector((0, 0, 0.04 * u)), 'ottone', asse='X', seg=8))
        elif a in ('borsa', 'borsa_attrezzi'):
            grande = a == 'borsa_attrezzi'
            col = 'm_tela_attrezzi' if grande else 'm_borsa_rossa'
            # tracolla dalla spalla destra al fianco sinistro, davanti e dietro
            xb = k.x_gamba(0.82 * u) + k.r_gamba(0.82 * u) + (0.075 if grande else 0.05) * u
            zb = (0.80 if grande else 0.88) * u
            for lato in (1, -1):
                pts = []
                for i in range(7):
                    t = i / 6
                    z = k.z_top - 0.01 * u + (zb + 0.12 * u - k.z_top) * t
                    a0 = -60 if lato > 0 else -120
                    a1 = 70 if lato > 0 else 110
                    pts.append(k.punto_tronco(min(z, k.z_top - 0.01 * u), a0 + (a1 - a0) * t, g + 0.03 * u * (1 if grande else 0.7)))
                pts[0] = Vector((-k.x_sp + 0.06 * u, 0.0, k.z_top + 0.01 * u))
                pts[-1] = Vector((xb, 0.0, zb + 0.1 * u))
                k.add(tubo_var('tracolla', [(p, 0.02 * u, 0.005 * u) if grande else (p, 0.012 * u, 0.004 * u) for p in pts], 'm_cuoio_nero' if grande else col,
                               seg=6, tappi=('piatto', 'piatto')))
            if grande:
                k.add(C.box(_id('borsa'), (0.13 * u, 0.36 * u, 0.2 * u), (xb, 0.01 * u, zb), col, smussa=0.035 * u, seg=3))
                k.add(C.box(_id('bordo_borsa'), (0.135 * u, 0.365 * u, 0.03 * u), (xb, 0.01 * u, zb + 0.07 * u), 'gomma_nera', smussa=0.01 * u))
                k.add(C.cil(_id('manico_martello'), 0.012 * u, 0.2 * u, (xb + 0.02 * u, -0.08 * u, zb + 0.14 * u), 'legno_chiaro', smussa=0.004 * u))
                k.add(C.box(_id('testa_martello'), (0.03 * u, 0.09 * u, 0.03 * u), (xb + 0.02 * u, -0.08 * u, zb + 0.245 * u), 'ferro_scuro', smussa=0.006 * u))
                k.add(C.cil(_id('cacciavite'), 0.014 * u, 0.08 * u, (xb - 0.02 * u, 0.06 * u, zb + 0.12 * u), 'plastica_gialla', smussa=0.004 * u))
                k.add(C.cil(_id('punta_cacciavite'), 0.005 * u, 0.06 * u, (xb - 0.02 * u, 0.06 * u, zb + 0.18 * u), 'inox'))
                k.add(C.cil(_id('chiave_inglese'), 0.008 * u, 0.14 * u, (xb - 0.015 * u, -0.01 * u, zb + 0.12 * u), 'inox', smussa=0.003 * u))
                k.add(C.box(_id('testa_chiave_inglese'), (0.03 * u, 0.012 * u, 0.04 * u), (xb - 0.015 * u, -0.01 * u, zb + 0.2 * u), 'inox', smussa=0.004 * u))
            else:
                k.add(C.box(_id('borsa'), (0.07 * u, 0.24 * u, 0.17 * u), (xb, 0.0, zb), col, smussa=0.03 * u, seg=3))
                k.add(C.box(_id('patta_borsa'), (0.076 * u, 0.245 * u, 0.07 * u), (xb, 0.0, zb + 0.055 * u), col, smussa=0.02 * u, seg=3))
                k.add(C.box(_id('chiusura_borsa'), (0.08 * u, 0.025 * u, 0.02 * u), (xb, 0.0, zb + 0.03 * u), 'ottone', smussa=0.004 * u))
        elif a == 'occhiali_lavoro':
            # occhiali protettivi alzati sulla fronte
            rx, ry, rz = T.r
            p = T.c + Vector((0, -ry * 0.62, rz * 0.72))
            k.add(ellissoide('occhialoni', p, (0.1 * u, 0.04 * u, 0.03 * u), 'vetro_lente', seg=16, rot=(math.radians(-40), 0, 0)))
            # elastico che gira attorno alla testa: più alto davanti, più basso dietro, aderente al cranio e ai capelli
            pts = []
            for i in range(16):
                a_ = TAU * i / 16
                zl = rz * (0.66 + 0.06 * math.cos(a_))
                q = math.sqrt(max(0.0, 1 - (zl / rz) ** 2))
                pts.append((T.c + Vector(((rx * q + k.vol + 0.006 * u) * math.sin(a_), -(ry * q + k.vol + 0.006 * u) * math.cos(a_), zl)), 0.007 * u, 0.012 * u))
            k.add(tubo_var('elastico_occhialoni', pts, 'gomma_nera', seg=6, chiuso=True))
        elif a == 'orecchini':
            for s in (-1, 1):
                k.add(ellissoide('orecchino', (s * (T.larghezza(-0.06 * u) + 0.01 * u), 0.004 * u, T.c.z - 0.075 * u), (0.009 * u,) * 3, 'ottone', seg=8))
        elif a == 'orologio':
            x = k.x_po - 0.03 * u
            k.add(k.segmento_x('cinturino', 1, x - 0.012 * u, x + 0.012 * u, k.r_braccio(x) + 0.005 * u, k.r_braccio(x) + 0.005 * u, 'm_cuoio'))
            k.add(C.cil(_id('quadrante'), 0.018 * u, 0.01 * u, (x, 0, k.z_br + k.r_braccio(x) + 0.008 * u), 'inox', smussa=0.003 * u))
        elif a == 'fazzoletto':
            p = k.punto_tronco(k.z_top - 0.03 * u, 0, 0.03 * u)
            k.add(ellissoide('fazzoletto', p, (0.04 * u, 0.02 * u, 0.035 * u), 'stoffa_rossa', seg=10))


# ---------------------------------------------------------------- il personaggio
def personaggio(nome, altezza=1.75, corporatura='media', pelle='pelle_2', capelli=('corti', 'capelli_castani'),
                faccia=None, abiti=None, accessori=()):
    """Costruisce un personaggio intero e lo fonde in un'unica mesh (vedi il commento in testa al file)."""
    k = Corpo(altezza, corporatura, pelle)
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
    g = (k.davanti_abito + sopra.get('larga', 0)) * k.u
    if abiti.get('cravatta'):
        _cravatta(k, abiti['cravatta'], g)
    if abiti.get('giacca'):
        _giacca(k, abiti['giacca'])
        g += 0.02 * k.u
    if abiti.get('grembiule'):
        _grembiule(k, abiti['grembiule'])
    _accessori(k, T, accessori, g)
    ob = C.unisci(nome, k.p, (0, 0, 0), angolo_liscio=50)
    # per i corpi niente normali pesate sulle facce grandi: con pochi poligoni appiattirebbero teste e riccioli
    ob.modifiers.remove(ob.modifiers['Normali'])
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
