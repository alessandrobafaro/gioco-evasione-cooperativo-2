# Tavola d'insieme: gli oggetti nella stessa scena, con il manichino da 1,75 m per la scala.
import math
import comune as C


def costruisci(mod):
    porta = mod['A3'].costruisci(contorno=False)
    letto = mod['B1'].costruisci(contorno=False)
    tele = mod['I1'].costruisci(contorno=False)
    chiave = mod['L1'].costruisci(contorno=False)

    letto['radici'][0].location = (2.45, 0.53, 0)
    letto['radici'][0].rotation_euler.z = math.pi
    tele['radici'][0].location = (1.05, 0.1, 2.35)
    chiave['radici'][0].location = (0.35, 1.35, 0)
    chiave['radici'][0].rotation_euler.z = math.radians(25)

    C.collezione('Anteprima (non si esporta)')
    a = 0.53
    cont = [
        C.box_da('pavimento', (-1.6, -0.6, -0.08), (3.6, 2.2, 0), 'pavimento', smussa=0.02),
        C.box_da('muro', (-1.6, -0.1, 0), (3.6, 0.1, 2.75), 'intonaco', smussa=0.01),
        C.box_da('zoccolo_sx', (-1.6, 0.1, 0), (-a - 0.04, 0.106, 1.2), 'zoccolo', smussa=0),
        C.box_da('zoccolo_dx', (a + 0.04, 0.1, 0), (3.6, 0.106, 1.2), 'zoccolo', smussa=0),
        C.manichino((0.95, 0.85, 0)),
    ]
    C.buca(cont[1], 'vano', (2 * a, 0.4, 2.18), (0, 0, 1.09))

    def posa():
        chiave['radici'][0].location.z = 0.017
        porta['pezzi']['blindo'].rotation_euler.z = math.radians(100)
        tele['pezzi']['testa'].rotation_euler = (math.radians(-25), 0, math.radians(18))

    return {
        'nome': 'insieme', 'radici': [],
        'viste': [dict(nome='', azimut=168, quota=16, lente=45, posa=posa, inquadra=cont, margine=0.95, lato=(1600, 1000))],
    }
