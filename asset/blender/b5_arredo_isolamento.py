# B5 · Arredo della cella di isolamento (sotterraneo, celle singole 3,50 × 4,40 m senza finestre). Dalla pianta:
# branda 0,80 × 2,00 m lungo il muro, tavolo 0,90 × 0,40 m contro il muro di fondo, WC e lavabo sul muro di fronte.
# Branda e tavolo sono di cemento gettato insieme al muro (spigoli arrotondati, niente viti né gambe); WC e lavabo
# sono il blocco unico d'acciaio da carcere: tazza senza sedile, lavandino in testa, pulsanti a pressione.
# Lo sportello passavivande sta nella porta blindata della cella, con il pezzo di porta che lo contiene.
#
# Oggetti per il gioco (tutte le radici sono esportate nell'origine):
#   B5_Branda         origine a terra al centro; lunga 2,00 m su X, il lato lungo +Y è gettato nel muro; piano a 0,42 m
#   B5_Materassino    materassino ignifugo: origine al centro della faccia di sotto (va sulla branda a z = 0,42);
#                     si può togliere
#   B5_Coperta        figlia del materassino: la coperta grigia piegata in fondo. Origine al centro della faccia di
#                     sotto; si prende
#   B5_Tavolo         origine a terra al centro; 0,90 × 0,40 m, il retro (+Y) è gettato nel muro; piano a 0,75 m
#   B5_WCLavabo       blocco d'acciaio: origine a terra al centro dell'ingombro (0,55 × 0,70 m); schiena contro il muro (+Y)
#   B5_Passavivande   pezzo di porta 0,86 × 0,60 × 0,06 m con il vano 0,40 × 0,20 m: origine al centro del lato basso,
#                     sul piano medio della porta; il corridoio è verso -Y, la cella verso +Y. Nella porta va a 0,85 m
#                     da terra, così il vano sta fra 1,05 e 1,25 m
#   B5_Sportello      figlio del passavivande, perno sull'asse della cerniera in basso (lato corridoio);
#                     si apre ruotando su X da 0 a +90° e fa da mensola per il vassoio
import math
import bpy
from mathutils import Matrix
import comune as C

NOME = 'B5-arredo-isolamento'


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
ZB = 0.42                   # piano della branda
ZT = 0.75                   # piano del tavolo
# passavivande
LP, HP, SP = 0.86, 0.60, 0.06            # pezzo di porta: larghezza, altezza, spessore
VX, VZ = (-0.20, 0.20), (0.20, 0.40)     # vano
PS = (0, -SP / 2 - 0.016, VZ[0] - 0.03)  # perno dello sportello


def _branda():
    p = []
    L, P = 2.0, 0.80
    # lastra e zoccolo arretrato, tutto un getto
    p.append(C.box_da('lastra', (-L / 2, -P / 2, ZB - 0.12), (L / 2, P / 2, ZB), 'cemento', smussa=0.03, seg=3))
    p.append(C.box_da('zoccolo', (-L / 2 + 0.06, -P / 2 + 0.1, 0), (L / 2 - 0.06, P / 2, ZB - 0.1), 'cemento_scuro', smussa=0.025, seg=3))
    # sguscio contro il muro
    p.append(C.box_da('sguscio', (-L / 2, P / 2 - 0.05, ZB - 0.01), (L / 2, P / 2, ZB + 0.03), 'cemento', smussa=0.02, seg=3))
    return C.unisci('B5_Branda', p, (0, 0, 0))


