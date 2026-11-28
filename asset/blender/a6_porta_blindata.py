# A6 · Porta blindata di servizio: scale, deposito, archivio, cella frigorifera, locali tecnici.
# Luce 0,90 × 2,10 m in un muro da 20 cm (pezzo A1 Porta090, foro 1,06 × 2,18, come la cella A3).
# Anta liscia e pesante (7 cm) in lamiera grigio-blu, con la serratura grossa a piastra e il defender, maniglia a
# leva, maniglione verticale per tirarla, piastra paracolpi in basso e la targhetta "RISERVATO" (generica: vale per
# tutti i locali; nel gioco ci si può mettere sopra la scritta del locale). Due cerniere grosse a saldare.
#
# Oggetti per il gioco:
#   A6_Telaio   origine a terra al centro del vano, sull'asse del muro (come A3)
#   A6_Anta     figlia del telaio, perno sull'asse delle cerniere (a sinistra guardando da -Y).
#               Si apre verso -Y ruotando su Z da 0 a -100°.
import math
import comune as C
import a1_muri as A1

NOME = 'A6-porta-blindata'
LV, HV = 0.90, 2.10
FW, FH = A1.VANI['Porta090'][0], A1.VANI['Porta090'][2]
FERRO = 'ferro_scuro'
C.colori({'a6_lamiera': ('#7F8D98', 0.45, 0)})
YA0, YA1 = -0.105, -0.035        # spessore dell'anta
PC = (-LV / 2 - 0.005, -0.105)   # asse delle cerniere
CERN = (0.30, 1.75)


def _telaio():
    p = []
    a, b = LV / 2, FW / 2
    for s in (-1, 1):
        p.append(C.box_da(f'stipite{s}', (s * a, -0.112, 0), (s * b, 0.112, FH), FERRO, smussa=0.01))
        for f in (-1, 1):
            y0, y1 = sorted((f * 0.105, f * 0.13))
            p.append(C.box_da(f'cornice{s}{f}', (s * b, y0, 0), (s * (b + 0.045), y1, FH + 0.045), FERRO, smussa=0.008))
        p.append(C.box_da(f'battuta{s}', (s * a, YA1, 0.0), (s * (a - 0.02), YA1 + 0.03, HV), FERRO, smussa=0.005))
    p.append(C.box_da('architrave', (-b, -0.112, HV), (b, 0.112, FH), FERRO, smussa=0.01))
    p.append(C.box_da('battuta_alta', (-a, YA1, HV - 0.02), (a, YA1 + 0.03, HV), FERRO, smussa=0.005))
    for f in (-1, 1):
        y0, y1 = sorted((f * 0.105, f * 0.13))
        p.append(C.box_da(f'cornice_alta{f}', (-b - 0.045, y0, FH), (b + 0.045, y1, FH + 0.045), FERRO, smussa=0.008))
    p.append(C.box_da('soglia', (-a, -0.10, 0), (a, 0.10, 0.012), 'ferro_medio', smussa=0.004))
    for z in CERN:
        p.append(C.cil(f'cern{z}', 0.028, 0.09, (PC[0], PC[1] - 0.012, z + 0.045), FERRO, smussa=0.008))
    # riscontro della serratura sullo stipite
    p.append(C.box_da('riscontro', (a - 0.012, YA1 - 0.004, 0.9), (a + 0.05, YA1 + 0.03, 1.25), 'ferro_medio', smussa=0.006))
    return C.unisci('A6_Telaio', p, (0, 0, 0))


