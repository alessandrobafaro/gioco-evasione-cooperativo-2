# A25 · Torrino delle scale sul tetto (S1, S2, S3: ogni scala esce sul tetto da un torrino).
# Piccolo volume intonacato 3,40 × 4,00 m, alto 2,70 sul tetto più la soletta di copertura con lo sporto;
# porta d'uscita in lamiera con la pensilina e la lampada, bocchetta d'aerazione sul fianco, esalatore sul tetto.
# Dentro è vuoto (ci arriva l'ultima rampa della scala, che non fa parte del pezzo).
#
# Oggetti per il gioco:
#   A25_Torrino  origine a terra (piano del tetto) al centro dell'ingombro; la porta è sulla faccia -Y, spostata
#                verso +X (vano 0,90 × 2,10 con il centro a x = +0,75).
#     A25_Porta  figlio; perno sull'asse delle cerniere (x = +0,30, y = -2,025). Si apre verso fuori ruotando su Z
#                da 0 a -100°.
import math
import comune as C

NOME = 'A25-torrino-scale'
LX, LY, H = 3.40, 4.00, 2.70
SM = 0.25                    # spessore dei muri
XD, LD, HD = 0.75, 0.90, 2.10  # porta: centro, larghezza, altezza
C.colori({'a25_intonaco': ('#E2DACB', 0.9, 0)})


