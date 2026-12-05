# F10 · Postazione degli uffici amministrativi (primo piano, Ala D): scrivania, computer, sedia girevole e
# cassettiera su ruote. Dalla pianta: scrivanie da 1,60 × 0,80 m, nove postazioni uguali.
# Il computer è acceso (finestre sullo schermo) e ha un foglietto giallo con la password attaccato alla cornice;
# nel cassetto in alto della cassettiera, lasciato aperto, c'è un badge di riserva.
#
# Oggetti per il gioco:
#   F10_Scrivania       origine a terra al centro dell'ingombro; chi lavora siede sul lato -Y
#   F10_PC              origine sul piano della scrivania (z = 0,75 dal pavimento), sotto il monitor; schermo verso -Y
#   F10_Sedia           base a cinque razze: origine a terra al centro
#   F10_Seduta          figlia della base: perno in cima alla colonna; gira su Z (seduta verso -Y)
#   F10_Cassettiera     origine a terra al centro dell'ingombro, davanti verso -Y; va sotto la scrivania
#   F10_Cassetto_1…3    figli della cassettiera (1 = in alto), origine al centro del frontale chiuso;
#                       si aprono traslando verso -Y da 0 a 0,40 m
import math
import bpy
import comune as C

NOME = 'F10-postazione-ufficio'
DL, DP, DH = 1.6, 0.8, 0.75          # scrivania
KW, KD, KH = 0.42, 0.55, 0.6         # cassettiera
CASSETTI = [(0.44, 0.56), (0.27, 0.43), (0.06, 0.26)]   # quote dei frontali, dall'alto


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


# ---------------------------------------------------------------- scrivania
def _scrivania():
    p = []
    a, b = DL / 2, DP / 2
    # due fianchi a telaio, trave e pannello di cortesia sul retro
    for s in (-1, 1):
        x = s * (a - 0.04)
        for sy in (-1, 1):
            p.append(C.box_da(f'gamba{s}{sy}', (x - 0.025, sy * (b - 0.06) - 0.025, 0.02), (x + 0.025, sy * (b - 0.06) + 0.025, DH - 0.03), 'ferro_medio', smussa=0.008))
        p.append(C.box_da(f'piede{s}', (x - 0.03, -b + 0.02, 0), (x + 0.03, b - 0.02, 0.03), 'ferro_medio', smussa=0.008))
        p.append(C.box_da(f'traverso{s}', (x - 0.025, -b + 0.06, DH - 0.07), (x + 0.025, b - 0.06, DH - 0.03), 'ferro_medio', smussa=0.008))
    p.append(C.box_da('pannello', (-a + 0.07, b - 0.08, 0.3), (a - 0.07, b - 0.06, DH - 0.03), 'plastica_grigia', smussa=0.006))
    # il piano finisce 3 mm sopra il fondo del bordo (le due facce di sotto sullo stesso piano si contenderebbero i pixel)
    p.append(C.box_da('piano', (-a, -b, DH - 0.027), (a, b, DH), 'plastica_bianca', smussa=0.01))
    p.append(C.box_da('bordo', (-a - 0.003, -b - 0.003, DH - 0.03), (a + 0.003, b + 0.003, DH - 0.012), 'plastica_grigia', smussa=0.004))
    p.append(C.cil('passacavi', 0.03, 0.004, (0.45, b - 0.12, DH + 0.001), 'plastica_nera', seg=12))
    # sul piano: pila di pratiche, tazza, portapenne, piantina grassa
    p.append(C.box('pratiche', (0.24, 0.32, 0.06), (-0.55, 0.08, DH + 0.03), 'carta', smussa=0.006, seg=1, rot=(0, 0, math.radians(-5))))
    p.append(C.box('cartella', (0.25, 0.33, 0.008), (-0.55, 0.08, DH + 0.064), 'cartella_azzurra', smussa=0.003, seg=1, rot=(0, 0, math.radians(3))))
    p.append(C.cil('tazza', 0.04, 0.09, (0.62, -0.18, DH + 0.045), 'plastica_gialla', smussa=0.008, seg=12))
    p.append(C.toro('tazza_manico', 0.025, 0.008, (0.665, -0.18, DH + 0.05), 'plastica_gialla', rot=(math.pi / 2, 0, 0), seg=12))
    p.append(C.cil('portapenne', 0.035, 0.1, (-0.3, 0.25, DH + 0.05), 'plastica_nera', seg=10))
    for k, mat in enumerate(('plastica_rossa', 'plastica_blu')):
        pen = C.cil(f'penna{k}', 0.006, 0.14, (-0.3 + (k - 0.5) * 0.015, 0.25, DH + 0.12), mat, seg=6)
        pen.rotation_euler = (0, math.radians((k - 0.5) * 16), 0)
        p.append(pen)
    p.append(C.tornio('vasetto', [(0.035, 0.0), (0.045, 0.08)], (0.65, 0.25, DH), 'arancio', seg=10))
    p.append(C.sfera('cactus', 0.035, (0.65, 0.25, DH + 0.11), 'plastica_verde', seg=8, scala=(1, 1, 1.5)))
    return C.unisci('F10_Scrivania', p, (0, 0, 0))


