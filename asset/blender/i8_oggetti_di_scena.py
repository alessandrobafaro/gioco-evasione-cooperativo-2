# I8 · Oggetti di scena: la staffa a muro dell'estintore (I4) e le piccole cose dei distributori automatici (E8) e
# degli armadietti, che il gioco dà in mano ai giocatori: la merendina, il bicchierino del caffè, la carta e i vuoti da
# buttare nel cestino (I4), la foto di casa. Niente marchi: confezioni generiche.
# SCALA: la staffa a grandezza vera, fatta per l'estintore I4; le cose piccole 1,5:1 (la merendina vera è 12 × 4 × 3 cm,
# il bicchierino Ø 5,5 × 6,5 cm), perché si leggano in mano a qualche metro.
#
# Oggetti per il gioco (radici separate, esportate nell'origine; nessuna parte mobile):
#   I8_StaffaEstintore  staffa a muro: piastra verticale con due fasce tonde e la sella di sotto. Origine sul muro
#                       (y = 0) alla quota del fondo dell'estintore; sporge verso -Y. L'estintore I4 ci sta con
#                       l'origine in (0, -0,15, 0) e la manichetta verso il muro (+Y): in Godot (0, 0, 0,15).
#   I8_Merendina        merendina incartata, distesa lungo X, il davanti (scritta) verso -Y; origine al centro sotto
#   I8_Cartaccia        l'incarto della merendina appallottolato; origine al centro sotto
#   I8_Bicchierino      bicchierino di plastica col caffè; origine al centro del fondo
#   I8_BicchierinoVuoto lo stesso vuoto e schiacciato, con il fondo di caffè; origine al centro del fondo
#   I8_BottigliaVuota   bottiglietta d'acqua (come L16_Bottiglietta) vuota e accartocciata, senza tappo, in piedi;
#                       origine al centro del fondo
#   I8_Foto             fotografia di casa (una casa al mare) con il bordo bianco, distesa, il lato alto verso +Y;
#                       origine al centro sotto
import math
import random
import comune as C

NOME = 'I8-oggetti-di-scena'
C.colori({
    'i8_incarto':     ('#F0B83C', 0.45, 0),
    'i8_incarto_2':   ('#C8413A', 0.45, 0),
    'i8_cioccolato':  ('#6B4429', 0.70, 0),
    'i8_trasparente': ('#EEF3F1', 0.20, 0, 0.5),
    'i8_caffe':       ('#4A2C1A', 0.35, 0),
    'i8_mare':        ('#4D9BC9', 0.60, 0),
    'i8_cielo':       ('#BFE0F2', 0.60, 0),
    'i8_sabbia':      ('#EBD39A', 0.80, 0),
})

D = 0.15            # distanza dell'asse dell'estintore dal muro


def _staffa():
    p = []
    f = 'ferro_scuro'
    # piastra a muro con le quattro viti
    p.append(C.box_da('piastra', (-0.035, -0.008, -0.03), (0.035, 0, 0.47), f, smussa=0.004, seg=1))
    for z in (0.0, 0.44):
        p.append(C.cil(f'vite{z}', 0.008, 0.006, (0, -0.011, z), 'ferro_medio', asse='Y', seg=8))
    # sella di sotto: il fondo dell'estintore ci appoggia
    p.append(C.box_da('braccio_sotto', (-0.015, -D + 0.06, -0.016), (0.015, -0.006, 0.0), f, smussa=0.003, seg=1))
    p.append(C.cil('sella', 0.07, 0.012, (0, -D, -0.006), f, smussa=0.003, seg=16))
    p.append(C._oggetto('orlo_sella', C._toro(0.072, 0.006, 18, 5), f, (0, -D, 0.004), (0, 0, 0), 0, 1))
    # due fasce tonde attorno alla bombola, ognuna col suo braccio e la fibbia davanti
    for k, z in enumerate((0.14, 0.40)):
        p.append(C.box_da(f'braccio{k}', (-0.015, -D + 0.09, z - 0.012), (0.015, -0.006, z + 0.012), f, smussa=0.003, seg=1))
        p.append(C._oggetto(f'fascia{k}', C._toro(0.093, 0.007, 22, 5, 1.6), f, (0, -D, z), (0, 0, 0), 0, 1))
        p.append(C.box(f'fibbia{k}', (0.03, 0.012, 0.03), (0, -D - 0.097, z), 'ferro_medio', smussa=0.004, seg=1))
    return C.unisci('I8_StaffaEstintore', p, (0, 0, 0))


def _merendina():
    p = []
    L, W, H = 0.18, 0.06, 0.042
    p.append(C.box('incarto', (L - 0.03, W, H), (0, 0, H / 2), 'i8_incarto', smussa=0.012, seg=2))
    # le due chiusure arricciate alle estremità
    for s in (-1, 1):
        p.append(C.box(f'chiusura{s}', (0.02, W * 0.9, 0.012), (s * (L / 2 - 0.012), 0, H * 0.45), 'i8_incarto', smussa=0.004, seg=1))
    # la fascia rossa e il disegno della merendina
    p.append(C.box('fascia', (0.05, W + 0.002, H + 0.002), (-0.035, 0, H / 2), 'i8_incarto_2', smussa=0.01, seg=2))
    p.append(C.box('dolce', (0.06, 0.004, 0.02), (0.03, -W / 2 - 0.001, H / 2), 'i8_cioccolato', smussa=0.006, seg=1))
    return C.unisci('I8_Merendina', p, (0, 0, 0))