def _materassino():
    p = []
    L, P, H = 1.90, 0.72, 0.08
    p.append(C.box_da('materasso', (-L / 2, -P / 2, 0), (L / 2, P / 2, H), 'stoffa_blu', smussa=0.03, seg=3))
    p.append(C.box_da('cucitura', (-L / 2 - 0.004, -P / 2 - 0.004, H / 2 - 0.007), (L / 2 + 0.004, P / 2 + 0.004, H / 2 + 0.007), 'stoffa_grigia', smussa=0.006))
    mat = C.unisci('B5_Materassino', p, (0, 0, 0))
    # coperta grigia piegata in fondo: a parte, si prende
    xc = L / 2 - 0.3
    q = [C.box('coperta', (0.40, P - 0.12, 0.09), (xc, 0, H + 0.04), 'stoffa_grigia', smussa=0.03, seg=3, rot=(0, 0, math.radians(-4))),
         C.box('coperta_piega', (0.405, P - 0.115, 0.016), (xc, 0, H + 0.045), 'coperta_bordo', smussa=0.006, rot=(0, 0, math.radians(-4)))]
    coperta = C.unisci('B5_Coperta', q, (xc, 0, H - 0.005))
    C.figlio(coperta, mat)
    return mat, coperta


def _tavolo():
    p = []
    L, P = 0.90, 0.40
    p.append(C.box_da('piano', (-L / 2, -P / 2, ZT - 0.08), (L / 2, P / 2, ZT), 'cemento', smussa=0.025, seg=3))
    # mensola di sostegno sotto il piano, anch'essa gettata nel muro
    p.append(C.box_da('pilastrino', (-0.12, -P / 2 + 0.08, 0), (0.12, P / 2, ZT - 0.07), 'cemento_scuro', smussa=0.025, seg=3))
    p.append(C.box_da('piede', (-0.16, -P / 2 + 0.05, 0), (0.16, P / 2, 0.06), 'cemento_scuro', smussa=0.02, seg=3))
    return C.unisci('B5_Tavolo', p, (0, 0, 0))


def _wc_lavabo():
    p = []
    W = 0.55
    y0, y1 = 0.05, 0.35            # cassa: dal davanti al muro
    zl = 0.88                      # fondo del lavandino
    # cassa
    p.append(C.box_da('cassa', (-W / 2, y0, 0), (W / 2, y1, zl), 'acciaio_zincato', smussa=0.015, seg=2))
    # testa: cornice attorno al lavandino e alzatina
    for n, a, b in (('sx', (-W / 2, y0 - 0.02), (-W / 2 + 0.06, y1)), ('dx', (W / 2 - 0.06, y0 - 0.02), (W / 2, y1)),
                    ('davanti', (-W / 2 + 0.06, y0 - 0.02), (W / 2 - 0.06, y0 + 0.025)), ('dietro', (-W / 2 + 0.06, y1 - 0.085), (W / 2 - 0.06, y1))):
        p.append(C.box_da('cornice_' + n, (a[0], a[1], zl - 0.005), (b[0], b[1], zl + 0.1), 'inox', smussa=0.012, seg=2))
    p.append(C.box_da('fondo_lavandino', (-W / 2 + 0.05, y0, zl - 0.01), (W / 2 - 0.05, y1 - 0.07, zl + 0.004), 'inox', smussa=0.004, seg=1))
    p.append(C.cil('scarico', 0.022, 0.01, (0, (y0 + y1 - 0.06) / 2, zl + 0.005), 'inchiostro', seg=12))
    p.append(C.box_da('alzatina', (-W / 2, y1 - 0.06, zl + 0.1), (W / 2, y1, zl + 0.25), 'acciaio_zincato', smussa=0.02, seg=3))
    # rubinetto a becco (anche da bere) e due pulsanti a pressione sull'alzatina
    yb = y1 - 0.06
    p.append(C.cil('becco_base', 0.022, 0.03, (0, yb - 0.012, zl + 0.17), 'inox', asse='Y', seg=12))
    p.append(_tubo('becco', [(0, yb - 0.02, zl + 0.17), (0, yb - 0.06, zl + 0.17), (0, yb - 0.08, zl + 0.15)], 0.011, 'inox'))
    for x in (-0.17, 0.17):
        p.append(C.cil(f'ghiera{x}', 0.032, 0.012, (x, yb - 0.004, zl + 0.175), 'ferro_medio', asse='Y', smussa=0.004, seg=16))
        p.append(C.cil(f'pulsante{x}', 0.022, 0.02, (x, yb - 0.014, zl + 0.175), 'acciaio_anello', asse='Y', smussa=0.007, seg=14))
    # tazza d'acciaio senza sedile, con il bordo largo e piatto
    sy = 1.12
    yt = -0.35 + 0.19 * sy
    t = C.tornio('tazza', [(0.10, 0.0), (0.11, 0.02), (0.12, 0.14), (0.15, 0.29), (0.18, 0.385), (0.19, 0.405), (0.185, 0.42),
                           (0.12, 0.425), (0.11, 0.40), (0.07, 0.29), (0.04, 0.23), (0.0, 0.22)], (0, yt, 0), 'inox', seg=24)
    t.scale = (1, sy, 1)
    p.append(t)
    p.append(C.box_da('collo', (-0.15, yt + 0.02, 0), (0.15, y0 + 0.01, 0.40), 'inox', smussa=0.04, seg=3))
    # pulsante dello sciacquone sul davanti e viti antiscasso
    p.append(C.cil('ghiera_sc', 0.04, 0.012, (0.17, y0 - 0.004, 0.68), 'ferro_medio', asse='Y', smussa=0.004, seg=16))
    p.append(C.cil('pulsante_sc', 0.029, 0.022, (0.17, y0 - 0.014, 0.68), 'acciaio_anello', asse='Y', smussa=0.008, seg=14))
    for x in (-0.235, 0.235):
        for z in (0.1, 0.8):
            p.append(C.cil(f'vite{x}{z}', 0.01, 0.008, (x, y0 - 0.003, z), 'ferro_scuro', asse='Y', seg=8))
    return C.unisci('B5_WCLavabo', p, (0, 0, 0))


