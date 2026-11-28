# B6 · Tavolo fisso da quattro della sala comune (Ala A), lo stesso della mensa: il simbolo "table4" delle piante.
# Tavolo 1,60 × 0,80 m su due colonne imbullonate al pavimento; quattro sgabelli tondi (diametro 0,34 m) imbullonati
# anche loro, a ±0,40 m sulla lunghezza e a ±0,75 m dal centro sulla larghezza, come in pianta. Niente si sposta:
# tavolo e sgabelli sono un oggetto solo.
#
# Oggetto per il gioco (nessuna parte mobile):
#   B6_TavoloSgabelli   origine a terra al centro del tavolo; lunghezza su X, sgabelli sui lati lunghi (±Y)
import math
import comune as C

NOME = 'B6-tavolo-sala-comune'
L, P, HT = 1.60, 0.80, 0.76      # tavolo
HS, RS = 0.46, 0.17              # sgabelli: quota della seduta, raggio
SGABELLI = [(dx, dy * (P / 2 + 0.35)) for dx in (-0.4, 0.4) for dy in (-1, 1)]


def _flangia(nome, cx, cy, r, parti):
    parti.append(C.cil(nome, r, 0.016, (cx, cy, 0.008), 'ferro_scuro', smussa=0.006, seg=20))
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        parti.append(C.cil(f'{nome}_bullone{k}', 0.013, 0.014, (cx + 0.72 * r * math.cos(a), cy + 0.72 * r * math.sin(a), 0.022), 'ferro_medio', smussa=0.004, seg=8))


def costruisci(contorno=True):
    C.collezione('B6 Tavolo della sala comune')
    p = []
    # piano di laminato con il bordo di gomma
    p.append(C.box_da('piano', (-L / 2, -P / 2, HT - 0.04), (L / 2, P / 2, HT), 'legno_chiaro', smussa=0.016, seg=3))
    p.append(C.box_da('bordo', (-L / 2 - 0.006, -P / 2 - 0.006, HT - 0.034), (L / 2 + 0.006, P / 2 + 0.006, HT - 0.014), 'legno_scuro', smussa=0.008))
    # sotto il piano: longherone e due traverse a T
    zt = HT - 0.04
    p.append(C.box_da('longherone', (-0.55, -0.035, zt - 0.07), (0.55, 0.035, zt), 'ferro_scuro', smussa=0.012))
    for x in (-0.5, 0.5):
        p.append(C.box_da(f'traversa{x}', (x - 0.035, -P / 2 + 0.07, zt - 0.05), (x + 0.035, P / 2 - 0.07, zt), 'ferro_scuro', smussa=0.012))
        # colonna con il collare e la flangia a pavimento
        p.append(C.cil(f'colonna{x}', 0.05, zt - 0.07, (x, 0, (zt - 0.07) / 2), 'ferro_scuro', smussa=0.008, seg=16))
        p.append(C.cil(f'collare{x}', 0.065, 0.05, (x, 0, zt - 0.095), 'ferro_scuro', smussa=0.012, seg=16))
        p.append(C.cil(f'raccordo{x}', 0.08, 0.05, (x, 0, 0.04), 'ferro_scuro', smussa=0.015, seg=16, r2=0.052))
        _flangia(f'flangia{x}', x, 0, 0.17, p)
    # sgabelli
    for i, (x, y) in enumerate(SGABELLI):
        p.append(C.cil(f'seduta{i}', RS, 0.04, (x, y, HS - 0.02), 'legno_chiaro', smussa=0.014, seg=24))
        p.append(C.cil(f'bordo_seduta{i}', RS + 0.005, 0.014, (x, y, HS - 0.024), 'legno_scuro', smussa=0.005, seg=24))
        p.append(C.cil(f'piatto{i}', 0.11, 0.02, (x, y, HS - 0.05), 'ferro_scuro', smussa=0.006, seg=16))
        p.append(C.cil(f'gambo{i}', 0.036, HS - 0.06, (x, y, (HS - 0.06) / 2), 'ferro_scuro', smussa=0.006, seg=14))
        p.append(C.cil(f'collare_s{i}', 0.05, 0.04, (x, y, HS - 0.08), 'ferro_scuro', smussa=0.01, seg=14))
        p.append(C.cil(f'raccordo_s{i}', 0.06, 0.04, (x, y, 0.035), 'ferro_scuro', smussa=0.012, seg=14, r2=0.04))
        _flangia(f'flangia_s{i}', x, y, 0.13, p)
    tavolo = C.unisci('B6_TavoloSgabelli', p, (0, 0, 0))

    cont = []
    if contorno:
        cont += C.plastico(-1.3, -1.3, 1.4, 1.05, muri=('N', 'W'), alto=2.0)
        C.collezione('Anteprima (non si esporta)')
        # sul tavolo: una scacchiera e due bicchieri di plastica
        cont.append(C.box('scacchiera', (0.32, 0.32, 0.018), (-0.25, 0.05, HT + 0.009), 'cartone', smussa=0.004, rot=(0, 0, math.radians(8))))
        for k in range(4):
            for j in range(4):
                if (k + j) % 2 == 0:
                    a = math.radians(8)
                    u, v = -0.12 + 0.08 * k, -0.12 + 0.08 * j
                    cont.append(C.box(f'casella{k}{j}', (0.08, 0.08, 0.004), (-0.25 + u * math.cos(a) - v * math.sin(a), 0.05 + u * math.sin(a) + v * math.cos(a), HT + 0.019), 'legno_scuro', smussa=0, rot=(0, 0, a)))
        for x, y in ((0.3, -0.15), (0.45, 0.2)):
            cont.append(C.cil(f'bicchiere{x}', 0.028, 0.09, (x, y, HT + 0.045), 'plastica_bianca', smussa=0.004, seg=14, r2=0.036))

    return {
        'nome': NOME, 'radici': [tavolo], 'contorno': cont,
        'viste': [dict(nome='', azimut=34, quota=28, lente=50, inquadra=[tavolo] + cont, margine=0.95, lato=(1200, 1000))],
    }
