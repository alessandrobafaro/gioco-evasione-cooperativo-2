# B2 · Armadietto della cella e mensola a muro (Ala A, cella doppia). In pianta l'armadietto è 0,45 × 0,55 m e ce
# ne sono due affiancati contro il muro, uno per detenuto: si esporta un armadietto solo, il gioco lo mette due volte.
# Armadietto di lamiera alto 1,80 m, con zoccolo, feritoie, portaetichetta, maniglia a leva e occhiello per il
# lucchetto; dentro un ripiano, l'asta per le grucce e un gancio.
#
# Oggetti per il gioco:
#   B2_Armadietto  origine a terra al centro dell'ingombro; davanti verso -Y, schiena contro il muro (+Y)
#   B2_Anta        figlia dell'armadietto, perno sull'asse delle cerniere (spigolo davanti a sinistra, -X);
#                  si apre ruotando su Z da 0 a -100° (verso fuori, a sinistra di chi guarda l'armadietto)
#   B2_Mensola     mensola a muro 0,80 × 0,22 m su due squadrette: origine sul muro (y = 0), al centro, alla quota
#                  del piano d'appoggio; sporge verso -Y. Nella cella va a 1,50 m da terra.
#   La roba dentro l'armadietto, figlia dell'armadietto; si prende (origine al centro della faccia di sotto):
#   B2_Vestito_1…3 tre indumenti piegati uno sull'altro sul ripiano alto (blu, grigio, blu; il primo è quello sotto)
#   B2_Lenzuolo    il lenzuolo di ricambio piegato, sul ripiano basso
#   B2_Asciugamano asciugamano arancio piegato, sopra il lenzuolo
#   B2_AsciugamanoAppeso  l'asciugamano bianco appeso al gancio: origine nel punto d'aggancio (sul gancio, in cima)
import math
import bpy
from mathutils import Matrix
import comune as C

NOME = 'B2-armadietto-cella'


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
W, D, H = 0.55, 0.45, 1.80      # larghezza (lungo il muro), profondità, altezza
Z0 = 0.06                        # altezza dello zoccolo
S = 0.018                        # lamiera (più grossa del vero)
YF = -D / 2                      # faccia davanti del corpo
PA = (-W / 2, YF - 0.012)        # asse delle cerniere (x, y)
CERN = (0.26, 0.95, 1.62)        # quote delle cerniere


