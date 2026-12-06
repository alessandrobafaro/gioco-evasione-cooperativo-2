# P6 · Cortile passeggi e tetti: quello che la simulazione delle routine ha sempre usato e non si vedeva (le panche,
# le panche piane, il telaio delle trazioni, i canestri: strumenti/arredi-cortile.js), e gli impianti sui tetti
# (le porte da calcetto, la tettoia e la fontanella sono H1, il pallone H6, antenna, parabole e serbatoi H3).
#
# Oggetti per il gioco (un kit: le radici sono esportate nell'origine; nessuna parte mobile):
#   P6_Canestro       impianto da basket a sbalzo: palo quadro zincato 0,14 m alto 3,60 m sulla piastra, braccio a
#                     traliccio di 2,17 m, tabellone 1,20 × 0,90 m (bordo e rettangolo rossi) con il fondo a 2,90 m,
#                     ferro arancio Ø 45 cm a 3,05 m con la retina. Origine a terra al centro del palo; il tabellone e il
#                     ferro verso -Y: la faccia del tabellone a 2,20 m dal palo, il centro del ferro a 2,575 m.
#   P6_Panca          panca da esterno 2,40 × 0,45 m: tre piedi di cemento, seduta di quattro listoni a 0,45 m,
#                     schienale di due listoni (verso +Y) sui montanti d'acciaio. Origine a terra al centro, il davanti
#                     verso -Y. La seduta copre il centro dell'ingombro (ci si siede lì).
#   P6_TelaioTrazioni telaio delle trazioni: quattro montanti zincati Ø 76 mm a 1,30 m l'uno dall'altro (x = ±0,65 e
#                     ±1,95) su plinti di cemento, tre sbarre Ø 34 mm a 2,10, 2,30 e 2,50 m. Origine a terra al centro.
#   P6_PancaPiana     panca piana col rack: panca imbottita 0,30 × 1,30 m alta 0,43 m (da y = +0,10 a +1,40, dietro
#                     la linea del bilanciere), due montanti a x = ±0,73 con i ganci, bilanciere lungo 1,60 m a 1,02 m
#                     con due dischi (x = ±0,50). Origine a terra sulla linea del bilanciere, al centro.
#   P6_Condizionatore unità esterna del condizionatore sui piedini antivibranti e sul telaio zincato: 0,80 × 0,32 m,
#                     alta 0,72 m, la griglia del ventilatore verso -Y, i tubi in rame coibentati che scendono nella
#                     scatola di passaggio sul fianco (+X). A terra, origine al centro.
#   P6_AntennaTV      antenna televisiva su treppiede: tre gambe a 0,55 m, palo alto 2,40 m, una antenna a pettine
#                     lunga 1,05 m e una a farfalla più in basso. Origine a terra al centro del palo.
#   P6_Parabola       parabola Ø 60 cm sul palo corto con il piede a croce e due blocchetti di cemento, guarda verso -Y
#                     (in alto, a 35°). Alta 1,10 m. Origine a terra al centro del palo.
import math
import bpy
import bmesh
from mathutils import Vector
import comune as C

NOME = 'P6-cortile-tetti'

C.colori({
    'p6_listone': ('#9A6B45', 0.80, 0),
    'p6_imbottitura': ('#3A3D45', 0.65, 0),
    'p6_retina': ('#F2F2EC', 0.90, 0),
})


def asta(nome, p0, p1, r, mat, seg=8):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    ob = C._oggetto(nome, C._cil(r, d.length, seg), mat, (p0 + p1) / 2, (0, 0, 0), 0, 1)
    ob.rotation_mode = 'QUATERNION'
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    return ob


