# D1 · Banco da falegname dell'officina, con la morsa davanti a sinistra.
# Dalla pianta: 1,60 × 0,80 m (quattro banchi uguali in fila contro il muro sud, ognuno col suo sgabello e la sua
# plafoniera); piano di faggio lamellare spesso 8 cm a 0,88 m, gambe robuste con le traverse, ripiano sotto, la
# vaschetta portattrezzi dietro, la fila dei fori per i cani lungo il bordo davanti, un cassetto a destra.
# Sul banco non c'è niente di disegnato: gli attrezzi che ci stanno (la pialla, il morsetto, la carta vetrata) sono
# oggetti del gioco (gioco/dati/oggetti.json), che si prendono e si rimettono.
#
# Oggetti per il gioco:
#   D1_Banco       origine a terra al centro dell'ingombro, davanti verso -Y (la morsa sporge 6 cm davanti al piano)
#     D1_Ganascia  ganascia mobile della morsa con la vite e la manovella, perno al centro della ganascia:
#                  si apre scorrendo lungo -Y da 0 a 0,20 m
#     D1_Cassetto  perno al centro del frontale: si apre scorrendo lungo -Y da 0 a 0,35 m. Cassa vuota, aperta in alto.
import math
import comune as C

NOME = 'D1-banco-falegname'
L, P, H = 1.60, 0.80, 0.88
SP = 0.08                       # spessore del piano
XM = -0.45                      # asse della morsa (le guide restano fuori dalla gamba)
XC0, XC1 = 0.06, 0.58           # cassetto (frontale)

C.colori({
    'd1_faggio':  ('#DDB37A', 0.70, 0),
    'd1_listello': ('#C99A62', 0.70, 0),
})


def _cornice(nome, p0, p1, sp, mat, smussa, seg=2):
    """Pareti di una scatola: parallelepipedo smussato fuori e forato da parte a parte lungo Z (pareti spesse sp).
    Il foro viene dopo lo smusso, così gli spigoli di fuori restano tondi e le pareti sottili non si rovinano."""
    ob = C.box_da(nome, p0, p1, mat, smussa=smussa, seg=seg)
    C.buca(ob, nome + '_vuoto', (abs(p1[0] - p0[0]) - 2 * sp, abs(p1[1] - p0[1]) - 2 * sp, abs(p1[2] - p0[2]) + 0.2),
           ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2, (p0[2] + p1[2]) / 2))
    ob.modifiers.move(0, len(ob.modifiers) - 1)
    return ob


