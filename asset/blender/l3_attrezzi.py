# L3 · Attrezzi dell'officina: seghetto, cacciavite, tronchese, lima e chiave grezza da limare.
# Oggetti da raccogliere. SCALA: seghetto, cacciavite, tronchese e lima a grandezza vera (sono più lunghi di 15 cm);
# la chiave grezza 2:1 come la chiave L1, di cui è la versione da finire (stessa forma, mappa piena con i denti
# segnati a pennarello, acciaio grezzo invece dell'ottone, niente etichetta).
# Cinque oggetti, ognuno adagiato sul piano XY con la lunghezza lungo X (punta o lama verso +X);
# origine al centro dell'ingombro. Nessuna parte mobile.
#   L3_Seghetto       telaio blu ad arco, lama dentata, impugnatura a pistola, galletto per tendere la lama   43 cm
#   L3_Cacciavite     a taglio, manico giallo con l'anello di gomma                                          22 cm
#   L3_Tronchese      tronchese a leva da 45 cm: ganasce corte, piastre imbullonate, manici con le impugnature rosse
#   L3_Lima           lima piatta con le righe del taglio e il manico di legno                               30 cm
#   L3_ChiaveGrezza   chiave da cella non ancora limata (2:1)                                                33 cm
import math
import bmesh
from mathutils import Vector
import comune as C

NOME = 'L3-attrezzi'


