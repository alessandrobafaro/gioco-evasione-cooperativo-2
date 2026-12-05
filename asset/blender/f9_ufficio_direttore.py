# F9 · Ufficio del direttore (primo piano, Ala D): scrivania, tavolo riunioni, divano, cassaforte, più la sedia
# da riunione (una, da ripetere attorno al tavolo e davanti alla scrivania).
# Dalla pianta: scrivania 2,40 × 1,00 m, tavolo riunioni 2,20 × 1,00 m con quattro sedie, divano 2,20 × 0,70 m
# (qui 2,20 × 0,85), cassaforte 0,70 × 0,70 m (qui alta 1,00 m). È l'unica stanza arredata per ricevere: legno
# scuro, pelle, ottone. Sulla scrivania: computer (sullo schermo un ordine da firmare), lampada da banchiere,
# carta intestata, tampone e timbro. In cassaforte: cartelle riservate, una cassetta e la chiave generale.
#
# Oggetti per il gioco (origine a terra al centro dell'ingombro, davanti verso -Y, salvo dove detto):
#   F9_Scrivania        il lato del direttore (cassettiere, spazio per le gambe) verso -Y, i visitatori verso +Y
#   F9_Timbro           figlio della scrivania, da raccogliere: origine al centro
#   F9_Cassetto_1…6     figli della scrivania, i cassetti delle due cassettiere (1…3 a sinistra, 4…6 a destra, dall'alto):
#                       origine al centro del frontale chiuso (y = -0,488); scorrono verso -Y da 0 a 0,45 m. Dentro: carta
#                       intestata e l'astuccio della stilografica; rubrica e occhiali; cartelline; cartelle sospese
#   F9_TavoloRiunioni   il tavolo
#   F9_Sedia            sedia da riunione (seduta verso -Y)
#   F9_Divano           divano Chesterfield in pelle
#   F9_Cassaforte       la cassaforte
#   F9_Sportello        figlio della cassaforte, perno sull'asse delle cerniere (spigolo sinistro); si apre su Z da 0 a -110°
#   F9_Manopola         figlia dello sportello, la manopola della combinazione: origine al centro, ruota su Y
#   F9_ChiaveGenerale   figlia della cassaforte, appoggiata sul cuscinetto dentro: origine al centro (da raccogliere)
import math
import bpy
import comune as C

NOME = 'F9-ufficio-direttore'
DL, DP, DH = 2.4, 1.0, 0.76           # scrivania
TL, TP = 2.2, 1.0                     # tavolo riunioni
SW, SD, SH = 0.7, 0.65, 1.0           # cassaforte
PERNO = (-SW / 2 + 0.01, -SD / 2 - 0.075)

