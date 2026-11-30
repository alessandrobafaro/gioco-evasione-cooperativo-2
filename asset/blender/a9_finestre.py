# A9 · Finestre con l'inferriata, per i muri esterni da 40 cm. Tre misure, con i vani del kit A1:
#   - Cella (A1 FinCella100): 1,00 × 1,10 m, davanzale a 1,20. Due ante a battente, telaio verde come il blindo,
#     inferriata pesante a maglia (sbarre tonde che passano nei piatti).
#   - Mensa, alta e stretta (A1 FinAlta200): 2,00 × 0,70 m, davanzale a 2,10: le finestre "piccole e alte" della mensa,
#     a nastro sotto il soffitto. Due vasistas che si ribaltano verso dentro, inferriata a sbarre verticali.
#   - Ufficio (A1 FinUfficio150): 1,50 × 1,40 m, davanzale a 0,90. Due ante a battente bianche, inferriata a sbarre.
# Il telaio sta a metà del muro (dove la mazzetta passa dall'intonaco al cemento), l'inferriata nella mazzetta verso
# fuori (+Y), il davanzale di pietra sporge sulla facciata. Il vetro è il colore 'vetro' (trasparente).
#
# Oggetti per il gioco: per ogni finestra (Cella, Mensa, Ufficio) un telaio con l'origine a terra al centro del vano,
# sull'asse del muro, come le porte (si mette nel punto (L/2, 0, 0) del pezzo A1). Figli del telaio:
#   A9_<F>_Inferriata   fissa, origine al suo centro: separata per poterla segare o togliere
#   A9_Cella_AntaSx / AntaDx, A9_Ufficio_AntaSx / AntaDx
#                       perno sull'asse delle cerniere, sul lato esterno della finestra (a sinistra per l'anta
#                       sinistra, guardando da dentro, -Y). Si aprono verso dentro: AntaSx su Z da 0 a -90°,
#                       AntaDx su Z da 0 a +90°.
#   A9_Mensa_VasistasSx / VasistasDx
#                       perno sull'orlo basso; si ribaltano verso dentro ruotando su X da 0 a +35°.
import math
import comune as C
import a1_muri as A1

NOME = 'A9-finestre'
YT0, YT1 = -0.03, 0.04        # spessore del telaio fisso
YA0, YA1 = -0.075, -0.025     # spessore delle ante, davanti al telaio (lato stanza)
YI = 0.13                     # piano dell'inferriata, nella mazzetta verso fuori
T = 0.05                      # profilo del telaio


def _vetro(p, x0, x1, z0, z1, y0, y1, mat, prof=0.05, nome='a'):
    """Anta: profilo tutto attorno e vetro in mezzo."""
    for k, (a, b) in enumerate((((x0, z0), (x0 + prof, z1)), ((x1 - prof, z0), (x1, z1)),
                                ((x0 + prof, z0), (x1 - prof, z0 + prof)), ((x0 + prof, z1 - prof), (x1 - prof, z1)))):
        p.append(C.box_da(f'{nome}_profilo{k}', (a[0], y0, a[1]), (b[0], y1, b[1]), mat, smussa=0.008))
    ym = (y0 + y1) / 2
    p.append(C.box_da(f'{nome}_vetro', (x0 + prof - 0.005, ym - 0.004, z0 + prof - 0.005), (x1 - prof + 0.005, ym + 0.004, z1 - prof + 0.005), 'vetro', smussa=0))


def _telaio(nome, w, z0, z1, mat, montante=False):
    p = []
    a = w / 2
    for k, (q0, q1) in enumerate((((-a, z0), (-a + T, z1)), ((a - T, z0), (a, z1)), ((-a + T, z0), (a - T, z0 + T)), ((-a + T, z1 - T), (a - T, z1)))):
        p.append(C.box_da(f'telaio{k}', (q0[0], YT0, q0[1]), (q1[0], YT1, q1[1]), mat, smussa=0.008))
    if montante:
        p.append(C.box_da('montante', (-T / 2, YT0, z0 + T), (T / 2, YT1, z1 - T), mat, smussa=0.008))
    # davanzale di pietra fuori, con il gocciolatoio, e quello interno in marmetta
    p.append(C.box_da('davanzale', (-a - 0.05, YT1, z0 - 0.04), (a + 0.05, 0.245, z0 + 0.015), 'cemento_scuro', smussa=0.01))
    p.append(C.box_da('davanzale_in', (-a, -0.215, z0), (a, YT0, z0 + 0.02), 'cemento', smussa=0.006))
    return p


