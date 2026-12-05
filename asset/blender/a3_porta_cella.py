# A3 · Porta della cella: telaio, blindo con sportello e cancello a sbarre (il simbolo "bd" delle piante).
# Vano 0,90 × 2,10 m in un muro da 20 cm. Il blindo sta sul lato della sala comune (+Y) e si apre verso fuori;
# il cancello sta sul lato della cella (-Y) e si apre verso dentro. Lo sportello è incernierato in basso:
# aperto fa da mensola, ed è da lì che passano i vassoi (e gli oggetti).
# Nel gioco (gioco/src/edificio/muri.gd, _solo_inferriata) il blindo e le sue cerniere sul telaio si tolgono e il
# modello si gira: il cancello sta dalla parte del corridoio e si apre verso il corridoio; il numero della cella sta su
# una targhetta sul muro sopra il vano.
#
# Oggetti per il gioco, tutti figli del telaio:
#   A3_Telaio     origine a terra al centro del vano
#   A3_Blindo     perno sull'asse delle cerniere; si apre ruotando su Z da 0 a +100°
#   A3_Sportello  figlio del blindo, perno sull'orlo basso; si apre ruotando su X da 0 a -90°
#   A3_Numero     figlio del blindo: la scritta della targhetta («A 12»), origine al suo centro; il gioco la
#                 sostituisce con il numero della cella
#   A3_Cancello   perno sull'asse delle sue cerniere; si apre ruotando su Z da 0 a -100°
import math
import comune as C

NOME = 'A3-porta-cella'
LV, HV = 0.90, 2.10            # vano
MURO = 0.20
PB = (-0.50, 0.205)            # perno del blindo (x, y)
PC = (-0.475, -0.145)          # perno del cancello
SP = (-0.18, 0.18, 1.12, 1.36)  # foro dello sportello: x0, x1, z0, z1


def _telaio():
    p = []
    a = LV / 2
    for s in (-1, 1):
        p.append(C.box_da(f'stipite{s}', (s * a, -0.115, 0), (s * (a + 0.08), 0.13, HV + 0.08), 'ferro_scuro', smussa=0.01))
        p.append(C.box_da(f'cornice{s}', (s * (a + 0.08), 0.10, 0), (s * (a + 0.12), 0.13, HV + 0.12), 'ferro_scuro', smussa=0.008))
    p.append(C.box_da('architrave', (-a - 0.08, -0.115, HV), (a + 0.08, 0.13, HV + 0.08), 'ferro_scuro', smussa=0.01))
    p.append(C.box_da('cornice_alta', (-a - 0.12, 0.10, HV + 0.08), (a + 0.12, 0.13, HV + 0.12), 'ferro_scuro', smussa=0.008))
    p.append(C.box_da('soglia', (-a, -0.10, 0), (a, 0.10, 0.015), 'ferro_medio', smussa=0.004))
    # metà fisse delle cerniere del blindo, con la loro aletta
    for z in (0.22, 1.02, 1.82):
        p.append(C.cil(f'cern_b{z}', 0.026, 0.06, (PB[0], PB[1], z + 0.03), 'ferro_scuro', smussa=0.006))
        p.append(C.box_da(f'aletta_b{z}', (-a - 0.09, 0.12, z + 0.005), (PB[0], PB[1] + 0.01, z + 0.055), 'ferro_scuro', smussa=0.004))
    # metà fisse delle cerniere del cancello
    for z in (0.28, 1.0, 1.75):
        p.append(C.cil(f'cern_c{z}', 0.022, 0.055, (PC[0], PC[1], z + 0.0275), 'ferro_scuro', smussa=0.005))
    # riscontri dei catenacci sul lato della serratura
    for z in (0.35, 1.85):
        p.append(C.box_da(f'riscontro{z}', (a + 0.04, 0.13, z - 0.035), (a + 0.11, 0.165, z + 0.035), 'ferro_scuro', smussa=0.006))
    return C.unisci('A3_Telaio', p, (0, 0, 0))


