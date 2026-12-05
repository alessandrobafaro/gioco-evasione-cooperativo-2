# F17 · Frigorifero della sala ristoro degli agenti: a colonna, bianco, con il freezer in basso. Dalla pianta sta subito
# dopo il cucinotto, contro il muro (0,60 × 0,80 m di posto): qui 0,60 × 0,65 m (porte comprese, maniglie escluse),
# alto 1,85 m. Gli agenti ci lasciano il pranzo portato da casa (L16) e ci dimenticano il resto (L17).
# Dentro: tre ripiani di vetro, il cassetto delle verdure, la lucina; nella porta tre balconcini con bottiglie, vasetti
# e uova; il freezer ha due cassetti. Sulla porta le calamite, una cartolina e il foglio
# "QUESTO FRIGO SI SVUOTA IL VENERDÌ!".
#
# Oggetti per il gioco:
#   F17_Frigo            origine a terra al centro dell'ingombro, davanti verso -Y. Vano del frigo da z = 0,665 a 1,81
#                        (ripiani a 0,93, 1,23, 1,52), vano del freezer da 0,12 a 0,595; davanti ai ripiani restano
#                        9 cm liberi per i balconcini della porta
#     F17_Porta          porta del frigo (sopra), perno sull'asse delle cerniere a sinistra (x = -0,30):
#                        si apre ruotando su Z da 0 a -105° (il bordo destro viene verso -Y)
#     F17_PortaFreezer   porta del freezer (sotto), stesso asse: si apre ruotando su Z da 0 a -100°
#     F17_CassettoVerdure      vaschetta trasparente sotto il primo ripiano, con dentro insalata, carote e peperone;
#                              origine al centro del frontale chiuso (y = -0,14): scorre verso -Y da 0 a 0,30 m
#                              (si tira fuori con la porta aperta)
#     F17_CassettoFreezer_1    cassetto alto del freezer (sulle guide a z = 0,355), origine al centro del frontale chiuso
#                              (y = -0,235): scorre verso -Y da 0 a 0,35 m
#     F17_CassettoFreezer_2    cassetto basso del freezer, come sopra (si tira fuori con la porta del freezer aperta)
import math
import bpy
import comune as C

NOME = 'F17-frigo-ristoro'
A, YB, YF, H = 0.30, 0.325, -0.265, 1.85    # mezza larghezza, retro, davanti del mobile, altezza
YP = -0.325                                  # davanti delle porte
ZF0, ZF1 = 0.12, 0.595                       # vano del freezer
ZR0, ZR1 = 0.665, 1.81                       # vano del frigo
RIPIANI = (0.93, 1.23, 1.52)                 # quota del piano dei ripiani di vetro
XI = 0.265                                   # mezza larghezza interna
YR0 = -0.14                                  # dove cominciano i ripiani (davanti ci vanno i balconcini)
DAVANTI = (math.pi / 2, 0, 0)

