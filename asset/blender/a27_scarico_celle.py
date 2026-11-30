# A27 · Scarico fra le celle: "Scarico dell'angolo bagno: corre nella parete condivisa con la cella accanto".
# Un pezzo di muro da 1,00 × 1,20 m, spesso 20 cm come i muri fra le celle (A1 I20), piastrellato a 20 × 20 cm dalla
# parte della cella, con il coprifilo in alto e ai lati. Accanto al WC di B4, all'altezza dell'attacco dello scarico,
# uno sportello d'ispezione di quattro piastrelle (0,40 × 0,40 m) incollate su una tavoletta: si toglie e dietro c'è il
# vano nel mattone con la colonna di scarico grigia (PVC Ø 11 cm, con il manicotto, l'ispezione col tappo e l'attacco
# che arriva dal WC). Sul fondo del vano un buco di 15 × 15 cm passa nella cella accanto, tappato con uno straccio.
# Dalla parte della cella accanto il muro è dipinto con lo zoccolo verde.
#
# Oggetti per il gioco:
#   A27_Parete     origine sul piano del muro (y = 0: la faccia dalla parte della cella, sotto le piastrelle), a terra,
#                  al centro del pezzo. Il lato della cella è verso -Y (piastrelle e coprifilo sporgono fino a 2,4 cm), il
#                  muro va fino a y = +0,20 (faccia della cella accanto). Nel kit A1, dove il muro I20 ha l'asse in y = 0, va spostato
#                  di -0,10 su Y. Il WC di B4 va davanti alla parete con il centro in x = -0,25 (cassetta contro le
#                  piastrelle): lo sportello resta alla sua destra, fra x = 0 e x = 0,40, da 0,20 a 0,60 m da terra.
#   A27_Sportello  figlio della parete: le quattro piastrelle sulla tavoletta. Origine al centro dello sportello, sul
#                  piano del muro, in (0,20, 0, 0,40). Si toglie tirandolo verso -Y.
#   A27_Straccio   figlio della parete: lo straccio appallottolato che tappa il buco. Origine al suo centro, nel buco.
#                  Si toglie tirandolo verso -Y (nel vano, poi fuori dallo sportello).
import math, random
import bpy, bmesh
from mathutils import Vector
import comune as C

NOME = 'A27-scarico-celle'

C.colori({
    'a27_straccio': ('#8EA2B4', 0.95, 0),
})

L, H, S = 1.00, 1.20, 0.20          # pezzo di muro
PI = 0.20                           # lato delle piastrelle
YP = -0.012                         # faccia delle piastrelle (le fughe sporgono fino a -0,014)
SP = (0.0, 0.40, 0.20, 0.60)        # sportello: x0, x1, z0, z1
YV = 0.14                           # fondo del vano (dietro resta un muro di 6 cm)
BUCO = (0.27, 0.42, 0.15)           # buco nella cella accanto: centro x, centro z, lato
TUBO = (0.10, 0.08, 0.055)          # colonna di scarico: x, y, raggio
COP = 0.02                          # coprifilo


def _fuga(nome, x0, x1, z0, z1):
    return C.box_da(nome, (x0, YP - 0.002, z0), (x1, YP + 0.001, z1), 'cemento', smussa=0)


def _grumo(nome, dim, loc, mat, seme, sudd=3, ruga=0.1):
    """Palla di stoffa appallottolata: icosfera schiacciata alle misure date, con i vertici spostati a caso
    (sudd = suddivisioni di bmesh: 2 = 80 triangoli, 3 = 320)."""
    rnd = random.Random(seme)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sudd, radius=1.0)
    # pieghe: qualche solco largo, più le piccole irregolarità
    solchi = [(Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))).normalized(), rnd.uniform(0.6, 1.4)) for _ in range(4)]
    for v in bm.verts:
        d = v.co.normalized()
        k = 1 + rnd.uniform(-ruga, ruga) * 0.5
        for a, f in solchi:
            k += 0.06 * math.sin(f * 7 * d.dot(a))
        v.co = Vector((v.co.x * dim[0] / 2 * k, v.co.y * dim[1] / 2 * k, v.co.z * dim[2] / 2 * k))
    ob = C._oggetto(nome, bm, mat, loc, (0, 0, 0), 0, 1)
    ob.data.shade_smooth()
    return ob


def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva (come in B2 e B4)."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 2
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