# ---------------------------------------------------------------- computer
def _pc():
    p = []
    p.append(C.box('base', (0.24, 0.18, 0.014), (0, 0.1, 0.007), 'plastica_nera', smussa=0.006))
    p.append(C.box('collo', (0.06, 0.03, 0.2), (0, 0.13, 0.11), 'plastica_nera', smussa=0.01))
    zs = 0.33
    p.append(C.box('cornice', (0.56, 0.04, 0.36), (0, 0.1, zs), 'plastica_nera', smussa=0.012, seg=3))
    ys = 0.1 - 0.021
    p.append(C.box('vetro', (0.51, 0.006, 0.31), (0, ys, zs + 0.005), 'schermo_acceso', smussa=0))
    # Il desktop a strati: ogni lastrina ha la faccia L davanti allo strato sotto e il retro appoggiato a quello, ed è un
    # millimetro più dentro dei suoi bordi (due facce verso chi guarda a meno di un paio di millimetri, o due fianchi
    # sullo stesso piano, si contendono i pixel: z-fighting). L = 2,4 mm: 2 mm dopo la scala, puliti fino a 20 m.
    L = 0.0024
    yv = ys - 0.003                  # faccia del vetro

    def strato(nome, w, h, x, z, k, mat):
        p.append(C.box(nome, (w, L, h), (x, yv - (k - 0.5) * L, z), mat, smussa=0))

    # finestre aperte sul desktop (la seconda sopra la prima)
    for k, (x, z, w, h, mat) in enumerate(((-0.08, 0.03, 0.28, 0.2, 'carta'), (0.1, -0.04, 0.24, 0.16, 'plastica_bianca'))):
        strato(f'finestra{k}', w, h, x, zs + z, 1 + 2 * k, mat)
        strato(f'barra{k}', w - 0.002, 0.025, x, zs + z + h / 2 - 0.0135, 2 + 2 * k, 'plastica_blu')
        for j in range(3):
            strato(f'testo{k}{j}', w * 0.7, 0.01, x - w * 0.1, zs + z + h / 2 - 0.06 - j * 0.03, 2 + 2 * k, 'stoffa_grigia')
    strato('barra_basso', 0.508, 0.02, 0, zs - 0.139, 1, 'blu_agenti')
    # foglietto giallo con la password sulla cornice, davanti alla barra in basso
    yc = 0.1 - 0.02                  # faccia della cornice
    p.append(C.box('postit', (0.07, yc - (yv - 2 * L), 0.07), (0.24, (yc + yv - 2 * L) / 2, zs - 0.16), 'plastica_gialla', smussa=0, rot=(0, math.radians(8), 0)))
    for j in range(2):
        p.append(C.box(f'postit_riga{j}', (0.045, L, 0.007), (0.24, yv - 2.5 * L, zs - 0.15 - j * 0.02), 'inchiostro', smussa=0, rot=(0, math.radians(8), 0)))
    # tastiera e mouse
    p.append(C.box('tastiera', (0.44, 0.15, 0.02), (0, -0.2, 0.01), 'plastica_nera', smussa=0.006))
    p.append(C.box('tasti', (0.4, 0.11, 0.006), (0, -0.2, 0.022), 'plastica_grigia', smussa=0.002, seg=1))
    p.append(C.sfera('mouse', 0.03, (0.3, -0.2, 0.012), 'plastica_nera', seg=10, scala=(0.7, 1.1, 0.5)))
    p.append(C.box('tappetino', (0.2, 0.18, 0.004), (0.3, -0.2, 0.002), 'blu_agenti', smussa=0.002, seg=1))
    # case piccolo accanto al monitor
    p.append(C.box_da('case', (-0.48, -0.05, 0), (-0.32, 0.3, 0.36), 'plastica_grigia', smussa=0.012))
    p.append(C.box_da('case_frontale', (-0.475, -0.056, 0.02), (-0.325, -0.05, 0.34), 'plastica_nera', smussa=0.004, seg=1))
    p.append(C.cil('case_accensione', 0.014, 0.008, (-0.4, -0.06, 0.3), 'plastica_grigia', asse='Y', seg=10))
    p.append(C.sfera('case_led', 0.006, (-0.36, -0.058, 0.3), 'led_verde', seg=8))
    p.append(C.box_da('case_lettore', (-0.46, -0.058, 0.24), (-0.34, -0.054, 0.26), 'plastica_grigia', smussa=0.002, seg=1))
    return C.unisci('F10_PC', p, (0, 0, 0))


