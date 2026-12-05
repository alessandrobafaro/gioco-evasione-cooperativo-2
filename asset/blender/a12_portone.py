# A12 · Portone sulla strada: l'ultima porta, fra l'atrio d'ingresso e la strada.
# Luce 1,40 × 2,60 m nel muro esterno da 40 cm (pezzo A1 Portone140, foro 1,56 × 2,68): nelle piante il portone è largo
# 1,40. Due ante d'acciaio verde scuro da 0,70 che si aprono verso dentro (-Y), con le bugne a cuscino e le borchie dalla
# parte della strada, il pomolo fisso d'ottone e la serratura grossa; dentro, la maniglia e i catenacci dell'anta
# ferma. Fuori c'è il portale di pietra con la soglia, la lampada, la targa "INGRESSO" e il citofono con la telecamera.
# La portina pedonale non c'è: in un'anta da 0,70 non ci sta; il portone stesso è già della misura di una persona.
#
# Oggetti per il gioco (origine a terra al centro del vano, sull'asse del muro, come le altre porte):
#   A12_Telaio      telaio, portale, soglia, lampada, targa, citofono
#   A12_AntaSx      figlia del telaio, anta ferma con i catenacci, perno sulle cerniere a sinistra (guardando da
#                   dentro, -Y). Si apre verso dentro ruotando su Z da 0 a -90°.
#   A12_AntaDx      figlia del telaio, anta che si apre per prima, con la serratura e il pomolo; perno sulle cerniere
#                   a destra. Si apre verso dentro ruotando su Z da 0 a +90°.
import math
import comune as C
import a1_muri as A1

NOME = 'A12-portone'
LV, HV = 1.40, 2.60
FW, FH = A1.VANI['Portone140'][0], A1.VANI['Portone140'][2]
S = 0.20
YA0, YA1 = 0.065, 0.135          # spessore delle ante
FERRO = 'ferro_scuro'
VERDE = 'a12_verde'
C.colori({'a12_verde': ('#3F6255', 0.50, 0)})
CERN = (0.25, 1.30, 2.35)


def _telaio():
    p = []
    a, b = LV / 2, FW / 2
    for s in (-1, 1):
        p.append(C.box_da(f'stipite{s}', (s * a, YA0 - 0.005, 0), (s * b, S + 0.005, FH), FERRO, smussa=0.01))
        p.append(C.box_da(f'battuta{s}', (s * a, YA1, 0), (s * (a - 0.025), YA1 + 0.04, HV), FERRO, smussa=0.006))
        # mazzetta verso l'atrio, intonacata
        p.append(C.box_da(f'imbotte{s}', (s * (b - 0.006), -S - 0.004, 0), (s * b, YA0 - 0.005, FH), 'intonaco', smussa=0))
    p.append(C.box_da('architrave', (-b, YA0 - 0.005, HV), (b, S + 0.005, FH), FERRO, smussa=0.01))
    p.append(C.box_da('battuta_alta', (-a, YA1, HV - 0.025), (a, YA1 + 0.04, HV), FERRO, smussa=0.006))
    p.append(C.box_da('imbotte_alta', (-b, -S - 0.004, FH - 0.006), (b, YA0 - 0.005, FH), 'intonaco', smussa=0))
    # portale di pietra sulla facciata: piedritti, architrave e cornice
    pa, pb = b, b + 0.24
    for s in (-1, 1):
        x0, x1 = sorted((s * pa, s * pb))
        p.append(C.box_da(f'piedritto{s}', (x0, S - 0.01, 0), (x1, S + 0.07, FH + 0.02), 'cemento_scuro', smussa=0.015))
        p.append(C.box_da(f'zoccolo_portale{s}', (min(x0, x1) - (0.02 if s < 0 else 0), S - 0.01, 0), (max(x0, x1) + (0.02 if s > 0 else 0), S + 0.09, 0.35), 'cemento_scuro', smussa=0.015))
    p.append(C.box_da('architrave_pietra', (-pb, S - 0.01, FH + 0.02), (pb, S + 0.07, FH + 0.30), 'cemento_scuro', smussa=0.015))
    p.append(C.box_da('cornice', (-pb - 0.06, S - 0.01, FH + 0.30), (pb + 0.06, S + 0.13, FH + 0.38), 'cemento_scuro', smussa=0.02))
    # targa e lampada sopra il portale
    p.append(C.box_da('targa', (-0.32, S + 0.07, FH + 0.09), (0.32, S + 0.085, FH + 0.23), 'targhetta', smussa=0.008))
    p.append(C.testo('targa_scritta', 'INGRESSO', 0.075, 0.004, (0, S + 0.087, FH + 0.16), (math.pi / 2, 0, math.pi), 'inchiostro', grassetto=0.0015))
    p.append(C.box_da('lampada_staffa', (-0.03, S + 0.13, FH + 0.40), (0.03, S + 0.22, FH + 0.46), FERRO, smussa=0.008))
    p.append(C.box_da('lampada', (-0.12, S + 0.18, FH + 0.40), (0.12, S + 0.32, FH + 0.47), FERRO, smussa=0.02))
    p.append(C.box_da('lampada_vetro', (-0.10, S + 0.20, FH + 0.385), (0.10, S + 0.30, FH + 0.40), 'luce_gialla', smussa=0.005))
    # soglia di pietra; sporge 5 mm dalla faccia del muro verso l'atrio, perché a filo (-S) la sua testata stava sullo
    # stesso piano dell'intonaco e dello zoccolo e i colori si contendevano i pixel
    p.append(C.box_da('soglia', (-b - 0.10, -S - 0.005, -0.02), (b + 0.10, S + 0.30, 0.02), 'cemento_scuro', smussa=0.012))
    # citofono con la telecamera, sul piedritto destro (guardando dalla strada è quello a sinistra, -X)
    xc = -(pa + pb) / 2
    yc = S + 0.07
    p.append(C.box_da('citofono', (xc - 0.07, yc, 1.25), (xc + 0.07, yc + 0.035, 1.55), 'inox', smussa=0.012, seg=3))
    p.append(C.cil('citofono_lente', 0.018, 0.012, (xc, yc + 0.037, 1.49), 'lente', asse='Y', smussa=0.003))
    p.append(C.cil('citofono_tasto', 0.022, 0.012, (xc, yc + 0.037, 1.33), 'ottone', asse='Y', smussa=0.004))
    for k in range(4):
        p.append(C.box_da(f'citofono_griglia{k}', (xc - 0.04, yc + 0.035, 1.38 + k * 0.016), (xc + 0.04, yc + 0.04, 1.388 + k * 0.016), 'inchiostro', smussa=0))
    # metà fisse delle cerniere, dalla parte dell'atrio
    for s in (-1, 1):
        for z in CERN:
            p.append(C.cil(f'cern{s}{z}', 0.026, 0.09, (s * (a + 0.004), YA0 - 0.018, z + 0.045), FERRO, smussa=0.007))
    return C.unisci('A12_Telaio', p, (0, 0, 0))


