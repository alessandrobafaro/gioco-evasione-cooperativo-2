# E4 · Carrello dei libri: fa il giro delle sezioni una volta alla settimana, anche in isolamento.
# Dalla pianta: 0,50 × 1,00 m. Bifacciale, con due ripiani inclinati per parte (i libri si appoggiano alla
# costola centrale e non cadono quando il carrello si muove), un ripiano piano in basso, quattro ruote piroettanti
# e il maniglione da spingere.
#
# Un oggetto per il gioco: E4_CarrelloLibri, origine a terra al centro dell'ingombro; lungo X, con il maniglione
# verso +X; le due facce di libri guardano verso -Y e +Y. Nessuna parte mobile (le ruote non girano).
import math
import random
import comune as C

NOME = 'E4-carrello-libri'
L, W, H = 0.96, 0.48, 1.0
A = math.radians(16)          # inclinazione dei ripiani
COPERTINE = ['stoffa_rossa', 'stoffa_blu', 'stoffa_verde', 'cartella_gialla', 'carta', 'legno_scuro',
             'plastica_arancio', 'cartella_azzurra', 'similpelle', 'stoffa_grigia', 'cartella_rossa']


def _ruota(nome, x, y, r, p, zt):
    p.append(C.cil(nome + '_perno', 0.012, zt - 2 * r + 0.01, (x, y, 2 * r + (zt - 2 * r) / 2), 'ferro_medio', seg=8))
    p.append(C.box(nome + '_forcella', (0.024, 2 * r * 0.9, 0.03), (x - r * 0.35, y, 2 * r + 0.005), 'ferro_medio', smussa=0.006, seg=1))
    p.append(C.cil(nome, r, 0.03, (x - r * 0.35, y, r), 'gomma_nera', asse='Y', smussa=0.008, seg=12))
    p.append(C.cil(nome + '_mozzo', r * 0.45, 0.034, (x - r * 0.35, y, r), 'plastica_grigia', asse='Y', smussa=0.003, seg=8))


def _ruota_x(v, th):
    """Ruota il vettore v attorno a X di th."""
    x, y, z = v
    return (x, y * math.cos(th) - z * math.sin(th), y * math.sin(th) + z * math.cos(th))


def _ripiano_inclinato(nome, s, zs, p, seme):
    """Ripiano inclinato verso la costola, sul lato s (-1 = -Y), con i suoi libri."""
    th = s * A
    lw = 0.2
    c = (0, s * (0.025 + lw / 2 * math.cos(A)), zs)
    p.append(C.box(nome, (L - 0.06, lw, 0.015), c, 'verde_istituto', smussa=0.004, rot=(th, 0, 0)))
    # bordino all'orlo esterno
    e = _ruota_x((0, s * lw / 2, 0.025), th)
    p.append(C.box(nome + '_bordo', (L - 0.06, 0.012, 0.05), (0, c[1] + e[1], c[2] + e[2]), 'verde_istituto', smussa=0.004, rot=(th, 0, 0)))
    rnd = random.Random(seme)
    x = -L / 2 + 0.05
    k = 0
    while x < L / 2 - 0.07:
        k += 1
        sp = rnd.uniform(0.025, 0.05)
        h = rnd.uniform(0.19, 0.26)
        d = rnd.uniform(0.13, 0.16)
        if x > L / 2 - 0.2 and rnd.random() < 0.5:
            break
        off = _ruota_x((0, -s * (lw / 2 - d / 2 - 0.005), 0.0075 + h / 2), th)
        p.append(C.box(f'{nome}_libro{k}', (sp, d, h), (x + sp / 2, c[1] + off[1], c[2] + off[2]), COPERTINE[rnd.randrange(len(COPERTINE))], smussa=0, rot=(th, 0, 0)))
        x += sp + 0.002