def _armadietto(suff=''):
    p = []
    # cassa di lamiera aperta davanti: fianchi, fondo, tetto e schiena (niente fori booleani: lascerebbero
    # facce col buco che il triangolatore riempie)
    for s in (-1, 1):
        p.append(C.box_da(f'fianco{s}' + suff, (s * W / 2, -D / 2, Z0), (s * (W / 2 - S), D / 2, H), 'grigio_armadio', smussa=0.007))
    p.append(C.box_da('tetto' + suff, (-W / 2 + S, -D / 2, H - S), (W / 2 - S, D / 2, H), 'grigio_armadio', smussa=0.006))
    p.append(C.box_da('fondo' + suff, (-W / 2 + S, -D / 2, Z0), (W / 2 - S, D / 2, Z0 + S), 'grigio_armadio', smussa=0.006))
    p.append(C.box_da('schiena' + suff, (-W / 2 + S, D / 2 - S, Z0 + S), (W / 2 - S, D / 2, H - S), 'grigio_armadio', smussa=0.004))
    p.append(C.box_da('zoccolo' + suff, (-W / 2 + 0.015, -D / 2 + 0.02, 0), (W / 2 - 0.015, D / 2 - 0.01, Z0 + 0.01), 'ferro_scuro', smussa=0.008))
    p.append(C.box_da('cappello' + suff, (-W / 2 - 0.008, -D / 2 - 0.03, H - 0.004), (W / 2 + 0.008, D / 2 + 0.002, H + 0.022), 'grigio_armadio', smussa=0.01))
    # dentro: ripiano, asta per le grucce, gancio sul fondo, ripiano basso
    for z in (1.42, 0.30):
        p.append(C.box_da(f'ripiano{z}' + suff, (-W / 2 + S, -D / 2 + 0.03, z - 0.012), (W / 2 - S, D / 2 - S, z + 0.012), 'grigio_armadio', smussa=0.005))
    p.append(C.cil('asta' + suff, 0.012, W - 2 * S, (0, 0.02, 1.33), 'ferro_medio', asse='X'))
    p.append(_tubo('gancio' + suff, [(0, D / 2 - S, 1.18), (0, D / 2 - S - 0.05, 1.18), (0, D / 2 - S - 0.07, 1.14), (0, D / 2 - S - 0.05, 1.12)], 0.007, 'ferro_scuro'))
    # metà fisse delle cerniere
    for z in CERN:
        p.append(C.cil(f'cern_f{z}' + suff, 0.011, 0.045, (PA[0], PA[1], z - 0.0225), 'ferro_scuro'))
    corpo = C.unisci('B2_Armadietto' + suff, p, (0, 0, 0))

    q = []
    y0, y1 = YF - 0.024, YF - 0.004          # spessore dell'anta
    x0, x1 = -W / 2 + 0.004, W / 2 - 0.004
    za, zb = Z0 + 0.008, H - 0.008
    q.append(C.box_da('pannello' + suff, (x0, y0, za), (x1, y1, zb), 'grigio_armadio', smussa=0.01, seg=3))
    # bordo piegato (rilievo) tutto attorno
    b = 0.035
    for n, a0, a1 in (('sx', (x0, za), (x0 + b, zb)), ('dx', (x1 - b, za), (x1, zb)), ('giu', (x0 + b, za), (x1 - b, za + b)), ('su', (x0 + b, zb - b), (x1 - b, zb))):
        q.append(C.box_da(f'bordo_{n}' + suff, (a0[0], y0 - 0.008, a0[1]), (a1[0], y0 + 0.002, a1[1]), 'grigio_armadio', smussa=0.004, seg=1))
    # rinforzo a omega sul retro dell'anta
    q.append(C.box_da('rinforzo' + suff, (-0.035, y1 - 0.002, za + 0.12), (0.035, y1 + 0.014, zb - 0.12), 'grigio_armadio', smussa=0.005, seg=1))
    # feritoie in alto e in basso
    for zc in (1.56, 0.30):
        for k in range(5):
            z = zc - 0.08 + k * 0.04
            q.append(C.box(f'feritoia{zc}{k}' + suff, (0.26, 0.008, 0.014), (-0.02, y0 - 0.003, z), 'ferro_scuro', smussa=0.003, seg=1))
    # portaetichetta con il cartellino bianco
    q.append(C.box_da('portaetichetta' + suff, (-0.11, y0 - 0.01, 1.30), (0.07, y0, 1.37), 'ferro_medio', smussa=0.005, seg=1))
    q.append(C.box_da('cartellino' + suff, (-0.10, y0 - 0.013, 1.31), (0.06, y0 - 0.008, 1.36), 'targhetta', smussa=0.002, seg=1))
    # maniglia a leva con la rosetta, e l'occhiello per il lucchetto sotto
    xm = W / 2 - 0.075
    q.append(C.box_da('placca' + suff, (xm - 0.03, y0 - 0.01, 0.86), (xm + 0.03, y0, 1.08), 'ferro_medio', smussa=0.008, seg=2))
    q.append(C.cil('perno_leva' + suff, 0.015, 0.03, (xm, y0 - 0.025, 1.02), 'ferro_scuro', asse='Y'))
    q.append(C.box_da('leva' + suff, (xm - 0.016, y0 - 0.05, 0.88), (xm + 0.016, y0 - 0.03, 1.04), 'ferro_scuro', smussa=0.008, seg=2))
    q.append(C._oggetto('occhiello' + suff, C._toro(0.02, 0.006, 10, 6), 'ferro_medio', (xm, y0 - 0.03, 0.825), (0, math.radians(90), math.radians(90)), 0, 1))
    q.append(C.box_da('occhiello_base' + suff, (xm - 0.02, y0 - 0.012, 0.81), (xm + 0.02, y0, 0.84), 'ferro_medio', smussa=0.004, seg=1))
    # metà mobili delle cerniere
    for z in CERN:
        q.append(C.cil(f'cern_m{z}' + suff, 0.011, 0.05, (PA[0], PA[1], z + 0.025), 'ferro_scuro'))
    anta = C.unisci('B2_Anta' + suff, q, (PA[0], PA[1], 0))
    C.figlio(anta, corpo)
    return corpo, anta


def _base(parti):
    """Centro della faccia di sotto dei pezzi (in XY il centro dell'ingombro, in Z il punto più basso)."""
    bpy.context.view_layer.update()
    pts = C._punti(parti)
    return ((min(p.x for p in pts) + max(p.x for p in pts)) / 2, (min(p.y for p in pts) + max(p.y for p in pts)) / 2, min(p.z for p in pts))


def _roba(corpo):
    """Indumenti, lenzuolo e asciugamani dentro l'armadietto: oggetti a parte, figli dell'armadietto."""
    roba = []

    def pezzo(nome, parti, perno=None):
        ob = C.unisci(nome, parti, perno or _base(parti))
        C.figlio(ob, corpo)
        roba.append(ob)
        return ob
    # sul ripiano alto: indumenti piegati
    for k, (m, h) in enumerate((('stoffa_blu', 0.05), ('stoffa_grigia', 0.045), ('stoffa_blu', 0.04))):
        zc = 1.432 + 0.05 * k + h / 2
        pezzo(f'B2_Vestito_{k + 1}', [C.box(f'piegato{k}', (0.30 - 0.02 * k, 0.24, h), (0.02 * (k % 2), 0.02, zc), m, smussa=0.018, seg=3, rot=(0, 0, math.radians(4 - 5 * k)))])
    # sul ripiano basso: il lenzuolo piegato (la riga chiara è la piega) e sopra l'asciugamano arancio
    zl, hl = 0.312, 0.05
    rz = (0, 0, math.radians(-3))
    pezzo('B2_Lenzuolo', [C.box('lenzuolo', (0.33, 0.27, hl), (0.03, 0.04, zl + hl / 2), 'lenzuolo', smussa=0.016, seg=3, rot=rz),
                          C.box('lenzuolo_piega', (0.336, 0.262, 0.008), (0.03, 0.04, zl + hl / 2), 'materasso', smussa=0.003, seg=1, rot=rz)])
    pezzo('B2_Asciugamano', [C.box('ripiegato', (0.25, 0.12, 0.06), (0.06, 0.05, zl + hl + 0.03), 'stoffa_arancio', smussa=0.02, seg=3)])
    # appeso al gancio sul fondo
    pezzo('B2_AsciugamanoAppeso', [C.box('asciugamano', (0.24, 0.03, 0.42), (0.0, 0.15, 0.93), 'lenzuolo', smussa=0.012, seg=3)], (0.0, 0.15, 1.14))
    return roba


