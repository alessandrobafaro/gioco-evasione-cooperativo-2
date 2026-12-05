# A8 · Uscita di sicurezza: porta tagliafuoco a due ante con i maniglioni antipanico e il cartello verde luminoso.
# Luce 1,20 × 2,10 m in un muro ESTERNO da 40 cm (pezzo A1 Porta120 del muro E40, foro 1,36 × 2,18): nelle piante le
# uscite di sicurezza danno tutte fuori (tetto basso dell'Ala B, dagli uffici e dal nodo ovest dei ballatoi).
# Si apre verso fuori (+Y), come vuole la regola delle uscite: il telaio sta sul filo esterno del muro, le ante
# chiudono a filo della facciata e la mazzetta verso la stanza è rivestita di lamiera. Anta principale da 0,80 m,
# anta secondaria da 0,40; i maniglioni rossi stanno sulla faccia interna (-Y). Il cartello (uomo che corre verso la
# porta, con la freccia) è sopra la porta, sulla faccia interna, con la luce propria.
#
# Oggetti per il gioco (origine a terra al centro del vano, sull'asse del muro, come A3):
#   A8_Telaio       telaio, rivestimento della mazzetta, cerniere fisse
#   A8_Cartello     figlio del telaio: il cartello luminoso (si può usare anche da solo, origine nel suo centro
#                   sulla faccia del muro)
#   A8_Anta         figlia del telaio, anta principale: perno sulle cerniere a sinistra (guardando da dentro, -Y).
#                   Si apre verso +Y ruotando su Z da 0 a +100°.
#   A8_AntaPiccola  figlia del telaio, anta secondaria: perno sulle cerniere a destra. Si apre verso +Y ruotando
#                   su Z da 0 a -100°.
import math
import comune as C
import a1_muri as A1

NOME = 'A8-uscita-sicurezza'
LV, HV = 1.20, 2.10
FW, FH = A1.VANI['Porta120'][0], A1.VANI['Porta120'][2]
S = 0.20                          # metà spessore del muro
YA0, YA1 = 0.135, 0.195           # spessore delle ante, a filo della facciata
XM = -LV / 2 + 0.80               # battuta fra le due ante
FERRO = 'ferro_scuro'
C.colori({
    'a8_verde': ('#14A055', 0.40, 1.6),
    'a8_bianco': ('#F4FFF6', 0.40, 2.2),
})


def _telaio():
    p = []
    a, b = LV / 2, FW / 2
    for s in (-1, 1):
        # stipite sul filo esterno e battuta contro cui chiudono le ante
        p.append(C.box_da(f'stipite{s}', (s * a, YA0 - 0.04, 0), (s * b, S + 0.008, FH), FERRO, smussa=0.008))
        p.append(C.box_da(f'cornice_f{s}', (s * a, S, 0), (s * (b + 0.035), S + 0.022, FH + 0.035), FERRO, smussa=0.006))
        p.append(C.box_da(f'battuta{s}', (s * a, YA0 - 0.035, 0), (s * (a - 0.02), YA0, HV), FERRO, smussa=0.004))
        # rivestimento della mazzetta verso la stanza, con la cornice sulla faccia interna
        p.append(C.box_da(f'imbotte{s}', (s * (b - 0.012), -S - 0.008, 0), (s * b, YA0 - 0.04, FH), 'grigio_armadio', smussa=0.004))
        p.append(C.box_da(f'cornice_d{s}', (s * (b - 0.012), -S - 0.022, 0), (s * (b + 0.035), -S, FH + 0.035), 'grigio_armadio', smussa=0.006))
    p.append(C.box_da('architrave', (-b, YA0 - 0.04, HV), (b, S + 0.008, FH), FERRO, smussa=0.008))
    p.append(C.box_da('cornice_f_alta', (-b - 0.035, S, FH), (b + 0.035, S + 0.022, FH + 0.035), FERRO, smussa=0.006))
    p.append(C.box_da('battuta_alta', (-a, YA0 - 0.035, HV - 0.02), (a, YA0, HV), FERRO, smussa=0.004))
    p.append(C.box_da('imbotte_alta', (-b, -S - 0.008, FH - 0.012), (b, YA0 - 0.04, FH), 'grigio_armadio', smussa=0.004))
    p.append(C.box_da('cornice_d_alta', (-b - 0.035, -S - 0.022, FH - 0.012), (b + 0.035, -S, FH + 0.035), 'grigio_armadio', smussa=0.006))
    p.append(C.box_da('soglia', (-b, -S - 0.01, 0), (b, S + 0.01, 0.015), 'ferro_medio', smussa=0.004))
    for s in (-1, 1):
        for z in (0.30, 1.75):
            p.append(C.cil(f'cern{s}{z}', 0.02, 0.07, (s * (a + 0.002), YA1 + 0.018, z + 0.035), FERRO, smussa=0.005))
    return C.unisci('A8_Telaio', p, (0, 0, 0))


