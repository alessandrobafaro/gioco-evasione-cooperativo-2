# D1 · Banco da falegname dell'officina, con la morsa davanti a sinistra.
# Dalla pianta: 2,60 × 0,90 m (quattro banchi uguali); piano di faggio lamellare spesso 8 cm a 0,88 m, gambe robuste
# con le traverse, ripiano sotto, la fila dei fori per i cani lungo il bordo davanti, un cassetto.
#
# Oggetti per il gioco:
#   D1_Banco       origine a terra al centro dell'ingombro, davanti verso -Y (la morsa sporge 6 cm davanti al piano)
#     D1_Ganascia  ganascia mobile della morsa con la vite e la manovella, perno al centro della ganascia:
#                  si apre scorrendo lungo -Y da 0 a 0,20 m
#     D1_Cassetto  perno al centro del frontale: si apre scorrendo lungo -Y da 0 a 0,45 m
import math
import comune as C

NOME = 'D1-banco-falegname'
L, P, H = 2.60, 0.90, 0.88
SP = 0.08                       # spessore del piano
XM = -0.95                      # asse della morsa

C.colori({
    'd1_faggio':  ('#DDB37A', 0.70, 0),
    'd1_listello': ('#C99A62', 0.70, 0),
})


def costruisci(contorno=True):
    C.collezione('D1 Banco da falegname')
    p = []
    a, b = L / 2, P / 2
    # piano massiccio, con la fascia davanti più spessa e la vaschetta portattrezzi dietro
    p.append(C.box_da('piano', (-a, -b + 0.12, H - SP), (a, b - 0.2, H), 'd1_faggio', smussa=0.012, seg=2))
    p.append(C.box_da('fascia', (-a, -b, H - 0.14), (a, -b + 0.125, H), 'd1_listello', smussa=0.012, seg=2))
    p.append(C.box_da('vaschetta', (-a, b - 0.205, H - SP), (a, b, H - SP + 0.02), 'compensato', smussa=0.006, seg=1))
    p.append(C.box_da('vaschetta_sponda', (-a, b - 0.025, H - SP), (a, b, H + 0.04), 'd1_listello', smussa=0.008, seg=1))
    for s in (-1, 1):
        p.append(C.box_da(f'vaschetta_testa{s}', (s * (a - 0.025), b - 0.2, H - SP), (s * a, b, H + 0.04), 'd1_listello', smussa=0.008, seg=1))
    # nella vaschetta: matita, metro pieghevole e qualche chiodo
    p.append(C.box_da('metro', (0.2, b - 0.15, H - SP + 0.02), (0.45, b - 0.12, H - SP + 0.035), 'giallo_sicurezza', smussa=0.004, seg=1))
    p.append(C.cil('matita', 0.007, 0.18, (-0.4, b - 0.1, H - SP + 0.028), 'plastica_rossa', asse='X', seg=6))
    # fori quadri per i cani lungo la fascia
    for k in range(10):
        x = -0.65 + k * 0.2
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
    # sul ripiano: qualche tavola e una cassetta d'attrezzi
    for k in range(3):
        p.append(C.box_da(f'tavola{k}', (-1.0 + k * 0.01, -0.28 + k * 0.17, 0.3), (0.3 + k * 0.05, -0.14 + k * 0.17, 0.33), 'legno_chiaro', smussa=0.006, seg=1))
    p.append(C.box_da('cassetta', (0.55, -0.2, 0.3), (1.0, 0.1, 0.52), 'rosso_sicurezza', smussa=0.02, seg=2))
    p.append(C.box_da('cassetta_maniglia', (0.65, -0.06, 0.52), (0.9, -0.03, 0.56), 'plastica_nera', smussa=0.01, seg=1))
    # morsa: ganascia fissa nel bordo, guide e sede della vite
    p.append(C.box_da('ganascia_fissa', (XM - 0.2, -b - 0.005, H - 0.17), (XM + 0.2, -b + 0.03, H), 'd1_faggio', smussa=0.01, seg=1))
    for s in (-1, 1):
        p.append(C.box_da(f'guida{s}', (XM + s * 0.14 - 0.015, -b - 0.06, H - 0.15), (XM + s * 0.14 + 0.015, -b + 0.2, H - 0.12), 'ferro_scuro', smussa=0.004, seg=1))
    p.append(C.cil('madrevite', 0.04, 0.2, (XM, -b + 0.1, H - 0.1), 'ferro_scuro', asse='Y', seg=12))
    # cassetto: vano scuro sotto il piano, a destra
    p.append(C.box_da('vano_cassetto', (0.25, -b + 0.115, H - SP - 0.15), (0.95, -b + 0.13, H - SP - 0.005), 'legno_scuro', smussa=0, seg=1))
    p.append(C.box_da('guscio_cassetto', (0.23, -b + 0.12, H - SP - 0.17), (0.97, b - 0.12, H - SP), 'legno_chiaro', smussa=0.006, seg=1))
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
    r.append(C.box_da('frontale', (0.26, yc - 0.022, H - SP - 0.145), (0.94, yc, H - SP - 0.01), 'legno_chiaro', smussa=0.008, seg=2))
    r.append(C.box_da('cassa', (0.28, yc, H - SP - 0.14), (0.92, b - 0.15, H - SP - 0.03), 'compensato', smussa=0.004, seg=1))
    r.append(C.box_da('pomolo', (0.54, yc - 0.05, H - SP - 0.09), (0.66, yc - 0.022, H - SP - 0.06), 'ferro_scuro', smussa=0.01, seg=1))
    cassetto = C.unisci('D1_Cassetto', r, (0.6, yc - 0.011, H - SP - 0.0775))
    C.figlio(ganascia, banco)
    C.figlio(cassetto, banco)

    cont = []
    if contorno:
        cont = C.plastico(-1.6, -1.15, 1.6, 0.85, muri=('N', 'W'), alto=1.8, zoccolo=1.2)
        C.collezione('Anteprima (non si esporta)')
        # una tavola stretta nella morsa e due sgabelli, solo per l'anteprima
        cont.append(C.box_da('tavola_in_morsa', (XM - 0.5, -b - 0.012, H - 0.06), (XM + 0.45, -b + 0.012, H + 0.14), 'legno_chiaro', smussa=0.004, seg=1))
        cont.append(C.box_da('trucioli', (XM - 0.2, -b + 0.05, H), (XM + 0.25, -b + 0.2, H + 0.01), 'compensato', smussa=0.004, seg=1))

    yg0, yc0 = ganascia.location.y, cassetto.location.y

    def posa():
        ganascia.location.y = yg0 - 0.12
        cassetto.location.y = yc0 - 0.3

    tutti = [banco, ganascia, cassetto] + cont
    return {
        'nome': NOME, 'radici': [banco], 'contorno': cont, 'pezzi': {'ganascia': ganascia, 'cassetto': cassetto},
        'viste': [dict(nome='', azimut=30, quota=26, lente=50, posa=posa, inquadra=tutti, margine=0.95, lato=(1200, 1000))],
    }