def _inferriata(nome, w, z0, z1, n_sbarre, traversi, r=0.017):
    """Inferriata nella mazzetta: cornice di piatto, sbarre tonde verticali, piatti orizzontali che le infilano."""
    p = []
    a = w / 2
    f = 0.04
    for k, (q0, q1) in enumerate((((-a, z0), (-a + f, z1)), ((a - f, z0), (a, z1)), ((-a + f, z0), (a - f, z0 + f)), ((-a + f, z1 - f), (a - f, z1)))):
        p.append(C.box_da(f'cornice{k}', (q0[0], YI - 0.012, q0[1]), (q1[0], YI + 0.012, q1[1]), 'ferro_scuro', smussa=0.005))
    # zanche murate nelle spallette
    for s in (-1, 1):
        for z in (z0 + (z1 - z0) * 0.25, z0 + (z1 - z0) * 0.75):
            p.append(C.box_da(f'zanca{s}{z}', (s * a, YI - 0.01, z - 0.025), (s * (a + 0.04), YI + 0.01, z + 0.025), 'ferro_scuro', smussa=0.004))
    for k in range(n_sbarre):
        x = -a + f + (w - 2 * f) * (k + 0.5) / n_sbarre
        p.append(C.cil(f'sbarra{k}', r, z1 - z0 - 2 * f + 0.02, (x, YI, (z0 + z1) / 2), 'ferro_scuro', seg=10))
    for z in traversi:
        p.append(C.box_da(f'piatto{z}', (-a + f, YI - 0.026, z - 0.022), (a - f, YI + 0.026, z + 0.022), 'ferro_scuro', smussa=0.007))
    zc = (z0 + z1) / 2
    return C.unisci(nome, p, (0, YI, zc))


def _anta_battente(nome, x0, x1, z0, z1, mat, lato):
    """Anta a battente; lato = -1 se le cerniere sono a sinistra (x0), +1 a destra (x1). Maniglia sul montante libero."""
    p = []
    _vetro(p, x0, x1, z0, z1, YA0, YA1, mat, 0.045, 'anta')
    xm = x1 - 0.022 if lato < 0 else x0 + 0.022
    zm = (z0 + z1) / 2
    if lato > 0:
        # la maniglia sta sull'anta destra, che chiude per seconda
        p.append(C.box_da('maniglia_base', (xm - 0.016, YA0 - 0.012, zm - 0.04), (xm + 0.016, YA0, zm + 0.04), 'alluminio', smussa=0.006))
        p.append(C.box_da('maniglia', (xm - 0.011, YA0 - 0.045, zm - 0.11), (xm + 0.011, YA0 - 0.022, zm + 0.01), 'alluminio', smussa=0.008))
        p.append(C.box_da('maniglia_collo', (xm - 0.009, YA0 - 0.03, zm - 0.006), (xm + 0.009, YA0 - 0.008, zm + 0.012), 'alluminio', smussa=0.004))
    xc = x0 if lato < 0 else x1
    for z in (z0 + 0.12, z1 - 0.12):
        p.append(C.cil(f'cerniera{z}', 0.009, 0.06, (xc, YA0, z), 'alluminio', smussa=0.002, seg=8))
    return C.unisci(nome, p, (xc, YA0, 0))


def _vasistas(nome, x0, x1, z0, z1, mat):
    p = []
    _vetro(p, x0, x1, z0, z1, YA0, YA1, mat, 0.045, 'vas')
    xm = (x0 + x1) / 2
    p.append(C.box_da('maniglia_base', (xm - 0.04, YA0 - 0.012, z1 - 0.04), (xm + 0.04, YA0, z1 - 0.008), 'alluminio', smussa=0.006))
    p.append(C.box_da('maniglia', (xm - 0.012, YA0 - 0.04, z1 - 0.15), (xm + 0.012, YA0 - 0.018, z1 - 0.02), 'alluminio', smussa=0.008))
    for x in (x0 + 0.1, x1 - 0.1):
        p.append(C.cil(f'cerniera{x}', 0.009, 0.06, (x, YA0, z0), 'alluminio', asse='X', smussa=0.002, seg=8))
    # compassi laterali che tengono il vasistas aperto
    return C.unisci(nome, p, ((x0 + x1) / 2, YA0, z0))


