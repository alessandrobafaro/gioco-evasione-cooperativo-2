# A11 · Serranda della baia di carico: l'unica apertura carrabile dell'istituto, sulla strada.
# Luce 4,00 × 3,60 m nel muro esterno da 40 cm alto 4,50 (pezzo A1 Serranda400). Tutto sta sulla faccia interna (-Y):
# le due guide a U ai lati del vano, il cassonetto di lamiera sopra con il motore e la catena di manovra a mano,
# il telo a doghe d'acciaio zincato con il fondale a strisce gialle e nere, la maniglia e la serratura a pavimento.
# Dalla strada si vede il telo in fondo alla mazzetta. Si comanda dalla portineria (nelle piante).
#
# Oggetti per il gioco:
#   A11_Telaio   origine a terra al centro del vano, sull'asse del muro (come le porte): guide, cassonetto, motore,
#                catena
#   A11_Telo     figlio del telaio. Origine sull'orlo alto del telo, dentro il cassonetto (z = 3,70).
#                COME SI ANIMA: si scala lungo Z. scale.z = 1 è chiusa, scale.z = 0,04 è tutta aperta (resta sotto il
#                cassonetto solo la striscia del fondale, come in una serranda vera). Con a = apertura da 0 a 1:
#                    Telo.scale.z = 1 - 0,96 · a
#                Le doghe si stringono mentre salgono: nel cartone si legge come il telo che si arrotola.
import math
import comune as C
import a1_muri as A1

NOME = 'A11-serranda'
W, Z0, H = A1.VANI['Serranda400'][:3]
YF = -0.20                  # faccia interna del muro
YT = -0.255                 # piano del telo
ZT = 3.70                   # orlo alto del telo, dentro il cassonetto
DOGA = 0.10


def _telaio():
    p = []
    a = W / 2
    # guide: il telo ci corre dentro
    for s in (-1, 1):
        x0, x1 = sorted((s * (a - 0.035), s * (a + 0.06)))
        p.append(C.box_da(f'guida_fondo{s}', (x0, YT - 0.06, 0), (x1, YF, H + 0.02), 'ferro_medio', smussa=0.008))
        for z in (0.4, 1.6, 2.8):
            p.append(C.cil(f'tassello{s}{z}', 0.012, 0.01, ((x0 + x1) / 2 + s * 0.02, YT - 0.065, z), 'ferro_scuro', asse='Y', smussa=0.003, seg=8))
    # cassonetto
    zc0, zc1 = H, H + 0.66
    yc = YF - 0.52
    p.append(C.box_da('cassonetto', (-a - 0.12, yc, zc0), (a + 0.12, YF, zc1), 'grigio_armadio', smussa=0.035, seg=3))
    for s in (-1, 1):
        x0, x1 = sorted((s * (a + 0.12), s * (a + 0.15)))
        p.append(C.box_da(f'fianco{s}', (x0, yc - 0.01, zc0 - 0.01), (x1, YF, zc1 + 0.01), 'ferro_medio', smussa=0.01))
    p.append(C.box_da('cassonetto_bordo', (-a - 0.1, yc - 0.006, zc0 + 0.03), (a + 0.1, yc, zc0 + 0.07), 'ferro_medio', smussa=0.004))
    for k in range(7):
        x = -a + 0.3 + k * (W - 0.6) / 6
        p.append(C.cil(f'rivetto{k}', 0.014, 0.01, (x, yc - 0.004, zc1 - 0.1), 'ferro_medio', asse='Y', smussa=0.003, seg=8))
    # motore a destra, con la scatola dei finecorsa
    xm = a + 0.15
    p.append(C.cil('motore', 0.13, 0.30, (xm + 0.15, YF - 0.30, zc0 + 0.34), 'ferro_scuro', asse='X', smussa=0.02, seg=16))
    p.append(C.cil('motore_tappo', 0.10, 0.04, (xm + 0.32, YF - 0.30, zc0 + 0.34), 'grigio_armadio', asse='X', smussa=0.01, seg=16))
    p.append(C.box_da('finecorsa', (xm + 0.02, YF - 0.2, zc0 + 0.02), (xm + 0.24, YF, zc0 + 0.18), 'giallo_sicurezza', smussa=0.015))
    # catena di manovra: scende dal motore e risale, con la ruota
    xr = xm + 0.08
    p.append(C.cil('ruota_catena', 0.09, 0.03, (xr, YF - 0.47, zc0 + 0.30), 'ferro_medio', asse='X', smussa=0.006, seg=16))
    for dy in (-0.07, 0.07):
        p.append(C.cil(f'catena{dy}', 0.009, zc0 + 0.30 - 1.25, (xr, YF - 0.47 + dy, (zc0 + 0.30 + 1.25) / 2), 'ferro_scuro', seg=6))
    p.append(C.toro('catena_ansa', 0.07, 0.009, (xr, YF - 0.47, 1.25), 'ferro_scuro', rot=(0, math.pi / 2, 0), seg=16))
    p.append(C.box_da('gancio_catena', (xr - 0.03, YF - 0.02, 1.38), (xr + 0.03, YF, 1.48), 'ferro_scuro', smussa=0.006))
    return C.unisci('A11_Telaio', p, (0, 0, 0))


