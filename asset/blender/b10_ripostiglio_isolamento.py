# B10 · Ripostiglio del reparto di isolamento: la pila dei materassi tolti dalle celle (in pianta 0,90 × 1,90 m) e il
# mucchio di arredi rotti (in pianta 1,20 × 1,20 m). Dietro la pila e dentro il mucchio ci si nasconde.
#
# Oggetti per il gioco (due radici esportate nell'origine):
#   B10_PilaMaterassi   sette materassi 1,90 × 0,80 m uno sull'altro, un po' storti, e uno arrotolato in cima:
#                       origine a terra al centro; lunghezza su X; alta circa 1,15 m
#   B10_Cuscino         figli della pila, sul materasso in cima: il cuscino schiacciato contro il rotolo e un lenzuolo
#   B10_Lenzuolo        piegato. Origine al centro della faccia di sotto; si prendono
#   B10_ArrediRotti     mucchio di 1,20 × 1,20 m, alto circa 1,15 m: tavolo rovesciato con una gamba spezzata, sedia di
#                       plastica, sgabello capovolto, testiera di branda appoggiata, assi, cassetta e secchio.
#                       Origine a terra al centro
import math
import bpy
from mathutils import Matrix
import comune as C

NOME = 'B10-ripostiglio-isolamento'


def _pila():
    p = []
    L, W, H = 1.90, 0.80, 0.13
    tipi = [('materasso', 'righe_materasso'), ('stoffa_blu', 'stoffa_grigia'), ('materasso', 'righe_materasso'),
            ('stoffa_verde', 'stoffa_grigia'), ('materasso', 'righe_materasso'), ('stoffa_blu', 'stoffa_grigia'),
            ('materasso', 'righe_materasso')]
    spost = [(0.0, 0.0, 0), (0.03, -0.02, 2), (-0.02, 0.025, -2), (0.04, 0.0, 3), (-0.03, -0.03, -1), (0.02, 0.02, 4), (-0.01, -0.02, -3)]
    z = 0.0
    for i, ((mat, cuc), (dx, dy, rz)) in enumerate(zip(tipi, spost)):
        h = H - 0.012 * (i % 2)            # i più vecchi sono più schiacciati
        zc = z + h / 2
        rot = (0, 0, math.radians(rz))
        p.append(C.box(f'materasso{i}', (L - 0.02 * (i % 3), W - 0.02 * (i % 2), h), (dx, dy, zc), mat, smussa=0.045, seg=3, rot=rot))
        p.append(C.box(f'cucitura{i}', (L - 0.02 * (i % 3) + 0.006, W - 0.02 * (i % 2) + 0.006, 0.016), (dx, dy, zc), cuc, smussa=0.007, seg=1, rot=rot))
        z += h - 0.008                     # si schiacciano un po' l'uno sull'altro
    # in cima, un materasso arrotolato e legato con due cinghie
    zr = z + 0.15
    p.append(C.cil('rotolo', 0.16, W - 0.04, (-0.25, 0.0, zr), 'materasso', asse='Y', smussa=0.05, seg=20))
    p.append(C.cil('rotolo_spirale', 0.125, W - 0.035, (-0.25, 0.0, zr), 'righe_materasso', asse='Y', seg=20))
    p.append(C.cil('rotolo_cuore', 0.07, W - 0.03, (-0.25, 0.0, zr), 'materasso', asse='Y', seg=16))
    for y in (-0.22, 0.22):
        p.append(C._oggetto(f'cinghia{y}', C._toro(0.165, 0.012, 18, 5, 0.5), 'gomma_nera', (-0.25, y, zr), (math.radians(90), 0, 0), 0, 1))
    pila = C.unisci('B10_PilaMaterassi', p, (0, 0, 0))
    # sopra, a parte: un cuscino schiacciato contro il rotolo e un lenzuolo piegato (la riga chiara è la piega)
    q = [C.box('cuscino', (0.36, 0.5, 0.1), (0.22, 0.04, z + 0.05), 'lenzuolo', smussa=0.045, seg=4, rot=(0, math.radians(-6), math.radians(14)))]
    cuscino = C.unisci('B10_Cuscino', q, _base(q))
    rz = (0, 0, math.radians(-8))
    q = [C.box('lenzuolo', (0.36, 0.28, 0.06), (0.64, -0.02, z + 0.025), 'lenzuolo', smussa=0.018, seg=3, rot=rz),
         C.box('lenzuolo_piega', (0.366, 0.272, 0.008), (0.64, -0.02, z + 0.025), 'materasso', smussa=0.003, seg=1, rot=rz)]
    lenzuolo = C.unisci('B10_Lenzuolo', q, _base(q))
    for o in (cuscino, lenzuolo):
        C.figlio(o, pila)
    return pila, cuscino, lenzuolo


