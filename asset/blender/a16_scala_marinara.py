# A16 · Scala alla marinara con gabbia di protezione: dal tetto basso dell'Ala B (+3,50) ai tetti alti (+7,00).
# Sale di 3,50 m lungo il muro; i montanti proseguono 1,00 m sopra il bordo e si piegano a pastorale sul tetto alto,
# così si scavalca il bordo tenendosi. Pioli ogni 29 cm, gabbia ad anelli da 2,20 m in su. Tutto in acciaio zincato.
#
# Oggetti per il gioco (uno solo, niente parti mobili):
#   A16_ScalaMarinara  origine sul muro (piano y = 0) ai piedi della scala, sul tetto basso; la scala sporge verso
#                      -Y (pioli a 20 cm dal muro, gabbia fino a 92 cm). Il bordo del tetto alto è a z = +3,50; le
#                      pastorali scendono sul tetto alto a y = +0,40.
import math
from mathutils import Vector
import comune as C

NOME = 'A16-scala-marinara'
H = 3.50                     # dislivello
XM = 0.24                    # asse dei montanti
YM = -0.20                   # distanza della scala dal muro
PASSO = 0.29


def asta(nome, p0, p1, r, mat, seg=10):
    """Tondino dritto da p0 a p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    ob = C.cil(nome, r, d.length, tuple((p0 + p1) / 2), mat, seg=seg)
    ob.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    return ob


def costruisci(contorno=True):
    C.collezione('A16 Scala alla marinara')
    p = []
    zt = H + 0.75             # dove il piatto diventa pastorale
    for s in (-1, 1):
        x = s * XM
        p.append(C.box_da(f'montante{s}', (x - 0.016, YM - 0.035, 0), (x + 0.016, YM + 0.035, zt), 'acciaio_zincato', smussa=0.006))
        p.append(C.box_da(f'piede{s}', (x - 0.05, YM - 0.06, 0), (x + 0.05, YM + 0.06, 0.012), 'acciaio_zincato', smussa=0.004))
        # pastorale: sale, scavalca il bordo e scende sul tetto alto
        p.append(C.tubo(f'pastorale{s}', [(x, YM, zt - 0.05), (x, YM, H + 0.98), (x, 0.08, H + 1.12), (x, 0.36, H + 0.85), (x, 0.40, H + 0.45), (x, 0.40, H + 0.02)], 0.022, 'acciaio_zincato'))
        p.append(C.box_da(f'piede_alto{s}', (x - 0.05, 0.34, H), (x + 0.05, 0.46, H + 0.012), 'acciaio_zincato', smussa=0.004))
        # staffe a muro con la piastra e i tasselli
        for z in (0.55, 1.75, 2.95):
            p.append(C.box_da(f'staffa{s}{z}', (x - 0.012, YM + 0.03, z - 0.025), (x + 0.012, -0.01, z + 0.025), 'acciaio_zincato', smussa=0.004))
            p.append(C.box_da(f'piastra{s}{z}', (x - 0.06, -0.012, z - 0.06), (x + 0.06, 0, z + 0.06), 'acciaio_zincato', smussa=0.004))
            for dz in (-0.035, 0.035):
                p.append(C.cil(f'tassello{s}{z}{dz}', 0.011, 0.012, (x + s * 0.035, -0.016, z + dz), 'ferro_scuro', asse='Y'))
    # pioli tondi, con la zigrinatura suggerita da due anelli
    n = int(H / PASSO)
    for k in range(1, n + 1):
        z = k * PASSO
        p.append(C.cil(f'piolo{k}', 0.017, 2 * XM, (0, YM, z), 'ferro_medio', asse='X', seg=10))
    # gabbia: anelli a ferro di cavallo e cinque correnti verticali
    za, zb = 2.20, H + 0.95
    anelli = [za + i * (zb - za) / 3 for i in range(4)]
    giro = [(-XM, YM), (-0.40, -0.44), (-0.33, -0.80), (0, -0.92), (0.33, -0.80), (0.40, -0.44), (XM, YM)]
    for i, z in enumerate(anelli):
        pts = [(x, y, z) for x, y in giro]
        p.append(C.tubo(f'anello{i}', pts, 0.016, 'acciaio_zincato'))
    for i, (x, y) in enumerate([(-0.395, -0.50), (-0.26, -0.86), (0, -0.92), (0.26, -0.86), (0.395, -0.50)]):
        p.append(C.box_da(f'corrente{i}', (x - 0.014, y - 0.014, za - 0.03), (x + 0.014, y + 0.014, zb + 0.03), 'acciaio_zincato', smussa=0.004))
    scala = C.unisci('A16_ScalaMarinara', p)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        # tetto basso, il muro dell'ala alta e il bordo del suo tetto con la copertina
        cont.append(C.box_da('tetto_basso', (-1.8, -2.0, -0.1), (1.8, 0, 0), 'pavimento', smussa=0.02))
        cont.append(C.box_da('muro_ala', (-1.8, 0, -0.1), (1.8, 1.6, H), 'intonaco', smussa=0.01))
        cont.append(C.box_da('zoccolo', (-1.8, -0.006, 0), (1.8, 0, 0.45), 'cemento_scuro', smussa=0))
        cont.append(C.box_da('copertina', (-1.85, -0.05, H), (1.85, 0.30, H + 0.08), 'cemento_scuro', smussa=0.01))
        cont.append(C.box_da('tetto_alto', (-1.8, 0.30, H), (1.8, 1.6, H + 0.02), 'pavimento', smussa=0.005))
        cont.append(C.manichino((1.0, -0.55, 0)))

    return {
        'nome': NOME, 'radici': [scala], 'contorno': cont,
        'viste': [dict(nome='', azimut=38, quota=14, lente=50, inquadra=[scala] + cont, margine=0.9, lato=(1100, 1100))],
    }
