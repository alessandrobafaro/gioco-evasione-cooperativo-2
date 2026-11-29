# F15 · Tavolo da lavoro dell'armeria (primo piano, Ala C): in mezzo alla stanza, fra le due file di rastrelliere.
# Dalla pianta: 2,20 × 0,90 m (qui alto 0,90 m). Telaio di tubo quadro scuro, piano grigio coperto da un tappetino di
# gomma verde, un cassetto davanti e un ripiano sotto. Sopra: la cassetta rossa del kit di pulizia aperta (spazzolini,
# flacone, barattolo, straccio arrotolato), l'oliatore, due scovoli, gli stracci, uno spazzolino, la lampada da banco
# snodata e il registro delle consegne con la penna legata al cordino. Nessuna arma sul tavolo.
#
# Oggetti per il gioco:
#   F15_Tavolo   tutto fuso in un oggetto: origine a terra al centro, il davanti (con il cassetto) verso -Y.
#                La lampadina della lampada ha luce propria (luce_gialla). Nessuna parte mobile.
import math
import bpy, bmesh
from mathutils import Vector
import comune as C

NOME = 'F15-tavolo-armeria'
TW, TD, TH = 2.20, 0.90, 0.90          # tavolo
ZT = TH + 0.006                        # sopra il tappetino