def _parete():
    p = []
    x0, x1, z0, z1 = SP
    # il muro: blocchi di mattone attorno al vano, il fondo del vano con il buco, la pittura dall'altra parte
    for n, a, b in (('sx', (-L / 2, 0, 0), (x0, S, H)), ('dx', (x1, 0, 0), (L / 2, S, H)),
                    ('sotto', (x0, 0, 0), (x1, S, z0)), ('sopra', (x0, 0, z1), (x1, S, H))):
        p.append(C.box_da(f'muro_{n}', a, b, 'mattone', smussa=0))
    bx, bz, bl = BUCO
    fondo = C.box_da('muro_fondo', (x0, YV, z0), (x1, S, z1), 'mattone', smussa=0.012, seg=2)
    C.buca(fondo, 'buco_fondo', (bl, 0.2, bl), (bx, (YV + S) / 2, bz))
    p.append(fondo)
    pit = C.box_da('pittura', (-L / 2, S, 0), (L / 2, S + 0.005, H), 'zoccolo', smussa=0)
    C.buca(pit, 'buco_pittura', (bl, 0.1, bl), (bx, S, bz))
    p.append(pit)
    # piastrelle: lastra forata dallo sportello, fughe in rilievo, coprifilo in alto e ai lati
    ht = H - COP
    lastra = C.box_da('piastrelle', (-L / 2 + COP, YP, 0), (L / 2 - COP, 0, ht), 'piastrella', smussa=0)
    C.buca(lastra, 'foro_sportello', (x1 - x0, 0.1, z1 - z0), ((x0 + x1) / 2, 0, (z0 + z1) / 2))
    p.append(lastra)
    for k in range(1, 6):
        z = PI * k
        if z0 - 1e-6 <= z <= z1 + 1e-6:
            p.append(_fuga(f'fuga_o{k}a', -L / 2 + COP, x0, z - 0.003, z + 0.003))
            p.append(_fuga(f'fuga_o{k}b', x1, L / 2 - COP, z - 0.003, z + 0.003))
        else:
            p.append(_fuga(f'fuga_o{k}', -L / 2 + COP, L / 2 - COP, z - 0.003, z + 0.003))
    for k in range(-2, 3):
        x = PI * k
        if x0 - 1e-6 <= x <= x1 + 1e-6:
            p.append(_fuga(f'fuga_v{k}a', x - 0.003, x + 0.003, 0, z0))
            p.append(_fuga(f'fuga_v{k}b', x - 0.003, x + 0.003, z1, ht))
        else:
            p.append(_fuga(f'fuga_v{k}', x - 0.003, x + 0.003, 0, ht))
    p.append(C.box_da('coprifilo_su', (-L / 2, -0.024, ht), (L / 2, 0, H), 'piastrella', smussa=0.007))
    for s in (-1, 1):
        xa, xb = sorted((s * L / 2, s * (L / 2 - COP)))
        p.append(C.box_da(f'coprifilo{s}', (xa, -0.024, 0), (xb, 0, ht), 'piastrella', smussa=0.007))
    # colonna di scarico nel vano: tubo, manicotto, ispezione con il tappo, attacco che arriva dal WC
    tx, ty, tr = TUBO
    p.append(C.cil('colonna', tr, z1 - z0 + 0.04, (tx, ty, (z0 + z1) / 2), 'plastica_grigia', seg=14))
    p.append(C.cil('manicotto', tr + 0.009, 0.07, (tx, ty, 0.395), 'plastica_grigia', smussa=0.006, seg=14))
    p.append(C.cil('ispezione', 0.042, ty - 0.035, (tx, (ty + 0.035) / 2, 0.51), 'plastica_grigia', asse='Y', seg=14))
    p.append(C.cil('tappo', 0.05, 0.014, (tx, 0.03, 0.51), 'plastica_grigia', asse='Y', smussa=0.004, seg=14))
    p.append(C.box('tappo_dado', (0.05, 0.012, 0.014), (tx, 0.02, 0.51), 'plastica_grigia', smussa=0.003, seg=1))
    p.append(C.cil('attacco_wc', 0.045, tx + 0.02, ((tx - 0.02) / 2, ty, 0.27), 'plastica_grigia', asse='X', seg=14))
    p.append(C.toro('attacco_anello', 0.045, 0.006, (0.012, ty, 0.27), 'plastica_grigia', rot=(0, math.pi / 2, 0), seg=14))
    return C.unisci('A27_Parete', p, (0, 0, 0))