def _passavivande():
    p = []
    pz = C.box_da('pezzo', (-LP / 2, -SP / 2, 0), (LP / 2, SP / 2, HP), 'verde_blindo', smussa=0.006)
    C.buca(pz, 'vano', (VX[1] - VX[0], SP + 0.1, VZ[1] - VZ[0]), (0, 0, (VZ[0] + VZ[1]) / 2))
    p.append(pz)
    # cornice del vano dal lato della cella (dal lato del corridoio lo copre lo sportello)
    m, y = 0.04, SP / 2
    for n, a, b in (('sx', (VX[0] - m, VZ[0] - m), (VX[0], VZ[1] + m)), ('dx', (VX[1], VZ[0] - m), (VX[1] + m, VZ[1] + m)),
                    ('su', (VX[0], VZ[1]), (VX[1], VZ[1] + m)), ('giu', (VX[0], VZ[0] - m), (VX[1], VZ[0]))):
        p.append(C.box_da(f'cornice_{n}', (a[0], y, a[1]), (b[0], y + 0.012, b[1]), 'ferro_scuro', smussa=0.004, seg=1))
    # metà fisse delle cerniere e riscontro del chiavistello, lato corridoio
    for x in (-0.12, 0.12):
        p.append(C.cil(f'cern_f{x}', 0.013, 0.06, (x, PS[1], PS[2]), 'ferro_scuro', asse='X', seg=10))
        p.append(C.box_da(f'bandella_f{x}', (x - 0.03, -SP / 2 - 0.006, PS[2] - 0.05), (x + 0.03, -SP / 2, PS[2]), 'ferro_scuro', smussa=0.003, seg=1))
    p.append(C.box_da('riscontro', (0.08, -SP / 2 - 0.03, VZ[1] + 0.045), (0.13, -SP / 2, VZ[1] + 0.095), 'ferro_scuro', smussa=0.006, seg=1))
    pezzo = C.unisci('B5_Passavivande', p, (0, 0, 0))

    q = []
    ys = -SP / 2 - 0.016
    q.append(C.box_da('pannello', (VX[0] - 0.03, ys - 0.012, PS[2]), (VX[1] + 0.03, ys + 0.012, VZ[1] + 0.03), 'verde_blindo', smussa=0.007, seg=2))
    q.append(C.box_da('rilievo', (VX[0] + 0.02, ys - 0.02, PS[2] + 0.05), (VX[1] - 0.02, ys - 0.012, VZ[1] + 0.0), 'verde_blindo', smussa=0.004, seg=1))
    for x, l in ((-0.19, 0.07), (0.0, 0.16), (0.19, 0.07)):
        q.append(C.cil(f'cern_m{x}', 0.013, l, (x, PS[1], PS[2]), 'ferro_scuro', asse='X', seg=10))
    # chiavistello con la serratura e la presa
    q.append(C.box_da('serratura', (0.06, ys - 0.045, VZ[1] - 0.06), (0.15, ys - 0.012, VZ[1] + 0.015), 'ferro_medio', smussa=0.008, seg=1))
    q.append(C.cil('toppa', 0.009, 0.006, (0.105, ys - 0.047, VZ[1] - 0.025), 'inchiostro', asse='Y', seg=10))
    q.append(C.box_da('catenaccio', (0.095, ys - 0.03, VZ[1] + 0.015), (0.115, ys - 0.012, VZ[1] + 0.07), 'ferro_medio', smussa=0.004, seg=1))
    q.append(_tubo('presa', [(-0.12, ys - 0.012, VZ[1] - 0.02), (-0.12, ys - 0.05, VZ[1] - 0.03), (-0.04, ys - 0.05, VZ[1] - 0.03), (-0.04, ys - 0.012, VZ[1] - 0.02)], 0.009, 'ferro_scuro'))
    sportello = C.unisci('B5_Sportello', q, PS)
    C.figlio(sportello, pezzo)
    return pezzo, sportello