C.colori({
    'f15_tappetino': ('#3F7D5A', 0.85, 0),
    'f15_righe':     ('#8CC29A', 0.85, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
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


def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva: per il cordino della penna."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 1
    cu.use_fill_caps = True
    sp = cu.splines.new('BEZIER')
    sp.bezier_points.add(len(punti) - 1)
    for bp, p in zip(sp.bezier_points, punti):
        bp.co = p
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
    cu.resolution_u = passi
    tmp = bpy.data.objects.new(nome + '_curva', cu)
    C._coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    me.materials.clear()
    me.materials.append(C.materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    return ob


def faccia(nome, punti, z, mat):
    """Faccia piatta orizzontale alla quota z, rivolta in alto: punti [(x, y), ...]."""
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, y, z)) for x, y in punti])
    bm.normal_update()
    if f.normal.z < 0:
        f.normal_flip()
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def asta(nome, p0, p1, r, mat, seg=8, r2=None):
    """Cilindro (o tronco di cono, con r2) dal punto p0 al punto p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    ob = C.cil(nome, r, d.length, tuple((p0 + p1) / 2), mat, seg=seg, r2=r2)
    ob.rotation_euler = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_euler()
    return ob


def girato(ob, x, y, ang):
    """Gira l'oggetto di ang gradi attorno all'asse verticale per (x, y)."""
    a = math.radians(ang)
    c, s = math.cos(a), math.sin(a)
    dx, dy = ob.location.x - x, ob.location.y - y
    ob.location.x, ob.location.y = x + dx * c - dy * s, y + dx * s + dy * c
    ob.rotation_euler.z += a
    return ob


# ---------------------------------------------------------------- tavolo
def _tavolo(p):
    a, b = TW / 2, TD / 2
    zp = TH - 0.04
    p.append(C.box_da('piano', (-a, -b, zp), (a, b, TH), 'grigio_armadio', smussa=0.012, seg=2))
    p.append(C.box_da('tappetino', (-a + 0.06, -b + 0.06, TH), (a - 0.06, b - 0.05, TH + 0.006), 'f15_tappetino', smussa=0.003, seg=1))
    m, t = 0.1, 0.012
    x0, x1, y0, y1 = -a + m, a - m, -b + m, b - m - 0.01
    for nome, q0, q1 in (('riga_d', (x0, y0), (x1, y0 + t)), ('riga_f', (x0, y1 - t), (x1, y1)),
                         ('riga_s', (x0, y0 + t), (x0 + t, y1 - t)), ('riga_x', (x1 - t, y0 + t), (x1, y1 - t))):
        p.append(faccia(nome, [(q0[0], q0[1]), (q1[0], q0[1]), (q1[0], q1[1]), (q0[0], q1[1])], ZT + 0.0008, 'f15_righe'))
    # telaio: gambe di tubo quadro, traversi sotto il piano e ripiano in basso
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (a - 0.06), sy * (b - 0.06)
            p.append(C.box_da(f'gamba{sx}{sy}', (x - 0.03, y - 0.03, 0.02), (x + 0.03, y + 0.03, zp), 'ferro_scuro', smussa=0.008, seg=1))
            p.append(C.box_da(f'piede{sx}{sy}', (x - 0.04, y - 0.04, 0), (x + 0.04, y + 0.04, 0.02), 'gomma_nera', smussa=0))
        p.append(C.box_da(f'traverso_f{sx}', (sx * (a - 0.09), -b + 0.04, zp - 0.08), (sx * (a - 0.03), b - 0.04, zp), 'ferro_scuro', smussa=0.006, seg=1))
    for sy in (-1, 1):
        p.append(C.box_da(f'traverso{sy}', (-a + 0.09, sy * (b - 0.06) - 0.02, zp - 0.08), (a - 0.09, sy * (b - 0.06) + 0.02, zp), 'ferro_scuro', smussa=0.006, seg=1))
    p.append(C.box_da('ripiano', (-a + 0.03, -b + 0.03, 0.15), (a - 0.03, b - 0.03, 0.18), 'grigio_armadio', smussa=0.008, seg=1))
    # cassetto davanti, a destra del centro
    p.append(C.box_da('cassetto', (0.05, -b - 0.012, zp - 0.13), (0.65, -b + 0.04, zp - 0.005), 'grigio_armadio', smussa=0.008, seg=1))
    p.append(C.box_da('cassetto_maniglia', (0.27, -b - 0.035, zp - 0.075), (0.43, -b - 0.012, zp - 0.05), 'ferro_medio', smussa=0.006, seg=1))
    p.append(C.box_da('cassetto_etichetta', (0.08, -b - 0.014, zp - 0.06), (0.2, -b - 0.012, zp - 0.025), 'targhetta', smussa=0))
    # sul ripiano: uno scatolone e una pila di stracci piegati
    p.append(C.box_da('scatolone', (-0.9, -0.25, 0.18), (-0.45, 0.25, 0.46), 'cartone', smussa=0.008, seg=1))
    p.append(C.box_da('scatolone_nastro', (-0.9, -0.03, 0.456), (-0.45, 0.03, 0.462), 'cartella_gialla', smussa=0))
    for k in range(3):
        p.append(C.box(f'pila_stracci{k}', (0.3, 0.24, 0.045), (0.55 + k * 0.01, 0.05 - k * 0.012, 0.205 + k * 0.045), ('tela_grezza', 'stoffa_grigia', 'tela_grezza')[k],
                       smussa=0.018, seg=1, rot=(0, 0, math.radians(k * 4 - 4))))


# ---------------------------------------------------------------- cassetta del kit di pulizia
def _cassetta(p, xc, yc):
    """Cassetta rossa aperta: guscio fatto a pannelli, divisorio, coperchio ribaltato indietro e il contenuto."""
    w, d, h, s = 0.40, 0.24, 0.11, 0.01
    z = ZT
    x0, x1, y0, y1 = xc - w / 2, xc + w / 2, yc - d / 2, yc + d / 2
    mat = 'rosso_sicurezza'
    p.append(C.box_da('cass_fondo', (x0, y0, z), (x1, y1, z + s), mat, smussa=0.004, seg=1))
    for nome, q0, q1 in (('cass_davanti', (x0, y0, z), (x1, y0 + s, z + h)), ('cass_dietro', (x0, y1 - s, z), (x1, y1, z + h)),
                         ('cass_sx', (x0, y0 + s, z), (x0 + s, y1 - s, z + h)), ('cass_dx', (x1 - s, y0 + s, z), (x1, y1 - s, z + h))):
        p.append(C.box_da(nome, q0, q1, mat, smussa=0.004, seg=1))
    p.append(C.box_da('cass_divisorio', (x0 + s, yc - 0.004, z + s), (x1 - s, yc + 0.004, z + h - 0.03), mat, smussa=0))
    for sx in (-1, 1):
        p.append(C.box_da(f'cass_chiusura{sx}', (xc + sx * 0.12 - 0.02, y0 - 0.008, z + h - 0.04), (xc + sx * 0.12 + 0.02, y0, z + h - 0.005), 'ferro_medio', smussa=0))
    # coperchio ribaltato indietro attorno alla cerniera (spigolo alto di dietro), con la maniglia
    alfa = math.radians(-108)
    cop = C.box('cass_coperchio', (w, d, 0.025), (xc, yc, z + h + 0.0125), mat, smussa=0.006, seg=1)
    man = C.box('cass_maniglia', (0.14, 0.03, 0.02), (xc, yc, z + h + 0.035), 'plastica_nera', smussa=0.007, seg=1)
    fodera = C.box('cass_fodera', (w - 0.04, d - 0.04, 0.006), (xc, yc, z + h - 0.003), 'gomma_nera', smussa=0)
    for o in (cop, man, fodera):
        # rotazione attorno all'asse X per la cerniera (yc + d/2, z + h)
        ry, rz = o.location.y - y1, o.location.z - (z + h)
        c, sn = math.cos(alfa), math.sin(alfa)
        o.location.y, o.location.z = y1 + ry * c - rz * sn, z + h + ry * sn + rz * c
        o.rotation_euler.x = alfa
        p.append(o)
    # scomparto davanti: due spazzolini e lo straccio arrotolato; dietro: flacone e barattolo
    for k in range(2):
        _spazzolino(p, f'cass_sp{k}', xc - 0.08 + k * 0.05, yc - 0.06 + k * 0.012, z + s + 0.008 + k * 0.012, 84 + k * 10)
    p.append(C.cil('cass_rotolo', 0.022, 0.12, (xc + 0.11, yc - 0.06, z + s + 0.022), 'tela_grezza', asse='X', seg=10))
    p.append(C.cil('flacone', 0.025, 0.1, (xc - 0.1, yc + 0.06, z + s + 0.05), 'plastica_bianca', seg=12))
    p.append(C.cil('flacone_tappo', 0.012, 0.03, (xc - 0.1, yc + 0.06, z + s + 0.115), 'plastica_rossa', seg=10))
    p.append(C.cil('flacone_etichetta', 0.0255, 0.045, (xc - 0.1, yc + 0.06, z + s + 0.045), 'cartella_gialla', seg=12))
    p.append(C.cil('barattolo', 0.035, 0.05, (xc + 0.06, yc + 0.06, z + s + 0.025), 'ferro_medio', seg=12))
    p.append(C.cil('barattolo_coperchio', 0.037, 0.01, (xc + 0.06, yc + 0.06, z + s + 0.055), 'ferro_scuro', seg=12))


def _spazzolino(p, nome, x, y, z, ang):
    """Spazzolino da armi: manico nero con le setole d'ottone in cima. (x, y, z) è il centro, ang il verso in pianta."""
    a = math.radians(ang)
    c, s = math.cos(a), math.sin(a)
    m = C.box(nome + '_manico', (0.17, 0.014, 0.01), (x, y, z), 'plastica_nera', smussa=0.004, seg=1, rot=(0, 0, a))
    st = C.box(nome + '_setole', (0.03, 0.016, 0.014), (x + 0.07 * c, y + 0.07 * s, z + 0.01), 'ottone', smussa=0.004, seg=1, rot=(0, 0, a))
    p += [m, st]