# ---------------------------------------------------------------- attrezzi di questo file
def toro(nome, R, r, loc, mat, rot=(0, 0, 0), schiaccia=1.0, seg=24, seg_tubo=6):
    """Come C.toro, ma con meno facce attorno al tubo (gli anelli sottili non ne hanno bisogno)."""
    bm = bmesh.new()
    anelli = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        giro = []
        for j in range(seg_tubo):
            b = 2 * math.pi * j / seg_tubo
            rr = R + r * math.cos(b)
            giro.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), r * math.sin(b) * schiaccia)))
        anelli.append(giro)
    for i in range(seg):
        A, B = anelli[i], anelli[(i + 1) % seg]
        for j in range(seg_tubo):
            bm.faces.new((A[j], B[j], B[(j + 1) % seg_tubo], A[(j + 1) % seg_tubo]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, loc, rot, 0, 1)


def prisma(nome, pts, z0, z1, mat, smussa=0.0, seg=2):
    """Prisma verticale dal poligono pts (piano XY, in senso antiorario) fra le quote z0 e z1."""
    bm = bmesh.new()
    vb = [bm.verts.new((x, y, z0)) for x, y in pts]
    vt = [bm.verts.new((x, y, z1)) for x, y in pts]
    bm.faces.new(vb)
    bm.faces.new(vt)
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((vb[i], vb[j], vt[j], vt[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


def asta(nome, a, b, r, mat, seg=10, smussa=0.0, r2=None):
    """Cilindro (o tronco di cono) dal punto a al punto b."""
    a, b = Vector(a), Vector(b)
    d = b - a
    ob = C.cil(nome, r, d.length, tuple((a + b) / 2), mat, seg=seg, smussa=smussa, r2=r2)
    ob.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    return ob


def fondi(nome, parti):
    """Fonde i pezzi con l'origine al centro dell'ingombro e lo riporta nell'origine.
    Restituisce l'oggetto e la quota a cui va messo per stare appoggiato a terra."""
    import bpy
    bpy.context.view_layer.update()
    pts = C._punti(parti)
    lo = [min(p[i] for p in pts) for i in range(3)]
    hi = [max(p[i] for p in pts) for i in range(3)]
    centro = tuple((a + b) / 2 for a, b in zip(lo, hi))
    ob = C.unisci(nome, parti, centro)
    ob.location = (0, 0, 0)
    return ob, centro[2] - lo[2]


# ---------------------------------------------------------------- seghetto
def _seghetto():
    p = []
    # lama con i denti (esagerati) sul lato basso, tesa fra i due perni
    x0, x1, h, sp = -0.17, 0.205, 0.013, 0.0024
    passo, dente = 0.0085, 0.0045
    pts = [(x1, h)]
    pts.append((x0, h))
    n = int((x1 - x0) / passo)
    for i in range(n + 1):
        x = x0 + i * passo
        pts.append((x, 0.0))
        if i < n:
            pts.append((x + passo * 0.75, -dente))
    pts.append((x1, 0.0))
    pts = [(x, y) for x, y in pts]
    lama = prisma('lama', pts[::-1], -sp / 2, sp / 2, 'acciaio_anello')
    p.append(lama)
    # telaio ad arco: tubo piegato da un perno all'altro
    r = 0.0075
    p.append(C.tubo('telaio', [(0.214, 0.006, 0), (0.218, 0.06, 0), (0.198, 0.106, 0), (0.08, 0.112, 0),
                               (-0.1, 0.11, 0), (-0.168, 0.095, 0), (-0.182, 0.05, 0)], r, 'plastica_blu', seg=6))
    # perni con le alette che tengono la lama
    for x, xa in ((0.207, 0.199), (-0.172, -0.196)):
        p.append(C.box_da(f'aletta{x}', (xa, -0.002, -0.006), (x + 0.008, h + 0.01, 0.006), 'ferro_medio', smussa=0.002))
        p.append(C.cil(f'perno{x}', 0.0045, 0.016, (x, h / 2, 0), 'ferro_scuro', seg=10, smussa=0.0015))
    # galletto per tendere la lama, davanti
    p.append(C.cil('galletto_vite', 0.004, 0.03, (0.232, h / 2, 0), 'ferro_medio', asse='X', seg=8))
    p.append(C.box('galletto', (0.008, 0.034, 0.006), (0.246, h / 2, 0), 'ferro_medio', smussa=0.0025))
    # impugnatura chiusa ad anello, dietro, inclinata come quella di una pistola
    c, ang = Vector((-0.222, 0.012)), math.radians(-20)
    u, v = Vector((-math.sin(ang), math.cos(ang))), Vector((math.cos(ang), math.sin(ang)))
    L, W = 0.088, 0.03
    imp = [c + L * u + W * v, c + L * u - W * v, c - L * u - W * v, c - L * u + W * v]
    ob = prisma('impugnatura', [(q.x, q.y) for q in imp][::-1], -0.013, 0.013, 'plastica_nera', smussa=0.007, seg=3)
    foro = C.buca(ob, 'foro_impugnatura', (0.026, 0.112, 0.1), tuple(c + 0.005 * v) + (0,))
    foro.rotation_euler.z = ang
    p.append(ob)
    p.append(C.cil('vite_impugnatura', 0.0055, 0.03, tuple(c + 0.068 * u - 0.012 * v) + (0,), 'ferro_medio', seg=10, smussa=0.002))
    return fondi('L3_Seghetto', p)


# ---------------------------------------------------------------- cacciavite
def _cacciavite():
    p = []
    rot = (0, math.radians(90), 0)          # il tornio lavora su Z: lo si corica lungo X
    manico = [(0.0, 0.0), (0.009, 0.0), (0.0145, 0.004), (0.0165, 0.014), (0.0165, 0.07), (0.0148, 0.09),
              (0.0105, 0.1), (0.0075, 0.108), (0.0, 0.108)]
    p.append(C.tornio('manico', [(r, z) for r, z in manico], (-0.11, 0, 0), 'plastica_gialla', seg=12, rot=rot))
    # anello di gomma sull'impugnatura e scanalature
    p.append(C.tornio('gomma', [(0.0, 0.03), (0.0172, 0.03), (0.0178, 0.036), (0.0178, 0.058), (0.0172, 0.064), (0.0, 0.064)],
                      (-0.11, 0, 0), 'gomma_nera', seg=12, rot=rot))
    p.append(C.cil('ghiera', 0.0062, 0.01, (-0.002 + 0.0, 0, 0), 'ferro_medio', asse='X', seg=10, smussa=0.002))
    # stelo e punta a taglio
    p.append(C.cil('stelo', 0.0038, 0.1, (0.05, 0, 0), 'inox', asse='X', seg=10))
    p.append(C.box('punta', (0.016, 0.0095, 0.0024), (0.104, 0, 0), 'inox', smussa=0.0009))
    return fondi('L3_Cacciavite', p)


# ---------------------------------------------------------------- tronchese a leva
def _tronchese():
    p = []
    sp = 0.018
    # ganasce: due becchi corti che si chiudono sulla punta
    for s in (1, -1):
        g = [(0.06, 0.0), (0.2, 0.0), (0.218, 0.004 * s), (0.2, 0.024 * s), (0.14, 0.036 * s), (0.08, 0.03 * s)]
        if s < 0:
            g = g[::-1]
        p.append(prisma(f'ganascia{s}', g, -sp / 2, sp / 2, 'ferro_scuro', smussa=0.003))
        p.append(prisma(f'filo{s}', [(0.1, 0.0), (0.212, 0.0), (0.2, 0.012 * s)] if s > 0 else [(0.2, 0.012 * s), (0.212, 0.0), (0.1, 0.0)],
                        sp / 2, sp / 2 + 0.0012, 'acciaio_anello'))
    # piastre delle leve, sopra e sotto, con tre bulloni
    piastra = [(0.03, -0.034), (0.13, -0.03), (0.14, 0.0), (0.13, 0.03), (0.03, 0.034), (0.01, 0.0)]
    for z, nome in ((sp / 2, 'su'), (-sp / 2 - 0.005, 'giu')):
        p.append(prisma(f'piastra_{nome}', piastra, z, z + 0.005, 'ferro_medio', smussa=0.0015))
    for x, y in ((0.115, 0.0), (0.04, 0.02), (0.04, -0.02)):
        p.append(C.cil(f'bullone{x}{y}', 0.0075, sp + 0.016, (x, y, 0), 'ferro_scuro', seg=6, smussa=0.002))
    # manici: tubi che si aprono a V, con le impugnature rosse e il tappo
    for s in (1, -1):
        a, b = (0.03, 0.022 * s, 0), (-0.25, 0.062 * s, 0)
        p.append(asta(f'manico{s}', a, b, 0.0085, 'ferro_scuro', seg=10))
        g0, g1 = (-0.08, 0.0465 * s, 0), (-0.255, 0.0625 * s, 0)
        p.append(asta(f'impugnatura{s}', g0, g1, 0.0135, 'plastica_rossa', seg=12, smussa=0.004))
        p.append(asta(f'collarino{s}', (-0.08, 0.0465 * s, 0), (-0.09, 0.0474 * s, 0), 0.0155, 'plastica_rossa', seg=12, smussa=0.002))
    return fondi('L3_Tronchese', p)


# ---------------------------------------------------------------- lima
def _lima():
    p = []
    rot = (0, math.radians(90), 0)
    x0, x1 = -0.03, 0.17                  # lama
    w0, w1, sp = 0.022, 0.012, 0.0055
    lama = [(x0, -w0 / 2), (x1 - 0.008, -w1 / 2), (x1, 0.0), (x1 - 0.008, w1 / 2), (x0, w0 / 2)]
    p.append(prisma('lama', lama, -sp / 2, sp / 2, 'ferro_scuro', smussa=0.0012))
    # righe del taglio, di traverso
    k = 0
    x = x0 + 0.01
    while x < x1 - 0.02:
        w = w0 + (w1 - w0) * (x - x0) / (x1 - x0) - 0.004
        p.append(C.box(f'riga{k}', (0.0018, w / math.cos(math.radians(28)), 0.0012), (x, 0, sp / 2), 'ferro_medio', smussa=0, rot=(0, 0, math.radians(28))))
        x += 0.0085
        k += 1
    # codolo e manico di legno a pera, con la ghiera
    p.append(C.box('codolo', (0.03, 0.008, 0.004), (x0 - 0.012, 0, 0), 'ferro_scuro', smussa=0.001))
    p.append(C.cil('ghiera', 0.0115, 0.012, (x0 - 0.022, 0, 0), 'ottone', asse='X', seg=12, smussa=0.002))
    manico = [(0.0, 0.0), (0.008, 0.0), (0.0135, 0.006), (0.016, 0.03), (0.0145, 0.07), (0.0105, 0.095), (0.0105, 0.1), (0.0, 0.1)]
    p.append(C.tornio('manico', manico, (x0 - 0.028, 0, 0), 'legno_chiaro', seg=12, rot=(0, math.radians(-90), 0)))
    return fondi('L3_Lima', p)


# ---------------------------------------------------------------- chiave grezza (2:1, come L1)
def _chiave_grezza():
    p = []
    sp = 0.012
    mat = 'acciaio_anello'
    p.append(toro('anello_testa', 0.05, 0.016, (-0.11, 0, 0), mat, schiaccia=0.55, seg=28, seg_tubo=8))
    p.append(C.cil('collo', 0.017, 0.04, (-0.05, 0, 0), mat, asse='X', smussa=0.004))
    for x in (-0.06, -0.035):
        p.append(C.cil(f'collare{x}', 0.024, 0.012, (x, 0, 0), mat, asse='X', smussa=0.004))
    p.append(C.cil('canna', 0.014, 0.2, (0.07, 0, 0), mat, asse='X'))
    p.append(C.sfera('punta', 0.016, (0.17, 0, 0), mat, seg=14))
    # mappa piena, ancora da limare
    p.append(C.box_da('mappa', (0.10, -0.07, -sp / 2), (0.165, -0.004, sp / 2), mat, smussa=0.003))
    # i denti da ricavare, segnati a pennarello sulla faccia di sopra
    z = sp / 2 + 0.0004
    for xa, xb in ((0.118, 0.127), (0.14, 0.148)):
        p.append(C.box_da(f'segno_sx{xa}', (xa, -0.0705, z - 0.0006), (xa + 0.0018, -0.026, z + 0.0006), 'inchiostro', smussa=0))
        p.append(C.box_da(f'segno_dx{xa}', (xb - 0.0018, -0.0705, z - 0.0006), (xb, -0.026, z + 0.0006), 'inchiostro', smussa=0))
        p.append(C.box_da(f'segno_fondo{xa}', (xa, -0.0278, z - 0.0006), (xb, -0.026, z + 0.0006), 'inchiostro', smussa=0))
    p.append(C.box_da('segno_base', (0.1, -0.0278 + 0.009, z - 0.0006), (0.103, -0.0278 + 0.0108, z + 0.0006), 'inchiostro', smussa=0))
    return fondi('L3_ChiaveGrezza', p)


def costruisci(contorno=True):
    C.collezione('L3 Attrezzi')
    pezzi = [_seghetto(), _cacciavite(), _tronchese(), _lima(), _chiave_grezza()]
    radici = [o for o, _ in pezzi]

    def posa():
        # in fila come sul banco da lavoro, con le punte in alto
        for (o, z), r in zip(pezzi, (88, 93, 90, 86, 92)):
            o.location.z = z
            o.rotation_euler.z = math.radians(r)
        C.in_fila(radici, spazio=0.07)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=8, quota=52, lente=60, posa=posa, inquadra=radici, margine=0.88, lato=(1300, 1000))],
    }