def _anta():
    p = []
    x0, x1 = -LV / 2 + 0.004, LV / 2 - 0.004
    z0, z1 = 0.015, HV - 0.006
    ya, yb = YA0, YA1
    p.append(C.box_da('anta', (x0, ya, z0), (x1, yb, z1), 'a6_lamiera', smussa=0.014, seg=3))
    # piastra paracolpi in basso, sulla faccia -Y
    p.append(C.box_da('paracolpi', (x0 + 0.03, ya - 0.004, z0 + 0.02), (x1 - 0.03, ya, 0.28), 'inox', smussa=0.004))
    # serratura a piastra con il defender e la maniglia a leva su tutte e due le facce
    xm = x1 - 0.11
    for s, yf in ((-1, ya), (1, yb)):
        y2 = yf + s * 0.014
        p.append(C.box_da(f'piastra{s}', (xm - 0.06, min(yf, y2), 0.86), (xm + 0.06, max(yf, y2), 1.30), 'ferro_medio', smussa=0.01, seg=3))
        p.append(C.cil(f'defender{s}', 0.034, 0.03, (xm, y2 + s * 0.012, 0.98), 'ottone', asse='Y', smussa=0.01, seg=16))
        p.append(C.box(f'cilindro{s}', (0.012, 0.012, 0.04), (xm, y2 + s * 0.028, 0.98), 'inchiostro', smussa=0))
        p.append(C.cil(f'rosetta{s}', 0.026, 0.014, (xm, y2 + s * 0.007, 1.17), 'inox', asse='Y', smussa=0.005))
        p.append(C.cil(f'perno{s}', 0.011, 0.05, (xm, y2 + s * 0.03, 1.17), 'inox', asse='Y'))
        p.append(C.box_da(f'leva{s}', (xm - 0.15, y2 + s * 0.048 - 0.013, 1.157), (xm + 0.013, y2 + s * 0.048 + 0.013, 1.183), 'inox', smussa=0.009))
    # maniglione verticale per tirare l'anta (lato -Y)
    xg = x1 - 0.11
    p.append(C.tubo('maniglione', [(xg, ya, 1.36), (xg, ya - 0.07, 1.40), (xg, ya - 0.075, 1.78), (xg, ya, 1.82)], 0.017, 'inox'))
    for z in (1.36, 1.82):
        p.append(C.cil(f'rosetta_m{z}', 0.026, 0.012, (xg, ya - 0.004, z), 'inox', asse='Y', smussa=0.004))
    # targhetta
    p.append(C.box_da('targhetta', (-0.20, ya - 0.008, 1.52), (0.20, ya, 1.66), 'targhetta', smussa=0.008))
    p.append(C.box_da('targhetta_riga', (-0.18, ya - 0.010, 1.535), (0.18, ya - 0.008, 1.545), 'rosso_sicurezza', smussa=0))
    p.append(C.testo('scritta', 'RISERVATO', 0.06, 0.004, (0, ya - 0.010, 1.595), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.001))
    # metà mobili delle cerniere
    for z in CERN:
        p.append(C.cil(f'cern_m{z}', 0.028, 0.10, (PC[0], PC[1] - 0.012, z + 0.09 + 0.05), FERRO, smussa=0.008))
    return C.unisci('A6_Anta', p, (PC[0], PC[1], 0))


def costruisci(contorno=True):
    C.collezione('A6 Porta blindata')
    telaio = _telaio()
    anta = _anta()
    C.figlio(anta, telaio)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('pavimento', (-1.5, -1.6, -0.08), (1.5, 1.6, 0), 'pavimento', smussa=0.02))
        cont.append(A1.parete('I20', 2.75, -1.5, 1.5, 'Porta090', nome='muro'))
        # dietro: i primi gradini di una scala, che sale verso +X
        for k in range(6):
            cont.append(C.box_da(f'gradino{k}', (-0.55 + k * 0.26, 0.3, 0), (1.05, 1.3, 0.17 * (k + 1)), 'cemento', smussa=0.01))

    def posa(gradi):
        def f():
            anta.rotation_euler.z = math.radians(gradi)
        return f

    tutti = [telaio, anta] + cont[:2]
    return {
        'nome': NOME, 'radici': [telaio], 'contorno': cont, 'pezzi': {'anta': anta},
        'viste': [
            dict(nome='chiusa', azimut=28, quota=12, lente=50, posa=posa(0), inquadra=tutti, margine=0.94, lato=(1000, 1100)),
            dict(nome='aperta', azimut=34, quota=13, lente=50, posa=posa(-85), inquadra=tutti, margine=0.94, lato=(1000, 1100)),
        ],
    }