# ---------------------------------------------------------------- canestro
def _canestro():
    p = []
    p.append(C.box('piastra', (0.40, 0.40, 0.02), (0, 0, 0.01), 'ferro_scuro', smussa=0.004, seg=1))
    # il palo comincia dentro la piastra: col fondo a terra, le due facce di sotto sullo stesso piano
    p.append(C.box('palo', (0.14, 0.14, 3.582), (0, 0, 1.809), 'acciaio_zincato', smussa=0.012, seg=2))
    p.append(C.box('tappo', (0.15, 0.15, 0.02), (0, 0, 3.61), 'ferro_scuro', smussa=0.004, seg=1))
    p.append(C.box('protezione', (0.20, 0.20, 1.60), (0, 0, 0.90), 'giallo_sicurezza', smussa=0.04, seg=2))
    yb = -2.17                                   # retro del tabellone
    # braccio a traliccio: due correnti e le diagonali, doppio (x = ±0,10)
    for s in (-1, 1):
        x = 0.10 * s
        p.append(asta(f'sopra{s}', (x, -0.05, 3.50), (x, yb + 0.06, 3.50), 0.022, 'acciaio_zincato', seg=8))
        p.append(asta(f'sotto{s}', (x, -0.05, 2.80), (x, yb + 0.06, 3.15), 0.022, 'acciaio_zincato', seg=8))
        for k in range(3):
            y0 = -0.05 + (yb + 0.11) * k / 3
            y1 = -0.05 + (yb + 0.11) * (k + 1) / 3
            z0 = 2.80 + 0.35 * k / 3
            p.append(asta(f'diag{s}{k}', (x, y0, z0), (x, y1, 3.50), 0.014, 'acciaio_zincato', seg=6))
    p.append(C.box('telaio_tab', (0.80, 0.05, 0.60), (0, yb + 0.03, 3.25), 'acciaio_zincato', smussa=0.01, seg=1))
    # tabellone: bianco, bordo e rettangolo rossi in rilievo di 3 mm sulla faccia (verso -Y)
    zt0, W, H, T = 2.90, 1.20, 0.90, 0.03
    yf = yb - T                                  # faccia del tabellone: -2,20
    p.append(C.box('tabellone', (W, T, H), (0, yb - T / 2, zt0 + H / 2), 'bianco_smalto', smussa=0.01, seg=1))
    rb = 0.05
    for nome, dim, loc in (('bordo_su', (W, 0.003, rb), (0, yf - 0.0015, zt0 + H - rb / 2)), ('bordo_giu', (W, 0.003, rb), (0, yf - 0.0015, zt0 + rb / 2)),
                           ('bordo_s', (rb, 0.003, H - 2 * rb), (-W / 2 + rb / 2, yf - 0.0015, zt0 + H / 2)),
                           ('bordo_d', (rb, 0.003, H - 2 * rb), (W / 2 - rb / 2, yf - 0.0015, zt0 + H / 2)),
                           ('ret_su', (0.59, 0.003, 0.05), (0, yf - 0.0015, zt0 + 0.15 + 0.45 - 0.025)),
                           ('ret_s', (0.05, 0.003, 0.40), (-0.27, yf - 0.0015, zt0 + 0.15 + 0.20)),
                           ('ret_d', (0.05, 0.003, 0.40), (0.27, yf - 0.0015, zt0 + 0.15 + 0.20))):
        p.append(C.box(nome, dim, loc, 'rosso_sicurezza', smussa=0))
    # ferro e retina
    zf = 3.05
    yc = yf - 0.15 - 0.225
    p.append(C.box('staffa', (0.20, 0.15, 0.10), (0, yf - 0.075, zf - 0.04), 'arancio', smussa=0.008, seg=1))
    p.append(C._oggetto('ferro', C._toro(0.225, 0.010, 24, 6), 'arancio', (0, yc, zf), (0, 0, 0), 0, 1))
    for k in range(10):
        a = 2 * math.pi * (k + 0.5) / 10
        b = a + math.radians(18)
        p.append(asta(f'filo{k}', (0.222 * math.cos(a), yc + 0.222 * math.sin(a), zf - 0.01), (0.15 * math.cos(b), yc + 0.15 * math.sin(b), zf - 0.40),
                      0.006, 'p6_retina', seg=4))
    p.append(C._oggetto('anello_retina', C._toro(0.17, 0.006, 16, 4), 'p6_retina', (0, yc, zf - 0.28), (0, 0, 0), 0, 1))
    p.append(C._oggetto('fondo_retina', C._toro(0.15, 0.006, 16, 4), 'p6_retina', (0, yc, zf - 0.40), (0, 0, 0), 0, 1))
    return C.unisci('P6_Canestro', p)


