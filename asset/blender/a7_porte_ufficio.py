# A7 · Porte d'ufficio: porta in legno (direzione, segreteria, uffici, comandante) e porta a vetri
# (infermeria, matricola, ristoro agenti). Due oggetti nello stesso file, con lo stesso vano:
# luce 0,90 × 2,10 m in un muro da 20 cm (pezzo A1 Porta090, foro 1,06 × 2,18, come la cella A3).
#   - Legno: telaio e coprifili in legno scuro, anta tamburata in legno chiaro con due specchiature in rilievo,
#     maniglia a leva in alluminio, bocchetta della chiave, tre cerniere in ottone.
#   - Vetri: telaio in alluminio, anta in profilato di alluminio con il vetro grande, la fascia satinata
#     all'altezza degli occhi, lo zoccolo pieno in basso e il maniglione verticale in acciaio.
#
# Oggetti per il gioco (stessa convenzione di A3: origine a terra al centro del vano, sull'asse del muro):
#   A7_Legno_Telaio, A7_Vetri_Telaio
#   A7_Legno_Anta, A7_Vetri_Anta   figlie del loro telaio, perno sull'asse delle cerniere (a sinistra guardando
#                                  da -Y). Si aprono verso -Y ruotando su Z da 0 a -100°.
import math
import comune as C
import a1_muri as A1

NOME = 'A7-porte-ufficio'
LV, HV = 0.90, 2.10
FW, FH = A1.VANI['Porta090'][0], A1.VANI['Porta090'][2]
YA0, YA1 = -0.10, -0.055          # spessore dell'anta
PC = (-LV / 2 - 0.004, -0.10)    # asse delle cerniere
C.colori({'a7_satinato': ('#E4EEF2', 0.30, 0, 0.75)})


def _telaio(nome, mat, mat_cern, cern, cw=0.03):
    """Stipiti nel foro e coprifili sulle due facce, che sbordano di cw sul muro."""
    p = []
    a, b = LV / 2, FW / 2
    for s in (-1, 1):
        p.append(C.box_da(f'stipite{s}', (s * a, -0.108, 0), (s * b, 0.108, FH), mat, smussa=0.006))
        for f in (-1, 1):
            y0, y1 = sorted((f * 0.105, f * 0.122))
            p.append(C.box_da(f'coprifilo{s}{f}', (s * (a - 0.004), y0, 0), (s * (b + cw), y1, FH + cw), mat, smussa=0.006))
        p.append(C.box_da(f'battuta{s}', (s * a, YA1, 0), (s * (a - 0.015), YA1 + 0.02, HV), mat, smussa=0.004))
    p.append(C.box_da('traverso', (-b, -0.108, HV), (b, 0.108, FH), mat, smussa=0.006))
    p.append(C.box_da('battuta_alta', (-a, YA1, HV - 0.015), (a, YA1 + 0.02, HV), mat, smussa=0.004))
    for f in (-1, 1):
        y0, y1 = sorted((f * 0.105, f * 0.122))
        p.append(C.box_da(f'coprifilo_alto{f}', (-b - cw, y0, HV - 0.004), (b + cw, y1, FH + cw), mat, smussa=0.006))
    for z in cern:
        p.append(C.cil(f'cern{z}', 0.011, 0.06, (PC[0], PC[1] - 0.006, z + 0.03), mat_cern, smussa=0.003, seg=10))
    return C.unisci(nome, p, (0, 0, 0))


def _cerniere_mobili(p, cern, mat):
    for z in cern:
        p.append(C.cil(f'cern_m{z}', 0.011, 0.06, (PC[0], PC[1] - 0.006, z + 0.06 + 0.03), mat, smussa=0.003, seg=10))
        p.append(C.sfera(f'cern_pomo{z}', 0.012, (PC[0], PC[1] - 0.006, z + 0.122), mat, seg=10))


