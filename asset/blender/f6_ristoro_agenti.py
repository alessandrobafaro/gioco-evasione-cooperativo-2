# F6 · Sala ristoro degli agenti (primo piano, Ala C): tavolo, divano, cucinotto, caffettiera moka e bacheca dei turni.
# Dalla pianta: tavolo 3,00 × 1,20 m, cucinotto lungo il muro profondo 0,60 m con il frigorifero in fondo
# (qui 3,00 m in tutto), bacheca dei turni lunga sul muro (qui 2,00 × 0,90 m), divano a tre posti 2,00 × 0,85 m.
#
# Oggetti per il gioco:
#   F6_Tavolo      origine a terra al centro dell'ingombro (con due tazze e il giornale sopra)
#   F6_Divano      origine a terra al centro dell'ingombro, seduta verso -Y
#   F6_Cucinotto   origine a terra al centro dell'ingombro, davanti verso -Y (lavello, fornello, microonde, frigorifero)
#   F6_Moka        da raccogliere: origine al centro, appoggiata sul piano XY; sul fornello va a z = 0,90 + 0,11
#   F6_Bacheca     origine sul muro (piano y = 0) al centro del retro; sporge verso -Y; si appende con il centro a 1,50 m
import math
import bpy, bmesh
import comune as C

NOME = 'F6-ristoro-agenti'
ZT = 0.90                   # piano del cucinotto

C.colori({
    'f6_sughero': ('#C8A070', 0.95, 0),
})