C.colori({
    'f17_interno':   ('#E6EEF0', 0.45, 0),
    'f17_trasparente': ('#D6ECF2', 0.10, 0, 0.45),
    'f17_brina':     ('#EEF6FA', 0.70, 0),
    'f17_insalata':  ('#7DBA55', 0.80, 0),
    'f17_acqua':     ('#9FD3EA', 0.08, 0, 0.6),
    'f17_uovo':      ('#F2E2C4', 0.70, 0),
    'f17_marmellata': ('#A8283A', 0.40, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
def scritta(nome, s, alto, loc, rot, mat, res=2, grassetto=0.0):
    """Scritta piatta (una faccia sola, pochi triangoli): va staccata di un paio di millimetri dalla superficie."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.offset = grassetto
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


def _maniglia(nome, x, y, z0, z1, q):
    """Maniglia a barra verticale come quelle del frigo di F6, con i due attacchi."""
    q.append(C.box_da(nome, (x - 0.0125, y - 0.04, z0), (x + 0.0125, y - 0.016, z1), 'ferro_medio', smussa=0.008, seg=2))
    for z in (z0 + 0.03, z1 - 0.03):
        q.append(C.box_da(f'{nome}_attacco{z:.2f}', (x - 0.01, y - 0.018, z - 0.015), (x + 0.01, y, z + 0.015), 'ferro_medio', smussa=0.004, seg=1))


def _porta(nome, z0, z1):
    """Battente con la guarnizione e la controporta: restituisce i pezzi e la y della faccia interna."""
    q = []
    q.append(C.box_da(nome, (-A + 0.002, YP, z0), (A - 0.002, YF - 0.002, z1), 'bianco_smalto', smussa=0.02, seg=3))
    q.append(C.box_da(nome + '_guarnizione', (-A + 0.016, YF - 0.002, z0 + 0.014), (A - 0.016, YF + 0.006, z1 - 0.014), 'plastica_grigia', smussa=0.006, seg=1))
    q.append(C.box_da(nome + '_controporta', (-XI + 0.01, YF + 0.006, z0 + 0.04), (XI - 0.01, YF + 0.025, z1 - 0.04), 'f17_interno', smussa=0.012, seg=1))
    return q, YF + 0.025


def _bottiglia(nome, x, y, z, profilo, mat, tappo, q, seg=10):
    q.append(C.tornio(nome, [(r, z + h) for r, h in profilo], (x, y, 0), mat, seg=seg))
    rt, ht = profilo[-1][0] + 0.002, profilo[-1][1]
    q.append(C.cil(nome + '_tappo', rt, 0.02, (x, y, z + ht + 0.009), tappo, seg=10))


# ---------------------------------------------------------------- mobile fisso
def _frigo():
    p = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'piede{sx}{sy}', 0.018, 0.02, (sx * (A - 0.05), sy * (YB - 0.06), 0.01), 'gomma_nera', seg=8))
    # mobile con i due vani passanti; il retro di ogni vano lo chiude il suo fondo
    mobile = C.box_da('mobile', (-A, YF, 0.02), (A, YB, H), 'bianco_smalto', smussa=0.02, seg=3)
    for nome, z0, z1 in (('vano_freezer', ZF0, ZF1), ('vano_frigo', ZR0, ZR1)):
        C.buca(mobile, nome, (2 * XI, 1.0, z1 - z0), (0, 0, (z0 + z1) / 2))
    p.append(mobile)
    # rivestimento interno dei due vani
    k = 0.004
    yi0, yi1 = YF + 0.002, YB - 0.03
    for nome, z0, z1 in (('freezer', ZF0, ZF1), ('frigo', ZR0, ZR1)):
        for parte, q0, q1 in (('fondo', (-XI, yi1, z0), (XI, YB - 0.012, z1)),
                              ('pavimento', (-XI, yi0, z0), (XI, yi1, z0 + k)),
                              ('cielo', (-XI, yi0, z1 - k), (XI, yi1, z1)),
                              ('fianco_s', (-XI, yi0, z0), (-XI + k, yi1, z1)),
                              ('fianco_d', (XI - k, yi0, z0), (XI, yi1, z1))):
            p.append(C.box_da(f'{nome}_{parte}', q0, q1, 'f17_interno', smussa=0, seg=1))
    # ripiani di vetro col profilo davanti, appoggiati sulle nervature dei fianchi
    for i, z in enumerate(RIPIANI):
        p.append(C.box_da(f'vetro{i}', (-XI + k, YR0, z - 0.006), (XI - k, yi1, z), 'f17_trasparente', smussa=0, seg=1))
        p.append(C.box_da(f'profilo{i}', (-XI + k, YR0 - 0.008, z - 0.016), (XI - k, YR0 + 0.012, z + 0.004), 'plastica_grigia', smussa=0.004, seg=1))
        # le nervature finiscono 2 mm sotto il vetro: a contatto, attraverso il vetro la loro cima si contendeva i pixel
        # con il suo fondo
        for s in (-1, 1):
            p.append(C.box_da(f'nervatura{i}{s}', (s * (XI - k) - 0.008, YR0 + 0.02, z - 0.018), (s * (XI - k) + 0.008, yi1, z - 0.008), 'f17_interno', smussa=0, seg=1))
    # lucina e manopola del termostato sul fianco sinistro, in alto
    p.append(C.box_da('lampada', (-XI + k, -0.1, ZR1 - 0.13), (-XI + 0.03, 0.04, ZR1 - 0.04), 'plastica_bianca', smussa=0.008, seg=1))
    p.append(C.box_da('lampada_luce', (-XI + 0.03, -0.085, ZR1 - 0.115), (-XI + 0.033, 0.025, ZR1 - 0.055), 'luce_gialla', smussa=0, seg=1))
    p.append(C.cil('termostato', 0.018, 0.016, (-XI + 0.038, 0.12, ZR1 - 0.085), 'plastica_grigia', asse='X', seg=10))
    # guide del cassetto alto del freezer, sui fianchi
    for s in (-1, 1):
        xa, xb = sorted((s * (XI - k), s * (XI - k - 0.01)))
        p.append(C.box_da(f'guida{s}', (xa, YF + 0.04, 0.345), (xb, yi1, 0.355), 'f17_interno', smussa=0, seg=1))
    # (i cassetti trasparenti stanno 2 mm sopra quello che li regge, pavimento del vano o guide: a contatto, attraverso il
    # loro fondo si vedeva la faccia di sotto sullo stesso piano e i due colori si contendevano i pixel)
    p.append(C.box_da('brina_cielo', (-XI + 0.02, YF + 0.05, ZF1 - 0.02), (XI - 0.02, yi1, ZF1 - k), 'f17_brina', smussa=0.008, seg=1))
    # zoccolo con la griglia d'aerazione e le coperture delle cerniere a sinistra
    p.append(C.box_da('zoccolo', (-A + 0.01, YP + 0.012, 0.02), (A - 0.01, YF, 0.076), 'plastica_grigia', smussa=0.006, seg=1))
    for i in range(5):
        x = -0.2 + i * 0.1
        p.append(C.box_da(f'feritoia{i}', (x - 0.035, YP + 0.008, 0.038), (x + 0.035, YP + 0.012, 0.058), 'ferro_scuro', smussa=0, seg=1))
    for nome, z0, z1 in (('cerniera_alta', H - 0.004, H + 0.014), ('cerniera_media', 0.62, 0.64)):
        p.append(C.box_da(nome, (-A, YP - 0.006, z0), (-A + 0.05, YF, z1), 'plastica_grigia', smussa=0.004, seg=1))
    return C.unisci('F17_Frigo', p, (0, 0, 0))


# ---------------------------------------------------------------- cassetti (scorrono verso -Y)
def _cassetto(nome, x0, x1, yf, sp, yr, z0, z1, alto, presa, roba):
    """Vaschetta trasparente aperta in alto: frontale da yf spesso sp, fondo, fianchi e retro fino a yr, sponde alte fino
    ad `alto`; presa = (y0, y1, quota, mezza larghezza); roba = pezzi già fatti da metterci dentro.
    Origine al centro del frontale."""
    q = [C.box_da('frontale', (x0, yf, z0), (x1, yf + sp, z1), 'f17_trasparente', smussa=0, seg=1),
         C.box_da('fondo', (x0, yf, z0), (x1, yr, z0 + 0.006), 'f17_trasparente', smussa=0, seg=1),
         C.box_da('retro', (x0, yr - 0.008, z0), (x1, yr, alto), 'f17_trasparente', smussa=0, seg=1),
         C.box_da('presa', (-presa[3], presa[0], presa[2] - 0.0115), (presa[3], presa[1], presa[2] + 0.0115), 'plastica_grigia', smussa=0.005, seg=1)]
    for s in (-1, 1):
        xs = x1 if s > 0 else x0
        q.append(C.box_da(f'fianco{s}', (xs - 0.004, yf, z0), (xs + 0.004, yr, alto), 'f17_trasparente', smussa=0, seg=1))
    return C.unisci(nome, q + roba, (0, yf, (z0 + z1) / 2))


def _cassetti(frigo):
    k = 0.004
    yi1 = YB - 0.03
    xc0, xc1 = -XI + 0.012, XI - 0.012
    # cassetto delle verdure sotto il primo ripiano: insalata, carote e un peperone
    zc0, zc1 = ZR0 + k + 0.002, RIPIANI[0] - 0.02
    roba = [C.sfera('insalata', 0.09, (-0.12, 0.08, zc0 + 0.085), 'f17_insalata', seg=10, scala=(1.0, 1.0, 0.85))]
    for i in range(3):
        roba.append(C.cil(f'carota{i}', 0.02, 0.22, (0.1 + i * 0.035, 0.06 - i * 0.02, zc0 + 0.028 + (i % 2) * 0.03), 'arancio', asse='Y', seg=8, r2=0.004))
        roba[-1].rotation_euler = (math.radians(95), 0, math.radians(-12 + i * 9))
    roba.append(C.sfera('peperone', 0.05, (-0.02, -0.06, zc0 + 0.056), 'plastica_rossa', seg=8))
    verdure = _cassetto('F17_CassettoVerdure', xc0, xc1, YR0, 0.008, yi1 - 0.01, zc0, zc1, zc1 - 0.03, (YR0 - 0.012, YR0 + 0.004, zc1 - 0.0235, 0.1), roba)
    # freezer: due cassetti, dentro surgelati e un po' di brina
    freezer = []
    for i, (z0, z1, mat) in enumerate(((0.357, ZF1 - 0.02, 'plastica_verde'), (ZF0 + k + 0.002, 0.345, 'cartella_rossa'))):
        roba = [C.box_da(f'surgelato{i}', (-0.2, YF + 0.06, z0 + 0.008), (0.02, 0.2, z1 - 0.07), mat, smussa=0.01, seg=1),
                C.box_da(f'brina{i}', (0.04, YF + 0.06, z0 + 0.008), (0.22, 0.2, z1 - 0.09), 'f17_brina', smussa=0.02, seg=1)]
        freezer.append(_cassetto(f'F17_CassettoFreezer_{i + 1}', xc0, xc1, YF + 0.03, 0.01, yi1 - 0.01, z0, z1, z1 - 0.05,
                                 (YF + 0.02, YF + 0.034, z1 - 0.0235, 0.09), roba))
    for c in [verdure] + freezer:
        C.figlio(c, frigo)
    return verdure, freezer


# ---------------------------------------------------------------- porta del frigo
def _porta_frigo(frigo):
    z0, z1 = 0.642, H - 0.004
    q, yi = _porta('porta', z0, z1)
    # tre balconcini con il bordo trasparente
    xb = XI - 0.03
    yb1 = YR0 - 0.012
    for i, zb in enumerate((0.71, 1.11, 1.47)):
        q.append(C.box_da(f'balcone{i}', (-xb, yi, zb), (xb, yb1, zb + 0.008), 'plastica_bianca', smussa=0, seg=1))
        # il bordo trasparente sta 2 mm dentro il davanti del ripiano e dei fianchi, e comincia 2 mm sopra il fondo
        # (sugli stessi piani, attraverso il bordo il bianco si contendeva i pixel con il suo velo)
        q.append(C.box_da(f'balcone_bordo{i}', (-xb, yb1 - 0.010, zb + 0.002), (xb, yb1 - 0.002, zb + 0.05), 'f17_trasparente', smussa=0.003, seg=1))
        for s in (-1, 1):
            q.append(C.box_da(f'balcone_fianco{i}{s}', (s * xb - 0.004, yi, zb), (s * xb + 0.004, yb1, zb + 0.05), 'plastica_bianca', smussa=0, seg=1))
    yc = (yi + yb1) / 2
    # in basso: bottiglia d'acqua, succo d'arancia, salsa rossa
    zb = 0.718
    _bottiglia('acqua', -0.17, yc, zb, [(0.0, 0.0), (0.034, 0.0), (0.036, 0.01), (0.036, 0.2), (0.03, 0.24), (0.014, 0.27), (0.014, 0.28)], 'f17_acqua', 'plastica_blu', q)
    q.append(C.box_da('succo', (-0.095, yc - 0.033, zb), (-0.025, yc + 0.033, zb + 0.22), 'arancio', smussa=0.01, seg=1))
    q.append(C.box_da('succo_fascia', (-0.0955, yc - 0.0335, zb + 0.08), (-0.0245, yc + 0.0335, zb + 0.14), 'plastica_bianca', smussa=0.008, seg=1))
    q.append(C.cil('succo_tappo', 0.012, 0.018, (-0.06, yc, zb + 0.229), 'plastica_verde', seg=8))
    _bottiglia('salsa', 0.03, yc, zb, [(0.0, 0.0), (0.03, 0.0), (0.032, 0.012), (0.03, 0.15), (0.02, 0.18), (0.012, 0.19)], 'plastica_rossa', 'plastica_bianca', q, seg=8)
    q.append(C.cil('lattina', 0.033, 0.12, (0.13, yc, zb + 0.06), 'plastica_verde', seg=10))
    q.append(C.cil('lattina_coperchio', 0.028, 0.006, (0.13, yc, zb + 0.123), 'alluminio', seg=10))
    # in mezzo: marmellata, senape, un vasetto di olive
    zb = 1.118
    q.append(C.cil('marmellata', 0.034, 0.08, (-0.15, yc, zb + 0.04), 'f17_marmellata', seg=10))
    q.append(C.cil('marmellata_tappo', 0.036, 0.02, (-0.15, yc, zb + 0.09), 'ottone', seg=10))
    _bottiglia('senape', -0.05, yc, zb, [(0.0, 0.0), (0.028, 0.0), (0.028, 0.12), (0.012, 0.15)], 'plastica_gialla', 'plastica_rossa', q, seg=8)
    q.append(C.cil('olive', 0.036, 0.1, (0.06, yc, zb + 0.05), 'plastica_verde', seg=10))
    q.append(C.cil('olive_tappo', 0.038, 0.02, (0.06, yc, zb + 0.11), 'plastica_bianca', seg=10))
    # in alto: quattro uova e il panetto di burro
    zb = 1.478
    for i in range(4):
        q.append(C.sfera(f'uovo{i}', 0.022, (-0.19 + i * 0.05, yc, zb + 0.03), 'f17_uovo', seg=8, scala=(1, 1, 1.3)))
    q.append(C.box_da('burro', (0.04, yc - 0.03, zb), (0.2, yc + 0.03, zb + 0.045), 'plastica_gialla', smussa=0.008, seg=1))
    # fuori: maniglia, foglio con le calamite, cartolina
    _maniglia('maniglia', A - 0.055, YP, 0.96, 1.42, q)
    ys = YP - 0.003
    xs, zs, ws, hs = -0.05, 1.42, 0.36, 0.36
    q.append(C.box('foglio', (ws, 0.003, hs), (xs, ys, zs), 'carta', smussa=0, rot=(0, math.radians(-2), 0)))
    yt = ys - 0.0025
    q.append(scritta('riga1', 'QUESTO FRIGO', 0.036, (xs, yt, zs + 0.12), (math.pi / 2, math.radians(-2), 0), 'inchiostro', grassetto=0.001))
    q.append(scritta('riga2', 'SI SVUOTA', 0.036, (xs, yt, zs + 0.055), (math.pi / 2, math.radians(-2), 0), 'inchiostro', grassetto=0.001))
    q.append(scritta('riga3', 'IL VENERDÌ!', 0.046, (xs, yt, zs - 0.03), (math.pi / 2, math.radians(-3), 0), 'rosso_etichetta', grassetto=0.0014))
    q.append(C.box('sottolineato', (0.26, 0.0015, 0.007), (xs, yt, zs - 0.072), 'rosso_etichetta', smussa=0, rot=(0, math.radians(-3), 0)))
    for i in range(3):
        q.append(C.box(f'riga_piccola{i}', (0.22 - i * 0.05, 0.0015, 0.008), (xs - 0.02, yt, zs - 0.11 - i * 0.022), 'plastica_grigia', smussa=0, rot=(0, math.radians(-2), 0)))
    for i, (x, z, mat) in enumerate(((xs - ws / 2 + 0.03, zs + hs / 2 - 0.02, 'plastica_rossa'), (xs + ws / 2 - 0.03, zs + hs / 2 - 0.03, 'plastica_gialla'),
                                     (-0.13, 1.06, 'plastica_blu'), (0.1, 1.72, 'plastica_verde'))):
        q.append(C.cil(f'calamita{i}', 0.018, 0.012, (x, YP - 0.008, z), mat, asse='Y', seg=10))
    # cartolina del mare: cielo, mare, sole
    g = math.radians(8)
    q.append(C.box('cartolina', (0.15, 0.003, 0.1), (-0.12, ys, 1.06), 'cartella_azzurra', smussa=0, rot=(0, g, 0)))
    q.append(C.box('cartolina_mare', (0.15, 0.002, 0.035), (-0.12 + 0.03 * math.sin(g), yt, 1.06 - 0.03 * math.cos(g)), 'plastica_blu', smussa=0, rot=(0, g, 0)))
    q.append(C.cil('cartolina_sole', 0.016, 0.002, (-0.15, yt, 1.085), 'plastica_gialla', asse='Y', seg=10))
    porta = C.unisci('F17_Porta', q, (-A, (YP + YF) / 2, 0))
    C.figlio(porta, frigo)
    return porta


# ---------------------------------------------------------------- porta del freezer
def _porta_freezer(frigo):
    q, _ = _porta('porta_freezer', 0.08, 0.618)
    _maniglia('maniglia', A - 0.055, YP, 0.4, 0.58, q)
    porta = C.unisci('F17_PortaFreezer', q, (-A, (YP + YF) / 2, 0))
    C.figlio(porta, frigo)
    return porta


def costruisci(contorno=True):
    C.collezione('F17 Frigo ristoro')
    frigo = _frigo()
    verdure, cassetti_freezer = _cassetti(frigo)
    porta = _porta_frigo(frigo)
    freezer = _porta_freezer(frigo)

    cont, cucinotto, roba = [], None, []
    if contorno:
        cont = C.plastico(-1.75, -1.3, 2.9, 0.3, muri=('N', 'W'), alto=2.4)
        # il cucinotto di F6, accanto; e dentro il frigo i pranzi (L16) e il cibo scaduto (L17)
        import f6_ristoro_agenti as F6
        import l16_pranzi_al_sacco as L16
        import l17_cibo_scaduto as L17
        C.collezione('Anteprima (non si esporta)')
        cucinotto = F6._cucinotto()
        roba = {**L16.pezzi(), **L17.pezzi()}
        cont += [cucinotto] + list(roba.values())
        C.collezione('F17 Frigo ristoro')

    XF = 1.5 + 0.2 + A          # il frigo, 20 cm dopo la fine del cucinotto

    def posa(aperto, cassetti=False):
        def f():
            cucinotto.location = (0, 0, 0)
            frigo.location = (XF, 0.3 - YB, 0)
            porta.rotation_euler.z = math.radians(-100 if aperto else 0)
            freezer.rotation_euler.z = math.radians(-100 if cassetti else -35 if aperto else 0)
            # cassetti tirati fuori: le verdure di 22 cm, il cassetto alto del freezer di 26
            verdure.location.y = YR0 - (0.22 if cassetti else 0)
            cassetti_freezer[0].location.y = YF + 0.03 - (0.26 if cassetti else 0)
            cassetti_freezer[1].location.y = YF + 0.03
            # roba sui ripiani: (nome, x, y, ripiano, rotazione)
            for nome, x, y, r, rz in POSTI:
                o = roba[nome]
                o.location = (XF + x, 0.3 - YB + y, (ZR0 + 0.004) if r < 0 else RIPIANI[r])
                o.rotation_euler.z = math.radians(rz)
                o.hide_render = not aperto
        return f

    tutti = [frigo, porta, freezer, verdure] + cassetti_freezer
    return {
        'nome': NOME, 'radici': [frigo], 'contorno': cont,
        'pezzi': {'porta': porta, 'porta_freezer': freezer, 'cassetto_verdure': verdure,
                  'cassetto_freezer_1': cassetti_freezer[0], 'cassetto_freezer_2': cassetti_freezer[1]},
        'viste': [dict(nome='chiuso', azimut=28, quota=18, lente=45, posa=posa(False), inquadra=tutti + cont[:1] + [cucinotto] if contorno else tutti,
                       margine=0.93, lato=(1400, 1000)),
                  dict(nome='aperto', azimut=20, quota=14, lente=45, posa=posa(True), inquadra=tutti[:3], margine=0.9, lato=(1100, 1200)),
                  dict(nome='cassetti', azimut=24, quota=24, lente=45, posa=posa(True, cassetti=True), inquadra=tutti, margine=0.9, lato=(1100, 1200))],
    }


# dove stanno i pranzi e il cibo scaduto nella vista col frigo aperto: (nome, x, y, ripiano, rotazione su Z)
POSTI = [
    ('L17_Latte', -0.19, 0.02, 0, 10), ('L17_Vaschetta', -0.02, -0.05, 0, 5), ('L17_Formaggio', 0.13, -0.06, 0, -30), ('L17_Insalata', 0.07, 0.13, 0, 90),
    ('L16_Sacchetto', -0.17, 0.1, 1, -8), ('L17_Limone', -0.2, -0.08, 1, 30), ('L16_Schiscetta', 0.04, -0.05, 1, 6), ('L17_Yogurt', 0.06, 0.13, 1, 0),
    ('L16_BorsaFrigo', -0.1, 0.08, 2, 8), ('L16_Panino', 0.13, -0.06, 2, -25), ('L16_Bottiglietta', 0.16, 0.14, 2, 0),
]
