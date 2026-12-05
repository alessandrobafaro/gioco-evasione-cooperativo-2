# C1 · Tavolo da quattro della mensa (Ala B), con i quattro sgabelli imbullonati al pavimento.
# Dalla pianta: piano 1,60 × 0,80 m, sgabelli Ø 0,34 m a ±0,40 m lungo il tavolo e a 0,75 m dal suo asse.
# Ingombro totale 1,60 × 1,84 m; piano a 0,75 m, sedili a 0,45 m. Niente si sposta: è tutto fissato a terra.
# Un solo oggetto, senza parti mobili:
#   C1_Tavolo   origine a terra al centro del tavolo; lunghezza lungo X, sgabelli davanti (-Y) e dietro (+Y)
import math
import comune as C

NOME = 'C1-tavolo-mensa'
L, P, H = 1.60, 0.80, 0.75     # piano: lunghezza, profondità, quota
SG = (0.40, 0.75)              # sgabelli: distanza dal centro lungo X e lungo Y
RS, HS = 0.17, 0.45            # raggio e quota del sedile

C.colori({'c1_laminato': ('#D9CBB0', 0.55, 0)})


def _flangia(nome, x, y, r, parti, bulloni=4, a0=45):
    """Piastra tonda a terra con i bulloni grossi (si devono vedere: non si sposta niente)."""
    parti.append(C.cil(nome, r, 0.014, (x, y, 0.007), 'ferro_scuro', smussa=0.005, seg=12))
    for k in range(bulloni):
        a = math.radians(a0 + 360 * k / bulloni)
        rb = r - 0.028
        parti.append(C.cil(f'{nome}_bullone{k}', 0.013, 0.016, (x + rb * math.cos(a), y + rb * math.sin(a), 0.018), 'ferro_medio', seg=6))


def costruisci(contorno=True):
    C.collezione('C1 Tavolo della mensa')
    p = []
    # piano in laminato con il bordo scuro (il piano finisce 2 mm sopra il fondo del bordo: le due facce di sotto
    # sullo stesso piano si contenderebbero i pixel)
    p.append(C.box('piano', (L - 0.02, P - 0.02, 0.038), (0, 0, H - 0.019), 'c1_laminato', smussa=0.01, seg=2))
    p.append(C.box('bordo', (L, P, 0.032), (0, 0, H - 0.024), 'ferro_scuro', smussa=0.01, seg=2))
    # due gambe a colonna con la traversa sotto il piano e la flangia imbullonata
    for s in (-1, 1):
        x = s * 0.55
        p.append(C.cil(f'gamba{s}', 0.042, H - 0.08, (x, 0, (H - 0.08) / 2 + 0.01), 'ferro_scuro', smussa=0.01, seg=10))
        p.append(C.box(f'traversa{s}', (0.07, P - 0.12, 0.045), (x, 0, H - 0.058), 'ferro_scuro', smussa=0.012))
        _flangia(f'flangia{s}', x, 0, 0.11, p)
    # longherone che tiene insieme le due gambe
    p.append(C.box('longherone', (1.1, 0.05, 0.04), (0, 0, H - 0.058), 'ferro_scuro', smussa=0.012))
    # quattro sgabelli: colonna, sedile tondo con l'orlo e flangia a terra
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * SG[0], sy * SG[1]
            n = f'{sx}{sy}'
            p.append(C.cil(f'colonna{n}', 0.034, HS - 0.05, (x, y, (HS - 0.05) / 2 + 0.01), 'ferro_scuro', smussa=0.008, seg=10))
            p.append(C.cil(f'sotto{n}', 0.09, 0.03, (x, y, HS - 0.055), 'ferro_scuro', smussa=0.008, seg=12))
            p.append(C.cil(f'sedile{n}', RS, 0.05, (x, y, HS - 0.02), 'plastica_blu', smussa=0.018, seg=18))
            _flangia(f'flangia{n}', x, y, 0.085, p, bulloni=3, a0=90)

    tavolo = C.unisci('C1_Tavolo', p, (0, 0, 0))

    cont = []
    if contorno:
        cont = C.plastico(-1.05, -1.12, 1.05, 1.12, muri=('N', 'W'), alto=1.6, zoccolo=1.0)
        # un vassoio col pranzo, solo per l'anteprima
        C.collezione('Anteprima (non si esporta)')
        v = []
        v.append(C.box('vassoio', (0.44, 0.32, 0.02), (0, 0, 0.012), 'plastica_grigia', smussa=0.008))
        v.append(C.cil('piatto', 0.1, 0.02, (-0.08, 0.0, 0.03), 'ceramica', smussa=0.006, seg=20))
        v.append(C.cil('pasta', 0.075, 0.025, (-0.08, 0.0, 0.04), 'cibo', smussa=0.012, seg=16))
        v.append(C.box('pane', (0.1, 0.06, 0.05), (0.12, 0.07, 0.035), 'pane', smussa=0.022, seg=3))
        v.append(C.cil('bicchiere', 0.03, 0.09, (0.13, -0.08, 0.065), 'plastica_bianca', smussa=0.004, r2=0.035, seg=12))
        vas = C.unisci('vassoio_anteprima', v, (0, 0, 0))
        vas.location = (-SG[0], -0.22, H + 0.001)
        vas.rotation_euler.z = math.radians(6)
        cont.append(vas)

    return {
        'nome': NOME, 'radici': [tavolo], 'contorno': cont,
        'viste': [dict(nome='', azimut=32, quota=36, lente=50, inquadra=[tavolo] + cont, margine=0.94, lato=(1200, 1000))],
    }