def _blindo():
    p = []
    x0, x1, y0, y1 = -0.48, 0.48, 0.135, 0.195
    anta = C.box_da('anta', (x0, y0, 0.012), (x1, y1, HV + 0.05), 'verde_blindo', smussa=0.012, seg=3)
    C.buca(anta, 'foro_sportello', (SP[1] - SP[0], 0.2, SP[3] - SP[2]), (0, 0.165, (SP[2] + SP[3]) / 2))
    p.append(anta)
    # cornice in rilievo e borchie
    b, yr = 0.07, (y1, y1 + 0.016)
    zt = HV + 0.05
    for nome, q0, q1 in (('sx', (x0, 0.012), (x0 + b, zt)), ('dx', (x1 - b, 0.012), (x1, zt)),
                         ('basso', (x0 + b, 0.012), (x1 - b, 0.012 + b)), ('alto', (x0 + b, zt - b), (x1 - b, zt))):
        p.append(C.box_da(f'fascia_{nome}', (q0[0], yr[0], q0[1]), (q1[0], yr[1], q1[1]), 'verde_blindo', smussa=0.007))
    borchie = [(x0 + b / 2, 0.012 + 0.12 + k * 0.31) for k in range(7)] + [(x1 - b / 2, 0.012 + 0.12 + k * 0.31) for k in range(7)]
    borchie += [(x, z) for z in (0.012 + b / 2, zt - b / 2) for x in (-0.24, 0, 0.24)]
    for i, (x, z) in enumerate(borchie):
        p.append(C.sfera(f'borchia{i}', 0.013, (x, yr[1], z), 'ferro_scuro', seg=10, scala=(1, 0.6, 1)))
    # cornice dello sportello
    m = 0.035
    for nome, q0, q1 in (('sx', (SP[0] - m, SP[2] - m), (SP[0], SP[3] + m)), ('dx', (SP[1], SP[2] - m), (SP[1] + m, SP[3] + m)),
                         ('alto', (SP[0], SP[3]), (SP[1], SP[3] + m))):
        p.append(C.box_da(f'orlo_{nome}', (q0[0], yr[0], q0[1]), (q1[0], yr[1], q1[1]), 'ferro_scuro', smussa=0.006))
    # serratura grossa con il buco della chiave
    p.append(C.box_da('serratura', (0.27, y1, 0.90), (0.43, y1 + 0.045, 1.08), 'ferro_medio', smussa=0.012, seg=3))
    p.append(C.cil('toppa', 0.014, 0.012, (0.35, y1 + 0.047, 1.01), 'inchiostro', asse='Y'))
    p.append(C.box('toppa_fessura', (0.012, 0.012, 0.035), (0.35, y1 + 0.047, 0.985), 'inchiostro', smussa=0))
    # maniglione verticale
    p.append(C.tubo('maniglione', [(0.39, y1 + 0.01, 1.16), (0.39, y1 + 0.07, 1.2), (0.39, y1 + 0.075, 1.42), (0.39, y1 + 0.01, 1.46)], 0.016, 'ferro_scuro'))
    for z in (1.16, 1.46):
        p.append(C.cil(f'rosetta{z}', 0.026, 0.012, (0.39, y1 + 0.006, z), 'ferro_scuro', asse='Y', smussa=0.004))
    # due catenacci: piastra, chiavistello e pomolo
    for z in (0.35, 1.85):
        p.append(C.box_da(f'piastra{z}', (0.26, y1, z - 0.035), (0.44, y1 + 0.014, z + 0.035), 'ferro_scuro', smussa=0.005))
        p.append(C.cil(f'chiavistello{z}', 0.014, 0.28, (0.39, y1 + 0.028, z), 'ferro_medio', asse='X', smussa=0.004))
        p.append(C.cil(f'pomolo_asta{z}', 0.008, 0.05, (0.31, y1 + 0.05, z), 'ferro_medio', asse='Y'))
        p.append(C.sfera(f'pomolo{z}', 0.017, (0.31, y1 + 0.078, z), 'ferro_medio', seg=12))
    # spioncino e targhetta con il numero della cella
    p.append(C.cil('spioncino', 0.024, 0.02, (0, y1 + 0.01, 1.6), 'ottone', asse='Y', smussa=0.005))
    p.append(C.cil('spioncino_lente', 0.011, 0.022, (0, y1 + 0.012, 1.6), 'lente', asse='Y'))
    p.append(C.box_da('targhetta', (-0.13, y1 + 0.016, 1.79), (0.13, y1 + 0.028, 1.93), 'targhetta', smussa=0.008))
    # il numero è un oggetto a sé (A3_Numero, figlio del blindo): il gioco ci mette il numero della cella
    numero = C.testo('A3_Numero', 'A 12', 0.09, 0.006, (0, y1 + 0.03, 1.86), (math.pi / 2, 0, math.pi), 'inchiostro', grassetto=0.0015)
    # metà mobili delle cerniere
    for z in (0.22, 1.02, 1.82):
        p.append(C.cil(f'cern{z}', 0.026, 0.075, (PB[0], PB[1], z + 0.06 + 0.0375), 'ferro_scuro', smussa=0.006))
        p.append(C.box_da(f'bandella{z}', (PB[0], y1 - 0.01, z + 0.065), (x0 + 0.1, y1 + 0.012, z + 0.13), 'ferro_scuro', smussa=0.004))
    blindo = C.unisci('A3_Blindo', p, (PB[0], PB[1], 0))

    # sportello: pannello con maniglietta, chiavistello e cerniera in basso
    q = []
    y = y1 + 0.016
    q.append(C.box_da('pannello', (SP[0] - 0.02, y, SP[2] - 0.02), (SP[1] + 0.02, y + 0.022, SP[3] + 0.02), 'verde_blindo', smussa=0.007, seg=3))
    q.append(C.box_da('pannello_rilievo', (SP[0] + 0.03, y + 0.022, SP[2] + 0.03), (SP[1] - 0.03, y + 0.03, SP[3] - 0.03), 'verde_blindo', smussa=0.004))
    q.append(C.cil('cerniera_sportello', 0.012, SP[1] - SP[0] + 0.02, (0, y + 0.011, SP[2] - 0.02), 'ferro_scuro', asse='X', smussa=0.003))
    q.append(C.box_da('chiavistello_sportello', (0.02, y + 0.022, SP[3] - 0.01), (0.14, y + 0.036, SP[3] + 0.035), 'ferro_medio', smussa=0.004))
    q.append(C.cil('presa', 0.01, 0.04, (-0.07, y + 0.042, SP[3] - 0.035), 'ferro_scuro', asse='Y'))
    q.append(C.sfera('presa_pomo', 0.018, (-0.07, y + 0.065, SP[3] - 0.035), 'ferro_scuro', seg=12))
    sportello = C.unisci('A3_Sportello', q, (0, y + 0.011, SP[2] - 0.02))
    C.figlio(numero, blindo)
    return blindo, sportello