# ---------------------------------------------------------------- sedia girevole
ZP = 0.4                             # cima della colonna


def _sedia():
    p = []
    for k in range(5):
        ang = math.radians(90 + 72 * k)
        c, s = math.cos(ang), math.sin(ang)
        p.append(C.box(f'razza{k}', (0.3, 0.045, 0.035), (0.15 * c, 0.15 * s, 0.075), 'plastica_nera', smussa=0.012, rot=(0, 0, ang)))
        p.append(C.box(f'forcella{k}', (0.04, 0.04, 0.03), (0.29 * c, 0.29 * s, 0.065), 'plastica_nera', smussa=0.008, rot=(0, 0, ang)))
        p.append(C.cil(f'rotella{k}', 0.03, 0.03, (0.29 * c, 0.29 * s, 0.03), 'gomma_nera', asse='X', smussa=0.008, seg=8))
        p[-1].rotation_euler = (0, math.pi / 2, ang)
    p.append(C.cil('mozzo', 0.05, 0.06, (0, 0, 0.085), 'plastica_nera', smussa=0.01, seg=12))
    p.append(C.cil('soffietto', 0.032, 0.16, (0, 0, 0.19), 'plastica_nera', seg=10))
    p.append(C.cil('colonna', 0.022, ZP - 0.27, (0, 0, 0.27 + (ZP - 0.27) / 2), 'ferro_medio', seg=10))
    base = C.unisci('F10_Sedia', p, (0, 0, 0))

    q = []
    q.append(C.box('meccanismo', (0.2, 0.2, 0.05), (0, 0, ZP + 0.02), 'plastica_nera', smussa=0.01))
    q.append(C.box('leva', (0.14, 0.015, 0.015), (0.15, -0.05, ZP + 0.02), 'plastica_nera', smussa=0.005, seg=1))
    q.append(C.box('sedile', (0.48, 0.47, 0.08), (0, -0.01, ZP + 0.085), 'stoffa_blu', smussa=0.035, seg=3))
    q.append(C.box('staffa', (0.06, 0.03, 0.3), (0, 0.24, ZP + 0.17), 'plastica_nera', smussa=0.01, rot=(math.radians(-8), 0, 0)))
    q.append(C.box('schienale', (0.44, 0.08, 0.48), (0, 0.27, ZP + 0.48), 'stoffa_blu', smussa=0.035, seg=3, rot=(math.radians(-8), 0, 0)))
    for s in (-1, 1):
        x = s * 0.26
        q.append(C.box(f'bracciolo_ritto{s}', (0.03, 0.04, 0.2), (x, 0.02, ZP + 0.16), 'plastica_nera', smussa=0.01))
        q.append(C.box(f'bracciolo_appoggio{s}', (0.06, 0.26, 0.035), (x, -0.01, ZP + 0.27), 'plastica_nera', smussa=0.015))
        q.append(C.box(f'bracciolo_attacco{s}', (0.07, 0.04, 0.025), (x - s * 0.03, 0.02, ZP + 0.06), 'plastica_nera', smussa=0.008, seg=1))
    seduta = C.unisci('F10_Seduta', q, (0, 0, ZP))
    C.figlio(seduta, base)
    return base, seduta