def _base(parti):
    """Centro della faccia di sotto dei pezzi (in XY il centro dell'ingombro, in Z il punto più basso)."""
    bpy.context.view_layer.update()
    pts = C._punti(parti)
    return ((min(p.x for p in pts) + max(p.x for p in pts)) / 2, (min(p.y for p in pts) + max(p.y for p in pts)) / 2, min(p.z for p in pts))


def _sedia_plastica(p, loc, rz, inclina):
    """Sedia impilabile di plastica: seduta, schienale e quattro gambe; costruita dritta e poi ruotata."""
    from mathutils import Matrix, Vector
    M = Matrix.Translation(loc) @ Matrix.Rotation(math.radians(rz), 4, 'Z') @ Matrix.Rotation(math.radians(inclina), 4, 'X')
    pezzi = []
    pezzi.append(C.box('sedia_seduta', (0.44, 0.42, 0.03), (0, 0, 0.44), 'plastica_verde', smussa=0.012, seg=2))
    pezzi.append(C.box('sedia_schienale', (0.42, 0.03, 0.34), (0, 0.2, 0.66), 'plastica_verde', smussa=0.012, seg=2, rot=(math.radians(-8), 0, 0)))
    for sx in (-1, 1):
        for sy in (-1, 1):
            pezzi.append(C.cil(f'sedia_gamba{sx}{sy}', 0.016, 0.44, (sx * 0.19, sy * 0.18, 0.22), 'ferro_medio', seg=8))
    bpy.context.view_layer.update()
    for o in pezzi:
        o.matrix_world = M @ o.matrix_world
    p += pezzi