def _anta(nome, x0, x1, perno, cern_x, attiva):
    p = []
    z0, z1 = 0.025, HV - 0.006
    ya, yb = YA0, YA1
    p.append(C.box_da('anta', (x0, ya, z0), (x1, yb, z1), VERDE, smussa=0.012))
    # fuori (+Y): cornice in rilievo, due bugne a cuscino, borchie sui traversi
    m = 0.09
    yr = yb + 0.018
    for k, (q0, q1) in enumerate((((x0, z0), (x0 + m, z1)), ((x1 - m, z0), (x1, z1)), ((x0 + m, z0), (x1 - m, z0 + m)),
                                  ((x0 + m, 1.06), (x1 - m, 1.06 + m)), ((x0 + m, z1 - m), (x1 - m, z1)))):
        p.append(C.box_da(f'cornice{k}', (q0[0], yb, q0[1]), (q1[0], yr, q1[1]), VERDE, smussa=0.01))
    for nome_b, za, zb in (('bassa', z0 + m, 1.06), ('alta', 1.06 + m, z1 - m)):
        p.append(C.box_da(f'bugna_{nome_b}', (x0 + m + 0.035, yb, za + 0.035), (x1 - m - 0.035, yb + 0.034, zb - 0.035), VERDE, smussa=0.03, seg=1))
    xs = [x0 + m / 2] + [x0 + m + (x1 - x0 - 2 * m) * (k + 0.5) / 3 for k in range(3)] + [x1 - m / 2]
    for z in (z0 + m / 2, 1.06 + m / 2, z1 - m / 2):
        for x in xs:
            p.append(C.sfera(f'borchia{x}{z}', 0.018, (x, yr, z), FERRO, seg=8, scala=(1, 0.6, 1)))
    # dentro (-Y): cornice piatta
    for k, (q0, q1) in enumerate((((x0 + 0.05, 0.12), (x0 + 0.08, z1 - 0.12)), ((x1 - 0.08, 0.12), (x1 - 0.05, z1 - 0.12)),
                                  ((x0 + 0.08, 0.12), (x1 - 0.08, 0.15)), ((x0 + 0.08, z1 - 0.15), (x1 - 0.08, z1 - 0.12)))):
        p.append(C.box_da(f'filetto{k}', (q0[0], ya - 0.008, q0[1]), (q1[0], ya, q1[1]), VERDE, smussa=0.004))
    if attiva:
        xl = x0 + 0.10                 # bordo che chiude: è a sinistra per l'anta destra
        # fuori: pomolo fisso e bocchetta della chiave
        p.append(C.cil('pomolo_rosetta', 0.045, 0.02, (xl + 0.02, yr + 0.01, 1.12), 'ottone', asse='Y', smussa=0.006, seg=16))
        p.append(C.sfera('pomolo', 0.05, (xl + 0.02, yr + 0.07, 1.12), 'ottone', seg=16, scala=(1, 0.75, 1)))
        p.append(C.cil('pomolo_collo', 0.02, 0.05, (xl + 0.02, yr + 0.035, 1.12), 'ottone', asse='Y'))
        p.append(C.box_da('bocchetta', (xl - 0.01, yr, 0.88), (xl + 0.05, yr + 0.012, 1.0), 'ottone', smussa=0.006))
        p.append(C.cil('toppa', 0.011, 0.006, (xl + 0.02, yr + 0.013, 0.96), 'inchiostro', asse='Y'))
        p.append(C.box('toppa_f', (0.009, 0.006, 0.03), (xl + 0.02, yr + 0.013, 0.935), 'inchiostro', smussa=0))
        # coprifilo che chiude la fessura fra le ante
        p.append(C.box_da('coprifilo', (x0 - 0.03, yb, z0 + 0.02), (x0 + 0.02, yb + 0.02, z1 - 0.02), VERDE, smussa=0.006))
        # dentro: serratura grossa con la maniglia
        p.append(C.box_da('serratura', (x0 + 0.04, ya - 0.06, 0.88), (x0 + 0.24, ya, 1.24), 'ferro_medio', smussa=0.014, seg=3))
        p.append(C.cil('rosetta', 0.03, 0.012, (x0 + 0.17, ya - 0.066, 1.12), FERRO, asse='Y', smussa=0.004))
        p.append(C.box_da('leva', (x0 + 0.16, ya - 0.11, 1.105), (x0 + 0.33, ya - 0.08, 1.135), FERRO, smussa=0.01))
        p.append(C.cil('perno_leva', 0.012, 0.04, (x0 + 0.17, ya - 0.09, 1.12), FERRO, asse='Y'))
    else:
        # dentro: catenacci in alto e in basso sul bordo libero
        xr = x1 - 0.07
        for z0c, z1c in ((0.06, 0.55), (z1 - 0.55, z1 - 0.06)):
            p.append(C.cil(f'catenaccio{z0c}', 0.013, z1c - z0c, (xr, ya - 0.03, (z0c + z1c) / 2), 'ferro_medio', smussa=0.004, seg=10))
            for z in (z0c + 0.08, z1c - 0.08):
                p.append(C.box_da(f'guida{z}', (xr - 0.035, ya - 0.05, z - 0.025), (xr + 0.035, ya, z + 0.025), FERRO, smussa=0.006))
            zp = (z0c + z1c) / 2
            p.append(C.cil(f'pomolo_c{z0c}', 0.009, 0.06, (xr - 0.04, ya - 0.03, zp), 'ferro_medio', asse='X'))
            p.append(C.sfera(f'pomolo_cs{z0c}', 0.018, (xr - 0.075, ya - 0.03, zp), 'ferro_medio', seg=10))
    # metà mobili delle cerniere
    for z in CERN:
        p.append(C.cil(f'cern_m{z}', 0.026, 0.10, (cern_x, YA0 - 0.018, z + 0.09 + 0.05), FERRO, smussa=0.007))
        x_a, x_b = sorted((cern_x, cern_x + (0.20 if cern_x < 0 else -0.20)))
        p.append(C.box_da(f'bandella{z}', (x_a, ya - 0.014, z + 0.10), (x_b, ya, z + 0.18), FERRO, smussa=0.005))
    return C.unisci(nome, p, perno)