def _cancello():
    p = []
    a = LV / 2
    y0, y1 = -0.17, -0.125
    ym = (y0 + y1) / 2
    z0, z1 = 0.025, HV - 0.02
    for nome, xa, xb in (('sx', -a + 0.005, -a + 0.055), ('dx', a - 0.055, a - 0.005)):
        p.append(C.box_da(f'montante_{nome}', (xa, y0, z0), (xb, y1, z1), 'ferro_scuro', smussa=0.01))
    for z in (z0, z1 - 0.05):
        p.append(C.box_da(f'traverso{z}', (-a + 0.005, y0, z), (a - 0.005, y1, z + 0.05), 'ferro_scuro', smussa=0.01))
    for z in (0.72, 1.42):
        p.append(C.box_da(f'piatto{z}', (-a + 0.005, y0 - 0.004, z), (a - 0.005, y1 + 0.004, z + 0.045), 'ferro_scuro', smussa=0.008))
    n = 6
    for k in range(n):
        x = -a + 0.055 + (LV - 0.11) * (k + 0.5) / n
        p.append(C.cil(f'sbarra{k}', 0.017, z1 - z0 - 0.04, (x, ym, (z0 + z1) / 2), 'ferro_scuro', seg=12))
    # serratura del cancello, con la toppa su tutti e due i lati; finisce 5 mm prima del filo del montante: a filo, la
    # sua testa e quella del montante sarebbero sullo stesso piano e si contenderebbero i pixel (z-fighting)
    p.append(C.box_da('serratura_c', (a - 0.13, y0 - 0.02, 0.94), (a - 0.01, y1 + 0.02, 1.16), 'ferro_medio', smussa=0.012, seg=3))
    for yy in (y0 - 0.022, y1 + 0.022):
        p.append(C.cil(f'toppa_c{yy}', 0.012, 0.01, (a - 0.07, yy, 1.06), 'inchiostro', asse='Y'))
    for z in (0.28, 1.0, 1.75):
        p.append(C.cil(f'cern_c{z}', 0.022, 0.07, (PC[0], PC[1], z + 0.055 + 0.035), 'ferro_scuro', smussa=0.005))
    return C.unisci('A3_Cancello', p, (PC[0], PC[1], 0))


def costruisci(contorno=True):
    C.collezione('A3 Porta della cella')
    telaio = _telaio()
    blindo, sportello = _blindo()
    cancello = _cancello()
    C.figlio(sportello, blindo)
    C.figlio(blindo, telaio)
    C.figlio(cancello, telaio)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        a = LV / 2 + 0.08
        cont.append(C.box_da('pavimento', (-1.5, -1.0, -0.08), (1.5, 1.45, 0), 'pavimento', smussa=0.02))
        muro = C.box_da('muro', (-1.5, -0.1, 0), (1.5, 0.1, 2.75), 'intonaco', smussa=0.01)
        C.buca(muro, 'vano', (2 * a, 0.4, HV + 0.08), (0, 0, (HV + 0.08) / 2))
        cont.append(muro)
        for s in (-1, 1):
            for lato in (-1, 1):
                x0, x1 = (-1.5, -a - 0.04) if lato < 0 else (a + 0.04, 1.5)
                cont.append(C.box_da(f'zoccolo{s}{lato}', (x0, s * 0.1, 0), (x1, s * 0.106, 1.2), 'zoccolo', smussa=0))

    def posa(b=0, s=0, c=0):
        def f():
            blindo.rotation_euler.z = math.radians(b)
            sportello.rotation_euler.x = math.radians(s)
            cancello.rotation_euler.z = math.radians(c)
        return f

    tutti = [telaio, blindo, sportello, cancello] + cont
    return {
        'nome': NOME, 'radici': [telaio], 'contorno': cont, 'pezzi': {'blindo': blindo, 'sportello': sportello, 'cancello': cancello},
        'viste': [
            dict(nome='chiusa', azimut=148, quota=14, lente=50, posa=posa(0, -90, 0), inquadra=tutti, margine=0.94, lato=(1000, 1100)),
            dict(nome='aperta', azimut=212, quota=14, lente=50, posa=posa(100, 0, 0), inquadra=tutti, margine=0.94, lato=(1000, 1100)),
        ],
    }
