# B1 · Letto a castello della cella doppia (Ala A). Ingombro dalla pianta: 0,85 × 1,95 m.
# Origine a terra al centro dell'ingombro. Lunghezza lungo X, testa verso -X, lato aperto verso -Y (+Y va contro il muro).
#
# Oggetti per il gioco:
#   B1_LettoACastello  il telaio con le doghe, la scaletta e il materasso del letto di sopra
#   B1_MaterassoSotto  figlio del letto: il materasso del letto di sotto, che si solleva per arrivare al nascondiglio sulle
#                      doghe. Perno sull'asse lungo lo spigolo di dietro in alto del materasso (verso il muro, y = +0,37,
#                      z = 0,49): ruota su X da 0 a -60° (il lato davanti, verso -Y, si alza)
#   B1_CuscinoSotto    figli del materasso di sotto (si alzano con lui): il cuscino e la coperta piegata ai piedi.
#   B1_CopertaSotto    Origine al centro della faccia di sotto; si prendono
#   B1_CuscinoSopra    figli del letto: il cuscino, la coperta stesa e il lenzuolo (il risvolto sulla coperta e il telo
#   B1_CopertaSopra    sotto la coperta, che si vede quando la coperta si toglie) del letto di sopra.
#   B1_LenzuoloSopra   Origine al centro della faccia di sotto; si prendono
import math
import bpy
from mathutils import Matrix
import comune as C

NOME = 'B1-letto-a-castello'
L, W = 1.95, 0.85          # ingombro
ALTO = 1.82                # cima dei montanti
PIANI = (0.36, 1.36)       # quota del bordo superiore del telaio di ciascuna branda
T = 0.06                   # sezione dei montanti (tubo quadro, un po' più grosso del vero: è un cartone)


def _branda(i, z, parti, materasso=None):
    """Telaio, doghe, materasso e testiere di una branda; z = bordo superiore del telaio.
    Se c'è la lista `materasso`, il materasso va lì (oggetto a parte) invece che nelle parti del letto."""
    xa, ya = L / 2 - T / 2, W / 2 - T / 2
    for s in (-1, 1):
        parti.append(C.box(f'fianco{i}{s}', (L - T, 0.04, 0.08), (0, s * ya, z - 0.04), 'blu_letto', smussa=0.012))
        parti.append(C.box(f'traverso{i}{s}', (0.04, W - T, 0.08), (s * xa, 0, z - 0.04), 'blu_letto', smussa=0.012))
        # testiera: corrente in alto e quattro sbarre
        parti.append(C.box(f'testiera{i}{s}', (0.045, W - T, 0.045), (s * xa, 0, z + 0.36), 'blu_letto', smussa=0.016, seg=3))
        for k in range(4):
            y = -W / 2 + T + (W - 2 * T) * (k + 0.5) / 4
            parti.append(C.cil(f'sbarra{i}{s}{k}', 0.014, 0.36, (s * xa, y, z + 0.18), 'blu_letto'))
    for k in range(7):
        x = -L / 2 + 0.16 + (L - 0.32) * k / 6
        parti.append(C.box(f'doga{i}{k}', (0.06, W - 0.1, 0.016), (x, 0, z - 0.07), 'ferro_medio', smussa=0.004))
    # materasso con la cucitura a metà altezza
    m = parti if materasso is None else materasso
    zm = z - 0.02 + 0.075
    m.append(C.box(f'materasso{i}', (L - 0.12, W - 0.11, 0.15), (0, 0, zm), 'materasso', smussa=0.05, seg=4))
    m.append(C.box(f'cucitura{i}', (L - 0.115, W - 0.105, 0.018), (0, 0, zm), 'righe_materasso', smussa=0.008))
    return zm + 0.075     # piano del materasso


def _base(parti):
    """Centro della faccia di sotto dei pezzi (in XY il centro dell'ingombro, in Z il punto più basso)."""
    bpy.context.view_layer.update()
    pts = C._punti(parti)
    return ((min(p.x for p in pts) + max(p.x for p in pts)) / 2, (min(p.y for p in pts) + max(p.y for p in pts)) / 2, min(p.z for p in pts))


def _pezzo(nome, parti, padre):
    """Biancheria a parte: origine al centro della faccia di sotto, figlia di padre."""
    ob = C.unisci(nome, parti, _base(parti))
    C.figlio(ob, padre)
    return ob