def _porta_anteprima():
    """Porta blindata di isolamento con il muro, per mettere in scena il passavivande (non si esporta)."""
    c = []
    a, hv = 0.48, 2.1
    c.append(C.box_da('pav_porta', (-1.4, -1.3, -0.08), (1.4, 0.6, 0), 'pavimento', smussa=0.02))
    for s in (-1, 1):
        c.append(C.box_da(f'muro{s}', (s * a, -0.1, 0), (s * 1.4, 0.1, 2.6), 'intonaco', smussa=0.01))
        c.append(C.box_da(f'zocc{s}', (s * (a + 0.08), -0.106, 0), (s * 1.4, -0.1, 1.2), 'zoccolo', smussa=0))
        c.append(C.box_da(f'stipite{s}', (s * (a - 0.04), -0.12, 0), (s * (a + 0.08), 0.1, hv + 0.08), 'ferro_scuro', smussa=0.01))
    c.append(C.box_da('muro_su', (-a, -0.1, hv + 0.08), (a, 0.1, 2.6), 'intonaco', smussa=0.01))
    c.append(C.box_da('architrave', (-a - 0.08, -0.12, hv), (a + 0.08, 0.1, hv + 0.08), 'ferro_scuro', smussa=0.01))
    yd = -0.07
    for n, z0, z1 in (('anta_giu', 0.02, 0.85), ('anta_su', 0.85 + HP, hv - 0.01)):
        c.append(C.box_da(n, (-LP / 2, yd - SP / 2, z0), (LP / 2, yd + SP / 2, z1), 'verde_blindo', smussa=0.006))
    for z in (0.3, 1.9):
        c.append(C.cil(f'cerniera{z}', 0.026, 0.14, (-a + 0.02, yd - 0.04, z), 'ferro_scuro', smussa=0.006))
    c.append(C.box_da('serratura', (0.24, yd - SP / 2 - 0.045, 1.55), (0.38, yd - SP / 2, 1.75), 'ferro_medio', smussa=0.012, seg=3))
    c.append(C.cil('toppa', 0.013, 0.01, (0.31, yd - SP / 2 - 0.048, 1.66), 'inchiostro', asse='Y', seg=10))
    c.append(C.cil('spioncino', 0.024, 0.02, (0, yd - SP / 2 - 0.008, 1.62), 'ottone', asse='Y', smussa=0.005, seg=14))
    c.append(C.cil('spioncino_lente', 0.011, 0.022, (0, yd - SP / 2 - 0.01, 1.62), 'lente', asse='Y', seg=10))
    for z in (0.4, 1.8):
        c.append(C.box_da(f'catenaccio{z}', (0.2, yd - SP / 2 - 0.03, z - 0.03), (0.47, yd - SP / 2, z + 0.03), 'ferro_scuro', smussa=0.006))
    # vassoio con il pasto, sullo sportello aperto
    zv = 0.85 + PS[2] + 0.012
    yv = yd + PS[1] - 0.13
    c.append(C.box('vassoio', (0.36, 0.22, 0.02), (0, yv, zv + 0.012), 'plastica_arancio', smussa=0.008))
    c.append(C.cil('piatto', 0.075, 0.018, (-0.07, yv, zv + 0.03), 'ceramica', smussa=0.008, seg=18))
    c.append(C.sfera('pane', 0.045, (0.1, yv, zv + 0.045), 'pane', seg=12, scala=(1.3, 0.8, 0.7)))
    c.append(C.box('cibo', (0.09, 0.09, 0.012), (-0.07, yv, zv + 0.042), 'cibo', smussa=0.004))
    return c