def costruisci(contorno=True):
    C.collezione('A25 Torrino delle scale')
    p = []
    ax, ay = LX / 2, LY / 2
    davanti = C.box_da('muro_davanti', (-ax, -ay, 0), (ax, -ay + SM, H), 'a25_intonaco', smussa=0.015)
    C.buca(davanti, 'vano', (LD, 0.8, HD), (XD, -ay + SM / 2, HD / 2 - 0.01))
    p.append(davanti)
    p.append(C.box_da('muro_dietro', (-ax, ay - SM, 0), (ax, ay, H), 'a25_intonaco', smussa=0.015))
    p.append(C.box_da('muro_sx', (-ax, -ay + SM, 0), (-ax + SM, ay - SM, H), 'a25_intonaco', smussa=0.015))
    p.append(C.box_da('muro_dx', (ax - SM, -ay + SM, 0), (ax, ay - SM, H), 'a25_intonaco', smussa=0.015))
    p.append(C.box_da('pavimento', (-ax + SM, -ay + SM, 0), (ax - SM, ay - SM, 0.02), 'cemento_scuro', smussa=0))
    # zoccolo scuro (guaina risvoltata), lasciando libero il vano della porta
    z = 0.30
    g = 0.02
    for nome, q0, q1 in (('d1', (-ax - g, -ay - g), (XD - LD / 2 - 0.07, -ay + 0.05)), ('d2', (XD + LD / 2 + 0.07, -ay - g), (ax + g, -ay + 0.05)),
                         ('r', (-ax - g, ay - 0.05), (ax + g, ay + g)), ('s', (-ax - g, -ay), (-ax + 0.05, ay)), ('e', (ax - 0.05, -ay), (ax + g, ay))):
        p.append(C.box_da(f'zoccolo_{nome}', (q0[0], q0[1], 0), (q1[0], q1[1], z), 'cemento_scuro', smussa=0.008))
    # soletta di copertura con lo sporto, gocciolatoio e copertina del bordino
    sp = 0.18
    p.append(C.box_da('soletta', (-ax - sp, -ay - sp, H), (ax + sp, ay + sp, H + 0.2), 'cemento', smussa=0.02))
    for nome, q0, q1 in (('d', (-ax - sp, -ay - sp), (ax + sp, -ay - sp + 0.12)), ('r', (-ax - sp, ay + sp - 0.12), (ax + sp, ay + sp)),
                         ('s', (-ax - sp, -ay - sp + 0.12), (-ax - sp + 0.12, ay + sp - 0.12)), ('e', (ax + sp - 0.12, -ay - sp + 0.12), (ax + sp, ay + sp - 0.12))):
        p.append(C.box_da(f'bordino_{nome}', (q0[0], q0[1], H + 0.2), (q1[0], q1[1], H + 0.34), 'cemento_scuro', smussa=0.012))
    p.append(C.box_da('guaina_tetto', (-ax - sp + 0.12, -ay - sp + 0.12, H + 0.2), (ax + sp - 0.12, ay + sp - 0.12, H + 0.215), 'asfalto', smussa=0))
    # esalatore sul tetto
    p.append(C.cil('esalatore', 0.07, 0.5, (-0.7, 0.8, H + 0.45), 'acciaio_zincato', seg=12))
    p.append(C.cil('cappello', 0.13, 0.05, (-0.7, 0.8, H + 0.72), 'acciaio_zincato', smussa=0.012, seg=12))
    p.append(C.cil('codolo', 0.04, 0.08, (-0.7, 0.8, H + 0.66), 'acciaio_zincato', seg=10))
    # telaio della porta e soglia
    a = LD / 2
    yf = -ay
    for nome, q0, q1 in (('sx', (XD - a - 0.07, 0), (XD - a, HD)), ('dx', (XD + a, 0), (XD + a + 0.07, HD)), ('alto', (XD - a - 0.07, HD), (XD + a + 0.07, HD + 0.07))):
        p.append(C.box_da(f'telaio_{nome}', (q0[0], yf - 0.03, q0[1]), (q1[0], yf + 0.06, q1[1]), 'ferro_scuro', smussa=0.008))
    p.append(C.box_da('soglia', (XD - a - 0.1, yf - 0.25, 0), (XD + a + 0.1, yf + 0.02, 0.06), 'cemento_scuro', smussa=0.012))
    # metà fisse delle cerniere
    xh, yh = XD - a, yf - 0.025
    for zc in (0.3, 1.05, 1.8):
        p.append(C.cil(f'cern{zc}', 0.022, 0.07, (xh, yh, zc + 0.035), 'ferro_scuro', smussa=0.005))
    # pensilina e lampada sopra la porta
    p.append(C.box_da('pensilina', (XD - 0.7, yf - 0.7, HD + 0.32), (XD + 0.7, yf, HD + 0.38), 'ferro_scuro', smussa=0.012))
    for s in (-1, 1):
        p.append(C.box_da(f'mensola{s}', (XD + s * 0.6 - 0.02, yf - 0.6, HD + 0.2), (XD + s * 0.6 + 0.02, yf, HD + 0.32), 'ferro_scuro', smussa=0.005))
    p.append(C.box_da('lampada_base', (XD - 0.1, yf - 0.05, HD + 0.12), (XD + 0.1, yf, HD + 0.27), 'plastica_grigia', smussa=0.02))
    p.append(C.box('lampada', (0.16, 0.08, 0.1), (XD, yf - 0.09, HD + 0.195), 'luce_gialla', smussa=0.03, seg=3))
    for dz in (-0.03, 0.03):
        p.append(C.cil(f'gabbia{dz}', 0.007, 0.2, (XD, yf - 0.135, HD + 0.195 + dz), 'ferro_scuro', asse='X', seg=6))
    # bocchetta d'aerazione sul fianco +X, in alto
    xb = ax
    p.append(C.box_da('bocchetta', (xb, -0.45, 1.7), (xb + 0.04, 0.45, 2.3), 'alluminio', smussa=0.012))
    for k in range(6):
        zl = 1.78 + k * 0.088
        al = C.box(f'aletta{k}', (0.05, 0.78, 0.05), (xb + 0.05, 0, zl), 'alluminio', smussa=0.004)
        al.rotation_euler.y = math.radians(-35)
        p.append(al)
    # pluviale dall'angolo della soletta
    p.append(C.cil('pluviale', 0.045, H + 0.15, (-ax - 0.08, -ay - 0.08 + 0.15, (H + 0.15) / 2), 'acciaio_zincato', seg=10))
    p.append(C.box_da('gomito', (-ax - 0.13, -ay - 0.03, 0.0), (-ax - 0.03, -ay + 0.2, 0.06), 'acciaio_zincato', smussa=0.01))
    torrino = C.unisci('A25_Torrino', p)

    q = []
    x0, x1 = xh, XD + a - 0.004
    y0, y1 = yf - 0.02, yf + 0.03
    q.append(C.box_da('anta', (x0 + 0.004, y0, 0.01), (x1, y1, HD - 0.005), 'verde_blindo', smussa=0.012, seg=3))
    for zc in (0.45, 1.6):
        q.append(C.box_da(f'nervatura{zc}', (x0 + 0.08, y0 - 0.012, zc - 0.04), (x1 - 0.08, y0, zc + 0.04), 'verde_blindo', smussa=0.006))
    q.append(C.box_da('rostro', (x1 - 0.13, y0 - 0.012, 0.95), (x1 - 0.05, y0, 1.25), 'ferro_medio', smussa=0.008))
    q.append(C.cil('cilindro', 0.016, 0.02, (x1 - 0.09, y0 - 0.022, 1.0), 'ottone', asse='Y'))
    q.append(C.cil('perno_maniglia', 0.012, 0.05, (x1 - 0.09, y0 - 0.035, 1.17), 'ferro_medio', asse='Y'))
    q.append(C.box_da('maniglia', (x1 - 0.25, y0 - 0.075, 1.155), (x1 - 0.08, y0 - 0.05, 1.185), 'ferro_medio', smussa=0.01))
    for zc in (0.3, 1.05, 1.8):
        q.append(C.cil(f'cern{zc}', 0.022, 0.07, (xh, yh, zc + 0.105), 'ferro_scuro', smussa=0.005))
        q.append(C.box_da(f'bandella{zc}', (xh, y0 - 0.006, zc + 0.08), (xh + 0.2, y0, zc + 0.13), 'ferro_scuro', smussa=0.003))
    porta = C.unisci('A25_Porta', q, (xh, yh, 0))
    C.figlio(porta, torrino)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('tetto', (-3.2, -4.0, -0.1), (3.0, 3.0, 0), 'pavimento', smussa=0.02))
        cont.append(C.manichino((-0.6, -2.9, 0)))

    def posa():
        porta.rotation_euler.z = math.radians(-75)

    return {
        'nome': NOME, 'radici': [torrino], 'contorno': cont, 'pezzi': {'porta': porta},
        'viste': [dict(nome='', azimut=32, quota=18, lente=50, posa=posa, inquadra=[torrino, porta] + cont, margine=0.9, lato=(1300, 1100))],
    }