def costruisci(contorno=True):
    C.collezione('B1 Letto a castello')
    parti = []
    xa, ya = L / 2 - T / 2, W / 2 - T / 2
    # montanti, piedini in gomma e tappi
    for sx in (-1, 1):
        for sy in (-1, 1):
            parti.append(C.box(f'montante{sx}{sy}', (T, T, ALTO - 0.03), (sx * xa, sy * ya, 0.03 + (ALTO - 0.03) / 2), 'blu_letto', smussa=0.018, seg=3))
            parti.append(C.cil(f'piede{sx}{sy}', 0.036, 0.03, (sx * xa, sy * ya, 0.015), 'gomma_nera', smussa=0.008))
            parti.append(C.cil(f'tappo{sx}{sy}', 0.038, 0.03, (sx * xa, sy * ya, ALTO + 0.005), 'gomma_nera', smussa=0.01))
    mat_sotto = []
    sotto = _branda('b', PIANI[0], parti, mat_sotto)
    sopra = _branda('a', PIANI[1], parti)

    # sponda della branda di sopra, lato aperto, lasciando libero il varco della scaletta
    zs = PIANI[1] + 0.30
    xs = L / 2 - 0.48
    parti.append(C.cil('sponda', 0.02, xs + xa, ((xs - xa) / 2, -ya, zs), 'blu_letto', asse='X', smussa=0.006))
    for x in (xs, -0.25):
        parti.append(C.cil(f'sponda_ritto{x}', 0.017, 0.30, (x, -ya, PIANI[1] + 0.15), 'blu_letto'))

    # scaletta verticale davanti, verso i piedi
    yl = -W / 2 - 0.035
    x1, x2 = L / 2 - 0.42, L / 2 - 0.10
    for x in (x1, x2):
        parti.append(C.cil(f'staggio{x}', 0.018, 1.60, (x, yl, 0.80), 'blu_letto', smussa=0.008))
        parti.append(C.sfera(f'pomo{x}', 0.024, (x, yl, 1.61), 'blu_letto'))
        parti.append(C.box(f'gancio{x}', (0.03, 0.05, 0.03), (x, yl + 0.025, PIANI[1] - 0.04), 'blu_letto', smussa=0.008))
        parti.append(C.cil(f'piede_scala{x}', 0.024, 0.025, (x, yl, 0.0125), 'gomma_nera', smussa=0.006))
    for k, z in enumerate((0.24, 0.5, 0.76, 1.02, 1.28)):
        parti.append(C.cil(f'piolo{k}', 0.016, x2 - x1, ((x1 + x2) / 2, yl, z), 'ferro_medio', asse='X'))
    letto = C.unisci('B1_LettoACastello', parti)

    # il materasso di sotto: si alza sullo spigolo di dietro
    ym = (W - 0.11) / 2
    materasso = C.unisci('B1_MaterassoSotto', mat_sotto, (0, ym, sotto))
    C.figlio(materasso, letto)

    # sopra: cuscino, coperta stesa con il risvolto del lenzuolo; sotto la coperta il resto del lenzuolo, che si
    # vede solo quando la coperta si toglie (resta dentro la coperta, non cambia niente a letto fatto)
    xc = -L / 2 + 0.26
    cuscino_a = _pezzo('B1_CuscinoSopra', [C.box('cuscino_a', (0.34, W - 0.24, 0.11), (xc, 0, sopra + 0.045), 'lenzuolo', smussa=0.05, seg=4, rot=(0, 0, math.radians(4)))], letto)
    lc = L - 0.52
    x0c = L / 2 - 0.035 - lc / 2
    coperta_a = _pezzo('B1_CopertaSopra', [C.box('coperta_a', (lc, W - 0.07, 0.10), (x0c, 0, sopra - 0.025), 'coperta', smussa=0.03, seg=3)], letto)
    lenzuolo_a = _pezzo('B1_LenzuoloSopra', [
        # il risvolto scende 3 mm sotto la coperta: con il fondo 2 mm più su, lungo lo spigolo arrotondato di sotto le
        # due stoffe si incrociavano e si contendevano i pixel
        C.box('risvolto_a', (0.13, W - 0.06, 0.111), (x0c - lc / 2 + 0.05, 0, sopra - 0.0225), 'lenzuolo', smussa=0.03, seg=3),
        C.box_da('telo_a', (x0c - lc / 2 + 0.04, -ym + 0.06, sopra - 0.012), (L / 2 - 0.115, ym - 0.06, sopra + 0.004), 'lenzuolo', smussa=0.003, seg=1),
    ], letto)
    # sotto: cuscino e coperta piegata ai piedi, sul materasso che si alza
    cuscino_b = _pezzo('B1_CuscinoSotto', [C.box('cuscino_b', (0.34, W - 0.24, 0.11), (xc, 0, sotto + 0.045), 'lenzuolo', smussa=0.05, seg=4, rot=(0, 0, math.radians(-3)))], materasso)
    coperta_b = _pezzo('B1_CopertaSotto', [
        C.box('coperta_b', (0.36, W - 0.26, 0.11), (L / 2 - 0.3, 0, sotto + 0.05), 'coperta', smussa=0.035, seg=3, rot=(0, 0, math.radians(-5))),
        C.box('coperta_b_bordo', (0.365, W - 0.255, 0.02), (L / 2 - 0.3, 0, sotto + 0.05), 'coperta_bordo', smussa=0.008, rot=(0, 0, math.radians(-5))),
    ], materasso)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('pavimento', (-1.25, -0.95, -0.08), (1.25, 0.75, 0), 'pavimento', smussa=0.02))
        # angolo di cella: muro di fondo e muro di testa, con lo zoccolo dipinto
        cont.append(C.box_da('muro_fondo', (-1.25, 0.5, 0), (1.25, 0.62, 2.3), 'intonaco', smussa=0.01))
        cont.append(C.box_da('muro_testa', (-1.25, -0.95, 0), (-1.13, 0.62, 2.3), 'intonaco', smussa=0.01))
        cont.append(C.box_da('zoccolo_fondo', (-1.13, 0.494, 0), (1.25, 0.5, 1.2), 'zoccolo', smussa=0))
        cont.append(C.box_da('zoccolo_testa', (-1.13, -0.95, 0), (-1.124, 0.494, 1.2), 'zoccolo', smussa=0))
        # il nascondiglio: sulle doghe, sotto il materasso, un pacchetto avvolto nel nastro e una lima
        # (a cavallo di due doghe; a letto fatto il materasso li copre)
        zd = PIANI[0] - 0.062
        rz = (0, 0, math.radians(6))
        cont.append(C.box('pacchetto', (0.26, 0.14, 0.03), (0.136, 0.03, zd + 0.015), 'cartone', smussa=0.01, rot=rz))
        cont.append(C.box('nastro', (0.035, 0.144, 0.034), (0.17, 0.034, zd + 0.015), 'alluminio', smussa=0.006, rot=rz))
        cont.append(C.box('lima', (0.3, 0.024, 0.01), (-0.136, -0.1, zd + 0.005), 'ferro_scuro', smussa=0.003, rot=(0, 0, math.radians(-8))))

    def aperto():
        # il materasso di sotto alzato; il suo cuscino e la coperta per terra davanti al letto; la coperta di sopra tolta
        materasso.rotation_euler.x = math.radians(-58)
        bpy.context.view_layer.update()
        coperta_b.matrix_world = Matrix.Translation((-0.42, -0.72, 0.0)) @ Matrix.Rotation(math.radians(84), 4, 'Z')
        cuscino_b.matrix_world = Matrix.Translation((-0.40, -0.70, 0.105)) @ Matrix.Rotation(math.radians(70), 4, 'Z')
        coperta_a.hide_render = True

    return {
        'nome': NOME, 'radici': [letto], 'contorno': cont,
        'pezzi': {'materasso': materasso, 'cuscino_sotto': cuscino_b, 'coperta_sotto': coperta_b,
                  'cuscino_sopra': cuscino_a, 'coperta_sopra': coperta_a, 'lenzuolo_sopra': lenzuolo_a},
        'viste': [dict(nome='', azimut=38, quota=20, lente=50, inquadra=[letto] + cont, margine=0.94, lato=(1200, 1100)),
                  dict(nome='aperto', azimut=38, quota=20, lente=50, posa=aperto, inquadra=[letto] + cont, margine=0.94, lato=(1200, 1100))],
    }