def _telo():
    p = []
    a = W / 2 + 0.03
    n = round((ZT - 0.10) / DOGA)
    # doghe dal fondale in su, con la scanalatura fra l'una e l'altra
    for k in range(n):
        z = 0.10 + k * DOGA
        p.append(C.box_da(f'doga{k}', (-a, YT - 0.011, z + 0.004), (a, YT + 0.011, z + DOGA - 0.004), 'acciaio_zincato', smussa=0.009, seg=1))
        p.append(C.box_da(f'giunto{k}', (-a, YT - 0.006, z - 0.006), (a, YT + 0.006, z + 0.006), 'ferro_medio', smussa=0))
    # fondale: profilo con la guarnizione di gomma, le strisce gialle e nere dalla parte di dentro, la maniglia
    p.append(C.box_da('fondale', (-a, YT - 0.025, 0.02), (a, YT + 0.02, 0.10), 'ferro_scuro', smussa=0.01))
    p.append(C.box_da('guarnizione', (-a + 0.01, YT - 0.015, 0.0), (a - 0.01, YT + 0.012, 0.025), 'gomma_nera', smussa=0.008))
    n = 20
    for k in range(n):
        x0 = -a + 0.05 + k * (2 * a - 0.1) / n
        col = 'giallo_sicurezza' if k % 2 == 0 else 'plastica_nera'
        p.append(C.box_da(f'striscia{k}', (x0, YT - 0.03, 0.035), (x0 + (2 * a - 0.1) / n, YT - 0.025, 0.085), col, smussa=0))
    for x in (-1.1, 1.1):
        p.append(C.tubo(f'maniglia{x}', [(x - 0.12, YT - 0.03, 0.06), (x - 0.10, YT - 0.09, 0.07), (x + 0.10, YT - 0.09, 0.07), (x + 0.12, YT - 0.03, 0.06)], 0.014, 'ferro_scuro'))
    # serratura a pavimento a destra
    p.append(C.box_da('serratura', (1.55, YT - 0.06, 0.02), (1.75, YT - 0.025, 0.10), 'ferro_medio', smussa=0.008))
    p.append(C.cil('toppa', 0.014, 0.008, (1.65, YT - 0.063, 0.06), 'inchiostro', asse='Y'))
    return C.unisci('A11_Telo', p, (0, YT, ZT))


def costruisci(contorno=True):
    C.collezione('A11 Serranda')
    telaio = _telaio()
    telo = _telo()
    C.figlio(telo, telaio)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('pavimento', (-3.2, -2.4, -0.08), (3.2, 1.6, 0), 'pavimento', smussa=0.02))
        cont.append(C.box_da('strada', (-3.2, 0.2, -0.06), (3.2, 1.6, 0.005), 'asfalto', smussa=0.01))
        cont.append(A1.parete('E40', 4.5, -3.2, 3.2, 'Serranda400', nome='muro'))

    def posa(a):
        def f():
            telo.scale.z = 1 - 0.96 * a
        return f

    tutti = [telaio, telo] + cont
    return {
        'nome': NOME, 'radici': [telaio], 'contorno': cont, 'pezzi': {'telo': telo},
        'viste': [
            dict(nome='chiusa', azimut=198, quota=12, lente=50, posa=posa(0), inquadra=tutti, margine=0.95, lato=(1300, 1100)),
            dict(nome='aperta', azimut=24, quota=12, lente=50, posa=posa(0.55), inquadra=tutti, margine=0.95, lato=(1300, 1100)),
        ],
    }
