# A10 · Vetro blindato con il passavoce e il cassetto passadocumenti: portineria, sala controllo, box agenti.
# Vano 1,40 × 1,10 m con il davanzale a 1,00 in un muro da 20 cm (pezzo A1 Vetro140). Telaio d'acciaio spesso
# (9 cm di profilo, tutta la profondità del muro), vetro stratificato da 4 cm, il passavoce rotondo all'altezza della
# bocca e, sotto il vetro, il cassetto d'acciaio che passa da una parte all'altra sopra le due mensole.
# Lato -Y: il pubblico (atrio, corridoio); lato +Y: l'agente.
#
# Oggetti per il gioco:
#   A10_Telaio    origine a terra al centro del vano, sull'asse del muro (come le porte); comprende le due mensole
#   A10_Cassetto  figlio del telaio, origine al centro del cassetto chiuso. Scorre lungo Y: da 0 (chiuso, si apre dal
#                 lato dell'agente) a -0,30 m (aperto dal lato del pubblico). Ci passano documenti e oggetti.
# Nelle piante ce ne sono anche da 0,80 (box agenti) e da 1,80 (sala controllo): stessa costruzione.
import math
import comune as C
import a1_muri as A1

NOME = 'A10-vetro-blindato'
W, Z0, Z1 = A1.VANI['Vetro140'][:3]
P = 0.09                 # profilo del telaio
YM = 0.11                # mezzo spessore del telaio (sporge 1 cm dalle facce del muro)
FERRO = 'ferro_scuro'
CW = 0.21                # mezza larghezza del tunnel del cassetto
INCASSO = 0.003          # quanto fermavetri e passavoce entrano nello spessore del vetro (anche in A30): a contatto,
                         # guardando attraverso il vetro, la sua faccia e quella del metallo si contendevano i pixel
ZC0, ZC1 = Z0 + 0.012, Z0 + 0.075   # quote del tunnel


def _passavoce(p, x, z, y, verso):
    """Disco d'acciaio forato, incastrato nel vetro: l'anello entra INCASSO nel vetro, il fondo il doppio (le facce di
    dentro dei due, che si vedono attraverso il vetro, non stanno sullo stesso piano)."""
    p.append(C.cil(f'passavoce_anello{verso}', 0.085, 0.012 + INCASSO, (x, y + verso * (0.006 - INCASSO / 2), z), 'inox', asse='Y', smussa=0.004, seg=24))
    p.append(C.cil(f'passavoce_fondo{verso}', 0.066, 0.014 + 2 * INCASSO, (x, y + verso * (0.007 - INCASSO), z), 'ferro_medio', asse='Y', seg=24))
    for i in range(-2, 3):
        for j in range(-2, 3):
            if i * i + j * j > 5:
                continue
            p.append(C.cil(f'foro{verso}{i}{j}', 0.0075, 0.004, (x + i * 0.024, y + verso * 0.0135, z + j * 0.024), 'inchiostro', asse='Y', seg=6))


def _telaio():
    p = []
    a = W / 2
    # montanti e traverso alto, larghi quanto il muro
    for s in (-1, 1):
        p.append(C.box_da(f'montante{s}', (s * a, -YM, Z0), (s * (a - P), YM, Z1), FERRO, smussa=0.012))
    p.append(C.box_da('traverso_alto', (-a + P, -YM, Z1 - P), (a - P, YM, Z1), FERRO, smussa=0.012))
    # traverso basso diviso in due dal tunnel del cassetto
    zb = Z0 + 0.10
    for s in (-1, 1):
        p.append(C.box_da(f'traverso_basso{s}', (s * (a - P), -YM, Z0), (s * CW, YM, zb), FERRO, smussa=0.012))
    p.append(C.box_da('tunnel_cielo', (-CW, -YM, ZC1 + 0.006), (CW, YM, zb), FERRO, smussa=0.008))
    p.append(C.box_da('tunnel_fondo', (-CW, -YM, Z0), (CW, YM, ZC0), FERRO, smussa=0.004))
    # vetro e fermavetri
    p.append(C.box_da('vetro', (-a + P - 0.01, -0.02, zb - 0.01), (a - P + 0.01, 0.02, Z1 - P + 0.01), 'vetro_blindato', smussa=0.004))
    for f in (-1, 1):
        y0, y1 = sorted((f * (0.02 - INCASSO), f * 0.045))
        for k, (q0, q1) in enumerate((((-a + P, zb), (-a + P + 0.025, Z1 - P)), ((a - P - 0.025, zb), (a - P, Z1 - P)),
                                      ((-a + P, zb), (a - P, zb + 0.025)), ((-a + P, Z1 - P - 0.025), (a - P, Z1 - P)))):
            p.append(C.box_da(f'fermavetro{f}{k}', (q0[0], y0, q0[1]), (q1[0], y1, q1[1]), FERRO, smussa=0.006))
        # viti del telaio
        for x in (-a + P / 2, a - P / 2):
            for z in (Z0 + 0.25, Z1 - 0.25):
                p.append(C.cil(f'vite{f}{x}{z}', 0.01, 0.006, (x, f * (YM + 0.002), z), 'ferro_medio', asse='Y', smussa=0.002, seg=8))
    # passavoce all'altezza della bocca, su tutte e due le facce del vetro
    for f in (-1, 1):
        _passavoce(p, -0.28, 1.58, f * 0.02, f)
    # mensole d'acciaio: sporgono dal davanzale, larghe come il vano, con le mensole di sostegno
    for f, prof in ((-1, 0.34), (1, 0.30)):
        y0, y1 = sorted((f * YM, f * (YM + prof)))
        p.append(C.box_da(f'mensola{f}', (-a - 0.06, y0, Z0 - 0.035), (a + 0.06, y1, Z0 + 0.006), 'inox', smussa=0.01))
        p.append(C.box_da(f'mensola_bordo{f}', (-a - 0.06, f * (YM + prof) - (0.015 if f > 0 else 0), Z0 + 0.006),
                          (a + 0.06, f * (YM + prof) + (0.015 if f < 0 else 0), Z0 + 0.02), 'inox', smussa=0.005))
        for x in (-a + 0.1, a - 0.1):
            p.append(C.box_da(f'sostegno{f}{x}', (x - 0.012, min(f * 0.10, f * (YM + prof - 0.06)), Z0 - 0.22),
                              (x + 0.012, max(f * 0.10, f * (YM + prof - 0.06)), Z0 - 0.035), 'ferro_medio', smussa=0.006))
    return C.unisci('A10_Telaio', p, (0, 0, 0))