# ---------------------------------------------------------------- cassettiera su ruote
def _cassettiera():
    p = []
    a, y0, y1 = KW / 2, -KD / 2, KD / 2
    t = 0.018
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'ruota{sx}{sy}', 0.022, 0.02, (sx * (a - 0.05), sy * (KD / 2 - 0.06), 0.022), 'gomma_nera', asse='X', seg=10))
            p.append(C.box(f'forcella{sx}{sy}', (0.03, 0.03, 0.025), (sx * (a - 0.05), sy * (KD / 2 - 0.06), 0.05), 'plastica_nera', smussa=0.006, seg=1))
    for nome, q0, q1 in (('fianco_sx', (-a, y0, 0.05), (-a + t, y1, KH)), ('fianco_dx', (a - t, y0, 0.05), (a, y1, KH)),
                         ('cielo', (-a, y0, KH - t), (a, y1, KH)), ('fondo', (-a, y0, 0.05), (a, y1, 0.05 + t)), ('retro', (-a, y1 - t, 0.05), (a, y1, KH))):
        p.append(C.box_da(nome, q0, q1, 'grigio_armadio', smussa=0.006))
    p.append(C.cil('serratura', 0.012, 0.012, (a - 0.05, y0 - 0.004, KH - 0.03), 'ottone', asse='Y', seg=10))
    mobile = C.unisci('F10_Cassettiera', p, (0, 0, 0))

    cassetti = []
    for i, (z0, z1) in enumerate(CASSETTI):
        q = []
        xi0, xi1 = -a + t + 0.006, a - t - 0.006
        yi1 = y1 - t - 0.02
        q.append(C.box_da('frontale', (-a + 0.003, y0 - 0.02, z0), (a - 0.003, y0, z1), 'grigio_armadio', smussa=0.006))
        q.append(C.box_da('maniglia', (-0.1, y0 - 0.04, z1 - 0.04), (0.1, y0 - 0.02, z1 - 0.022), 'ferro_scuro', smussa=0.006))
        q.append(C.box_da('fondo', (xi0, y0, z0 + 0.01), (xi1, yi1, z0 + 0.02), 'grigio_armadio', smussa=0.003))
        hs = min(z1 - z0 - 0.02, 0.15)
        for nome, q0, q1 in (('sponda_sx', (xi0, y0, z0 + 0.01), (xi0 + 0.01, yi1, z0 + hs)), ('sponda_dx', (xi1 - 0.01, y0, z0 + 0.01), (xi1, yi1, z0 + hs)),
                             ('sponda_retro', (xi0, yi1 - 0.01, z0 + 0.01), (xi1, yi1, z0 + hs))):
            q.append(C.box_da(nome, q0, q1, 'grigio_armadio', smussa=0.003))
        zf = z0 + 0.02
        if i == 0:
            # penne, cucitrice e un badge di riserva
            q.append(C.box('badge', (0.054, 0.085, 0.004), (0.06, -0.12, zf + 0.002), 'plastica_gialla', smussa=0.003, seg=1, rot=(0, 0, math.radians(12))))
            q.append(C.box('badge_foto', (0.03, 0.03, 0.002), (0.064, -0.1, zf + 0.005), 'cartella_azzurra', smussa=0, rot=(0, 0, math.radians(12))))
            q.append(C.box('cordino', (0.02, 0.18, 0.004), (0.0, -0.02, zf + 0.002), 'plastica_rossa', smussa=0, rot=(0, 0, math.radians(-25))))
            q.append(C.box('cucitrice', (0.05, 0.15, 0.04), (-0.09, 0.05, zf + 0.02), 'plastica_nera', smussa=0.01))
            for k, mat in enumerate(('plastica_blu', 'plastica_rossa')):
                q.append(C.cil(f'penna{k}', 0.006, 0.14, (-0.02 + k * 0.03, 0.1, zf + 0.006), mat, asse='Y', seg=6))
        elif i == 1:
            q.append(C.box_da('fogli', (xi0 + 0.03, y0 + 0.04, zf), (xi1 - 0.03, yi1 - 0.04, zf + 0.05), 'carta', smussa=0.003, seg=1))
        else:
            for k in range(5):
                y = y0 + 0.08 + k * 0.08
                q.append(C.box_da(f'cartella{k}', (xi0 + 0.015, y - 0.004, zf), (xi1 - 0.015, y + 0.004, zf + 0.16), ['cartella_gialla', 'cartella_azzurra', 'cartella_rossa'][k % 3], smussa=0.002, seg=1))
        c = C.unisci(f'F10_Cassetto_{i + 1}', q, (0, y0 - 0.01, (z0 + z1) / 2))
        C.figlio(c, mobile)
        cassetti.append(c)
    return mobile, cassetti


def costruisci(contorno=True):
    C.collezione('F10 Postazione ufficio')
    scrivania = _scrivania()
    pc = _pc()
    sedia, seduta = _sedia()
    cassettiera, cassetti = _cassettiera()

    cont = []
    if contorno:
        cont = C.plastico(-1.3, -1.6, 1.3, 0.5, muri=('N', 'W'), alto=2.0)

    def posa():
        scrivania.location = (0, 0.05, 0)
        pc.location = (-0.1, 0.12, DH)
        cassettiera.location = (0.48, -0.06, 0)
        cassetti[0].location.y = -KD / 2 - 0.01 - 0.32       # aperto di 32 cm
        sedia.location = (-0.3, -0.72, 0)
        seduta.rotation_euler.z = math.radians(25)

    radici = [scrivania, pc, sedia, cassettiera]
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont, 'pezzi': {'seduta': seduta, **{f'cassetto_{i + 1}': c for i, c in enumerate(cassetti)}},
        'viste': [dict(nome='', azimut=30, quota=24, lente=50, posa=posa, inquadra=radici + cont, margine=0.95, lato=(1100, 1050))],
    }