C.colori({
    'f9_velluto': ('#8E2F3A', 0.95, 0),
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


DAVANTI = (math.pi / 2, 0, 0)
DIETRO = (math.pi / 2, 0, math.pi)
CASSETTI = ((0.54, DH - 0.07), (0.35, 0.52), (0.08, 0.33))    # frontali dei cassetti di una cassettiera, dall'alto


def buca_viva(ob, nome, dim, loc):
    """Foro passante dopo lo smusso: gli orli restano vivi (dentro i vani non si vedono) e costano poco."""
    t = C.buca(ob, nome, dim, loc)
    ob.modifiers.move(0, len(ob.modifiers) - 1)
    return t


def _cassa(q, x0, x1, y0, y1, z0, z1, mat='legno_scuro', t=0.012):
    """Scatola aperta in alto di un cassetto, dietro il frontale: fondo, due sponde e il retro."""
    q.append(C.box_da('fondo', (x0, y0, z0), (x1, y1, z0 + t), mat, smussa=0, seg=1))
    q.append(C.box_da('sponda_sx', (x0, y0, z0), (x0 + t, y1, z1), mat, smussa=0, seg=1))
    q.append(C.box_da('sponda_dx', (x1 - t, y0, z0), (x1, y1, z1), mat, smussa=0, seg=1))
    q.append(C.box_da('sponda_retro', (x0, y1 - t, z0), (x1, y1, z1), mat, smussa=0, seg=1))


def _dentro(n, q, xm, y0, z):
    """Cosa c'è nel cassetto n (1…3 a sinistra dall'alto, 4…6 a destra): y0 è il retro del frontale, z il fondo."""
    if n in (1, 4):
        # a sinistra la carta intestata e l'astuccio della stilografica; a destra la rubrica e gli occhiali
        if n == 1:
            q.append(C.box_da('carta', (xm - 0.15, y0 + 0.06, z), (xm + 0.07, y0 + 0.36, z + 0.03), 'carta', smussa=0.004, seg=1))
            q.append(C.box_da('carta_intestazione', (xm - 0.1, y0 + 0.3, z + 0.03), (xm + 0.02, y0 + 0.33, z + 0.032), 'cartella_azzurra', smussa=0, seg=1))
            q.append(C.box_da('astuccio', (xm + 0.1, y0 + 0.08, z), (xm + 0.16, y0 + 0.28, z + 0.035), 'similpelle', smussa=0.012, seg=1))
        else:
            q.append(C.box_da('rubrica', (xm - 0.14, y0 + 0.08, z), (xm + 0.02, y0 + 0.3, z + 0.03), 'cartella_rossa', smussa=0.006, seg=1))
            q.append(C.box_da('occhiali', (xm + 0.05, y0 + 0.12, z), (xm + 0.17, y0 + 0.18, z + 0.03), 'plastica_nera', smussa=0.012, seg=1))
    elif n in (2, 5):
        # cartelline una sull'altra
        for i, mat in enumerate(('cartella_rossa', 'cartella_gialla') if n == 2 else ('cartella_azzurra', 'cartella_rossa')):
            q.append(C.box_da(f'cartellina{i}', (xm - 0.15 + i * 0.012, y0 + 0.07, z + i * 0.02), (xm + 0.15 + i * 0.012, y0 + 0.44, z + i * 0.02 + 0.018),
                              mat, smussa=0.003, seg=1))
    else:
        # cartelle sospese, in piedi di traverso
        for i, mat in enumerate(('cartella_gialla', 'cartella_rossa', 'stoffa_verde', 'cartella_azzurra')):
            yc = y0 + 0.08 + i * 0.1
            q.append(C.box_da(f'sospesa{i}', (xm - 0.17, yc, z), (xm + 0.17, yc + 0.012, z + 0.19), mat, smussa=0.003, seg=1))


# ---------------------------------------------------------------- scrivania
def _scrivania():
    p = []
    a, y0, y1 = DL / 2, -DP / 2, DP / 2
    # due cassettiere con tre cassetti (fori passanti chiusi dietro dal fondo; i cassetti sono oggetti a parte),
    # pannello verso i visitatori, zoccoli
    cassetti = []
    for s in (-1, 1):
        x0, x1 = sorted((s * (a - 0.04), s * (a - 0.52)))
        xm = (x0 + x1) / 2
        p.append(C.box_da(f'zoccolo{s}', (x0 + 0.02, y0 + 0.06, 0), (x1 - 0.02, y1 - 0.04, 0.06), 'legno_scuro', smussa=0.008))
        cassettiera = C.box_da(f'cassettiera{s}', (x0, y0 + 0.03, 0.06), (x1, y1 - 0.02, DH - 0.05), 'legno_scuro', smussa=0.012)
        for k, (z0, z1) in enumerate(CASSETTI):
            buca_viva(cassettiera, f'vano{s}{k}', (x1 - x0 - 0.06, 1.2, z1 - z0 - 0.02), (xm, 0, (z0 + z1) / 2))
        p.append(cassettiera)
        p.append(C.box_da(f'fondo_cassettiera{s}', (x0 + 0.03, y1 - 0.06, 0.08), (x1 - 0.03, y1 - 0.035, DH - 0.07), 'legno_scuro', smussa=0, seg=1))
        for k, (z0, z1) in enumerate(CASSETTI):
            n = len(cassetti) + 1
            q = [C.box_da('frontale', (x0 + 0.015, y0 + 0.012, z0), (x1 - 0.015, y0 + 0.03, z1), 'legno_scuro', smussa=0.008),
                 C.sfera('pomolo', 0.02, (xm, y0 + 0.005, (z0 + z1) / 2), 'ottone', seg=8, scala=(1, 0.8, 1))]
            _cassa(q, x0 + 0.035, x1 - 0.035, y0 + 0.03, y0 + 0.58, z0 + 0.012, z1 - 0.03)
            _dentro(n, q, xm, y0 + 0.03, z0 + 0.024)
            cassetti.append(C.unisci(f'F9_Cassetto_{n}', q, (xm, y0 + 0.012, (z0 + z1) / 2)))
    p.append(C.box_da('pannello', (-a + 0.52, y1 - 0.08, 0.2), (a - 0.52, y1 - 0.04, DH - 0.05), 'legno_scuro', smussa=0.01))
    p.append(C.box_da('piano', (-a, y0, DH - 0.05), (a, y1, DH), 'legno_scuro', smussa=0.015, seg=3))
    p.append(C.box_da('pelle', (-0.75, y0 + 0.08, DH), (0.75, y1 - 0.18, DH + 0.006), 'stoffa_verde', smussa=0.003))
    # computer: schermo con un ordine da firmare, tastiera e mouse
    xc, yc = 0.35, 0.22
    p.append(C.box('pc_base', (0.24, 0.18, 0.016), (xc, yc, DH + 0.014), 'plastica_nera', smussa=0.006))
    p.append(C.box('pc_collo', (0.06, 0.035, 0.2), (xc, yc + 0.03, DH + 0.11), 'plastica_nera', smussa=0.01))
    zs = DH + 0.36
    p.append(C.box('pc_schermo', (0.62, 0.045, 0.4), (xc, yc, zs), 'plastica_nera', smussa=0.012, seg=3))
    ys = yc - 0.024
    p.append(C.box('pc_vetro', (0.57, 0.006, 0.35), (xc, ys, zs + 0.005), 'schermo_acceso', smussa=0))
    p.append(C.box('pc_foglio', (0.26, 0.004, 0.32), (xc - 0.06, ys - 0.004, zs + 0.005), 'carta', smussa=0))
    for k in range(5):
        p.append(C.box(f'pc_riga{k}', (0.18 if k else 0.12, 0.004, 0.008), (xc - 0.06, ys - 0.006, zs + 0.11 - k * 0.042), 'stoffa_grigia' if k else 'inchiostro', smussa=0))
    p.append(C.box('pc_firma', (0.08, 0.004, 0.02), (xc - 0.01, ys - 0.006, zs - 0.12), 'plastica_blu', smussa=0))
    p.append(C.box('pc_tasto', (0.13, 0.004, 0.05), (xc + 0.19, ys - 0.004, zs - 0.11), 'plastica_verde', smussa=0))
    p.append(C.box('tastiera', (0.44, 0.15, 0.02), (xc - 0.05, -0.2, DH + 0.016), 'plastica_nera', smussa=0.006))
    p.append(C.box('tasti', (0.4, 0.11, 0.006), (xc - 0.05, -0.2, DH + 0.028), 'plastica_grigia', smussa=0.002, seg=1))
    p.append(C.sfera('mouse', 0.03, (xc + 0.27, -0.2, DH + 0.012), 'plastica_nera', seg=10, scala=(0.7, 1.1, 0.5)))
    # lampada da banchiere
    xl, yl = -0.85, 0.3
    p.append(C.cil('lampada_base', 0.08, 0.03, (xl, yl, DH + 0.015), 'ottone', smussa=0.01, seg=14))
    p.append(C.cil('lampada_stelo', 0.012, 0.3, (xl, yl, DH + 0.18), 'ottone', seg=8))
    p.append(C.box('lampada_paralume', (0.3, 0.13, 0.08), (xl, yl - 0.05, DH + 0.36), 'plastica_verde', smussa=0.04, seg=3, rot=(math.radians(-12), 0, 0)))
    # carta intestata, tampone dell'inchiostro, portapenne e targa verso i visitatori
    p.append(C.box('carta_intestata', (0.22, 0.3, 0.03), (-0.35, -0.1, DH + 0.021), 'carta', smussa=0.004, seg=1, rot=(0, 0, math.radians(-6))))
    p.append(C.box('intestazione', (0.12, 0.03, 0.002), (-0.35 - 0.0, 0.02, DH + 0.037), 'cartella_azzurra', smussa=0, rot=(0, 0, math.radians(-6))))
    p.append(C.box('tampone', (0.14, 0.1, 0.022), (-0.08, -0.32, DH + 0.017), 'plastica_nera', smussa=0.006))
    p.append(C.box('tampone_spugna', (0.11, 0.07, 0.004), (-0.08, -0.32, DH + 0.029), 'cartella_azzurra', smussa=0.001, seg=1))
    p.append(C.cil('portapenne', 0.035, 0.1, (-0.65, -0.3, DH + 0.05), 'legno_scuro', smussa=0.008, seg=10))
    p.append(C.cil('stilografica', 0.007, 0.15, (-0.65, -0.3, DH + 0.12), 'ottone', seg=8))
    p.append(C.box('targa', (0.34, 0.06, 0.07), (-0.2, y1 - 0.12, DH + 0.035), 'legno_scuro', smussa=0.01, rot=(math.radians(-15), 0, 0)))
    p.append(C.box('targa_ottone', (0.3, 0.004, 0.05), (-0.2, y1 - 0.09, DH + 0.04), 'ottone', smussa=0, rot=(math.radians(-15), 0, 0)))
    p.append(scritta('targa_scritta', 'DIRETTORE', 0.032, (-0.2, y1 - 0.087, DH + 0.042), (math.radians(90 + 15), 0, math.pi), 'inchiostro'))
    scrivania = C.unisci('F9_Scrivania', p, (0, 0, 0))
    for c in cassetti:
        C.figlio(c, scrivania)

    # timbro appoggiato vicino al tampone
    xt, yt = 0.08, -0.33
    q = [C.box('timbro_base', (0.075, 0.045, 0.025), (xt, yt, DH + 0.0125), 'legno_scuro', smussa=0.005),
         C.box('timbro_gomma', (0.07, 0.04, 0.006), (xt, yt, DH + 0.003), 'plastica_rossa', smussa=0.001, seg=1),
         C.cil('timbro_collo', 0.012, 0.04, (xt, yt, DH + 0.045), 'legno_scuro', seg=8),
         C.sfera('timbro_pomo', 0.025, (xt, yt, DH + 0.08), 'legno_scuro', seg=10)]
    timbro = C.unisci('F9_Timbro', q, (xt, yt, DH + 0.053))
    C.figlio(timbro, scrivania)
    return scrivania, timbro, cassetti


# ---------------------------------------------------------------- tavolo e sedia
def _tavolo():
    p = []
    a, b = TL / 2, TP / 2
    for s in (-1, 1):
        x = s * (a - 0.4)
        p.append(C.box_da(f'piede{s}', (x - 0.06, -b + 0.15, 0), (x + 0.06, b - 0.15, 0.05), 'legno_scuro', smussa=0.015))
        p.append(C.box_da(f'gamba{s}', (x - 0.05, -0.06, 0.05), (x + 0.05, 0.06, 0.72), 'legno_scuro', smussa=0.015))
        p.append(C.box_da(f'mensola{s}', (x - 0.04, -b + 0.2, 0.68), (x + 0.04, b - 0.2, 0.72), 'legno_scuro', smussa=0.01))
    p.append(C.box_da('trave', (-a + 0.4, -0.04, 0.55), (a - 0.4, 0.04, 0.63), 'legno_scuro', smussa=0.01))
    p.append(C.box_da('piano', (-a, -b, 0.72), (a, b, 0.76), 'legno_scuro', smussa=0.018, seg=3))
    # cartelline e una caraffa con i bicchieri
    p.append(C.box('cartella1', (0.24, 0.32, 0.012), (-0.6, -0.2, 0.766), 'cartella_rossa', smussa=0.003, seg=1, rot=(0, 0, math.radians(5))))
    p.append(C.box('cartella2', (0.24, 0.32, 0.012), (0.5, 0.22, 0.766), 'cartella_azzurra', smussa=0.003, seg=1, rot=(0, 0, math.radians(-8))))
    # caraffa e bicchieri 2 mm sopra il piano: a contatto, attraverso il vetro il legno del piano si contendeva i pixel
    # con il fondo
    p.append(C.tornio('caraffa', [(0.05, 0.0), (0.06, 0.08), (0.045, 0.2), (0.05, 0.24)], (0.0, 0.05, 0.762), 'vetro', seg=12))
    p.append(C.tornio('acqua', [(0.048, 0.005), (0.057, 0.08), (0.048, 0.15)], (0.0, 0.05, 0.762), 'acqua', seg=12))
    for k, (x, y) in enumerate(((0.16, -0.05), (-0.15, 0.13))):
        p.append(C.tornio(f'bicchiere{k}', [(0.03, 0.0), (0.036, 0.1)], (x, y, 0.762), 'vetro', seg=10))
    return C.unisci('F9_TavoloRiunioni', p, (0, 0, 0))


def _sedia():
    p = []
    W, P = 0.5, 0.5
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (W / 2 - 0.04), sy * (P / 2 - 0.04)
            h = 0.88 if sy > 0 else 0.44
            p.append(C.box_da(f'gamba{sx}{sy}', (x - 0.022, y - 0.022, 0), (x + 0.022, y + 0.022, h), 'legno_scuro', smussa=0.008))
    p.append(C.box_da('telaio', (-W / 2 + 0.02, -P / 2 + 0.02, 0.36), (W / 2 - 0.02, P / 2 - 0.02, 0.42), 'legno_scuro', smussa=0.01))
    p.append(C.box_da('seduta', (-W / 2 + 0.01, -P / 2 + 0.0, 0.42), (W / 2 - 0.01, P / 2 - 0.03, 0.5), 'similpelle', smussa=0.03, seg=3))
    p.append(C.box_da('schienale', (-W / 2 + 0.03, P / 2 - 0.07, 0.55), (W / 2 - 0.03, P / 2 - 0.01, 0.86), 'similpelle', smussa=0.025, seg=3))
    for k in range(3):
        p.append(C.sfera(f'bottone{k}', 0.01, (-0.12 + k * 0.12, P / 2 - 0.072, 0.72), 'similpelle', seg=6))
    return C.unisci('F9_Sedia', p, (0, 0, 0))


# ---------------------------------------------------------------- divano Chesterfield
def _divano():
    p = []
    L, P = 2.2, 0.85
    mat = 'similpelle'
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'piede{sx}{sy}', 0.03, 0.07, (sx * (L / 2 - 0.1), sy * (P / 2 - 0.1), 0.035), 'legno_scuro', seg=8, r2=0.024))
    p.append(C.box_da('base', (-L / 2 + 0.05, -P / 2 + 0.03, 0.07), (L / 2 - 0.05, P / 2 - 0.03, 0.34), mat, smussa=0.04, seg=3))
    p.append(C.box_da('schienale', (-L / 2 + 0.05, P / 2 - 0.2, 0.3), (L / 2 - 0.05, P / 2, 0.76), mat, smussa=0.05, seg=3))
    p.append(C.cil('schienale_rotolo', 0.1, L - 0.1, (0, P / 2 - 0.1, 0.76), mat, asse='X', smussa=0.03, seg=14))
    for s in (-1, 1):
        x0, x1 = sorted((s * L / 2, s * (L / 2 - 0.2)))
        p.append(C.box_da(f'bracciolo{s}', (x0, -P / 2, 0.07), (x1, P / 2 - 0.02, 0.62), mat, smussa=0.05, seg=3))
        p.append(C.cil(f'bracciolo_rotolo{s}', 0.115, P - 0.02, ((x0 + x1) / 2 - s * 0.0, -0.01, 0.64), mat, asse='Y', smussa=0.03, seg=14))
        # borchie sul davanti del bracciolo
        for k in range(5):
            p.append(C.sfera(f'borchia{s}{k}', 0.008, ((x0 + x1) / 2 + (k - 2) * 0.035, -P / 2 - 0.002, 0.58), 'ottone', seg=6))
    w = (L - 0.4) / 3
    for k in range(3):
        x = -L / 2 + 0.2 + w * (k + 0.5)
        p.append(C.box(f'cuscino{k}', (w - 0.01, P - 0.26, 0.13), (x, -0.1, 0.4), mat, smussa=0.05, seg=3))
    # capitonné: due file di bottoni sullo schienale
    for r, z in enumerate((0.5, 0.66)):
        for k in range(9):
            x = -L / 2 + 0.3 + k * (L - 0.6) / 8 + (0.06 if r else 0)
            if x > L / 2 - 0.25:
                continue
            p.append(C.sfera(f'bottone{r}{k}', 0.014, (x, P / 2 - 0.205, z), 'coperta_bordo', seg=6))
    return C.unisci('F9_Divano', p, (0, 0, 0))