def costruisci(contorno=True):
    C.collezione('D1 Banco da falegname')
    p = []
    a, b = L / 2, P / 2
    # piano massiccio, con la fascia davanti più spessa e la vaschetta portattrezzi dietro
    p.append(C.box_da('piano', (-a, -b + 0.12, H - SP), (a, b - 0.2, H), 'd1_faggio', smussa=0.012, seg=2))
    p.append(C.box_da('fascia', (-a, -b, H - 0.14), (a, -b + 0.125, H), 'd1_listello', smussa=0.012, seg=2))
    # il fondo della vaschetta è 2 mm più stretto dietro e ai lati, così le sue facce restano dentro sponda e teste
    p.append(C.box_da('vaschetta', (-a + 0.002, b - 0.205, H - SP), (a - 0.002, b - 0.002, H - SP + 0.02), 'compensato', smussa=0.006, seg=1))
    # sponda e teste cominciano 2 mm sopra il fondo della vaschetta, dentro il suo spessore: con i fondi sullo stesso
    # piano i due legni si contendevano i pixel
    # (sponda e teste arrivano 3 cm sopra il piano: contro il muro sud, sotto il davanzale delle finestre)
    p.append(C.box_da('vaschetta_sponda', (-a, b - 0.025, H - SP + 0.002), (a, b, H + 0.03), 'd1_listello', smussa=0.008, seg=1))
    for s in (-1, 1):
        p.append(C.box_da(f'vaschetta_testa{s}', (s * (a - 0.025), b - 0.2, H - SP + 0.002), (s * a, b, H + 0.03), 'd1_listello', smussa=0.008, seg=1))
    # fori quadri per i cani lungo la fascia, a destra della morsa
    for k in range(5):
        x = -0.15 + k * 0.2
        p.append(C.box_da(f'foro{k}', (x - 0.012, -b + 0.04, H - 0.002), (x + 0.012, -b + 0.064, H + 0.001), 'legno_scuro', smussa=0))
    # gambe, traverse e ripiano
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (a - 0.12), sy * (b - 0.1)
            p.append(C.box_da(f'gamba{sx}{sy}', (x - 0.045, y - 0.045, 0), (x + 0.045, y + 0.045, H - SP), 'legno_chiaro', smussa=0.012, seg=2))
        p.append(C.box_da(f'piede{sx}', (sx * (a - 0.12) - 0.055, -b + 0.04, 0), (sx * (a - 0.12) + 0.055, b - 0.04, 0.09), 'legno_scuro', smussa=0.015, seg=2))
        p.append(C.box_da(f'traversa_alta{sx}', (sx * (a - 0.12) - 0.035, -b + 0.06, H - SP - 0.09), (sx * (a - 0.12) + 0.035, b - 0.06, H - SP), 'legno_chiaro', smussa=0.01, seg=1))
    for sy in (-1, 1):
        p.append(C.box_da(f'correntino{sy}', (-a + 0.12, sy * (b - 0.1) - 0.025, 0.2), (a - 0.12, sy * (b - 0.1) + 0.025, 0.28), 'legno_chiaro', smussa=0.01, seg=1))
    p.append(C.box_da('ripiano', (-a + 0.16, -b + 0.1, 0.28), (a - 0.16, b - 0.1, 0.3), 'compensato', smussa=0.005, seg=1))
    # morsa: ganascia fissa nel bordo, guide e sede della vite
    p.append(C.box_da('ganascia_fissa', (XM - 0.2, -b - 0.005, H - 0.17), (XM + 0.2, -b + 0.03, H), 'd1_faggio', smussa=0.01, seg=1))
    for s in (-1, 1):
        p.append(C.box_da(f'guida{s}', (XM + s * 0.14 - 0.015, -b - 0.06, H - 0.15), (XM + s * 0.14 + 0.015, -b + 0.2, H - 0.12), 'ferro_scuro', smussa=0.004, seg=1))
    # la madrevite comincia 3 mm dentro la fascia (a filo, la sua testa e il davanti della fascia erano sullo stesso piano)
    p.append(C.cil('madrevite', 0.04, 0.197, (XM, -b + 0.1015, H - 0.1), 'ferro_scuro', asse='Y', seg=12))
    # cassetto: vano scuro sotto il piano, a destra
    p.append(C.box_da('vano_cassetto', (XC0 - 0.01, -b + 0.115, H - SP - 0.15), (XC1 + 0.01, -b + 0.13, H - SP - 0.005), 'legno_scuro', smussa=0, seg=1))
    p.append(C.box_da('guscio_cassetto', (XC0 - 0.03, -b + 0.12, H - SP - 0.17), (XC1 + 0.03, b - 0.12, H - SP), 'legno_chiaro', smussa=0.006, seg=1))
    banco = C.unisci('D1_Banco', p, (0, 0, 0))

    # ganascia mobile con la vite e la manovella a T
    q = []
    yg = -b - 0.035
    q.append(C.box_da('ganascia', (XM - 0.2, yg - 0.03, H - 0.17), (XM + 0.2, yg + 0.03, H), 'd1_faggio', smussa=0.012, seg=2))
    q.append(C.cil('vite', 0.022, 0.32, (XM, yg + 0.1, H - 0.1), 'ferro_medio', asse='Y', seg=10))
    q.append(C.cil('mozzo', 0.04, 0.06, (XM, yg - 0.06, H - 0.1), 'ferro_scuro', asse='Y', smussa=0.008, seg=12))
    q.append(C.cil('manovella', 0.016, 0.36, (XM, yg - 0.07, H - 0.1), 'legno_scuro', asse='X', seg=8))
    for s in (-1, 1):
        q.append(C.sfera(f'pomo{s}', 0.028, (XM + s * 0.18, yg - 0.07, H - 0.1), 'legno_scuro', seg=10))
        q.append(C.cil(f'guida_m{s}', 0.014, 0.26, (XM + s * 0.14, yg + 0.11, H - 0.135), 'ferro_medio', asse='Y', seg=8))
    ganascia = C.unisci('D1_Ganascia', q, (XM, yg, H - 0.085))

    # cassetto
    r = []
    yc = -b + 0.115
    r.append(C.box_da('frontale', (XC0, yc - 0.022, H - SP - 0.145), (XC1, yc, H - SP - 0.01), 'legno_chiaro', smussa=0.008, seg=2))
    # cassa aperta in alto: fondo e tre sponde
    zf, zs = H - SP - 0.14, H - SP - 0.03
    xa, xb, yr = XC0 + 0.02, XC1 - 0.02, b - 0.15
    # la cassa entra 3 mm nel frontale: con il davanti sul dietro del frontale, era sullo stesso piano del vano scuro
    r.append(C.box_da('cassa_fondo', (xa, yc - 0.003, zf), (xb, yr, zf + 0.012), 'compensato', smussa=0.003, seg=1))
    for nome, q0, q1 in (('cassa_sx', (xa, yc - 0.003, zf), (xa + 0.012, yr, zs)), ('cassa_dx', (xb - 0.012, yc - 0.003, zf), (xb, yr, zs)),
                         ('cassa_retro', (xa, yr - 0.012, zf), (xb, yr, zs))):
        r.append(C.box_da(nome, (q0[0], q0[1], q0[2]), (q1[0], q1[1], q1[2]), 'compensato', smussa=0))
    xm = (XC0 + XC1) / 2
    r.append(C.box_da('pomolo', (xm - 0.06, yc - 0.05, H - SP - 0.09), (xm + 0.06, yc - 0.022, H - SP - 0.06), 'ferro_scuro', smussa=0.01, seg=1))
    cassetto = C.unisci('D1_Cassetto', r, (xm, yc - 0.011, H - SP - 0.0775))
    C.figlio(ganascia, banco)
    C.figlio(cassetto, banco)

    cont = []
    if contorno:
        cont = C.plastico(-1.1, -1.05, 1.1, 0.44, muri=('N', 'W'), alto=1.8, zoccolo=1.2)
        C.collezione('Anteprima (non si esporta)')
        # una tavola stretta nella morsa e due sgabelli, solo per l'anteprima
        cont.append(C.box_da('tavola_in_morsa', (XM - 0.5, -b - 0.012, H - 0.06), (XM + 0.45, -b + 0.012, H + 0.14), 'legno_chiaro', smussa=0.004, seg=1))
        cont.append(C.box_da('trucioli', (XM - 0.2, -b + 0.05, H), (XM + 0.25, -b + 0.2, H + 0.01), 'compensato', smussa=0.004, seg=1))

    yg0, yc0 = ganascia.location.y, cassetto.location.y

    def posa():
        ganascia.location.y = yg0 - 0.12
        cassetto.location.y = yc0 - 0.2

    def posa_aperto():
        posa()
        cassetto.location.y = yc0 - 0.33

    tutti = [banco, ganascia, cassetto] + cont
    return {
        'nome': NOME, 'radici': [banco], 'contorno': cont,
        'pezzi': {'ganascia': ganascia, 'cassetto': cassetto},
        'viste': [dict(nome='', azimut=30, quota=26, lente=50, posa=posa, inquadra=tutti, margine=0.95, lato=(1200, 1000)),
                  dict(nome='aperto', azimut=24, quota=38, lente=50, posa=posa_aperto, inquadra=[banco, ganascia, cassetto],
                       margine=0.92, lato=(1200, 1000))],
    }