def _cartello():
    """Cassetta luminosa sopra la porta: fondo verde, porta e uomo che corre in bianco, freccia verso la porta."""
    p = []
    zc = FH + 0.22
    y0 = -S - 0.002                    # appoggiata alla faccia interna del muro
    p.append(C.box_da('cassetta', (-0.24, y0 - 0.07, zc - 0.10), (0.24, y0, zc + 0.10), 'bianco_smalto', smussa=0.012, seg=3))
    yv = y0 - 0.074
    p.append(C.box_da('schermo', (-0.215, yv, zc - 0.078), (0.215, y0 - 0.07, zc + 0.078), 'a8_verde', smussa=0.004))
    yb = yv - 0.004
    B = 'a8_bianco'
    # porta: telaio bianco aperto in basso
    for nome, q0, q1 in (('porta_sx', (0.085, -0.062), (0.099, 0.058)), ('porta_dx', (0.161, -0.062), (0.175, 0.058)),
                         ('porta_alto', (0.085, 0.044), (0.175, 0.058))):
        p.append(C.box_da(nome, (q0[0], yb, zc + q0[1]), (q1[0], yv, zc + q1[1]), B, smussa=0))
    # uomo che corre verso la porta (verso +X)
    ym = (yb + yv) / 2

    def asta(nome, a, b, largo=0.013):
        dx, dz = b[0] - a[0], b[1] - a[1]
        lungo = math.hypot(dx, dz) + largo * 0.6
        p.append(C.box(nome, (largo, 0.004, lungo), ((a[0] + b[0]) / 2, ym, zc + (a[1] + b[1]) / 2), B, smussa=0,
                       rot=(0, math.atan2(dx, dz), 0)))
    p.append(C.sfera('testa', 0.0135, (0.046, ym, zc + 0.051), B, seg=12, scala=(1, 0.3, 1)))
    spalla, anca = (0.034, 0.030), (0.012, -0.012)
    asta('busto', anca, spalla, 0.022)
    asta('braccio_av', spalla, (0.058, 0.018)); asta('avambraccio_av', (0.058, 0.018), (0.074, 0.034))
    asta('braccio_ind', spalla, (0.010, 0.014)); asta('avambraccio_ind', (0.010, 0.014), (-0.010, 0.000))
    asta('coscia_av', anca, (0.042, -0.030)); asta('gamba_av', (0.042, -0.030), (0.042, -0.062))
    asta('coscia_ind', anca, (-0.008, -0.038)); asta('gamba_ind', (-0.008, -0.038), (-0.036, -0.050))
    # freccia
    p.append(C.box_da('freccia_asta', (-0.185, yb, zc - 0.009), (-0.085, yv, zc + 0.009), B, smussa=0))
    p.append(C.cil('freccia_punta', 0.045, 0.004, (-0.08, (yb + yv) / 2, zc), B, asse='Y', seg=3))
    ob = C.unisci('A8_Cartello', p, (0, y0, zc))
    return ob