def _sportello():
    x0, x1, z0, z1 = SP
    g = 0.003            # gioco tutto attorno
    p = []
    p.append(C.box_da('tavoletta', (x0 + g + 0.002, 0, z0 + g + 0.002), (x1 - g - 0.002, 0.012, z1 - g - 0.002), 'compensato', smussa=0.002, seg=1))
    p.append(C.box_da('piastrelle', (x0 + g, YP, z0 + g), (x1 - g, 0, z1 - g), 'piastrella', smussa=0.0015, seg=1))
    xm, zm = (x0 + x1) / 2, (z0 + z1) / 2
    p.append(_fuga('fuga_o', x0 + g, x1 - g, zm - 0.003, zm + 0.003))
    p.append(_fuga('fuga_v', xm - 0.003, xm + 0.003, z0 + g, z1 - g))
    # due listelli dietro, che lo tengono in squadra
    for z in (z0 + 0.05, z1 - 0.05):
        p.append(C.box_da(f'listello{z}', (x0 + 0.17, 0.012, z - 0.015), (x1 - 0.03, 0.026, z + 0.015), 'legno_chiaro', smussa=0.003, seg=1))
    return C.unisci('A27_Sportello', p, (xm, 0, zm))


def _straccio():
    bx, bz, bl = BUCO
    p = []
    p.append(_grumo('davanti', (0.19, 0.075, 0.18), (bx, YV - 0.02, bz), 'a27_straccio', 3))
    p.append(_grumo('dentro', (0.15, 0.08, 0.15), (bx, (YV + S) / 2, bz), 'a27_straccio', 5, sudd=2, ruga=0.04))
    p.append(_grumo('dietro', (0.17, 0.04, 0.165), (bx, S + 0.012, bz), 'a27_straccio', 8, sudd=2))
    # il lembo attorcigliato che pende davanti
    y = YV - 0.05
    p.append(_tubo('lembo', [(bx - 0.04, y + 0.01, bz - 0.04), (bx - 0.06, y - 0.005, bz - 0.09), (bx - 0.045, y - 0.01, bz - 0.15),
                             (bx - 0.065, y - 0.005, bz - 0.19)], 0.016, 'a27_straccio'))
    return C.unisci('A27_Straccio', p, (bx, (YV + S) / 2, bz), angolo_liscio=75)


def _muro_anteprima(x0, x1, alto):
    """Muro della cella intorno al pezzo, intonacato con lo zoccolo verde, con l'incavo dove va il pezzo (anteprima)."""
    m = C.box_da('muro', (x0, 0, 0), (x1, S, alto), 'intonaco', smussa=0.01)
    C.buca(m, 'incavo_muro', (L, 0.6, 2 * H), (0, S / 2, 0))
    z = C.box_da('zoccolo', (x0, -0.005, 0), (x1, 0, 1.2), 'zoccolo', smussa=0)
    C.buca(z, 'incavo_zoccolo', (L, 0.1, 2 * H), (0, 0, 0))
    return [m, z]


def costruisci(contorno=True):
    C.collezione('A27 Scarico fra le celle')
    parete = _parete()
    sportello = _sportello()
    straccio = _straccio()
    for o in (sportello, straccio):
        C.figlio(o, parete)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        X0, X1, ALTO = -1.0, 1.15, 1.6
        cont.append(C.box_da('pavimento', (X0, -1.0, -0.08), (X1, S, 0.001), 'pavimento', smussa=0.02))
        cont += _muro_anteprima(X0, X1, ALTO)
        # il WC di B4 davanti alla parete
        import b4_bagno_cella as B4
        wc, coperchio = B4._wc()
        wc.location = (-0.25, -B4.YW - 0.014, 0)
        cont += [wc, coperchio]
        C.collezione('Anteprima (non si esporta)')
        # un pacchetto nascosto nel vano, avvolto nel nastro
        rz = (0, 0, math.radians(-12))
        cont.append(C.box('pacchetto', (0.11, 0.07, 0.05), (0.31, 0.065, SP[2] + 0.025), 'cartone', smussa=0.012, seg=2, rot=rz))
        cont.append(C.box('nastro', (0.022, 0.074, 0.054), (0.31, 0.065, SP[2] + 0.025), 'alluminio', smussa=0.006, seg=2, rot=rz))

    def posa():
        # lo sportello tolto, appoggiato a terra contro il muro; lo straccio tolto dal buco e buttato per terra
        t = math.radians(14)
        sportello.location = (0.78, -0.035 - 0.2 * math.sin(t), 0.2 * math.cos(t) + 0.01)
        sportello.rotation_euler = (-t, 0, math.radians(-8))
        straccio.rotation_euler = (math.radians(8), math.radians(72), math.radians(-35))
        straccio.location = (0.34, -0.3, 0.3)
        bpy.context.view_layer.update()
        straccio.location.z -= min(p.z for p in C._punti([straccio])) - 0.001

    return {
        'nome': NOME, 'radici': [parete], 'contorno': cont, 'pezzi': {'sportello': sportello, 'straccio': straccio},
        'viste': [dict(nome='', azimut=26, quota=16, lente=50, posa=posa, inquadra=[parete, sportello] + cont, margine=0.94, lato=(1200, 1100))],
    }
