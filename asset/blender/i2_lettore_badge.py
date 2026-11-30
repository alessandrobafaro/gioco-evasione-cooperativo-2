# I2 · Piccoli oggetti a muro dei varchi: lettore di badge con tastierino, serratura elettrica dei cancelli, citofono.
# Sono un po' più grandi del vero (circa 1,3 volte), come i particolari dei cartoni: devono leggersi da lontano.
#
# Oggetti per il gioco (tre radici, ognuna esportata nell'origine; il muro è il piano y = 0, sporgono verso -Y):
#   I2_LettoreBadge       origine sul muro al centro della piastra. Va a 1,20 m da terra, accanto al varco.
#                         Le due spie (led_rosso, led_verde) sono materiali a parte: nel gioco si accende una o l'altra
#   I2_SerraturaElettrica scatola da montare sul montante del cancello: origine sul muro (o sul montante) al centro
#                         della scatola; lo scrocco esce dal fianco +X
#   I2_Scrocco            figlio della serratura, origine alla radice dello scrocco sul fianco: scorre lungo X,
#                         da 0 (chiuso, fuori di 4 cm) a -0,04 m (aperto, rientrato)
#   I2_Citofono           piastra antivandalo con griglia dell'altoparlante e pulsante di chiamata illuminato:
#                         origine sul muro al centro della piastra. Va a 1,40 m da terra
import math
import bpy
import comune as C

NOME = 'I2-lettore-badge'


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


def _lettore():
    p = []
    W, H, D = 0.10, 0.17, 0.035
    p.append(C.box_da('piastra', (-W / 2, -0.008, -H / 2), (W / 2, 0, H / 2), 'plastica_grigia', smussa=0.006))
    p.append(C.box_da('corpo', (-W / 2 + 0.006, -D, -H / 2 + 0.006), (W / 2 - 0.006, -0.006, H / 2 - 0.006), 'plastica_nera', smussa=0.014, seg=3))
    # zona di lettura con il simbolo "senza contatto": tessera e tre archi
    yf = -D
    p.append(C.box_da('zona', (-0.032, yf - 0.004, 0.012), (0.032, yf + 0.002, 0.07), 'plastica_grigia', smussa=0.006, seg=1))
    p.append(C.box('tessera', (0.022, 0.004, 0.03), (-0.012, yf - 0.006, 0.04), 'bianco_smalto', smussa=0.003, seg=1, rot=(0, math.radians(-15), 0)))
    for k, r in enumerate((0.01, 0.017, 0.024)):
        pts = [(0.004 + r * math.cos(a), yf - 0.006, 0.04 + r * math.sin(a)) for a in (math.radians(-45), 0, math.radians(45))]
        p.append(_tubo(f'onda{k}', pts, 0.0018, 'bianco_smalto', passi=2))
    # spie
    p.append(C.sfera('spia_rossa', 0.006, (-0.014, yf - 0.001, 0.074), 'led_rosso', seg=8))
    p.append(C.sfera('spia_verde', 0.006, (0.014, yf - 0.001, 0.074), 'led_verde', seg=8))
    # tastierino 3 × 4
    for r in range(4):
        for c in range(3):
            p.append(C.box(f'tasto{r}{c}', (0.016, 0.006, 0.011), (-0.021 + 0.021 * c, yf - 0.002, -0.006 - 0.016 * r), 'acciaio_anello', smussa=0))
    return C.unisci('I2_LettoreBadge', p, (0, 0, 0))