def _cartaccia():
    random.seed(8)
    p = []
    for i in range(5):
        a = i * 1.3
        r = 0.026 + 0.01 * random.random()
        x, y, z = 0.018 * math.cos(a), 0.018 * math.sin(a), 0.03 + 0.012 * random.random()
        p.append(C.sfera(f'piega{i}', r, (x, y, z), 'i8_incarto' if i % 2 == 0 else 'i8_incarto_2', seg=6,
                         scala=(1, 0.8 + 0.3 * random.random(), 0.75)))
    return C.unisci('I8_Cartaccia', p, (0, 0, 0))


def _bicchierino(vuoto):
    p = []
    h = 0.10
    prof = [(0.03, 0.0), (0.042, h - 0.004), (0.045, h), (0.041, h), (0.038, h - 0.004), (0.027, 0.006), (0.0, 0.006)]
    b = C.tornio('bicchiere', prof, (0, 0, 0), 'plastica_bianca', seg=14)
    p.append(b)
    if vuoto:
        p.append(C.cil('fondo', 0.027, 0.004, (0, 0, 0.009), 'i8_caffe', seg=12))
        b.scale = (1.0, 0.55, 0.8)          # schiacciato
        b.rotation_euler = (0, 0, math.radians(20))
    else:
        p.append(C.cil('caffe', 0.039, 0.004, (0, 0, h - 0.012), 'i8_caffe', seg=14))
        p.append(C.box('palettina', (0.006, 0.003, 0.11), (0.018, 0.0, h - 0.01), 'plastica_bianca', smussa=0, rot=(0, math.radians(18), 0)))
    return C.unisci('I8_BicchierinoVuoto' if vuoto else 'I8_Bicchierino', p, (0, 0, 0))


def _bottiglia_vuota():
    p = []
    R, H = 0.035, 0.22
    prof = [(0.0, 0.0), (R - 0.006, 0.0), (R, 0.01), (R * 0.85, 0.06), (R, 0.11), (R * 0.8, 0.14), (R, 0.16), (0.016, 0.2), (0.012, H)]
    b = C.tornio('bottiglia', prof, (0, 0, 0), 'i8_trasparente', seg=10)
    b.scale = (1.0, 0.6, 0.92)               # accartocciata
    b.rotation_euler = (0, 0, math.radians(-15))
    p.append(b)
    p.append(C.cil('etichetta', R * 0.9 + 0.002, 0.05, (0, 0, 0.085), 'plastica_blu', seg=10))
    p[-1].scale = (1.0, 0.62, 1.0)
    p[-1].rotation_euler = (0, 0, math.radians(-15))
    p.append(C.cil('anello', 0.013, 0.008, (0, 0, H - 0.004), 'plastica_bianca', seg=10))
    return C.unisci('I8_BottigliaVuota', p, (0, 0, 0))


def _foto():
    p = []
    W, L, s = 0.15, 0.20, 0.004
    p.append(C.box('cartoncino', (W, L, s), (0, 0, s / 2), 'plastica_bianca', smussa=0.001, seg=1))
    m = 0.012
    w, h = W - 2 * m, L - 2 * m - 0.02
    y0 = -L / 2 + m + 0.02
    z = s + 0.0006
    p.append(C.box('cielo', (w, h * 0.55, 0.001), (0, y0 + h * 0.725, z), 'i8_cielo', smussa=0))
    p.append(C.box('mare', (w, h * 0.25, 0.001), (0, y0 + h * 0.325, z), 'i8_mare', smussa=0))
    p.append(C.box('sabbia', (w, h * 0.2, 0.001), (0, y0 + h * 0.1, z), 'i8_sabbia', smussa=0))
    p.append(C.box('casa', (0.04, 0.035, 0.0012), (-0.03, y0 + h * 0.5, z + 0.0004), 'plastica_bianca', smussa=0))
    p.append(C.cil('tetto', 0.03, 0.0012, (-0.03, y0 + h * 0.5 + 0.03, z + 0.0004), 'plastica_rossa', seg=3, asse='Z'))
    p.append(C.cil('sole', 0.014, 0.0012, (0.04, y0 + h * 0.85, z + 0.0004), 'plastica_gialla', seg=10))
    return C.unisci('I8_Foto', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('I8 Oggetti di scena')
    staffa = _staffa()
    merendina = _merendina()
    cartaccia = _cartaccia()
    bicchierino = _bicchierino(False)
    vuoto = _bicchierino(True)
    bottiglia = _bottiglia_vuota()
    foto = _foto()
    radici = [staffa, merendina, cartaccia, bicchierino, vuoto, bottiglia, foto]

    cont = []
    if contorno:
        cont += C.parete(-0.6, 1.6, 0, 1.2)

    def posa():
        staffa.location = (-0.3, 0, 0.35)
        piccoli = [merendina, cartaccia, bicchierino, vuoto, bottiglia, foto]
        C.in_fila(piccoli, spazio=0.06)
        for o in piccoli:
            o.location.x += 0.45
            o.location.y = -0.3

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=20, quota=18, lente=55, posa=posa, inquadra=radici, margine=0.86, lato=(1300, 900))],
    }