def _cassetto():
    """Vaschetta d'acciaio che attraversa il telaio, con le due maniglie."""
    p = []
    x0, x1 = -CW + 0.012, CW - 0.012
    y0, y1 = -YM + 0.004, YM + 0.24
    z0, z1 = ZC0 + 0.002, ZC1 - 0.002
    p.append(C.box_da('fondo', (x0, y0, z0), (x1, y1, z0 + 0.008), 'inox', smussa=0.003))
    for nome, q0, q1 in (('sx', (x0, y0), (x0 + 0.01, y1)), ('dx', (x1 - 0.01, y0), (x1, y1)),
                         ('fronte', (x0, y0), (x1, y0 + 0.012)), ('retro', (x0, y1 - 0.012), (x1, y1))):
        p.append(C.box_da(f'sponda_{nome}', (q0[0], q0[1], z0), (q1[0], q1[1], z1), 'inox', smussa=0.003))
    for f, y in ((-1, y0), (1, y1)):
        p.append(C.box_da(f'maniglia{f}', (-0.07, y + f * 0.0, z0 + 0.012), (0.07, y + f * 0.03, z0 + 0.038), 'ferro_scuro', smussa=0.008))
    # un foglio dentro, per far capire a che cosa serve
    p.append(C.box_da('foglio', (-0.10, -0.02, z0 + 0.008), (0.11, 0.26, z0 + 0.011), 'carta', smussa=0))
    return C.unisci('A10_Cassetto', p, (0, (y0 + y1) / 2, (z0 + z1) / 2))


def costruisci(contorno=True):
    C.collezione('A10 Vetro blindato')
    telaio = _telaio()
    cassetto = _cassetto()
    C.figlio(cassetto, telaio)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('pavimento', (-1.25, -1.2, -0.08), (1.25, 1.5, 0), 'pavimento', smussa=0.02))
        cont.append(A1.parete('I20', 2.6, -1.25, 1.25, 'Vetro140', nome='muro'))
        # dall'altra parte: il banco della portineria con un monitor e la pulsantiera
        cont.append(C.box_da('banco', (-0.9, 0.75, 0.72), (0.9, 1.35, 0.77), 'legno_chiaro', smussa=0.012))
        cont.append(C.box_da('banco_fianco', (-0.9, 0.75, 0), (-0.86, 1.35, 0.72), 'legno_chiaro', smussa=0.01))
        cont.append(C.box_da('banco_fianco2', (0.86, 0.75, 0), (0.9, 1.35, 0.72), 'legno_chiaro', smussa=0.01))
        cont.append(C.box_da('monitor', (0.1, 1.15, 0.9), (0.6, 1.2, 1.2), 'plastica_nera', smussa=0.015))
        cont.append(C.box_da('monitor_schermo', (0.13, 1.145, 0.93), (0.57, 1.15, 1.17), 'schermo_acceso', smussa=0))
        cont.append(C.box_da('monitor_piede', (0.3, 1.16, 0.77), (0.4, 1.22, 0.9), 'plastica_nera', smussa=0.01))
        cont.append(C.box_da('pulsantiera', (-0.65, 0.9, 0.77), (-0.15, 1.15, 0.82), 'plastica_grigia', smussa=0.01))
        for i in range(4):
            cont.append(C.cil(f'pulsante{i}', 0.018, 0.02, (-0.58 + i * 0.12, 1.0, 0.825), ('plastica_rossa', 'plastica_verde')[i % 2], smussa=0.004))

    def posa(apertura):
        y0 = cassetto.location.y

        def f():
            cassetto.location.y = y0 - apertura * 0.30
        return f

    tutti = [telaio, cassetto] + cont[:2]
    return {
        'nome': NOME, 'radici': [telaio], 'contorno': cont, 'pezzi': {'cassetto': cassetto},
        'viste': [dict(nome='', azimut=30, quota=14, lente=50, posa=posa(1.0), inquadra=tutti, margine=0.95, lato=(1100, 1000))],
    }