# ---------------------------------------------------------------- cassaforte
def _cassaforte():
    p = []
    a, y0, y1 = SW / 2, -SD / 2, SD / 2
    t = 0.07                               # pareti spesse
    p.append(C.box_da('zoccolo', (-a + 0.02, y0 + 0.02, 0), (a - 0.02, y1 - 0.02, 0.06), 'gomma_nera', smussa=0.01))
    for nome, q0, q1 in (('fianco_sx', (-a, y0, 0.06), (-a + t, y1, SH)), ('fianco_dx', (a - t, y0, 0.06), (a, y1, SH)),
                         ('cielo', (-a, y0, SH - t), (a, y1, SH)), ('fondo', (-a, y0, 0.06), (a, y1, 0.06 + t)),
                         ('retro', (-a, y1 - t, 0.06), (a, y1, SH))):
        p.append(C.box_da(nome, q0, q1, 'ferro_scuro', smussa=0.02, seg=3))
    # dentro: ripiano con le cartelle riservate, cassetta, cuscinetto per la chiave
    p.append(C.box_da('ripiano', (-a + t, y0 + 0.04, 0.53), (a - t, y1 - t, 0.55), 'ferro_medio', smussa=0.004))
    for k, mat in enumerate(('cartella_rossa', 'cartella_rossa', 'cartella_gialla')):
        p.append(C.box_da(f'cartella{k}', (-0.2, y0 + 0.1, 0.55 + k * 0.03), (0.2, y1 - 0.12, 0.55 + k * 0.03 + 0.026), mat, smussa=0.004, seg=1))
    p.append(C.box_da('riservato', (-0.1, y0 + 0.096, 0.6), (0.1, y0 + 0.1, 0.62), 'targhetta', smussa=0, seg=1))
    p.append(C.box_da('cassetta', (-0.2, y0 + 0.08, 0.06 + t), (0.08, y1 - t - 0.04, 0.27), 'ferro_medio', smussa=0.01))
    p.append(C.cil('cassetta_toppa', 0.012, 0.01, (-0.06, y0 + 0.075, 0.21), 'ottone', asse='Y', seg=10))
    p.append(C.box_da('cuscinetto', (0.1, y0 + 0.1, 0.06 + t), (a - t - 0.02, 0.1, 0.17), 'f9_velluto', smussa=0.02, seg=3))
    # metà fisse delle cerniere
    for z in (0.25, 0.85):
        p.append(C.cil(f'cerniera_fissa{z}', 0.026, 0.1, (PERNO[0], PERNO[1], z - 0.05), 'ferro_scuro', seg=12))
    cassaforte = C.unisci('F9_Cassaforte', p, (0, 0, 0))

    # chiave generale sul cuscinetto: grossa, d'ottone
    xk, yk, zk = 0.19, y0 + 0.2, 0.17 + 0.012
    r = [C.toro('occhio', 0.035, 0.011, (xk, yk - 0.06, zk), 'ottone', schiaccia=0.6, seg=16),
         C.cil('canna', 0.009, 0.15, (xk, yk + 0.04, zk), 'ottone', asse='Y', seg=10),
         C.box_da('mappa', (xk, yk + 0.08, zk - 0.006), (xk + 0.04, yk + 0.115, zk + 0.006), 'ottone', smussa=0.003),
         C.box_da('dente', (xk + 0.02, yk + 0.068, zk - 0.006), (xk + 0.04, yk + 0.08, zk + 0.006), 'ottone', smussa=0.003),
         C.cil('collare', 0.015, 0.012, (xk, yk - 0.02, zk), 'ottone', asse='Y', smussa=0.003, seg=10)]
    chiave = C.unisci('F9_ChiaveGenerale', r, (xk, yk + 0.02, zk))
    C.figlio(chiave, cassaforte)

    # sportello spesso con la maniglia a tre razze, la manopola e la toppa
    q = []
    ya, yb = y0 - 0.08, y0 + 0.0
    q.append(C.box_da('sportello', (-a + 0.012, ya, 0.07), (a - 0.012, yb, SH - 0.012), 'ferro_scuro', smussa=0.02, seg=3))
    q.append(C.box_da('cornice', (-a + 0.06, ya - 0.012, 0.12), (a - 0.06, ya, SH - 0.06), 'ferro_scuro', smussa=0.012, seg=2))
    q.append(C.box_da('filetto_alto', (-a + 0.08, ya - 0.014, SH - 0.09), (a - 0.08, ya - 0.01, SH - 0.08), 'ottone', smussa=0, seg=1))
    q.append(C.box_da('filetto_basso', (-a + 0.08, ya - 0.014, 0.15), (a - 0.08, ya - 0.01, 0.16), 'ottone', smussa=0, seg=1))
    xm, zm = 0.04, 0.7                    # manopola
    q.append(C.cil('ghiera', 0.085, 0.012, (xm, ya - 0.016, zm), 'ottone', asse='Y', smussa=0.004, seg=24))
    for k in range(12):
        ang = 2 * math.pi * k / 12
        q.append(C.box(f'tacca{k}', (0.006, 0.004, 0.018 if k % 3 else 0.026), (xm + 0.072 * math.sin(ang), ya - 0.024, zm + 0.072 * math.cos(ang)), 'inchiostro', smussa=0, rot=(0, ang, 0)))
    q.append(C.box('indice', (0.012, 0.006, 0.022), (xm, ya - 0.024, zm + 0.1), 'rosso_sicurezza', smussa=0, rot=(0, 0, 0)))
    xr, zr = 0.04, 0.4                    # maniglia a tre razze
    q.append(C.cil('mozzo', 0.035, 0.05, (xr, ya - 0.037, zr), 'ottone', asse='Y', smussa=0.008, seg=14))
    for k in range(3):
        ang = math.radians(90 + 120 * k)
        q.append(C.cil(f'razza{k}', 0.011, 0.12, (xr + 0.06 * math.cos(ang), ya - 0.05, zr + 0.06 * math.sin(ang)), 'ottone', asse='X', seg=8))
        q[-1].rotation_euler = (0, math.pi / 2 - ang, 0)      # la razza punta verso il pomo
        q.append(C.sfera(f'pomo{k}', 0.02, (xr + 0.125 * math.cos(ang), ya - 0.05, zr + 0.125 * math.sin(ang)), 'ottone', seg=10))
    q.append(C.box_da('piastra_toppa', (a - 0.15, ya - 0.016, 0.52), (a - 0.09, ya - 0.012, 0.6), 'ottone', smussa=0.006))
    q.append(C.cil('toppa', 0.008, 0.006, (a - 0.12, ya - 0.019, 0.57), 'inchiostro', asse='Y', seg=8))
    q.append(C.box('toppa_fessura', (0.006, 0.006, 0.018), (a - 0.12, ya - 0.019, 0.555), 'inchiostro', smussa=0))
    for z in (0.25, 0.85):
        q.append(C.cil(f'cerniera{z}', 0.026, 0.1, (PERNO[0], PERNO[1], z + 0.05), 'ferro_scuro', seg=12))
    sportello = C.unisci('F9_Sportello', q, (PERNO[0], PERNO[1], 0))

    # manopola della combinazione, con le tacche e la presa zigrinata
    m = [C.cil('disco', 0.06, 0.03, (xm, ya - 0.033, zm), 'ferro_medio', asse='Y', smussa=0.006, seg=24),
         C.cil('presa', 0.032, 0.03, (xm, ya - 0.06, zm), 'ferro_scuro', asse='Y', smussa=0.006, seg=12)]
    for k in range(10):
        ang = 2 * math.pi * k / 10
        m.append(C.box(f'numero{k}', (0.005, 0.004, 0.012), (xm + 0.05 * math.sin(ang), ya - 0.049, zm + 0.05 * math.cos(ang)), 'bianco_smalto', smussa=0, rot=(0, ang, 0)))
    manopola = C.unisci('F9_Manopola', m, (xm, ya - 0.033, zm))
    C.figlio(manopola, sportello)
    C.figlio(sportello, cassaforte)
    return cassaforte, sportello, manopola, chiave