# ---------------------------------------------------------------- panca da esterno
def _panca():
    L = 2.40
    p = []
    for x in (-1.0, 0.0, 1.0):
        p.append(C.box(f'piede{x}', (0.09, 0.40, 0.40), (x, -0.02, 0.20), 'cemento', smussa=0.015, seg=2))
        p.append(C.box(f'montante{x}', (0.05, 0.03, 0.48), (x, 0.195, 0.61), 'ferro_scuro', smussa=0.006, seg=1, rot=(math.radians(-8), 0, 0)))
    for k in range(4):
        y = -0.165 + 0.105 * k
        p.append(C.box(f'seduta{k}', (L, 0.09, 0.045), (0, y, 0.4275), 'p6_listone', smussa=0.012, seg=2))
    for k, z in enumerate((0.62, 0.76)):
        p.append(C.box(f'schienale{k}', (L, 0.035, 0.10), (0, 0.205 + 0.02 * k, z), 'p6_listone', smussa=0.012, seg=2, rot=(math.radians(-8), 0, 0)))
    return C.unisci('P6_Panca', p)


# ---------------------------------------------------------------- telaio delle trazioni
def _telaio():
    p = []
    xs = (-1.95, -0.65, 0.65, 1.95)
    for i, x in enumerate(xs):
        p.append(C.box(f'plinto{i}', (0.26, 0.26, 0.04), (x, 0, 0.02), 'cemento', smussa=0.01, seg=1))
        p.append(C.cil(f'montante{i}', 0.038, 2.562, (x, 0, 1.319), 'acciaio_zincato', seg=12))   # dal plinto in su
        p.append(C.cil(f'tappo{i}', 0.042, 0.03, (x, 0, 2.615), 'ferro_scuro', seg=12))
    for i, z in enumerate((2.10, 2.30, 2.50)):
        p.append(C.cil(f'sbarra{i}', 0.017, 1.30, ((xs[i] + xs[i + 1]) / 2, 0, z), 'inox', asse='X', seg=10))
        for s in (0, 1):
            p.append(C.cil(f'giunto{i}{s}', 0.045, 0.07, (xs[i + s], 0, z), 'ferro_scuro', seg=10))
    return C.unisci('P6_TelaioTrazioni', p)


# ---------------------------------------------------------------- panca piana col rack
def _panca_piana():
    p = []
    # panca: imbottitura sul telaio, due piedi a T
    p.append(C.box('imbottitura', (0.30, 1.30, 0.07), (0, 0.75, 0.395), 'p6_imbottitura', smussa=0.025, seg=3))
    p.append(C.box('trave', (0.08, 1.20, 0.06), (0, 0.75, 0.33), 'ferro_scuro', smussa=0.008, seg=1))
    for y in (0.20, 1.30):
        p.append(C.box(f'gamba{y}', (0.06, 0.06, 0.30), (0, y, 0.15), 'ferro_scuro', smussa=0.008, seg=1))
        p.append(C.box(f'piede{y}', (0.40, 0.06, 0.04), (0, y, 0.02), 'ferro_scuro', smussa=0.008, seg=1))
    # rack: due montanti con i ganci, la base
    for s in (-1, 1):
        x = 0.73 * s
        p.append(C.box(f'ritto{s}', (0.06, 0.06, 1.15), (x, 0, 0.575), 'ferro_scuro', smussa=0.008, seg=1))
        p.append(C.box(f'base{s}', (0.10, 0.36, 0.05), (x, 0, 0.025), 'ferro_scuro', smussa=0.008, seg=1))
        p.append(C.box(f'gancio{s}', (0.06, 0.09, 0.04), (x, -0.06, 0.99), 'ferro_medio', smussa=0.006, seg=1))
        p.append(C.box(f'labbro{s}', (0.06, 0.02, 0.05), (x, -0.095, 1.025), 'ferro_medio', smussa=0.004, seg=1))
    p.append(C.box('traversa', (1.40, 0.06, 0.05), (0, 0.15, 0.025), 'ferro_scuro', smussa=0.008, seg=1))
    p.append(asta('collegamento', (0, 0.15, 0.025), (0, 0.20, 0.025), 0.02, 'ferro_scuro'))
    # bilanciere sui ganci, due dischi e i fermi
    zb = 1.02
    p.append(C.cil('bilanciere', 0.014, 1.60, (0, -0.06, zb), 'inox', asse='X', seg=10))
    for s in (-1, 1):
        p.append(C.cil(f'disco{s}', 0.17, 0.035, (0.50 * s, -0.06, zb), 'plastica_nera', asse='X', seg=16))
        p.append(C.cil(f'fermo{s}', 0.025, 0.03, (0.535 * s, -0.06, zb), 'ferro_medio', asse='X', seg=10))
    return C.unisci('P6_PancaPiana', p)