def scritta(nome, s, alto, loc, rot, mat, res=2):
    """Scritta piatta (una faccia sola, pochi triangoli): va staccata di un paio di millimetri dalla superficie."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = res
    tmp = bpy.data.objects.new(nome + '_t', cu)
    C._coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    me.materials.clear()
    me.materials.append(C.materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def prisma_y(nome, profilo, y0, y1, mat, smussa=0.004, seg=1):
    """Solido a sezione costante: profilo [(x, z), ...] tirato lungo Y da y0 a y1."""
    bm = bmesh.new()
    a = [bm.verts.new((u, y0, v)) for u, v in profilo]
    b = [bm.verts.new((u, y1, v)) for u, v in profilo]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(profilo)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


DAVANTI = (math.pi / 2, 0, 0)


def _tazza(nome, x, y, z, mat, p, giro=0):
    p.append(C.cil(nome, 0.042, 0.095, (x, y, z + 0.0475), mat, smussa=0.008, seg=12))
    p.append(C.cil(nome + '_caffe', 0.034, 0.004, (x, y, z + 0.094), 'legno_scuro', seg=12))
    a = math.radians(giro)
    p.append(C.toro(nome + '_manico', 0.026, 0.008, (x + 0.045 * math.cos(a), y + 0.045 * math.sin(a), z + 0.05), mat, rot=(math.pi / 2, 0, a), seg=12))


# ---------------------------------------------------------------- tavolo
def _tavolo():
    p = []
    L, P, H = 3.0, 1.2, 0.76
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (L / 2 - 0.12), sy * (P / 2 - 0.12)
            p.append(C.box_da(f'gamba{sx}{sy}', (x - 0.03, y - 0.03, 0.02), (x + 0.03, y + 0.03, H - 0.04), 'ferro_medio', smussa=0.01))
            p.append(C.cil(f'piedino{sx}{sy}', 0.028, 0.02, (x, y, 0.01), 'gomma_nera', seg=8))
        p.append(C.box_da(f'traverso{sx}', (sx * (L / 2 - 0.12) - 0.02, -P / 2 + 0.12, H - 0.1), (sx * (L / 2 - 0.12) + 0.02, P / 2 - 0.12, H - 0.04), 'ferro_medio', smussa=0.008))
    for sy in (-1, 1):
        p.append(C.box_da(f'fascia{sy}', (-L / 2 + 0.12, sy * (P / 2 - 0.12) - 0.02, H - 0.1), (L / 2 - 0.12, sy * (P / 2 - 0.12) + 0.02, H - 0.04), 'ferro_medio', smussa=0.008))
    p.append(C.box_da('piano', (-L / 2, -P / 2, H - 0.04), (L / 2, P / 2, H), 'legno_chiaro', smussa=0.015, seg=2))
    p.append(C.box_da('bordo', (-L / 2 - 0.004, -P / 2 - 0.004, H - 0.04), (L / 2 + 0.004, P / 2 + 0.004, H - 0.02), 'plastica_grigia', smussa=0.006))
    # sopra: due tazze, il giornale, la zuccheriera
    _tazza('tazza1', -0.6, -0.25, H, 'plastica_bianca', p, giro=-30)
    _tazza('tazza2', 0.75, 0.2, H, 'rosso_etichetta', p, giro=200)
    # giornale piegato: testata, foto e righe
    g = math.radians(14)
    c, s = math.cos(g), math.sin(g)
    def G(u, v):
        return (0.15 + u * c - v * s, -0.18 + u * s + v * c, H + 0.0155)
    p.append(C.box('giornale', (0.46, 0.34, 0.014), (0.15, -0.18, H + 0.007), 'carta', smussa=0.004, seg=1, rot=(0, 0, g)))
    p.append(C.box('testata', (0.38, 0.05, 0.002), G(0, 0.12), 'inchiostro', smussa=0, rot=(0, 0, g)))
    p.append(C.box('foto', (0.16, 0.14, 0.002), G(-0.1, -0.01), 'cartella_azzurra', smussa=0, rot=(0, 0, g)))
    for k in range(4):
        p.append(C.box(f'riga{k}', (0.16, 0.012, 0.002), G(0.1, 0.04 - k * 0.04), 'stoffa_grigia', smussa=0, rot=(0, 0, g)))
    p.append(C.cil('zuccheriera', 0.05, 0.08, (-0.1, 0.25, H + 0.04), 'ceramica', smussa=0.012, seg=12))
    p.append(C.sfera('zuccheriera_pomo', 0.018, (-0.1, 0.25, H + 0.088), 'ceramica', seg=8))
    return C.unisci('F6_Tavolo', p, (0, 0, 0))


# ---------------------------------------------------------------- divano
def _divano():
    p = []
    L, P = 2.0, 0.85
    mat = 'stoffa_blu'
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'piede{sx}{sy}', 0.025, 0.08, (sx * (L / 2 - 0.08), sy * (P / 2 - 0.08), 0.04), 'legno_scuro', seg=8, r2=0.02))
    p.append(C.box_da('base', (-L / 2 + 0.16, -P / 2 + 0.02, 0.08), (L / 2 - 0.16, P / 2 - 0.02, 0.3), mat, smussa=0.04, seg=3))
    p.append(C.box_da('schienale', (-L / 2 + 0.16, P / 2 - 0.2, 0.25), (L / 2 - 0.16, P / 2, 0.82), mat, smussa=0.07, seg=4))
    for s in (-1, 1):
        x0, x1 = sorted((s * L / 2, s * (L / 2 - 0.18)))
        p.append(C.box_da(f'bracciolo{s}', (x0, -P / 2, 0.08), (x1, P / 2, 0.62), mat, smussa=0.07, seg=4))
    w = (L - 0.36) / 3
    for k in range(3):
        x = -L / 2 + 0.18 + w * (k + 0.5)
        p.append(C.box(f'cuscino{k}', (w - 0.015, P - 0.24, 0.16), (x, -0.1, 0.37), mat, smussa=0.06, seg=4))
        p.append(C.box(f'cuscino_schiena{k}', (w - 0.02, 0.17, 0.4), (x, P / 2 - 0.26, 0.6), mat, smussa=0.07, seg=4, rot=(math.radians(-10), 0, 0)))
    # un cuscinetto arancio buttato in un angolo
    p.append(C.box('cuscinetto', (0.36, 0.14, 0.34), (-L / 2 + 0.36, P / 2 - 0.38, 0.6), 'stoffa_arancio', smussa=0.08, seg=4, rot=(math.radians(-14), 0, math.radians(18))))
    return C.unisci('F6_Divano', p, (0, 0, 0))


# ---------------------------------------------------------------- cucinotto
def _cucinotto():
    p = []
    x0, xf, x1 = -1.5, 0.9, 1.5          # bancone da x0 a xf, frigorifero da xf a x1
    y0, y1 = -0.3, 0.3
    p.append(C.box_da('zoccolo', (x0, y0 + 0.06, 0), (xf, y1, 0.1), 'ferro_scuro', smussa=0.008))
    p.append(C.box_da('basi', (x0, y0 + 0.02, 0.1), (xf, y1, ZT - 0.04), 'bianco_smalto', smussa=0.01))
    for k in range(4):
        xa = x0 + k * 0.6
        p.append(C.box_da(f'anta_bassa{k}', (xa + 0.006, y0, 0.12), (xa + 0.594, y0 + 0.02, ZT - 0.06), 'bianco_smalto', smussa=0.008))
        xm = xa + (0.5 if k % 2 else 0.1)
        p.append(C.box_da(f'maniglia_bassa{k}', (xm - 0.012, y0 - 0.025, ZT - 0.3), (xm + 0.012, y0, ZT - 0.12), 'ferro_medio', smussa=0.006))
    piano = C.box_da('piano', (x0, y0 - 0.02, ZT - 0.04), (xf, y1, ZT), 'legno_chiaro', smussa=0.012)
    # lavello: vasca incassata nel piano, con il rubinetto
    xl = -0.95
    C.buca(piano, 'foro_lavello', (0.44, 0.36, 0.2), (xl, -0.02, ZT))
    p.append(piano)
    p.append(C.box_da('bordo_lavello', (xl - 0.27, -0.24, ZT), (xl + 0.27, 0.2, ZT + 0.008), 'inox', smussa=0.004))
    p.append(C.box_da('vasca', (xl - 0.22, -0.2, ZT - 0.2), (xl + 0.22, 0.16, ZT - 0.02), 'inox', smussa=0.02))
    p.append(C.box_da('vasca_fondo', (xl - 0.2, -0.18, ZT - 0.19), (xl + 0.2, 0.14, ZT - 0.18), 'ferro_medio', smussa=0.003))
    p.append(C.cil('rubinetto_base', 0.025, 0.05, (xl, 0.24, ZT + 0.025), 'inox', smussa=0.006, seg=10))
    p.append(C.tubo('rubinetto', [(xl, 0.24, ZT + 0.04), (xl, 0.24, ZT + 0.3), (xl, 0.16, ZT + 0.34), (xl, 0.08, ZT + 0.26)], 0.014, 'inox'))
    p.append(C.box('leva', (0.012, 0.09, 0.012), (xl, 0.2, ZT + 0.09), 'inox', smussa=0.004, rot=(math.radians(-25), 0, 0)))
    # scolapiatti con due piatti
    xs = -0.4
    p.append(C.box_da('scolapiatti', (xs - 0.2, -0.12, ZT), (xs + 0.2, 0.2, ZT + 0.05), 'plastica_bianca', smussa=0.01))
    for k in range(2):
        p.append(C.cil(f'piatto{k}', 0.11, 0.015, (xs - 0.05 + k * 0.08, 0.04, ZT + 0.14), 'ceramica', asse='X', smussa=0.004, seg=16))
    # fornello a due fuochi
    xh = 0.5
    p.append(C.box_da('fornello', (xh - 0.18, -0.24, ZT), (xh + 0.18, 0.24, ZT + 0.02), 'plastica_nera', smussa=0.008))
    for k, y in enumerate((-0.11, 0.11)):
        p.append(C.cil(f'fuoco{k}', 0.075, 0.01, (xh, y, ZT + 0.025), 'ferro_scuro', seg=14))
        p.append(C.cil(f'spartifiamma{k}', 0.035, 0.016, (xh, y, ZT + 0.03), 'ferro_medio', seg=12))
        p.append(C.cil(f'manopola{k}', 0.02, 0.025, (xh - 0.08 + k * 0.16, y0 - 0.0325, ZT - 0.08), 'plastica_nera', asse='Y', seg=10))
    # piastrelle e pensili
    p.append(C.box_da('piastrelle', (x0, y1 - 0.015, ZT), (xf, y1, 1.48), 'piastrella', smussa=0.003))
    for k in range(5):
        z = ZT + 0.12 + k * 0.12
        p.append(C.box_da(f'fuga{k}', (x0, y1 - 0.017, z - 0.003), (xf, y1 - 0.015, z + 0.003), 'plastica_grigia', smussa=0, seg=1))
    p.append(C.box_da('pensili', (x0, 0.0, 1.48), (xf, y1, 2.18), 'bianco_smalto', smussa=0.01))
    for k in range(4):
        xa = x0 + k * 0.6
        p.append(C.box_da(f'anta_alta{k}', (xa + 0.006, -0.02, 1.49), (xa + 0.594, 0.0, 2.17), 'bianco_smalto', smussa=0.008))
        xm = xa + (0.5 if k % 2 else 0.1)
        p.append(C.box_da(f'maniglia_alta{k}', (xm - 0.012, -0.045, 1.52), (xm + 0.012, -0.02, 1.7), 'ferro_medio', smussa=0.006))
    # microonde sotto i pensili
    xm = 0.0
    p.append(C.box_da('microonde', (xm - 0.24, -0.08, ZT), (xm + 0.24, 0.28, ZT + 0.28), 'plastica_bianca', smussa=0.015))
    p.append(C.box_da('microonde_vetro', (xm - 0.21, -0.088, ZT + 0.04), (xm + 0.09, -0.08, ZT + 0.24), 'schermo', smussa=0.006))
    p.append(C.box_da('microonde_pannello', (xm + 0.12, -0.088, ZT + 0.16), (xm + 0.21, -0.08, ZT + 0.22), 'schermo_verde', smussa=0.003))
    for k in range(2):
        p.append(C.cil(f'microonde_tasto{k}', 0.018, 0.012, (xm + 0.165, -0.088, ZT + 0.06 + k * 0.05), 'plastica_grigia', asse='Y', seg=10))
    # frigorifero
    p.append(C.box_da('frigo', (xf + 0.01, y0, 0.02), (x1, y1, 1.86), 'bianco_smalto', smussa=0.02, seg=3))
    p.append(C.box_da('frigo_piedi', (xf + 0.04, y0 + 0.04, 0), (x1 - 0.03, y1 - 0.04, 0.02), 'gomma_nera', smussa=0.004))
    p.append(C.box_da('frigo_fessura', (xf + 0.01, y0 - 0.004, 1.32), (x1, y0 + 0.01, 1.335), 'plastica_grigia', smussa=0.002))
    for z0, z1 in ((0.9, 1.25), (1.42, 1.72)):
        p.append(C.box_da(f'frigo_maniglia{z0}', (xf + 0.05, y0 - 0.04, z0), (xf + 0.075, y0 - 0.005, z1), 'ferro_medio', smussa=0.008))
    # un foglio e due calamite sullo sportello
    p.append(C.box_da('foglietto', (xf + 0.22, y0 - 0.004, 1.0), (xf + 0.44, y0, 1.28), 'carta', smussa=0.002, seg=1))
    for k, (x, z, mat) in enumerate(((xf + 0.33, 1.26, 'plastica_rossa'), (xf + 0.5, 1.5, 'plastica_gialla'))):
        p.append(C.cil(f'calamita{k}', 0.018, 0.012, (x, y0 - 0.008, z), mat, asse='Y', seg=10))
    return C.unisci('F6_Cucinotto', p, (0, 0, 0))


# ---------------------------------------------------------------- moka
def _moka():
    p = []
    p.append(C.tornio('caldaia', [(0.054, 0.0), (0.047, 0.088), (0.051, 0.094)], (0, 0, 0), 'alluminio', seg=8, smussa=0.003))
    p.append(C.tornio('giunto', [(0.053, 0.092), (0.053, 0.108)], (0, 0, 0), 'ferro_medio', seg=8))
    p.append(C.tornio('bricco', [(0.05, 0.106), (0.058, 0.19), (0.056, 0.196)], (0, 0, 0), 'alluminio', seg=8, smussa=0.003))
    p.append(C.tornio('coperchio', [(0.057, 0.194), (0.046, 0.21), (0.012, 0.216)], (0, 0, 0), 'alluminio', seg=8))
    p.append(C.cil('pomolo', 0.013, 0.018, (0, 0, 0.222), 'plastica_nera', smussa=0.004, seg=10))
    p.append(prisma_y('beccuccio', [(0.045, 0.16), (0.09, 0.205), (0.07, 0.207), (0.045, 0.196)], -0.014, 0.014, 'alluminio', smussa=0.003))
    p.append(C.tubo('manico', [(-0.05, 0, 0.188), (-0.085, 0, 0.182), (-0.098, 0, 0.14), (-0.09, 0, 0.105)], 0.012, 'plastica_nera'))
    p.append(C.cil('valvola', 0.008, 0.014, (0.05, 0, 0.055), 'ottone', asse='X', seg=8))
    centro = (-0.004, 0, 0.111)
    moka = C.unisci('F6_Moka', p, centro)
    moka.location = (0, 0, 0)
    return moka


# ---------------------------------------------------------------- bacheca dei turni
def _bacheca():
    p = []
    W, H = 2.0, 0.9
    a, h = W / 2, H / 2
    p.append(C.box_da('cornice', (-a, -0.03, -h), (a, 0, h), 'alluminio', smussa=0.01))
    p.append(C.box_da('sughero', (-a + 0.03, -0.034, -h + 0.03), (a - 0.03, -0.03, h - 0.03), 'f6_sughero', smussa=0.002))
    ys = -0.036              # fogli appuntati
    # foglio dei turni: intestazione e griglia 7 giorni × 3 turni, a colori
    xg, zg, wg, hg = -0.38, 0.0, 0.92, 0.7
    p.append(C.box_da('foglio_turni', (xg - wg / 2, ys - 0.002, zg - hg / 2), (xg + wg / 2, ys, zg + hg / 2), 'carta', smussa=0.002, seg=1))
    p.append(scritta('titolo', 'TURNI', 0.07, (xg, ys - 0.004, zg + hg / 2 - 0.07), DAVANTI, 'inchiostro'))
    colori = ['plastica_gialla', 'plastica_arancio', 'plastica_blu']
    cw, ch = 0.11, 0.14
    for g in range(7):
        x = xg - 3 * cw + g * cw
        p.append(scritta(f'giorno{g}', 'LMMGVSD'[g], 0.04, (x, ys - 0.004, zg + 0.17), DAVANTI, 'inchiostro'))
        for t in range(3):
            if (g, t) in ((5, 1), (6, 0)):
                continue
            z = zg + 0.06 - t * ch
            p.append(C.box_da(f'casella{g}{t}', (x - cw / 2 + 0.008, ys - 0.004, z - ch / 2 + 0.008), (x + cw / 2 - 0.008, ys - 0.002, z + ch / 2 - 0.008), colori[(t + g) % 3], smussa=0, seg=1))
    # foglio dell'ordine di servizio, con le righe
    xo = 0.45
    p.append(C.box('foglio_ordine', (0.34, 0.002, 0.48), (xo, ys - 0.001, 0.08), 'carta', smussa=0, rot=(0, math.radians(-3), 0)))
    for k in range(8):
        p.append(C.box(f'riga{k}', (0.24 if k else 0.16, 0.002, 0.012), (xo, ys - 0.003, 0.26 - k * 0.05), 'inchiostro', smussa=0, rot=(0, math.radians(-3), 0)))
    # foglietti adesivi e puntine
    for k, (x, z, mat, r) in enumerate(((0.78, 0.25, 'plastica_gialla', 6), (0.8, -0.05, 'cartella_azzurra', -8), (0.3, -0.3, 'plastica_gialla', 4),
                                       (0.66, -0.3, 'plastica_verde', -3))):
        p.append(C.box(f'postit{k}', (0.12, 0.003, 0.12), (x, ys - 0.0015, z), mat, smussa=0, rot=(0, math.radians(r), 0)))
    for k, (x, z) in enumerate(((xg - 0.4, 0.32), (xg + 0.4, 0.32), (xo, 0.3), (0.78, 0.3), (0.3, -0.25))):
        p.append(C.sfera(f'puntina{k}', 0.014, (x, ys - 0.006, z), 'plastica_rossa', seg=8))
    return C.unisci('F6_Bacheca', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('F6 Ristoro agenti')
    tavolo = _tavolo()
    divano = _divano()
    cucinotto = _cucinotto()
    moka = _moka()
    bacheca = _bacheca()

    cont = []
    if contorno:
        cont = C.plastico(-2.7, -2.9, 3.1, 0.6, muri=('N', 'W'), alto=2.5)

    def posa():
        cucinotto.location = (1.55, 0.3, 0)
        moka.location = (1.55 + 0.5, 0.3 + 0.11, ZT + 0.03 + 0.111)
        moka.rotation_euler.z = math.radians(200)
        bacheca.location = (-1.3, 0.6, 1.5)
        tavolo.location = (0.1, -1.45, 0)
        divano.location = (-2.25, -1.5, 0)
        divano.rotation_euler.z = math.radians(90)

    radici = [tavolo, divano, cucinotto, moka, bacheca]
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=26, quota=22, lente=50, posa=posa, inquadra=radici + cont, margine=0.95, lato=(1250, 1050)),
                  dict(nome='moka', azimut=22, quota=24, lente=50, posa=posa, inquadra=[moka], margine=0.42, lato=(900, 900))],
    }
