# D8 · Fila di sedie d'attesa su trave: quattro sedute di plastica avvitate a una trave d'acciaio, con i
# braccioli fra un posto e l'altro. È la panca dell'atrio della portineria e del corridoio dell'infermeria
# (nelle piante 1,60–2,20 × 0,45 m): quattro posti da 0,55 m fanno 2,20 m.
# Un solo oggetto, D8_SedieAttesa: origine a terra al centro dell'ingombro, fila lungo X, schienali verso +Y
# (contro il muro), chi siede guarda verso -Y. I piedi hanno le piastre: è fissata al pavimento.
import math
import comune as C

NOME = 'D8-sedie-attesa'
N = 4                  # posti
PASSO = 0.55           # interasse dei posti
L = N * PASSO          # 2,20 m
ZS = 0.45              # piano della seduta
ZT = 0.33              # asse della trave


def _posto(i, x, p):
    """Guscio di plastica (seduta e schienale) con la staffa sotto e dietro."""
    p.append(C.box(f'seduta{i}', (0.47, 0.44, 0.05), (x, -0.03, ZS - 0.025), 'plastica_blu', smussa=0.02, seg=3, rot=(math.radians(-4), 0, 0)))
    # orlo anteriore arrotondato, un po' più grosso: il guscio si legge meglio
    p.append(C.cil(f'orlo{i}', 0.03, 0.46, (x, -0.235, ZS - 0.03), 'plastica_blu', asse='X', smussa=0.01, seg=10))
    p.append(C.box(f'schienale{i}', (0.46, 0.05, 0.38), (x, 0.20, ZS + 0.19), 'plastica_blu', smussa=0.02, seg=3, rot=(math.radians(-12), 0, 0)))
    # staffa: piatto sotto la seduta e montante dietro lo schienale, sulla trave
    p.append(C.box(f'staffa{i}', (0.08, 0.30, 0.03), (x, 0.0, ZS - 0.065), 'ferro_scuro', smussa=0.008))
    p.append(C.box(f'piede_staffa{i}', (0.06, 0.06, ZS - 0.08 - ZT), (x, 0.0, (ZS - 0.08 + ZT) / 2), 'ferro_scuro', smussa=0.008))
    p.append(C.box(f'dorso_staffa{i}', (0.05, 0.03, 0.26), (x, 0.235, ZS + 0.08), 'ferro_scuro', smussa=0.008, rot=(math.radians(-12), 0, 0)))
    p.append(C.box(f'braccio_staffa{i}', (0.05, 0.10, 0.03), (x, 0.19, ZS - 0.05), 'ferro_scuro', smussa=0.008))


def _bracciolo(k, x, p):
    """Bracciolo: ritto dalla trave e appoggio arrotondato in plastica scura."""
    p.append(C.box(f'ritto{k}', (0.035, 0.035, 0.62 - ZT), (x, 0.02, (0.62 + ZT) / 2), 'ferro_medio', smussa=0.008))
    p.append(C.box(f'appoggio{k}', (0.06, 0.40, 0.04), (x, -0.06, 0.64), 'plastica_nera', smussa=0.018, seg=3))


def costruisci(contorno=True):
    C.collezione('D8 Sedie d\'attesa')
    p = []
    # trave di tubo quadro con i tappi di gomma
    p.append(C.box('trave', (L - 0.04, 0.08, 0.06), (0, 0.0, ZT), 'ferro_scuro', smussa=0.012, seg=3))
    for s in (-1, 1):
        p.append(C.box(f'tappo{s}', (0.02, 0.07, 0.05), (s * (L / 2 - 0.01), 0, ZT), 'gomma_nera', smussa=0.008))
    # due gambe a T rovesciata con la piastra avvitata a terra
    for s in (-1, 1):
        x = s * (L / 2 - 0.42)
        p.append(C.box(f'gamba{s}', (0.07, 0.06, ZT - 0.02), (x, 0.03, (ZT - 0.02) / 2 + 0.01), 'ferro_medio', smussa=0.01))
        p.append(C.box(f'piede{s}', (0.08, 0.52, 0.04), (x, 0.0, 0.03), 'ferro_medio', smussa=0.012, seg=3))
        p.append(C.box(f'piastra{s}', (0.16, 0.12, 0.012), (x, 0.0, 0.006), 'ferro_scuro', smussa=0.004))
        for dy in (-0.2, 0.2):
            p.append(C.box(f'piedino{s}{dy}', (0.09, 0.06, 0.012), (x, dy, 0.006), 'gomma_nera', smussa=0.004))
        for dx in (-0.055, 0.055):
            p.append(C.cil(f'bullone{s}{dx}', 0.012, 0.016, (x + dx, 0.0, 0.016), 'ferro_scuro', smussa=0.003, seg=8))
    for i in range(N):
        _posto(i, -L / 2 + PASSO * (i + 0.5), p)
    for k in range(N + 1):
        x = -L / 2 + PASSO * k
        x = max(-L / 2 + 0.03, min(L / 2 - 0.03, x))
        _bracciolo(k, x, p)
    panca = C.unisci('D8_SedieAttesa', p)

    cont = []
    if contorno:
        cont = C.plastico(-1.45, -0.8, 1.45, 0.42, muri=('N', 'W'), alto=1.5, zoccolo=1.0)
    return {
        'nome': NOME, 'radici': [panca], 'contorno': cont,
        'viste': [dict(nome='', azimut=28, quota=20, lente=50, inquadra=[panca] + cont, margine=0.94, lato=(1200, 900))],
    }