def _anta_legno():
    p = []
    x0, x1 = -LV / 2 + 0.003, LV / 2 - 0.003
    z0, z1 = 0.008, HV - 0.004
    ya, yb = YA0, YA1
    p.append(C.box_da('anta', (x0, ya, z0), (x1, yb, z1), 'legno_chiaro', smussa=0.01, seg=3))
    # due specchiature in rilievo per parte, con il listello
    for f, yf in ((-1, ya), (1, yb)):
        for nome, za, zb in (('basso', 0.16, 0.92), ('alto', 1.10, 1.94)):
            y2 = yf + f * 0.008
            p.append(C.box_da(f'specchio_{nome}{f}', (x0 + 0.12, min(yf, y2), za), (x1 - 0.12, max(yf, y2), zb), 'legno_chiaro', smussa=0.012, seg=3))
            y3 = yf + f * 0.003
            for nome2, q0, q1 in (('l', (x0 + 0.10, za - 0.02), (x0 + 0.115, zb + 0.02)), ('r', (x1 - 0.115, za - 0.02), (x1 - 0.10, zb + 0.02)),
                                  ('b', (x0 + 0.10, za - 0.02), (x1 - 0.10, za - 0.005)), ('t', (x0 + 0.10, zb + 0.005), (x1 - 0.10, zb + 0.02))):
                p.append(C.box_da(f'listello_{nome}{nome2}{f}', (q0[0], min(yf, y3), q0[1]), (q1[0], max(yf, y3), q1[1]), 'legno_scuro', smussa=0.002))
    # maniglia a leva e bocchetta, su tutte e due le facce
    xm = x1 - 0.07
    for f, yf in ((-1, ya), (1, yb)):
        p.append(C.box_da(f'placca{f}', (xm - 0.025, min(yf, yf + f * 0.008), 0.90), (xm + 0.025, max(yf, yf + f * 0.008), 1.13), 'alluminio', smussa=0.008))
        p.append(C.cil(f'perno{f}', 0.01, 0.045, (xm, yf + f * 0.03, 1.07), 'alluminio', asse='Y'))
        p.append(C.box_da(f'leva{f}', (xm - 0.13, yf + f * 0.05 - 0.011, 1.059), (xm + 0.012, yf + f * 0.05 + 0.011, 1.081), 'alluminio', smussa=0.008))
        p.append(C.cil(f'toppa{f}', 0.008, 0.004, (xm, yf + f * 0.009, 0.96), 'inchiostro', asse='Y'))
        p.append(C.box(f'toppa_f{f}', (0.007, 0.004, 0.022), (xm, yf + f * 0.009, 0.945), 'inchiostro', smussa=0))
    # targhetta dell'ufficio, senza scritta; sta sulla specchiatura alta, che sporge 8 mm. La lastra d'ottone sporge
    # 2,5 mm dalla specchiatura e il fondo chiaro altri 2,5 mm dall'ottone: con 2 mm, dopo la scala delle altezze, le
    # facce si contendevano i pixel già a 15-20 m, e una porta si guarda anche da un corridoio lungo. Il dorso dell'ottone
    # si ferma 1 mm prima della faccia dell'anta (sul piano del dorso della specchiatura, con l'anta che si muove i due
    # colori si contendevano i pixel)
    p.append(C.box_da('targhetta', (-0.13, ya - 0.0105, 1.58), (0.13, ya - 0.001, 1.66), 'ottone', smussa=0.004))
    p.append(C.box_da('targhetta_fondo', (-0.115, ya - 0.013, 1.592), (0.115, ya - 0.0105, 1.648), 'targhetta', smussa=0))
    _cerniere_mobili(p, (0.25, 1.05, 1.85), 'ottone')
    return C.unisci('A7_Legno_Anta', p, (PC[0], PC[1], 0))