def _oliatore(p, x, y):
    """Oliatore a pompetta: corpo tondo d'ottone, leva, beccuccio lungo inclinato."""
    p.append(C.tornio('oli_corpo', [(0.052, 0.0), (0.055, 0.01), (0.055, 0.04), (0.046, 0.058), (0.017, 0.075), (0.014, 0.09), (0.0, 0.09)],
                      (x, y, ZT), 'ottone', seg=14))
    p.append(C.box('oli_leva', (0.014, 0.06, 0.01), (x, y + 0.035, ZT + 0.09), 'ferro_scuro', smussa=0.003, seg=1, rot=(math.radians(-25), 0, 0)))
    p.append(asta('oli_becco', (x, y - 0.005, ZT + 0.085), (x + 0.04, y - 0.17, ZT + 0.2), 0.008, 'ottone', seg=8, r2=0.003))


def _scovolo(p, nome, x0, x1, y, ang, colore):
    """Scovolo: asta d'acciaio con l'impugnatura colorata a un capo e lo spazzolino d'ottone all'altro, coricato."""
    a = math.radians(ang)
    c, s = math.cos(a), math.sin(a)
    def P(u, h):
        return (x0 + u * c, y + u * s, ZT + h)
    L = x1 - x0
    p.append(asta(nome + '_impugnatura', P(0, 0.014), P(0.11, 0.014), 0.014, colore, seg=10))
    p.append(asta(nome + '_ghiera', P(0.11, 0.014), P(0.125, 0.014), 0.009, 'ferro_medio', seg=8))
    p.append(asta(nome + '_asta', P(0.125, 0.014), P(L - 0.06, 0.014), 0.004, 'acciaio_anello', seg=8))
    p.append(asta(nome + '_spazzola', P(L - 0.06, 0.014), P(L, 0.014), 0.009, 'ottone', seg=8))