def _serratura():
    p = []
    W, H, D = 0.30, 0.15, 0.065
    p.append(C.box_da('scatola', (-W / 2, -D, -H / 2), (W / 2, 0, H / 2), 'ferro_medio', smussa=0.012, seg=3))
    p.append(C.box_da('coperchio', (-W / 2 + 0.015, -D - 0.006, -H / 2 + 0.015), (W / 2 - 0.015, -D + 0.002, H / 2 - 0.015), 'grigio_armadio', smussa=0.006))
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.append(C.cil(f'vite{sx}{sz}', 0.008, 0.006, (sx * (W / 2 - 0.03), -D - 0.008, sz * (H / 2 - 0.03)), 'ferro_scuro', asse='Y', seg=8))
    # cilindro per l'apertura d'emergenza con la chiave, e spia
    p.append(C.cil('cilindro', 0.017, 0.012, (-0.07, -D - 0.011, 0.0), 'ottone', asse='Y', smussa=0.003, seg=14))
    p.append(C.box('toppa', (0.004, 0.006, 0.016), (-0.07, -D - 0.017, 0.0), 'inchiostro', smussa=0))
    p.append(C.sfera('spia', 0.007, (0.05, -D - 0.006, 0.03), 'led_rosso', seg=8))
    # etichetta gialla e nera "corrente"
    p.append(C.box_da('etichetta', (0.02, -D - 0.008, -0.045), (0.11, -D - 0.005, -0.015), 'giallo_sicurezza', smussa=0.002))
    p.append(C.cil('fulmine', 0.012, 0.004, (0.065, -D - 0.009, -0.03), 'inchiostro', asse='Y', seg=3))
    # guaina del cavo che sale dalla scatola, e la sua fascetta
    p.append(_tubo('guaina', [(-W / 2 + 0.05, -0.022, H / 2 - 0.01), (-W / 2 + 0.05, -0.022, H / 2 + 0.1), (-W / 2 + 0.05, -0.016, H / 2 + 0.17), (-W / 2 + 0.05, 0.0, H / 2 + 0.19)], 0.011, 'gomma_nera'))
    p.append(C.box_da('fascetta', (-W / 2 + 0.03, -0.036, H / 2 + 0.11), (-W / 2 + 0.07, 0, H / 2 + 0.125), 'ferro_medio', smussa=0.003))
    # bocchetta da cui esce lo scrocco
    p.append(C.box_da('bocchetta', (W / 2 - 0.004, -D + 0.008, -0.03), (W / 2 + 0.008, -0.008, 0.03), 'ferro_scuro', smussa=0.004))
    serr = C.unisci('I2_SerraturaElettrica', p, (0, 0, 0))

    q = []
    x0 = W / 2 + 0.008
    q.append(C.box_da('scrocco', (x0 - 0.03, -D + 0.016, -0.018), (x0 + 0.04, -0.016, 0.018), 'acciaio_anello', smussa=0.008))
    scrocco = C.unisci('I2_Scrocco', q, (x0, -D / 2, 0))
    C.figlio(scrocco, serr)
    return serr, scrocco


def _citofono():
    p = []
    W, H = 0.13, 0.24
    p.append(C.box_da('piastra', (-W / 2, -0.014, -H / 2), (W / 2, 0, H / 2), 'acciaio_zincato', smussa=0.01, seg=3))
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.append(C.cil(f'vite{sx}{sz}', 0.007, 0.006, (sx * (W / 2 - 0.016), -0.016, sz * (H / 2 - 0.016)), 'ferro_scuro', asse='Y', seg=8))
    # griglia dell'altoparlante: fessure in un riquadro
    p.append(C.box_da('cornice_griglia', (-0.045, -0.018, 0.015), (0.045, -0.012, 0.095), 'ferro_medio', smussa=0.006))
    for k in range(5):
        p.append(C.box(f'fessura{k}', (0.064, 0.004, 0.006), (0, -0.019, 0.027 + 0.014 * k), 'inchiostro', smussa=0))
    # pulsante di chiamata con l'anello illuminato
    zc = -0.05
    p.append(C._oggetto('anello_luce', C._toro(0.03, 0.005, 20, 6), 'led_verde', (0, -0.016, zc), (math.radians(90), 0, 0), 0, 1))
    p.append(C.cil('pulsante', 0.024, 0.016, (0, -0.02, zc), 'acciaio_anello', asse='Y', smussa=0.006, seg=18))
    p.append(C.cil('campanello', 0.009, 0.004, (0, -0.029, zc + 0.003), 'ferro_scuro', asse='Y', seg=3))
    # microfono
    p.append(C.cil('microfono', 0.006, 0.004, (0, -0.016, -0.1), 'inchiostro', asse='Y', seg=8))
    return C.unisci('I2_Citofono', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('I2 Lettore di badge, serratura, citofono')
    lettore = _lettore()
    serr, scrocco = _serratura()
    cito = _citofono()
    radici = [lettore, serr, cito]

    cont = []
    if contorno:
        cont += C.parete(-0.75, 0.75, 0.75, 1.75)

    def posa():
        for o in radici:
            o.location.z = 1.25
        C.in_fila(radici, spazio=0.16)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont, 'pezzi': {'scrocco': scrocco},
        'viste': [dict(nome='', azimut=24, quota=8, lente=60, posa=posa, inquadra=radici + [scrocco], margine=0.82, lato=(1200, 800))],
    }