def costruisci(contorno=True):
    C.collezione('F9 Ufficio del direttore')
    scrivania, timbro, cassetti = _scrivania()
    tavolo = _tavolo()
    sedia = _sedia()
    divano = _divano()
    cassaforte, sportello, manopola, chiave = _cassaforte()

    cont = []
    if contorno:
        cont = C.plastico(-3.3, -3.0, 3.1, 0.6, muri=('N', 'W'), alto=2.5)

    copie = []

    def stanza(aperta, cassetti_aperti=False):
        def f():
            # cassetti aperti: il primo a sinistra, il secondo e il terzo a destra
            for c, corsa in zip(cassetti, (0.3, 0, 0, 0, 0.22, 0.4)):
                c.location.y = -DP / 2 + 0.012 - (corsa if cassetti_aperti else 0)
            scrivania.location = (-1.35, -0.25, 0)
            divano.location = (-2.85, -2.0, 0)
            divano.rotation_euler.z = math.radians(90)
            tavolo.location = (1.2, -1.75, 0)
            sedia.location = (1.2 + 0.5, -1.75 - 0.72, 0)
            # le altre sedie sono copie della stessa mesh, solo per l'anteprima
            if not copie:
                C.collezione('Anteprima (non si esporta)')
                for k, (x, y, rz) in enumerate(((1.2 - 0.5, -1.75 - 0.72, 0), (1.2 + 0.5, -1.75 + 0.72, 180), (1.2 - 0.5, -1.75 + 0.72, 180))):
                    c = bpy.data.objects.new(f'sedia_copia{k}', sedia.data)
                    C._coll.objects.link(c)
                    c.location = (x, y, 0)
                    c.rotation_euler.z = math.radians(rz)
                    copie.append(c)
            cassaforte.location = (2.55, 0.2, 0)
            sportello.rotation_euler.z = math.radians(-80 if aperta else 0)
            manopola.rotation_euler.y = math.radians(40)
            for o in [tavolo, sedia] + copie:      # nel primo piano della cassaforte il tavolo starebbe davanti
                o.hide_render = aperta or cassetti_aperti
        return f

    radici = [scrivania, tavolo, sedia, divano, cassaforte]
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'pezzi': {'timbro': timbro, 'sportello': sportello, 'manopola': manopola, 'chiave_generale': chiave,
                  **{f'cassetto_{i + 1}': c for i, c in enumerate(cassetti)}},
        'viste': [dict(nome='', azimut=26, quota=24, lente=50, posa=stanza(False), inquadra=radici + [sportello] + cont, margine=0.95, lato=(1300, 1050)),
                  dict(nome='cassaforte-aperta', azimut=-15, quota=18, lente=50, posa=stanza(True), inquadra=[cassaforte, sportello, manopola], margine=0.8, lato=(1000, 1000)),
                  dict(nome='aperto', azimut=24, quota=26, lente=50, posa=stanza(False, cassetti_aperti=True), inquadra=[scrivania] + cassetti, margine=0.92, lato=(1200, 950))],
    }