def _anta(nome, x0, x1, perno, battuta, principale):
    """Anta tagliafuoco: lamiera grigia, maniglione antipanico rosso sulla faccia interna."""
    p = []
    z0, z1 = 0.012, HV - 0.005
    ya, yb = YA0, YA1
    p.append(C.box_da('anta', (x0, ya, z0), (x1, yb, z1), 'grigio_armadio', smussa=0.012, seg=3))
    # maniglione antipanico: due scatole nere e la barra rossa
    xa, xb = (x0 + 0.06, x1 - 0.09) if battuta > 0 else (x0 + 0.09, x1 - 0.06)
    xs = xb if battuta > 0 else xa       # scatola del meccanismo, verso la battuta
    xq = xa if battuta > 0 else xb       # supporto dalla parte delle cerniere
    zb = 1.0
    p.append(C.box_da('meccanismo', (xs - 0.075, ya - 0.075, zb - 0.07), (xs + 0.075, ya, zb + 0.07), 'plastica_nera', smussa=0.02, seg=3))
    p.append(C.box_da('supporto', (xq - 0.035, ya - 0.075, zb - 0.06), (xq + 0.035, ya, zb + 0.06), 'plastica_nera', smussa=0.015, seg=3))
    p.append(C.cil('barra', 0.024, abs(xs - xq), ((xs + xq) / 2, ya - 0.06, zb), 'rosso_sicurezza', asse='X', smussa=0.006, seg=12))
    if principale:
        # targhetta adesiva "spingere" sopra la barra: sporge 2,4 mm dall'anta e la scritta altri 2,4 mm (con 2 mm
        # il verde e il grigio si contendevano i pixel guardando la porta da lontano)
        p.append(C.box_da('adesivo', ((xs + xq) / 2 - 0.12, ya - 0.0024, zb + 0.13), ((xs + xq) / 2 + 0.12, ya + 0.001, zb + 0.20), 'a8_verde', smussa=0))
        p.append(C.testo('spingere', 'SPINGERE', 0.035, 0.003, ((xs + xq) / 2, ya - 0.0033, zb + 0.165), (math.pi / 2, 0, 0), 'bianco_smalto', grassetto=0.0006))
    else:
        # asta verticale dei catenacci dell'anta secondaria
        xr = x0 + 0.05 if battuta < 0 else x1 - 0.05
        p.append(C.cil('asta', 0.009, z1 - z0 - 0.1, (xr, ya - 0.015, (z0 + z1) / 2), 'ferro_medio', seg=8))
        for z in (0.06, z1 - 0.06):
            p.append(C.box_da(f'guida_asta{z}', (xr - 0.02, ya - 0.025, z - 0.03), (xr + 0.02, ya, z + 0.03), 'ferro_medio', smussa=0.005))
    # cerniere mobili, sulla faccia esterna
    xc = perno[0]
    for z in (0.30, 1.75):
        p.append(C.cil(f'cern_m{z}', 0.02, 0.08, (xc, YA1 + 0.018, z + 0.07 + 0.04), FERRO, smussa=0.005))
    return C.unisci(nome, p, perno)


def costruisci(contorno=True):
    C.collezione('A8 Uscita di sicurezza')
    telaio = _telaio()
    cartello = _cartello()
    a = LV / 2
    pr = (-a - 0.002, YA1 + 0.018, 0)
    ps = (a + 0.002, YA1 + 0.018, 0)
    anta = _anta('A8_Anta', -a + 0.004, XM - 0.002, pr, 1, True)
    piccola = _anta('A8_AntaPiccola', XM + 0.002, a - 0.004, ps, -1, False)
    for o in (cartello, anta, piccola):
        C.figlio(o, telaio)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('pavimento', (-1.8, -1.6, -0.08), (1.8, 1.8, 0), 'pavimento', smussa=0.02))
        cont.append(A1.parete('E40', 3.0, -1.8, 1.8, 'Porta120', nome='muro'))

    def posa(ga, gp):
        def f():
            anta.rotation_euler.z = math.radians(ga)
            piccola.rotation_euler.z = math.radians(gp)
        return f

    tutti = [telaio, cartello, anta, piccola] + cont
    return {
        'nome': NOME, 'radici': [telaio], 'contorno': cont, 'pezzi': {'anta': anta, 'anta_piccola': piccola, 'cartello': cartello},
        'viste': [
            dict(nome='dentro', azimut=24, quota=10, lente=50, posa=posa(0, 0), inquadra=tutti, margine=0.94, lato=(1100, 1100)),
            dict(nome='fuori', azimut=200, quota=12, lente=50, posa=posa(90, 0), inquadra=tutti, margine=0.94, lato=(1100, 1100)),
        ],
    }
