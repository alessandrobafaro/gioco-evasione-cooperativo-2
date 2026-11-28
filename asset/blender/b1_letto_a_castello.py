# B1 · Letto a castello della cella doppia (Ala A). Ingombro dalla pianta: 0,85 × 1,95 m.
# Un solo oggetto, origine a terra al centro dell'ingombro. Lunghezza lungo X, testa verso -X, lato aperto verso -Y.
import math
import comune as C

NOME = 'B1-letto-a-castello'
L, W = 1.95, 0.85          # ingombro
ALTO = 1.82                # cima dei montanti
PIANI = (0.36, 1.36)       # quota del bordo superiore del telaio di ciascuna branda
T = 0.06                   # sezione dei montanti (tubo quadro, un po' più grosso del vero: è un cartone)


def _branda(i, z, parti):
    """Telaio, doghe, materasso e testiere di una branda; z = bordo superiore del telaio."""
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
    zm = z - 0.02 + 0.075
    parti.append(C.box(f'materasso{i}', (L - 0.12, W - 0.11, 0.15), (0, 0, zm), 'materasso', smussa=0.05, seg=4))
    parti.append(C.box(f'cucitura{i}', (L - 0.115, W - 0.105, 0.018), (0, 0, zm), 'righe_materasso', smussa=0.008))
    return zm + 0.075     # piano del materasso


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
    sotto = _branda('b', PIANI[0], parti)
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

    # sopra: cuscino, coperta stesa con il risvolto del lenzuolo
    xc = -L / 2 + 0.26
    parti.append(C.box('cuscino_a', (0.34, W - 0.24, 0.11), (xc, 0, sopra + 0.045), 'lenzuolo', smussa=0.05, seg=4, rot=(0, 0, math.radians(4))))
    lc = L - 0.52
    x0c = L / 2 - 0.035 - lc / 2
    parti.append(C.box('coperta_a', (lc, W - 0.07, 0.10), (x0c, 0, sopra - 0.025), 'coperta', smussa=0.03, seg=3))
    parti.append(C.box('risvolto_a', (0.13, W - 0.06, 0.106), (x0c - lc / 2 + 0.05, 0, sopra - 0.02), 'lenzuolo', smussa=0.03, seg=3))
    # sotto: cuscino e coperta piegata ai piedi
    parti.append(C.box('cuscino_b', (0.34, W - 0.24, 0.11), (xc, 0, sotto + 0.045), 'lenzuolo', smussa=0.05, seg=4, rot=(0, 0, math.radians(-3))))
    parti.append(C.box('coperta_b', (0.36, W - 0.26, 0.11), (L / 2 - 0.3, 0, sotto + 0.05), 'coperta', smussa=0.035, seg=3, rot=(0, 0, math.radians(-5))))
    parti.append(C.box('coperta_b_bordo', (0.365, W - 0.255, 0.02), (L / 2 - 0.3, 0, sotto + 0.05), 'coperta_bordo', smussa=0.008, rot=(0, 0, math.radians(-5))))

    letto = C.unisci('B1_LettoACastello', parti)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('pavimento', (-1.25, -0.95, -0.08), (1.25, 0.75, 0), 'pavimento', smussa=0.02))
        # angolo di cella: muro di fondo e muro di testa, con lo zoccolo dipinto
        cont.append(C.box_da('muro_fondo', (-1.25, 0.5, 0), (1.25, 0.62, 2.3), 'intonaco', smussa=0.01))
        cont.append(C.box_da('muro_testa', (-1.25, -0.95, 0), (-1.13, 0.62, 2.3), 'intonaco', smussa=0.01))
        cont.append(C.box_da('zoccolo_fondo', (-1.13, 0.494, 0), (1.25, 0.5, 1.2), 'zoccolo', smussa=0))
        cont.append(C.box_da('zoccolo_testa', (-1.13, -0.95, 0), (-1.124, 0.494, 1.2), 'zoccolo', smussa=0))

    return {
        'nome': NOME, 'radici': [letto], 'contorno': cont,
        'viste': [dict(nome='', azimut=38, quota=20, lente=50, inquadra=[letto] + cont, margine=0.94, lato=(1200, 1100))],
    }