def costruisci(contorno=True):
    C.collezione('A12 Portone')
    telaio = _telaio()
    a = LV / 2
    xm = 0.0
    cx = a + 0.004
    sx = _anta('A12_AntaSx', -a + 0.004, xm - 0.003, (-cx, YA0 - 0.018, 0), -cx, False)
    dx = _anta('A12_AntaDx', xm + 0.003, a - 0.004, (cx, YA0 - 0.018, 0), cx, True)
    for o in (sx, dx):
        C.figlio(o, telaio)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('pavimento', (-2.1, -1.7, -0.08), (2.1, 0.0, 0), 'pavimento', smussa=0.02))
        cont.append(C.box_da('marciapiede', (-2.1, 0.0, -0.08), (2.1, 1.5, -0.01), 'cemento', smussa=0.02))
        cont.append(A1.parete('E40', 3.6, -2.1, 2.1, 'Portone140', nome='muro'))

    def posa(gs, gd):
        def f():
            sx.rotation_euler.z = math.radians(gs)
            dx.rotation_euler.z = math.radians(gd)
        return f

    tutti = [telaio, sx, dx] + cont
    return {
        'nome': NOME, 'radici': [telaio], 'contorno': cont, 'pezzi': {'anta_sx': sx, 'anta_dx': dx},
        'viste': [
            dict(nome='fuori', azimut=200, quota=10, lente=50, posa=posa(0, 0), inquadra=tutti, margine=0.95, lato=(1100, 1100)),
            dict(nome='dentro', azimut=28, quota=12, lente=50, posa=posa(-20, 80), inquadra=tutti, margine=0.95, lato=(1100, 1100)),
        ],
    }
