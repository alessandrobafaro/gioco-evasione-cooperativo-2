# B4 · Angolo bagno della cella doppia (Ala A): WC con cassetta, lavabo a colonna con il rubinetto, e il muretto
# che lo separa dal resto della cella (in pianta 1,20 × 0,07 m, senza porta). Misure dalla pianta: WC 0,40 × 0,64 m
# (cassetta 0,17 m), lavabo 0,50 × 0,38 m. Ceramica bianca, sedile e coperchio neri.
#
# Oggetti per il gioco (tre radici, ognuna esportata nell'origine):
#   B4_WC         origine a terra al centro dell'ingombro; la cassetta va contro il muro (+Y), si siede verso -Y
#   B4_Coperchio  figlio del WC, perno sull'asse delle cerniere (dietro il sedile); si alza ruotando su X da 0 a -95°
#                 (a -95° si appoggia alla cassetta)
#   B4_CoperchioCassetta  figlio del WC: il coperchio della cassetta con il pulsante doppio, appoggiato sull'orlo.
#                 Origine al centro della sua faccia di sotto (z = 0,77). Non ha cerniere: si solleva su Z (prima 2 cm,
#                 per uscire dall'orlo) e poi si toglie e si posa dove si vuole. Sotto c'è la cassetta vuota con l'acqua,
#                 il galleggiante e il tubo di troppo pieno: il nascondiglio classico
#   B4_Lavabo     origine a terra al centro dell'ingombro; il retro va contro il muro (+Y); piano a 0,86 m
#   B4_Muretto    origine a terra al centro; lungo 1,20 m su X, spesso 7 cm su Y, alto 1,50 m. La testa libera
#                 (con il paraspigolo) è quella a -X; l'altra va contro il muro
import math
import bpy
from mathutils import Matrix
import comune as C

NOME = 'B4-bagno-cella'


