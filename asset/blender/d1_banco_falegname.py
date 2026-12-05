# D1 · Banco da falegname dell'officina, con la morsa davanti a sinistra.
# Dalla pianta: 2,60 × 0,90 m (quattro banchi uguali); piano di faggio lamellare spesso 8 cm a 0,88 m, gambe robuste
# con le traverse, ripiano sotto, la fila dei fori per i cani lungo il bordo davanti, un cassetto.
#
# Oggetti per il gioco:
#   D1_Banco       origine a terra al centro dell'ingombro, davanti verso -Y (la morsa sporge 6 cm davanti al piano)
#     D1_Ganascia  ganascia mobile della morsa con la vite e la manovella, perno al centro della ganascia:
#                  si apre scorrendo lungo -Y da 0 a 0,20 m
#     D1_Cassetto  perno al centro del frontale: si apre scorrendo lungo -Y da 0 a 0,45 m. Cassa aperta in alto, con
#                  la squadra, uno scalpello e la matita da falegname.
#     D1_Cassetta  la cassetta degli attrezzi rossa sul ripiano (0,45 × 0,30 × 0,26 m), da prendere: origine al centro
#                  della faccia di sotto, in (0,775, -0,05, 0,30). Dentro martello e cacciavite.
#       D1_CoperchioCassetta  figlio della cassetta, perno sull'asse delle cerniere (orlo di dietro, y = +0,10 e
#                  z = +0,45 rispetto al banco): si apre ruotando su X da 0 a -110°. Sul ripiano non c'è posto per
#                  aprirlo (sopra c'è il cassetto): la cassetta si tira fuori prima.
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