def _stracci(p, x, y):
    """Stracci appallottolati: tre pezzi di stoffa morbida accavallati, uno macchiato d'olio."""
    p.append(C.box('straccio0', (0.24, 0.17, 0.03), (x, y, ZT + 0.015), 'tela_grezza', smussa=0.014, seg=2, rot=(0, 0, math.radians(18))))
    p.append(C.box('straccio1', (0.16, 0.13, 0.035), (x + 0.05, y + 0.02, ZT + 0.04), 'stoffa_grigia', smussa=0.015, seg=2, rot=(math.radians(6), math.radians(-5), math.radians(-25))))
    p.append(C.sfera('straccio2', 0.05, (x - 0.06, y - 0.03, ZT + 0.04), 'tela_grezza', seg=8, scala=(1.3, 1, 0.55)))
    p.append(faccia('macchia', [(x - 0.02 + 0.03 * math.cos(t * math.pi / 4), y - 0.04 + 0.022 * math.sin(t * math.pi / 4)) for t in range(8)], ZT + 0.0305, 'ferro_scuro'))


def _lampada(p, x, y, mira):
    """Lampada da banco snodata: base tonda, due bracci, paralume a cono puntato su mira (x, y, z)."""
    zb = ZT
    p.append(C.cil('lamp_base', 0.075, 0.025, (x, y, zb + 0.0125), 'ferro_scuro', seg=16))
    p.append(C.cil('lamp_base_alta', 0.03, 0.02, (x, y, zb + 0.035), 'ferro_scuro', seg=12))
    g1 = Vector((x, y, zb + 0.05))
    g2 = Vector((x + 0.08, y - 0.06, zb + 0.43))
    g3 = Vector((x + 0.36, y - 0.18, zb + 0.4))
    for k, g in enumerate((g1, g2, g3)):
        p.append(C.sfera(f'lamp_snodo{k}', 0.017, tuple(g), 'ferro_scuro', seg=8))
    p.append(asta('lamp_braccio1', g1, g2, 0.009, 'acciaio_anello'))
    p.append(asta('lamp_braccio2', g2, g3, 0.009, 'acciaio_anello'))
    # paralume: cono costruito lungo +Z e girato verso la mira
    d = (Vector(mira) - g3).normalized()
    rot = Vector((0, 0, 1)).rotation_difference(d).to_euler()
    para = C.tornio('lamp_paralume', [(0.022, 0.0), (0.03, 0.025), (0.072, 0.12)], (0, 0, 0), 'ferro_scuro', seg=16)
    luce = C.cil('lamp_luce', 0.066, 0.004, (0, 0, 0.121), 'luce_gialla', seg=16)
    for o in (para, luce):
        o.data.transform(rot.to_matrix().to_4x4())
        o.location = g3 + d * 0.005
        p.append(o)