def _mensola():
    p = []
    L, P, T = 0.80, 0.22, 0.025
    p.append(C.box_da('piano', (-L / 2, -P, -T), (L / 2, 0, 0), 'legno_chiaro', smussa=0.008, seg=2))
    p.append(C.box_da('bordino', (-L / 2, -P - 0.004, -T - 0.004), (L / 2, -P + 0.016, 0.012), 'legno_scuro', smussa=0.006, seg=1))
    for x in (-0.27, 0.27):
        # squadretta: piatto a muro, braccio sotto il piano e saetta
        p.append(C.box_da(f'piatto{x}', (x - 0.016, -0.008, -T - 0.19), (x + 0.016, 0, -T + 0.01), 'ferro_scuro', smussa=0.004, seg=1))
        p.append(C.box_da(f'braccio{x}', (x - 0.012, -P + 0.02, -T - 0.016), (x + 0.012, -0.004, -T), 'ferro_scuro', smussa=0.004, seg=1))
        p.append(_tubo(f'saetta{x}', [(x, -0.006, -T - 0.17), (x, -0.08, -T - 0.08), (x, -P + 0.04, -T - 0.012)], 0.008, 'ferro_scuro'))
        for z in (-T - 0.04, -T - 0.15):
            p.append(C.cil(f'vite{x}{z}', 0.009, 0.008, (x, -0.011, z), 'ferro_medio', asse='Y', seg=8))
    return C.unisci('B2_Mensola', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('B2 Armadietto della cella')
    corpo, anta = _armadietto()
    roba = _roba(corpo)
    lenzuolo, asciugamano = roba[3], roba[4]
    mensola = _mensola()

    cont = []
    if contorno:
        cont += C.plastico(-0.95, -1.0, 1.85, D / 2, muri=('N', 'W'), alto=2.3)
        # il secondo armadietto, accanto, per l'anteprima
        C.collezione('Anteprima (non si esporta)')
        c2, a2 = _armadietto('_2')
        c2.location.x = W + 0.01
        cont += [c2, a2]
        # sulla mensola: due libri e una tazza
        xm, zm = 1.32, 1.50
        cont.append(C.box('libro1', (0.035, 0.15, 0.21), (xm - 0.25, D / 2 - 0.1, zm + 0.105), 'cartella_rossa', smussa=0.006))
        cont.append(C.box('libro2', (0.03, 0.14, 0.19), (xm - 0.21, D / 2 - 0.1, zm + 0.095), 'cartella_azzurra', smussa=0.006, rot=(0, math.radians(-12), 0)))
        cont.append(C.cil('tazza', 0.04, 0.09, (xm + 0.15, D / 2 - 0.11, zm + 0.045), 'plastica_arancio', smussa=0.006, seg=16))
        cont.append(C._oggetto('manico', C._toro(0.025, 0.007, 12, 6), 'plastica_arancio', (xm + 0.195, D / 2 - 0.11, zm + 0.05), (math.radians(90), 0, 0), 0, 1))

    def posa():
        mensola.location = (1.32, D / 2, 1.50)
        anta.rotation_euler.z = math.radians(-100)

    def aperto():
        posa()
        # il lenzuolo tolto e posato per terra davanti all'armadietto, con l'asciugamano sopra
        bpy.context.view_layer.update()
        lenzuolo.matrix_world = Matrix.Translation((0.12, -0.62, 0.0)) @ Matrix.Rotation(math.radians(18), 4, 'Z')
        asciugamano.matrix_world = Matrix.Translation((0.16, -0.6, 0.05)) @ Matrix.Rotation(math.radians(-20), 4, 'Z')

    return {
        'nome': NOME, 'radici': [corpo, mensola], 'contorno': cont, 'pezzi': {'anta': anta, **{o.name: o for o in roba}},
        'viste': [dict(nome='', azimut=30, quota=18, lente=50, posa=posa, inquadra=[corpo, anta, mensola] + cont, margine=0.94, lato=(1200, 1100)),
                  dict(nome='aperto', azimut=30, quota=18, lente=50, posa=aperto, inquadra=[corpo, anta, mensola] + cont, margine=0.94, lato=(1200, 1100))],
    }