# ---------------------------------------------------------------- condizionatore
def _condizionatore():
    W, D, H = 0.80, 0.30, 0.55
    z0 = 0.17
    p = []
    for s in (-1, 1):
        p.append(C.box(f'longherone{s}', (0.05, D + 0.10, 0.05), (0.30 * s, 0, z0 - 0.075), 'acciaio_zincato', smussa=0.006, seg=1))
        for t in (-1, 1):
            p.append(C.box(f'piedino{s}{t}', (0.07, 0.07, 0.05), (0.30 * s, 0.13 * t, 0.025), 'gomma_nera', smussa=0.01, seg=1))
            p.append(C.box(f'ritto{s}{t}', (0.04, 0.04, 0.07), (0.30 * s, 0.13 * t, 0.085), 'acciaio_zincato', smussa=0.004, seg=1))
    p.append(C.box('cassa', (W, D, H), (0, 0, z0 + H / 2), 'plastica_bianca', smussa=0.012, seg=2))
    # griglia del ventilatore: anello scuro con il fondo, pale e i raggi della griglia
    xc, zc, R = -0.10, z0 + H / 2, 0.21
    p.append(C.cil('fondo_ventola', R, 0.006, (xc, -D / 2 - 0.002, zc), 'ferro_scuro', asse='Y', seg=20))
    p.append(C._oggetto('anello', C._toro(R, 0.012, 20, 5), 'plastica_grigia', (xc, -D / 2 - 0.008, zc), (math.pi / 2, 0, 0), 0, 1))
    for k in range(4):
        a = math.pi * k / 4
        d = Vector((math.cos(a), 0, math.sin(a))) * R
        p.append(asta(f'griglia{k}', Vector((xc, -D / 2 - 0.012, zc)) - d, Vector((xc, -D / 2 - 0.012, zc)) + d, 0.004, 'plastica_grigia', seg=4))
    p.append(C.cil('mozzo', 0.04, 0.012, (xc, -D / 2 - 0.009, zc), 'plastica_grigia', asse='Y', seg=12))
    # fianco: coperchio dei rubinetti, i tubi coibentati che scendono nella scatola di passaggio
    p.append(C.box('coperchio', (0.012, 0.18, 0.20), (W / 2 + 0.006, 0.02, z0 + 0.16), 'plastica_grigia', smussa=0.004, seg=1))
    for k, y in enumerate((-0.02, 0.05)):
        p.append(asta(f'tubo{k}', (W / 2 + 0.03, y, z0 + 0.12), (W / 2 + 0.03, y, 0.12), 0.016, 'plastica_nera'))
    p.append(C.box('passaggio', (0.14, 0.18, 0.12), (W / 2 + 0.03, 0.015, 0.06), 'plastica_grigia', smussa=0.01, seg=1))
    p.append(C.box('marca', (0.12, 0.003, 0.03), (0.25, -D / 2 - 0.0015, z0 + H - 0.06), 'ferro_medio', smussa=0))
    return C.unisci('P6_Condizionatore', p)


# ---------------------------------------------------------------- antenna televisiva
def _antenna_tv():
    p = []
    for k in range(3):
        a = math.radians(90 + 120 * k)
        p.append(asta(f'gamba{k}', (0, 0, 0.55), (0.55 * math.cos(a), 0.55 * math.sin(a), 0.02), 0.014, 'acciaio_zincato', seg=6))
        p.append(C.box(f'zoccolo{k}', (0.12, 0.12, 0.03), (0.55 * math.cos(a), 0.55 * math.sin(a), 0.015), 'cemento', smussa=0.006, seg=1))
    p.append(C.cil('palo', 0.022, 2.40, (0, 0, 1.20), 'acciaio_zincato', seg=8))
    # antenna a pettine: il boom verso -Y, gli elementi lungo X
    zb = 2.25
    p.append(C.cil('boom', 0.012, 1.05, (0, -0.32, zb), 'alluminio', asse='Y', seg=6))
    for k in range(9):
        y = 0.18 - 0.12 * k
        L = 0.36 - 0.018 * k if k else 0.48
        p.append(C.cil(f'elemento{k}', 0.005, L, (0, y, zb), 'alluminio', asse='X', seg=5))
    p.append(C.box('scatola', (0.06, 0.05, 0.08), (0, -0.04, zb - 0.06), 'plastica_bianca', smussa=0.008, seg=1))
    # antenna a farfalla più in basso
    zf = 1.80
    p.append(C.cil('boom2', 0.010, 0.40, (0, -0.15, zf), 'alluminio', asse='Y', seg=6))
    for s in (-1, 1):
        p.append(asta(f'baffo{s}', (0, -0.30, zf), (0.28 * s, -0.42, zf + 0.10), 0.006, 'alluminio', seg=5))
        p.append(asta(f'baffo2{s}', (0, -0.30, zf), (0.28 * s, -0.42, zf - 0.10), 0.006, 'alluminio', seg=5))
    p.append(asta('cavo', (0.03, -0.04, zb - 0.10), (0.03, 0.0, 0.10), 0.004, 'plastica_nera', seg=4))
    return C.unisci('P6_AntennaTV', p)