def _cella():
    w, z0, z1 = A1.VANI['FinCella100'][:3]
    mat = 'verde_blindo'
    p = _telaio('A9_Cella', w, z0, z1, mat)
    telaio = C.unisci('A9_Cella_Telaio', p, (0, 0, 0))
    a, o = w / 2 - T, 0.015
    sx = _anta_battente('A9_Cella_AntaSx', -a - o, 0.0, z0 + T - o, z1 - T + o, mat, -1)
    dx = _anta_battente('A9_Cella_AntaDx', 0.0, a + o, z0 + T - o, z1 - T + o, mat, 1)
    inf = _inferriata('A9_Cella_Inferriata', w, z0, z1, 6, (z0 + 0.36, z0 + 0.74), r=0.019)
    for o_ in (sx, dx, inf):
        C.figlio(o_, telaio)
    return telaio, {'sx': sx, 'dx': dx}, inf


def _mensa():
    w, z0, z1 = A1.VANI['FinAlta200'][:3]
    mat = 'bianco_smalto'
    p = _telaio('A9_Mensa', w, z0, z1, mat, montante=True)
    telaio = C.unisci('A9_Mensa_Telaio', p, (0, 0, 0))
    a, o = w / 2 - T, 0.015
    sx = _vasistas('A9_Mensa_VasistasSx', -a - o, -T / 2 + 0.005, z0 + T - o, z1 - T + o, mat)
    dx = _vasistas('A9_Mensa_VasistasDx', T / 2 - 0.005, a + o, z0 + T - o, z1 - T + o, mat)
    inf = _inferriata('A9_Mensa_Inferriata', w, z0, z1, 14, ((z0 + z1) / 2,))
    for o_ in (sx, dx, inf):
        C.figlio(o_, telaio)
    return telaio, {'sx': sx, 'dx': dx}, inf


def _ufficio():
    w, z0, z1 = A1.VANI['FinUfficio150'][:3]
    mat = 'bianco_smalto'
    p = _telaio('A9_Ufficio', w, z0, z1, mat)
    telaio = C.unisci('A9_Ufficio_Telaio', p, (0, 0, 0))
    a, o = w / 2 - T, 0.015
    sx = _anta_battente('A9_Ufficio_AntaSx', -a - o, 0.0, z0 + T - o, z1 - T + o, mat, -1)
    dx = _anta_battente('A9_Ufficio_AntaDx', 0.0, a + o, z0 + T - o, z1 - T + o, mat, 1)
    inf = _inferriata('A9_Ufficio_Inferriata', w, z0, z1, 10, (z0 + 0.45, z1 - 0.45))
    for o_ in (sx, dx, inf):
        C.figlio(o_, telaio)
    return telaio, {'sx': sx, 'dx': dx}, inf


def costruisci(contorno=True):
    C.collezione('A9 Finestre')
    cella, ante_c, inf_c = _cella()
    mensa, ante_m, inf_m = _mensa()
    ufficio, ante_u, inf_u = _ufficio()
    X = {'cella': -2.55, 'mensa': 0.0, 'ufficio': 2.65}

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('pavimento', (-3.8, -1.3, -0.08), (4.0, 1.4, 0), 'pavimento', smussa=0.02))
        cont.append(A1.parete('E40', 3.2, -3.8, 4.0, nome='muro', vani=[(X['cella'], 'FinCella100'), (X['mensa'], 'FinAlta200'),
                                                                        (X['ufficio'], 'FinUfficio150')]))

    def posa(aperte):
        def f():
            cella.location.x, mensa.location.x, ufficio.location.x = X['cella'], X['mensa'], X['ufficio']
            g = 1 if aperte else 0
            ante_c['sx'].rotation_euler.z = math.radians(-70 * g)
            ante_m['dx'].rotation_euler.x = math.radians(30 * g)
            ante_u['dx'].rotation_euler.z = math.radians(55 * g)
        return f

    tutti = [cella, mensa, ufficio] + cont
    return {
        'nome': NOME, 'radici': [cella, mensa, ufficio], 'contorno': cont,
        'pezzi': {'cella_ante': ante_c, 'mensa_vasistas': ante_m, 'ufficio_ante': ante_u,
                  'inferriate': {'cella': inf_c, 'mensa': inf_m, 'ufficio': inf_u}},
        'viste': [
            dict(nome='dentro', azimut=16, quota=8, lente=50, posa=posa(True), inquadra=tutti, margine=0.95, lato=(1500, 900)),
            dict(nome='fuori', azimut=200, quota=10, lente=50, posa=posa(False), inquadra=tutti, margine=0.95, lato=(1500, 900)),
        ],
    }