def _cornice(nome, p0, p1, sp, mat, smussa, seg=2):
    """Pareti di una scatola: parallelepipedo smussato fuori e forato da parte a parte lungo Z (pareti spesse sp).
    Il foro viene dopo lo smusso, così gli spigoli di fuori restano tondi e le pareti sottili non si rovinano."""
    ob = C.box_da(nome, p0, p1, mat, smussa=smussa, seg=seg)
    C.buca(ob, nome + '_vuoto', (abs(p1[0] - p0[0]) - 2 * sp, abs(p1[1] - p0[1]) - 2 * sp, abs(p1[2] - p0[2]) + 0.2),
           ((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2, (p0[2] + p1[2]) / 2))
    ob.modifiers.move(0, len(ob.modifiers) - 1)
    return ob


def _cassetta():
    """Cassetta degli attrezzi di plastica rossa: corpo aperto in alto e coperchio con la maniglia."""
    x0, x1, y0, y1, z0, zc, z1 = 0.55, 1.0, -0.2, 0.1, 0.3, 0.45, 0.52
    p = []
    p.append(_cornice('corpo', (x0, y0, z0 + 0.01), (x1, y1, zc), 0.012, 'rosso_sicurezza', 0.02))
    p.append(C.box_da('fondo', (x0, y0, z0), (x1, y1, z0 + 0.03), 'rosso_sicurezza', smussa=0.012, seg=1))
    # chiusure davanti (metà fisse) e cerniere dietro
    for x in (x0 + 0.08, x1 - 0.08):
        p.append(C.box_da(f'chiusura{x}', (x - 0.025, y0 - 0.012, zc - 0.05), (x + 0.025, y0, zc - 0.005), 'plastica_nera', smussa=0))
    # dentro: martello e cacciavite
    zi = z0 + 0.03
    p.append(C.box_da('martello_manico', (x0 + 0.05, -0.1, zi), (x1 - 0.1, -0.07, zi + 0.03), 'legno_scuro', smussa=0.008, seg=1))
    # la testa entra 3 mm nel fondo: con il manico posato sullo stesso piano, i due fondi si contendevano i pixel
    p.append(C.box_da('martello_testa', (x1 - 0.12, -0.15, zi - 0.003), (x1 - 0.08, -0.02, zi + 0.04), 'ferro_scuro', smussa=0.006, seg=1))
    p.append(C.cil('cacciavite_manico', 0.016, 0.1, (x0 + 0.1, 0.03, zi + 0.016), 'plastica_gialla', asse='X', seg=8))
    p.append(C.cil('cacciavite_lama', 0.005, 0.16, (x0 + 0.23, 0.03, zi + 0.016), 'acciaio_anello', asse='X', seg=6))
    cassetta = C.unisci('D1_Cassetta', p, ((x0 + x1) / 2, (y0 + y1) / 2, z0))

    q = []
    q.append(_cornice('bordo', (x0, y0, zc), (x1, y1, z1 - 0.02), 0.012, 'rosso_sicurezza', 0.012))
    q.append(C.box_da('cielo', (x0, y0, z1 - 0.03), (x1, y1, z1), 'rosso_sicurezza', smussa=0.014, seg=2))
    q.append(C.box_da('maniglia', (0.65, -0.06, z1), (0.9, -0.03, z1 + 0.04), 'plastica_nera', smussa=0.01, seg=1))
    for x in (x0 + 0.08, x1 - 0.08):
        q.append(C.box_da(f'linguetta{x}', (x - 0.02, y0 - 0.016, zc - 0.03), (x + 0.02, y0 - 0.004, zc + 0.03), 'plastica_nera', smussa=0))
        q.append(C.cil(f'cerniera{x}', 0.01, 0.06, (x, y1, zc), 'plastica_nera', asse='X', seg=8))
    coperchio = C.unisci('D1_CoperchioCassetta', q, ((x0 + x1) / 2, y1, zc))
    return cassetta, coperchio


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
    p.append(C.box_da('vaschetta_sponda', (-a, b - 0.025, H - SP + 0.002), (a, b, H + 0.04), 'd1_listello', smussa=0.008, seg=1))
    for s in (-1, 1):
        p.append(C.box_da(f'vaschetta_testa{s}', (s * (a - 0.025), b - 0.2, H - SP + 0.002), (s * a, b, H + 0.04), 'd1_listello', smussa=0.008, seg=1))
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
    # sul ripiano: qualche tavola (la cassetta degli attrezzi è un oggetto a parte)
    for k in range(3):
        p.append(C.box_da(f'tavola{k}', (-1.0 + k * 0.01, -0.28 + k * 0.17, 0.3), (0.3 + k * 0.05, -0.14 + k * 0.17, 0.33), 'legno_chiaro', smussa=0.006, seg=1))
    # morsa: ganascia fissa nel bordo, guide e sede della vite
    p.append(C.box_da('ganascia_fissa', (XM - 0.2, -b - 0.005, H - 0.17), (XM + 0.2, -b + 0.03, H), 'd1_faggio', smussa=0.01, seg=1))
    for s in (-1, 1):
        p.append(C.box_da(f'guida{s}', (XM + s * 0.14 - 0.015, -b - 0.06, H - 0.15), (XM + s * 0.14 + 0.015, -b + 0.2, H - 0.12), 'ferro_scuro', smussa=0.004, seg=1))
    # la madrevite comincia 3 mm dentro la fascia (a filo, la sua testa e il davanti della fascia erano sullo stesso piano)
    p.append(C.cil('madrevite', 0.04, 0.197, (XM, -b + 0.1015, H - 0.1), 'ferro_scuro', asse='Y', seg=12))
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
    # cassa aperta in alto: fondo e tre sponde
    zf, zs = H - SP - 0.14, H - SP - 0.03
    xa, xb, yr = 0.28, 0.92, b - 0.15
    # la cassa entra 3 mm nel frontale: con il davanti sul dietro del frontale, era sullo stesso piano del vano scuro
    r.append(C.box_da('cassa_fondo', (xa, yc - 0.003, zf), (xb, yr, zf + 0.012), 'compensato', smussa=0.003, seg=1))
    for nome, q0, q1 in (('cassa_sx', (xa, yc - 0.003, zf), (xa + 0.012, yr, zs)), ('cassa_dx', (xb - 0.012, yc - 0.003, zf), (xb, yr, zs)),
                         ('cassa_retro', (xa, yr - 0.012, zf), (xb, yr, zs))):
        r.append(C.box_da(nome, (q0[0], q0[1], q0[2]), (q1[0], q1[1], q1[2]), 'compensato', smussa=0))
    r.append(C.box_da('pomolo', (0.54, yc - 0.05, H - SP - 0.09), (0.66, yc - 0.022, H - SP - 0.06), 'ferro_scuro', smussa=0.01, seg=1))
    # dentro: squadra, scalpello, matita
    zi = zf + 0.012
    r.append(C.box_da('squadra_lama', (0.32, -0.25, zi), (0.36, 0.2, zi + 0.004), 'acciaio_anello', smussa=0))
    r.append(C.box_da('squadra_calcio', (0.32, -0.25, zi - 0.003), (0.5, -0.21, zi + 0.02), 'legno_scuro', smussa=0.003, seg=1))
    r.append(C.box_da('scalpello_manico', (0.585, -0.27, zi), (0.615, -0.13, zi + 0.03), 'legno_chiaro', smussa=0.006, seg=1))
    r.append(C.box_da('scalpello_lama', (0.588, -0.13, zi), (0.612, 0.02, zi + 0.006), 'acciaio_anello', smussa=0))
    r.append(C.cil('matita', 0.007, 0.18, (0.82, -0.1, zi + 0.007), 'plastica_rossa', asse='Y', seg=6))
    cassetto = C.unisci('D1_Cassetto', r, (0.6, yc - 0.011, H - SP - 0.0775))
    C.figlio(ganascia, banco)
    C.figlio(cassetto, banco)
    cassetta, coperchio = _cassetta()
    C.figlio(cassetta, banco)
    C.figlio(coperchio, cassetta)

    cont = []
    if contorno:
        cont = C.plastico(-1.6, -1.15, 1.6, 0.85, muri=('N', 'W'), alto=1.8, zoccolo=1.2)
        C.collezione('Anteprima (non si esporta)')
        # una tavola stretta nella morsa e due sgabelli, solo per l'anteprima
        cont.append(C.box_da('tavola_in_morsa', (XM - 0.5, -b - 0.012, H - 0.06), (XM + 0.45, -b + 0.012, H + 0.14), 'legno_chiaro', smussa=0.004, seg=1))
        cont.append(C.box_da('trucioli', (XM - 0.2, -b + 0.05, H), (XM + 0.25, -b + 0.2, H + 0.01), 'compensato', smussa=0.004, seg=1))

    yg0, yc0 = ganascia.location.y, cassetto.location.y
    pc0 = cassetta.location.copy()

    def posa():
        ganascia.location.y = yg0 - 0.12
        cassetto.location.y = yc0 - 0.3

    def posa_aperto():
        posa()
        cassetto.location.y = yc0 - 0.4
        # la cassetta tirata fuori dal ripiano e posata a terra davanti al banco, col coperchio aperto
        cassetta.location = (pc0.x - 0.15, pc0.y - 0.62, 0)
        cassetta.rotation_euler.z = math.radians(-15)
        coperchio.rotation_euler.x = math.radians(-105)

    tutti = [banco, ganascia, cassetto, cassetta, coperchio] + cont
    return {
        'nome': NOME, 'radici': [banco], 'contorno': cont,
        'pezzi': {'ganascia': ganascia, 'cassetto': cassetto, 'cassetta': cassetta, 'coperchio_cassetta': coperchio},
        'viste': [dict(nome='', azimut=30, quota=26, lente=50, posa=posa, inquadra=tutti, margine=0.95, lato=(1200, 1000)),
                  dict(nome='aperto', azimut=24, quota=38, lente=50, posa=posa_aperto, inquadra=[banco, ganascia, cassetto, cassetta, coperchio],
                       margine=0.92, lato=(1200, 1000))],
    }