# ---------------------------------------------------------------- parabola
def _parabola():
    p = []
    p.append(C.box('croce_x', (0.80, 0.06, 0.04), (0, 0, 0.02), 'acciaio_zincato', smussa=0.006, seg=1))
    p.append(C.box('croce_y', (0.06, 0.80, 0.04), (0, 0, 0.02), 'acciaio_zincato', smussa=0.006, seg=1))
    for s in (-1, 1):
        p.append(C.box(f'blocco{s}', (0.20, 0.10, 0.07), (0.30 * s, 0, 0.075), 'cemento', smussa=0.01, seg=1))
    p.append(C.cil('palo', 0.024, 0.80, (0, 0, 0.42), 'acciaio_zincato', seg=8))
    # piatto: guscio parabolico Ø 0,60, inclinato di 35° verso -Y
    bm = bmesh.new()
    seg, an = 18, 5
    R, prof = 0.30, 0.07
    centro = bm.verts.new((0, 0, 0))
    anelli = []
    for j in range(1, an + 1):
        r = R * j / an
        z = prof * (r / R) ** 2
        anelli.append([bm.verts.new((r * math.cos(2 * math.pi * i / seg), r * math.sin(2 * math.pi * i / seg), z)) for i in range(seg)])
    for i in range(seg):
        bm.faces.new((centro, anelli[0][i], anelli[0][(i + 1) % seg]))
    for A, B in zip(anelli, anelli[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((A[i], B[i], B[j], A[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.008)
    piatto = C._oggetto('piatto', bm, 'plastica_bianca', (0, -0.06, 0.88), (math.radians(90 - 35), 0, 0), 0, 1)
    p.append(piatto)
    # braccio dell'illuminatore (LNB) e l'illuminatore
    n = Vector((0, -math.cos(math.radians(35)), math.sin(math.radians(35))))
    c = Vector((0, -0.06, 0.88))
    p.append(asta('braccio', c + Vector((0, 0.0, -0.25)), c + n * 0.36, 0.010, 'plastica_grigia', seg=6))
    p.append(C.box('lnb', (0.05, 0.10, 0.05), tuple(c + n * 0.38), 'plastica_grigia', smussa=0.01, seg=1))
    p[-1].rotation_euler.x = math.radians(-55)
    p.append(asta('staffa', (0, 0, 0.78), (0, -0.06, 0.86), 0.02, 'acciaio_zincato', seg=6))
    return C.unisci('P6_Parabola', p)


def costruisci(contorno=True):
    C.collezione('P6 Cortile tetti')
    radici = [_canestro(), _panca(), _telaio(), _panca_piana(), _condizionatore(), _antenna_tv(), _parabola()]
    canestro, panca, telaio, pancap, cond, antenna, parabola = radici
    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('cortile', (-6.5, -4.5, -0.08), (6.5, 4.0, 0), 'cemento', smussa=0.02))
        C.collezione('P6 Cortile tetti')

    def posa():
        canestro.location = (-5.2, 2.6, 0)
        panca.location = (-1.6, 3.2, 0)
        telaio.location = (2.6, 3.4, 0)
        pancap.location = (2.4, 0.0, 0)
        pancap.rotation_euler.z = math.radians(180)
        cond.location = (-1.8, -2.4, 0)
        antenna.location = (0.4, -2.0, 0)
        parabola.location = (4.6, -2.6, 0)
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=25, quota=22, lente=40, posa=posa, inquadra=radici, margine=0.95, lato=(1500, 1000))],
    }
