# A29 · Grata del posto agente dell'isolamento sul corridoio di servizio del sotterraneo (via di fuga 1): da qui l'agente
# dell'isolamento guarda il corridoio, e chi passa senza la divisa della lavanderia viene visto.
# In pianta è un vano da 1,80 m nel muro da 20 cm fra il posto agente e il corridoio (x = 13, y da 8,6 a 10,4); nessun
# pezzo di A1 ha questo vano, e le finestre di A9 sono fatte per i muri esterni da 40. Qui: luce 1,80 × 1,10 m con il
# davanzale a 1,00 (come il vetro blindato A10), telaio d'acciaio largo quanto il muro, sbarre tonde verticali ogni 11 cm
# infilate in due piatti orizzontali, come le inferriate di A9. Niente vetro: dalla grata si vede e si sente.
#
# Oggetti per il gioco (uno, fisso):
#   A29_Grata   origine a terra al centro del vano, sull'asse del muro (come le porte e le finestre). È simmetrica: il lato
#               del corridoio può stare indifferentemente su -Y o su +Y. Il telaio sporge 1 cm dalle facce del muro.
#               Collisione: ferma i corpi, non lo sguardo (strato delle sbarre).
import math
import comune as C

NOME = 'A29-grata-posto-agente'
W, Z0, Z1 = 1.80, 1.00, 2.10      # luce e quote del vano
P = 0.07                          # profilo del telaio
YM = 0.11                         # mezzo spessore del telaio (muro da 20 + 1 cm per parte)
SPESSORE_MURO = 0.20


def _grata():
    p = []
    a = W / 2
    for s in (-1, 1):
        p.append(C.box_da(f'montante{s}', (s * a, -YM, Z0), (s * (a - P), YM, Z1), 'ferro_scuro', smussa=0.012))
    p.append(C.box_da('traverso_alto', (-a + P, -YM, Z1 - P), (a - P, YM, Z1), 'ferro_scuro', smussa=0.012))
    p.append(C.box_da('traverso_basso', (-a + P, -YM, Z0), (a - P, YM, Z0 + P), 'ferro_scuro', smussa=0.012))
    # davanzale d'acciaio dalle due parti, per appoggiarci le mani
    for f in (-1, 1):
        y0, y1 = sorted((f * YM, f * (YM + 0.08)))
        p.append(C.box_da(f'davanzale{f}', (-a - 0.03, y0, Z0 - 0.02), (a + 0.03, y1, Z0 + 0.012), 'ferro_medio', smussa=0.008))
    # sbarre tonde e piatti
    n = 15
    for k in range(n):
        x = -a + P + (W - 2 * P) * (k + 0.5) / n
        p.append(C.cil(f'sbarra{k}', 0.016, Z1 - Z0 - 2 * P + 0.02, (x, 0, (Z0 + Z1) / 2), 'ferro_scuro', seg=10))
    for z in (Z0 + (Z1 - Z0) / 3, Z0 + 2 * (Z1 - Z0) / 3):
        p.append(C.box_da(f'piatto{z}', (-a + P, -0.026, z - 0.022), (a - P, 0.026, z + 0.022), 'ferro_scuro', smussa=0.007))
    # viti del telaio
    for f in (-1, 1):
        for x in (-a + P / 2, a - P / 2):
            for z in (Z0 + 0.2, Z1 - 0.2):
                p.append(C.cil(f'vite{f}{x}{z}', 0.01, 0.006, (x, f * (YM + 0.002), z), 'ferro_medio', asse='Y', smussa=0.002, seg=8))
    return C.unisci('A29_Grata', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('A29 Grata del posto agente')
    grata = _grata()
    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        t = SPESSORE_MURO / 2
        a = W / 2
        cont.append(C.box_da('pavimento', (-1.6, -1.4, -0.08), (1.6, 1.2, 0), 'cemento', smussa=0.02))
        for nome, q0, q1 in (('muro_sx', (-1.6, 0), (-a, 3.0)), ('muro_dx', (a, 0), (1.6, 3.0)),
                             ('muro_sotto', (-a, 0), (a, Z0)), ('muro_sopra', (-a, Z1), (a, 3.0))):
            cont.append(C.box_da(nome, (q0[0], -t, q0[1]), (q1[0], t, q1[1]), 'intonaco', smussa=0))
            if q0[1] < 1.2:
                cont.append(C.box_da(nome + '_zoccolo', (q0[0], -t - 0.005, q0[1]), (q1[0], -t, min(q1[1], 1.2)), 'zoccolo', smussa=0))
        # di là, il bancone e la sedia dell'agente (solo sagome)
        cont.append(C.box_da('bancone', (-1.0, 0.45, 0.72), (0.6, 1.1, 0.77), 'blu_agenti', smussa=0.01))
        cont.append(C.box_da('monitor', (-0.6, 0.85, 0.77), (-0.2, 0.9, 1.05), 'plastica_nera', smussa=0.01))
        cont.append(C.box_da('monitor_schermo', (-0.58, 0.845, 0.8), (-0.22, 0.85, 1.03), 'schermo_acceso', smussa=0))

    return {
        'nome': NOME, 'radici': [grata], 'contorno': cont,
        'viste': [dict(nome='', azimut=-28, quota=10, lente=45, posa=None, inquadra=[grata] + cont[:9], margine=0.92, lato=(1200, 1000))],
    }