def _registro(p, x, y, ang):
    """Registro delle consegne aperto, con la penna legata al cordino; restituisce dove finisce la penna."""
    z = ZT
    rz = math.radians(ang)
    c, s = math.cos(rz), math.sin(rz)
    def q(u, v, h):
        return (x + u * c - v * s, y + u * s + v * c, z + h)
    rot = (0, 0, rz)
    p.append(C.box('reg_copertina', (0.44, 0.3, 0.008), q(0, 0, 0.004), 'cartella_rossa', smussa=0.003, seg=1, rot=rot))
    for k in (-1, 1):
        p.append(C.box(f'reg_pagine{k}', (0.21, 0.286, 0.012), q(k * 0.107, 0, 0.012), 'carta', smussa=0.005, seg=2, rot=rot))
        for j in range(5 if k < 0 else 6):
            p.append(C.box(f'reg_riga{k}{j}', (0.16, 0.005, 0.002), q(k * 0.108, (0.05 if k < 0 else 0.09) - j * 0.036, 0.0185), 'inchiostro', smussa=0, rot=rot))
    p.append(scritta('reg_titolo', 'CONSEGNE', 0.026, q(-0.108, 0.108, 0.0186), rot, 'rosso_etichetta'))
    pen = C.cil('reg_penna', 0.0055, 0.14, q(0.12, -0.07, 0.024), 'plastica_blu', asse='X', seg=8)
    pa = rz + math.radians(35)
    pen.rotation_euler = (0, math.radians(90), pa)
    p.append(pen)
    # il capo della penna da cui parte il cordino
    px, py, pz = q(0.12, -0.07, 0.024)
    return (px + 0.072 * math.cos(pa), py + 0.072 * math.sin(pa), pz)


def costruisci(contorno=True):
    C.collezione('F15 Tavolo armeria')
    p = []
    _tavolo(p)
    _cassetta(p, -0.12, 0.14)
    _oliatore(p, 0.24, 0.24)
    _scovolo(p, 'scovolo1', -0.95, -0.12, -0.18, 3, 'plastica_rossa')
    _scovolo(p, 'scovolo2', -0.9, -0.3, -0.28, -4, 'plastica_blu')
    _stracci(p, 0.24, -0.12)
    _spazzolino(p, 'spazzolino', -0.05, -0.2, ZT + 0.005, 160)
    _lampada(p, -0.92, 0.3, (-0.6, -0.15, ZT))
    capo = _registro(p, 0.68, -0.1, -6)
    # cordino della penna, legato all'occhiello avvitato sul bordo di dietro del piano
    occ = (0.98, 0.34, ZT)
    p.append(C._oggetto('occhiello', C._toro(0.012, 0.0035, 12, 6), 'ferro_medio', (occ[0], occ[1], ZT + 0.012), (math.pi / 2, 0, 0), 0, 1))
    p.append(C.cil('occhiello_vite', 0.006, 0.006, (occ[0], occ[1], ZT + 0.0), 'ferro_medio', seg=8))
    p.append(_tubo('cordino', [(occ[0], occ[1], ZT + 0.004), (0.95, 0.15, ZT + 0.003), (0.9, 0.0, ZT + 0.02), capo], 0.0025, 'plastica_rossa', passi=3))
    tavolo = C.unisci('F15_Tavolo', p, (0, 0, 0))

    cont = []
    if contorno:
        # pianta → plastico: X = x - 49,7, Y = 14,15 - y; dietro, contro il muro N, due moduli della rastrelliera di F4
        cont += C.plastico(-2.1, -1.2, 2.1, 1.75, muri=('N',), alto=2.5)
        C.collezione('Anteprima (non si esporta)')
        import f4_armeria as F4
        for x in (-1.0, 1.0):
            rack, barra, lucchetto = F4._rastrelliera()
            rack.location = (x, 1.55, 0)
            cont += [rack, barra, lucchetto]

    return {
        'nome': NOME, 'radici': [tavolo], 'contorno': cont,
        'viste': [dict(nome='', azimut=28, quota=22, lente=50, inquadra=[tavolo] + cont, margine=0.95, lato=(1300, 1000)),
                  dict(nome='piano', azimut=20, quota=38, lente=50, inquadra=[tavolo], margine=0.9, lato=(1300, 900))],
    }