def costruisci(contorno=True):
    C.collezione('E4 Carrello dei libri')
    p = []
    zr = 0.13
    for sx in (-1, 1):
        for sy in (-1, 1):
            _ruota(f'ruota{sx}{sy}', sx * (L / 2 - 0.07), sy * (W / 2 - 0.06), 0.045, p, zr)
    # telaio: due testate di lamiera piegata, costola centrale, ripiano basso con il bordino
    for s in (-1, 1):
        x = s * (L / 2 - 0.0125)
        p.append(C.box_da(f'testata{s}', (x - 0.0125, -W / 2, zr), (x + 0.0125, W / 2, H - 0.03), 'verde_istituto', smussa=0.01, seg=2))
        p.append(C.box_da(f'testata_orlo{s}', (x - 0.018, -W / 2 - 0.006, H - 0.04), (x + 0.018, W / 2 + 0.006, H), 'verde_istituto', smussa=0.012, seg=2))
        p.append(C.box_da(f'paracolpi{s}', (x - 0.02, -W / 2 - 0.01, zr), (x + 0.02, W / 2 + 0.01, zr + 0.05), 'gomma_nera', smussa=0.015, seg=2))
    p.append(C.box_da('costola', (-L / 2 + 0.025, -0.02, zr + 0.06), (L / 2 - 0.025, 0.02, H - 0.08), 'verde_istituto', smussa=0.006))
    p.append(C.box_da('ripiano_basso', (-L / 2 + 0.025, -W / 2 + 0.01, zr), (L / 2 - 0.025, W / 2 - 0.01, zr + 0.02), 'verde_istituto', smussa=0.005))
    for s in (-1, 1):
        p.append(C.box_da(f'bordino_basso{s}', (-L / 2 + 0.025, s * (W / 2 - 0.01) - 0.006, zr + 0.02), (L / 2 - 0.025, s * (W / 2 - 0.01) + 0.006, zr + 0.07), 'verde_istituto', smussa=0.004))
    # ripiani inclinati con i libri
    for s in (-1, 1):
        for j, zs in enumerate((0.47, 0.76)):
            _ripiano_inclinato(f'ripiano{s}{j}', s, zs, p, seme=int(17 * (s + 2) + 5 * j))
    # in basso: libri coricati in pila e una scatola di cartone con il nome della sezione
    rnd = random.Random(3)
    for s, xs in ((-1, -0.3), (1, 0.05)):
        z = zr + 0.02
        for j in range(4):
            t = rnd.uniform(0.03, 0.05)
            p.append(C.box(f'pila{s}{j}', (0.22, 0.16, t), (xs + rnd.uniform(-0.01, 0.01), s * 0.11, z + t / 2), COPERTINE[rnd.randrange(len(COPERTINE))], smussa=0.003, seg=1, rot=(0, 0, rnd.uniform(-0.1, 0.1))))
            z += t
    p.append(C.box('scatola', (0.3, 0.2, 0.2), (0.25, -0.12, zr + 0.12), 'cartone', smussa=0.01))
    p.append(C.box('scatola_etichetta', (0.14, 0.006, 0.07), (0.25, -0.223, zr + 0.14), 'carta', smussa=0.003, seg=1))
    p.append(C.testo('scatola_scritta', 'SEZ. A', 0.035, 0.004, (0.25, -0.227, zr + 0.14), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0012))
    # maniglione a +X
    xm = L / 2
    p.append(C.tubo('maniglione', [(xm, -0.17, H - 0.12), (xm + 0.09, -0.16, H - 0.1), (xm + 0.1, 0.0, H - 0.09), (xm + 0.09, 0.16, H - 0.1), (xm, 0.17, H - 0.12)], 0.016, 'ferro_medio'))
    for y in (-0.17, 0.17):
        p.append(C.cil(f'rosetta{y}', 0.025, 0.012, (xm + 0.006, y, H - 0.12), 'ferro_scuro', asse='X', smussa=0.004, seg=10))
    carrello = C.unisci('E4_CarrelloLibri', p)

    cont = []
    if contorno:
        cont = C.plastico(-0.9, -0.65, 1.0, 0.55, muri=('N',), alto=1.4, zoccolo=1.0)
    return {
        'nome': NOME, 'radici': [carrello], 'contorno': cont,
        'viste': [dict(nome='', azimut=34, quota=22, lente=50, inquadra=[carrello] + cont, margine=0.94, lato=(1100, 1000))],
    }