def _anta_vetri():
    p = []
    x0, x1 = -LV / 2 + 0.003, LV / 2 - 0.003
    z0, z1 = 0.008, HV - 0.004
    ya, yb = YA0, YA1
    ym = (ya + yb) / 2
    t = 0.075
    zz = 0.32                       # zoccolo pieno
    for nome, xa, xb in (('sx', x0, x0 + t), ('dx', x1 - t, x1)):
        p.append(C.box_da(f'montante_{nome}', (xa, ya, z0), (xb, yb, z1), 'alluminio', smussa=0.008))
    p.append(C.box_da('traverso_alto', (x0 + t, ya, z1 - t), (x1 - t, yb, z1), 'alluminio', smussa=0.008))
    p.append(C.box_da('zoccolo', (x0 + t, ya, z0), (x1 - t, yb, zz), 'alluminio', smussa=0.008))
    # vetro da 3 mm fra i fermavetri, che restano dove erano (a ±4 mm dal mezzo): fra le facce del vetro e quelle dei
    # fermavetri restano 2,5 mm. A contatto, guardando attraverso il vetro, il suo velo e l'alluminio si contendevano i pixel
    p.append(C.box_da('vetro', (x0 + t - 0.005, ym - 0.0015, zz - 0.005), (x1 - t + 0.005, ym + 0.0015, z1 - t + 0.005), 'vetro', smussa=0))
    # fermavetri sulle due facce
    for f, yf in ((-1, ya), (1, yb)):
        y2 = yf + f * 0.004
        for nome, q0, q1 in (('l', (x0 + t, zz), (x0 + t + 0.015, z1 - t)), ('r', (x1 - t - 0.015, zz), (x1 - t, z1 - t)),
                             ('b', (x0 + t, zz), (x1 - t, zz + 0.015)), ('t', (x0 + t, z1 - t - 0.015), (x1 - t, z1 - t))):
            p.append(C.box_da(f'fermavetro_{nome}{f}', (q0[0], min(ym, y2) if f < 0 else ym + 0.004, q0[1]),
                              (q1[0], ym - 0.004 if f < 0 else max(ym, y2), q1[1]), 'alluminio', smussa=0.002))
        # fascia satinata all'altezza degli occhi: una pellicola di 2 mm, staccata 3 mm dal vetro (la sua faccia davanti
        # sta 5 mm fuori da quella del vetro, che si vede dalle due parti)
        p.append(C.box_da(f'satinato{f}', (x0 + t + 0.015, min(ym + f * 0.0045, ym + f * 0.0065), 1.30),
                          (x1 - t - 0.015, max(ym + f * 0.0045, ym + f * 0.0065), 1.50), 'a7_satinato', smussa=0))
    # maniglione verticale su tutte e due le facce, e la serratura nel montante
    xg = x1 - 0.045
    for f, yf in ((-1, ya), (1, yb)):
        p.append(C.tubo(f'maniglione{f}', [(xg, yf, 0.80), (xg, yf + f * 0.07, 0.84), (xg, yf + f * 0.075, 1.36), (xg, yf, 1.40)], 0.015, 'inox'))
        p.append(C.cil(f'cilindro{f}', 0.014, 0.008, (xg, yf + f * 0.004, 0.72), 'inox', asse='Y'))
        p.append(C.box(f'cilindro_f{f}', (0.004, 0.006, 0.016), (xg, yf + f * 0.008, 0.72), 'inchiostro', smussa=0))
    _cerniere_mobili(p, (0.25, 1.85), 'alluminio')
    return C.unisci('A7_Vetri_Anta', p, (PC[0], PC[1], 0))


def costruisci(contorno=True):
    C.collezione('A7 Porte d\'ufficio')
    telaio_l = _telaio('A7_Legno_Telaio', 'legno_scuro', 'ottone', (0.25, 1.05, 1.85))
    anta_l = _anta_legno()
    C.figlio(anta_l, telaio_l)
    telaio_v = _telaio('A7_Vetri_Telaio', 'alluminio', 'alluminio', (0.25, 1.85), cw=0.01)
    anta_v = _anta_vetri()
    C.figlio(anta_v, telaio_v)

    cont = []
    DX = 1.0
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('pavimento', (-2.3, -1.7, -0.08), (2.3, 1.4, 0), 'pavimento', smussa=0.02))
        cont.append(A1.parete('I20', 2.75, -2.3, 2.3, nome='muro', vani=[(-DX, 'Porta090'), (DX, 'Porta090')]))
        # dietro: un ufficio (scrivania) e un corridoio d'infermeria (panca)
        cont.append(C.box_da('scrivania', (-1.9, 0.75, 0.72), (-0.3, 1.35, 0.76), 'legno_chiaro', smussa=0.01))
        for x in (-1.85, -0.39):
            cont.append(C.box_da(f'gamba{x}', (x, 0.8, 0), (x + 0.04, 1.3, 0.72), 'ferro_medio', smussa=0.008))
        cont.append(C.box_da('panca', (0.4, 0.9, 0.42), (1.9, 1.3, 0.47), 'plastica_blu', smussa=0.02))
        for x in (0.5, 1.75):
            cont.append(C.box_da(f'gamba_p{x}', (x, 1.0, 0), (x + 0.05, 1.2, 0.42), 'ferro_medio', smussa=0.008))

    def posa(gl, gv):
        def f():
            telaio_l.location.x = -DX
            telaio_v.location.x = DX
            anta_l.rotation_euler.z = math.radians(gl)
            anta_v.rotation_euler.z = math.radians(gv)
        return f

    tutti = [telaio_l, anta_l, telaio_v, anta_v] + cont[:2]
    return {
        'nome': NOME, 'radici': [telaio_l, telaio_v], 'contorno': cont, 'pezzi': {'anta_legno': anta_l, 'anta_vetri': anta_v},
        'viste': [
            dict(nome='chiuse', azimut=22, quota=12, lente=50, posa=posa(0, 0), inquadra=tutti, margine=0.95, lato=(1400, 1000)),
            dict(nome='aperte', azimut=26, quota=14, lente=50, posa=posa(-70, -55), inquadra=tutti, margine=0.95, lato=(1400, 1000)),
        ],
    }