def costruisci(contorno=True):
    C.collezione('B5 Arredo dell\'isolamento')
    branda = _branda()
    materassino, coperta = _materassino()
    tavolo = _tavolo()
    wcl = _wc_lavabo()
    pezzo, sportello = _passavivande()
    cella = [branda, materassino, tavolo, wcl]

    cont_cella, cont_porta = [], []
    if contorno:
        cont_cella = C.plastico(-1.75, -2.35, 1.4, 0, muri=('N', 'W'), alto=2.5)
        C.collezione('Anteprima (non si esporta)')
        cont_porta = _porta_anteprima()
        for o in cont_porta:
            o.location.x += 8

    def posa(vista):
        def f():
            branda.location = (-1.35, -1.0, 0)
            branda.rotation_euler.z = math.radians(90)
            materassino.location = (-1.35, -1.0, ZB)
            materassino.rotation_euler.z = math.radians(90)
            tavolo.location = (-0.3, -0.2, 0)
            wcl.location = (0.8, -0.35, 0)
            pezzo.location = (8, -0.07, 0.85)
            sportello.rotation_euler.x = math.radians(90 if vista == 'sportello' else 0)
            for o in cella + [coperta] + cont_cella:
                o.hide_render = vista not in ('cella', 'aperto')
            if vista == 'aperto':
                # la coperta tolta dal materassino e posata sul tavolo
                bpy.context.view_layer.update()
                coperta.matrix_world = Matrix.Translation((-0.34, -0.2, ZT)) @ Matrix.Rotation(math.radians(84), 4, 'Z')
            for o in [pezzo, sportello] + cont_porta:
                o.hide_render = vista != 'sportello'
        return f

    return {
        'nome': NOME, 'radici': cella + [pezzo], 'contorno': cont_cella + cont_porta, 'pezzi': {'sportello': sportello, 'coperta': coperta},
        'viste': [
            dict(nome='cella', azimut=32, quota=24, lente=50, posa=posa('cella'), inquadra=cella + cont_cella, margine=0.95, lato=(1200, 1000)),
            dict(nome='sportello', azimut=24, quota=12, lente=50, posa=posa('sportello'), inquadra=[pezzo, sportello] + cont_porta, margine=0.94, lato=(1000, 1100)),
            dict(nome='aperto', azimut=32, quota=24, lente=50, posa=posa('aperto'), inquadra=cella + cont_cella, margine=0.95, lato=(1200, 1000)),
        ],
    }