def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva: per tubetti, ganci e cavi piccoli (un terzo dei triangoli)."""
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
# WC
YW = 0.32                   # metà profondità dell'ingombro: la cassetta tocca il muro a y = +0.32
YC = YW - 0.41              # centro della tazza (0,41 m dal muro, come in pianta)
SY = 0.23 / 0.17            # la tazza è un'ellisse 0,34 × 0,46: tornio tondo schiacciato su Y
ZR = 0.40                   # orlo della tazza
CER = (0, YC + 0.17 * SY - 0.035, ZR + 0.035)   # asse delle cerniere del coperchio
# lavabo
ZL = 0.86


def _ellisse(nome, r, h, loc, mat, sy, seg=24, smussa=0.0, r2=None):
    o = C.cil(nome, r, h, loc, mat, smussa=smussa, seg=seg, r2=r2)
    o.scale = (1, sy, 1)
    return o


def _anello(bm, hx, hy, rc, z, n=3):
    """Rettangolo con gli angoli arrotondati alla quota z (vertici in senso antiorario), come in B9."""
    pts = []
    for k, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        cx, cy = sx * (hx - rc), sy * (hy - rc)
        for i in range(n + 1):
            a = math.pi / 2 * (k + i / n)
            pts.append(bm.verts.new((cx + rc * math.cos(a), cy + rc * math.sin(a), z)))
    return pts


def _vasca_aperta(nome, p0, p1, r, t, mat):
    """Cassetta di ceramica aperta in alto (da p0 a p1): fuori come un parallelepipedo smussato di r, pareti spesse t."""
    import bmesh
    hx, hy = (p1[0] - p0[0]) / 2, (p1[1] - p0[1]) / 2
    z0, z1 = p0[2], p1[2]
    profilo = [(r - r * math.sin(math.radians(a)), z0 + r - r * math.cos(math.radians(a))) for a in (0, 30, 60, 90)]
    profilo += [(0, z1), (t, z1), (t, z0 + t + 0.01), (t + 0.01, z0 + t)]
    bm = bmesh.new()
    anelli = [_anello(bm, hx - d, hy - d, max(0.004, r - d), z) for d, z in profilo]
    for A, B in zip(anelli, anelli[1:]):
        for i in range(len(A)):
            j = (i + 1) % len(A)
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bm.faces.new(anelli[0])
    bm.faces.new(anelli[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2, 0), (0, 0, 0), 0, 1)


def _wc():
    p = []
    # tazza: piede, ventre e orlo, con l'interno svasato fino allo scarico
    t = C.tornio('tazza', [(0.105, 0.0), (0.115, 0.02), (0.12, 0.12), (0.14, 0.25), (0.165, 0.345), (0.172, ZR - 0.015),
                           (0.165, ZR), (0.13, ZR), (0.118, ZR - 0.04), (0.08, 0.27), (0.045, 0.21), (0.0, 0.2)],
                 (0, YC, 0), 'ceramica', seg=24)
    t.scale = (1, SY, 1)
    p.append(t)
    p.append(_ellisse('acqua', 0.06, 0.01, (0, YC - 0.01, 0.235), 'acqua', SY, seg=16))
    # collo che unisce la tazza al muro, sotto la cassetta
    p.append(C.box_da('collo', (-0.11, YC + 0.05, 0.0), (0.11, YW - 0.03, ZR - 0.01), 'ceramica', smussa=0.04, seg=3))
    # cassetta aperta in alto (il coperchio è a parte): dentro l'acqua, il galleggiante e il tubo di troppo pieno
    yc0 = YW - 0.17
    p.append(_vasca_aperta('cassetta', (-0.2, yc0, ZR - 0.02), (0.2, YW, 0.78), 0.04, 0.018, 'ceramica'))
    yi = yc0 + 0.085
    p.append(C.box_da('acqua_cassetta', (-0.175, yc0 + 0.022, 0.675), (0.175, YW - 0.022, 0.685), 'acqua', smussa=0))
    p.append(C.cil('troppo_pieno', 0.016, 0.3, (0.06, yi + 0.01, ZR + 0.02 + 0.15), 'plastica_bianca', seg=10))
    p.append(C.cil('troppo_pieno_bocca', 0.022, 0.016, (0.06, yi + 0.01, ZR + 0.32), 'plastica_bianca', seg=10))
    p.append(C.cil('valvola', 0.014, 0.28, (-0.13, yi, ZR + 0.02 + 0.14), 'plastica_grigia', seg=10))
    p.append(C.cil('galleggiante', 0.03, 0.05, (-0.13, yi, 0.69), 'plastica_grigia', smussa=0.008, seg=12))
    # sedile nero sull'orlo e le cerniere
    s = C._oggetto('sedile', C._toro(0.15, 0.024, 24, 6, 0.45), 'plastica_nera', (0, YC, ZR + 0.011), (0, 0, 0), 0, 1)
    s.scale = (1, SY * 0.97, 1)
    p.append(s)
    for x in (-0.07, 0.07):
        p.append(C.box('cerniera_base' + str(x), (0.035, 0.05, 0.02), (x, CER[1] + 0.012, ZR + 0.012), 'plastica_nera', smussa=0.008, seg=1))
        p.append(C.cil('cerniera' + str(x), 0.014, 0.04, (x, CER[1], CER[2] - 0.012), 'plastica_nera', asse='X', seg=10))
    wc = C.unisci('B4_WC', p, (0, 0, 0))

    # coperchio: ellisse piatta che copre il sedile, con il bordo che scende
    q = []
    q.append(_ellisse('coperchio', 0.172, 0.022, (0, YC - 0.005, ZR + 0.044), 'plastica_nera', SY, seg=28, smussa=0.009))
    q.append(_ellisse('coperchio_bordo', 0.166, 0.016, (0, YC - 0.005, ZR + 0.027), 'plastica_nera', SY, seg=28, smussa=0.005))
    q.append(C.cil('coperchio_cerniera', 0.012, 0.09, (0, CER[1], CER[2] - 0.012), 'plastica_nera', asse='X', seg=10))
    coperchio = C.unisci('B4_Coperchio', q, CER)
    C.figlio(coperchio, wc)

    # coperchio della cassetta con il pulsante doppio: si toglie (resta figlio del WC; costruisci lo ritrova fra i figli)
    r = []
    r.append(C.box_da('cassetta_coperchio', (-0.21, yc0 - 0.01, 0.77), (0.21, YW, 0.81), 'ceramica', smussa=0.018, seg=3))
    r.append(C.cil('pulsante_ghiera', 0.04, 0.012, (0, yc0 + 0.085, 0.815), 'inox', smussa=0.004, seg=16))
    r.append(C.box('pulsante_a', (0.032, 0.05, 0.01), (-0.017, yc0 + 0.085, 0.824), 'inox', smussa=0.004, seg=1))
    r.append(C.box('pulsante_b', (0.032, 0.05, 0.01), (0.017, yc0 + 0.085, 0.822), 'acciaio_anello', smussa=0.004, seg=1))
    cassetta = C.unisci('B4_CoperchioCassetta', r, (0, (yc0 - 0.01 + YW) / 2, 0.77))
    C.figlio(cassetta, wc)
    return wc, coperchio


def _lavabo():
    p = []
    yb = -0.03                       # centro della vasca
    sy = 0.62
    v = C.tornio('vasca', [(0.10, ZL - 0.16), (0.2, ZL - 0.14), (0.235, ZL - 0.08), (0.245, ZL - 0.02), (0.24, ZL + 0.005),
                           (0.215, ZL + 0.01), (0.2, ZL - 0.02), (0.16, ZL - 0.09), (0.08, ZL - 0.115), (0.0, ZL - 0.12)],
                 (0, yb, 0), 'ceramica', seg=28)
    v.scale = (1, sy, 1)
    p.append(v)
    # ripiano dietro, con il rubinetto, appoggiato al muro
    p.append(C.box_da('ripiano', (-0.24, 0.10, ZL - 0.17), (0.24, 0.19, ZL + 0.01), 'ceramica', smussa=0.03, seg=3))
    p.append(C.cil('piletta', 0.022, 0.008, (0, yb, ZL - 0.118), 'inox', seg=14))
    p.append(C.cil('piletta_foro', 0.012, 0.01, (0, yb, ZL - 0.116), 'inchiostro', seg=10))
    # colonna svasata
    c = C.tornio('colonna', [(0.105, 0.0), (0.11, 0.015), (0.085, 0.1), (0.075, 0.4), (0.09, 0.62), (0.13, ZL - 0.15)],
                 (0, 0.04, 0), 'ceramica', seg=20)
    c.scale = (1, 0.8, 1)
    p.append(c)
    # rubinetto: corpo a colonna, bocca curva e leva
    yr = 0.145
    p.append(C.cil('rosone', 0.03, 0.012, (0, yr, ZL + 0.016), 'inox', smussa=0.004, seg=16))
    p.append(C.cil('corpo_rubinetto', 0.022, 0.1, (0, yr, ZL + 0.07), 'inox', smussa=0.006, seg=14))
    p.append(_tubo('bocca', [(0, yr - 0.01, ZL + 0.1), (0, yr - 0.07, ZL + 0.13), (0, yr - 0.13, ZL + 0.1), (0, yr - 0.14, ZL + 0.07)], 0.013, 'inox'))
    p.append(C.cil('rompigetto', 0.016, 0.02, (0, yr - 0.14, ZL + 0.065), 'acciaio_anello', seg=12))
    p.append(C.cil('testa_leva', 0.026, 0.035, (0, yr + 0.005, ZL + 0.13), 'inox', smussa=0.008, seg=14))
    p.append(C.box('leva', (0.02, 0.1, 0.018), (0, yr + 0.06, ZL + 0.15), 'inox', smussa=0.007, rot=(math.radians(-14), 0, 0)))
    # bollini caldo e freddo
    p.append(C.cil('caldo', 0.007, 0.006, (-0.018, yr - 0.002, ZL + 0.149), 'rosso_etichetta', seg=8))
    p.append(C.cil('freddo', 0.007, 0.006, (0.018, yr - 0.002, ZL + 0.149), 'plastica_blu', seg=8))
    return C.unisci('B4_Lavabo', p, (0, 0, 0))


def _muretto():
    # muretto intonacato e dipinto a due colori come i muri della cella, con la copertina arrotondata
    p = []
    L, S, H = 1.20, 0.07, 1.50
    p.append(C.box_da('muro', (-L / 2, -S / 2, 1.2), (L / 2, S / 2, H - 0.03), 'bianco_smalto', smussa=0.006))
    p.append(C.box_da('fascia', (-L / 2, -S / 2, 0.08), (L / 2, S / 2, 1.2), 'verde_istituto', smussa=0.006))
    p.append(C.box_da('copertina', (-L / 2 - 0.01, -S / 2 - 0.015, H - 0.04), (L / 2 + 0.01, S / 2 + 0.015, H), 'cemento', smussa=0.016, seg=3))
    p.append(C.box_da('battiscopa', (-L / 2 - 0.004, -S / 2 - 0.008, 0), (L / 2 + 0.004, S / 2 + 0.008, 0.08), 'cemento_scuro', smussa=0.005))
    # testa del muretto: spigolo protetto da un paraspigolo di lamiera
    p.append(C.box_da('paraspigolo', (-L / 2 - 0.006, -S / 2 - 0.006, 0.08), (-L / 2 + 0.03, S / 2 + 0.006, H - 0.04), 'acciaio_zincato', smussa=0.008))
    return C.unisci('B4_Muretto', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('B4 Angolo bagno della cella')
    wc, coperchio = _wc()
    cassetta = next(o for o in wc.children if o.name == 'B4_CoperchioCassetta')
    lavabo = _lavabo()
    muretto = _muretto()

    cont = []
    if contorno:
        cont += C.plastico(-1.0, -1.45, 1.15, YW, muri=('N',), alto=2.3)
        C.collezione('Anteprima (non si esporta)')
        # specchio d'acciaio sopra il lavabo e portarotolo sul muretto
        cont.append(C.box_da('specchio', (0.37, YW - 0.012, 1.15), (0.73, YW, 1.6), 'inox', smussa=0.012, seg=2))
        xm = -0.65 + 0.035
        cont.append(C.box_da('portarotolo', (xm, -0.55, 0.66), (xm + 0.02, -0.47, 0.74), 'inox', smussa=0.005))
        cont.append(C.cil('rotolo', 0.055, 0.1, (xm + 0.07, -0.51, 0.66), 'carta', asse='Y', smussa=0.01, seg=16))
        cont.append(C.cil('perno_rotolo', 0.012, 0.12, (xm + 0.07, -0.51, 0.66), 'inox', asse='Y', seg=8))
        # nella cassetta, a galla sull'acqua: un pacchetto chiuso nella plastica (si vede a coperchio tolto)
        pacco = [C.box('pacco', (0.11, 0.075, 0.045), (-0.035, YW - 0.085, 0.69), 'cartone', smussa=0.012, rot=(0, 0, math.radians(10))),
                 C.box('pacco_nastro', (0.025, 0.079, 0.049), (-0.015, YW - 0.082, 0.69), 'alluminio', smussa=0.006, rot=(0, 0, math.radians(10)))]
        cont += pacco

    def posa():
        for o in cont[-2:]:
            C.figlio(o, wc)          # il pacchetto va con il WC (solo anteprima)
        wc.location = (-0.15, 0, 0)
        coperchio.rotation_euler.x = math.radians(-95)
        lavabo.location = (0.58, YW - 0.19, 0)
        muretto.location = (-0.65, YW - 0.6, 0)
        muretto.rotation_euler.z = math.radians(90)

    def aperto():
        posa()
        # il coperchio del sedile abbassato e quello della cassetta tolto e posato per terra davanti al WC
        coperchio.rotation_euler.x = 0
        bpy.context.view_layer.update()
        cassetta.matrix_world = Matrix.Translation((0.02, -0.6, 0.0)) @ Matrix.Rotation(math.radians(-14), 4, 'Z')

    return {
        'nome': NOME, 'radici': [wc, lavabo, muretto], 'contorno': cont, 'pezzi': {'coperchio': coperchio, 'cassetta': cassetta},
        'viste': [dict(nome='', azimut=30, quota=22, lente=50, posa=posa, inquadra=[wc, coperchio, lavabo, muretto] + cont, margine=0.94, lato=(1200, 1100)),
                  dict(nome='aperto', azimut=16, quota=62, lente=50, posa=aperto, inquadra=[wc, coperchio, cassetta], margine=0.8, lato=(1100, 1100))],
    }