def _mucchio():
    p = []
    # tavolo rovesciato: piano a terra, gambe in aria, una spezzata
    ty = 0.12
    p.append(C.box_da('piano', (-0.55, ty - 0.3, 0.0), (0.55, ty + 0.3, 0.035), 'legno_chiaro', smussa=0.01, seg=2))
    p.append(C.box_da('telaio', (-0.5, ty - 0.25, 0.035), (0.5, ty + 0.25, 0.08), 'blu_letto', smussa=0.01))
    gambe = [(-0.47, ty - 0.22, 0.72), (0.47, ty - 0.22, 0.72), (-0.47, ty + 0.22, 0.72), (0.47, ty + 0.22, 0.34)]
    for i, (x, y, z1) in enumerate(gambe):
        p.append(C.box_da(f'gamba{i}', (x - 0.025, y - 0.025, 0.08), (x + 0.025, y + 0.025, z1), 'blu_letto', smussa=0.01))
    # il pezzo spezzato della gamba, a terra
    p.append(C.box('gamba_rotta', (0.05, 0.05, 0.34), (0.42, -0.5, 0.025), 'blu_letto', smussa=0.01, rot=(math.radians(90), 0, math.radians(70))))
    # sedia di plastica in piedi sul tavolo, storta
    _sedia_plastica(p, (-0.12, ty + 0.02, 0.08), 25, 8)
    # testiera di branda appoggiata davanti alle gambe
    a = math.radians(24)
    yb, zb = -0.42, 0.0
    def lungo(nome, u0, u1, v, r=0.022):
        # pezzo orizzontale della testiera (u lungo X), v lungo la testiera inclinata
        return C.cil(nome, r, u1 - u0, ((u0 + u1) / 2, yb + v * math.sin(a), zb + v * math.cos(a)), 'blu_letto', asse='X', seg=10)
    for v in (0.06, 0.62):
        p.append(lungo(f'corrente{v}', -0.42, 0.42, v))
    for k in range(6):
        x = -0.42 + 0.84 * k / 5
        r = 0.026 if k in (0, 5) else 0.014
        o = C.cil(f'sbarra{k}', r, 0.66, (x, yb + 0.33 * math.sin(a), zb + 0.33 * math.cos(a)), 'blu_letto', seg=10)
        o.rotation_euler.x = -a
        p.append(o)
    # sgabello capovolto sul tavolo
    xs, ys = 0.27, ty - 0.02
    p.append(C.cil('sgabello_seduta', 0.16, 0.035, (xs, ys, 0.0975), 'legno_chiaro', smussa=0.01, seg=20))
    p.append(C.cil('sgabello_colonna', 0.03, 0.4, (xs, ys, 0.315), 'blu_letto', seg=12))
    p.append(C.cil('sgabello_flangia', 0.12, 0.014, (xs, ys, 0.522), 'blu_letto', smussa=0.004, seg=16))
    # un'asse sulle due gambe davanti, un'altra appoggiata da terra sopra la testiera, una doga a terra
    p.append(C.box('asse0', (1.05, 0.09, 0.022), (0.0, ty - 0.22, 0.731), 'legno_chiaro', smussa=0.006, rot=(0, 0, math.radians(3))))
    p.append(C.box('asse1', (1.05, 0.09, 0.022), (0.222, -0.324, 0.433), 'legno_chiaro', smussa=0.006, rot=(0, math.radians(-55.5), math.radians(95.5))))
    p.append(C.box('doga', (1.0, 0.07, 0.018), (-0.3, -0.56, 0.009), 'ferro_medio', smussa=0.005, rot=(0, 0, math.radians(8))))
    # cassetta di legno e secchio rovesciato dietro
    p.append(C.box_da('cassetta_fondo', (-0.58, 0.42, 0.0), (-0.18, 0.58, 0.012), 'legno_scuro', smussa=0.004))
    for n, a0, a1 in (('a', (-0.58, 0.42), (-0.56, 0.58)), ('b', (-0.2, 0.42), (-0.18, 0.58)), ('c', (-0.58, 0.42), (-0.18, 0.44)), ('d', (-0.58, 0.56), (-0.18, 0.58))):
        p.append(C.box_da('cassetta_' + n, (a0[0], a0[1], 0.0), (a1[0], a1[1], 0.2), 'legno_scuro', smussa=0.005))
    p.append(C.tornio('secchio', [(0.1, 0.0), (0.105, 0.005), (0.135, 0.26), (0.14, 0.27)], (0.4, 0.46, 0.14), 'plastica_rossa', seg=18, rot=(math.radians(-90), 0, math.radians(-30))))
    p.append(C._oggetto('bordo_secchio', C._toro(0.14, 0.01, 18, 5), 'plastica_rossa', (0.4 + 0.27 * 0.5, 0.46 + 0.27 * 0.866, 0.14), (math.radians(-90), 0, math.radians(-30)), 0, 1))
    return C.unisci('B10_ArrediRotti', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('B10 Ripostiglio dell\'isolamento')
    pila, cuscino, lenzuolo = _pila()
    mucchio = _mucchio()

    cont = []
    if contorno:
        cont += C.plastico(-1.65, -1.3, 2.0, 0.0, muri=('N', 'W'), alto=2.3)

    def posa():
        pila.location = (-0.6, -0.48, 0)
        mucchio.location = (1.25, -0.68, 0)
        mucchio.rotation_euler.z = math.radians(-8)

    def aperto():
        posa()
        # il cuscino e il lenzuolo tolti dalla pila e posati per terra davanti
        bpy.context.view_layer.update()
        lenzuolo.matrix_world = Matrix.Translation((-0.25, -1.1, 0.0)) @ Matrix.Rotation(math.radians(12), 4, 'Z')
        cuscino.matrix_world = Matrix.Translation((-0.95, -1.1, 0.0)) @ Matrix.Rotation(math.radians(85), 4, 'Z')

    return {
        'nome': NOME, 'radici': [pila, mucchio], 'contorno': cont, 'pezzi': {'cuscino': cuscino, 'lenzuolo': lenzuolo},
        'viste': [dict(nome='', azimut=30, quota=22, lente=50, posa=posa, inquadra=[pila, mucchio] + cont, margine=0.95, lato=(1200, 1000)),
                  dict(nome='aperto', azimut=30, quota=22, lente=50, posa=aperto, inquadra=[pila, mucchio] + cont, margine=0.95, lato=(1200, 1000))],
    }
