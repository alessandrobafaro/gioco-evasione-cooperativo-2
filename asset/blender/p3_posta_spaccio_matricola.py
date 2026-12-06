# P3 · Posta, spaccio e matricola: gli attrezzi del mestiere (il tavolo del controllo e il casellario sono E7/E9, i
# banchi dello spaccio E8, il metro delle foto segnaletiche e il tampone delle impronte E5, i casellari E6).
#
# Oggetti per il gioco (un kit: le radici sono esportate nell'origine; nessuna parte mobile):
#   P3_SacchiPostali   due sacchi postali di tela grezza, pieni e legati in cima col cartellino, appoggiati uno
#                      all'altro: 0,85 × 0,45 m, alti 0,62 m. A terra, origine al centro, il davanti verso -Y.
#   P3_Pacchi          tre pacchi di cartone con il nastro adesivo, uno sull'altro, sfalsati: 0,50 × 0,40 m, alti
#                      0,58 m. A terra, origine al centro.
#   P3_Pesalettere     bilancia pesalettere da tavolo con il piatto e il quadrante, 0,17 × 0,20 m, alta 0,15 m.
#                      Origine al centro della faccia di sotto, il quadrante verso -Y.
#   P3_Cassa           terminale di cassa dello spaccio: stampante degli scontrini col rotolo e il display sul suo
#                      braccetto, la tastierina. 0,22 × 0,15 m, alto 0,26 m. Origine al centro della faccia di sotto, il
#                      display verso -Y (chi serve).
#   P3_CassetteBibite  tre cassette di plastica rossa delle bibite una sull'altra, con le bottiglie e le lattine:
#                      0,40 × 0,30 m, alte 0,90 m. A terra, origine al centro, il lato lungo lungo X.
#   P3_Lavagnetta      la tavoletta nera con le lettere bianche che si tiene in mano per la foto segnaletica, appoggiata
#                      sulla scrivania: 0,30 × 0,20 m, spessa 1 cm. Origine al centro della faccia di sotto.
#   P3_ScatoleEffetti  pila di quattro scatole di cartone grigio degli effetti personali, con l'etichetta col numero:
#                      0,42 × 0,32 m, alta 0,96 m. A terra, origine al centro, le etichette verso -Y.
import math
import bpy
from mathutils import Vector
import comune as C

NOME = 'P3-posta-spaccio-matricola'

C.colori({
    'p3_nastro': ('#C9A75E', 0.70, 0),
    'p3_cassetta': ('#C8423A', 0.55, 0),
    'p3_vetro_verde': ('#5D9A63', 0.20, 0),
    'p3_scatola': ('#9EA3A6', 0.85, 0),
})


def _sacco(nome, loc, alto, giro, pende):
    """Sacco pieno: corpo arrotondato, collo stretto legato, cartellino."""
    x, y = loc
    p = []
    p.append(C.box(nome + 'corpo', (0.42, 0.36, alto * 0.78), (0, 0, alto * 0.39), 'tela_grezza', smussa=0.13, seg=3))
    p.append(C.cil(nome + 'collo', 0.06, alto * 0.18, (0, 0, alto * 0.86), 'tela_grezza', seg=10, r2=0.10))
    p.append(C.cil(nome + 'legaccio', 0.065, 0.025, (0, 0, alto * 0.86), 'cartone', seg=10))
    p.append(C.sfera(nome + 'ciuffo', 0.08, (0, 0, alto * 0.97), 'tela_grezza', seg=10, scala=(1, 1, 0.5)))
    p.append(C.box(nome + 'cartellino', (0.07, 0.005, 0.045), (0.07, -0.07, alto * 0.80), 'targhetta', smussa=0.002, seg=1, rot=(0, math.radians(20), 0)))
    s = C.unisci(nome, p)
    s.location = (x, y, 0)
    s.rotation_euler = (math.radians(pende), 0, math.radians(giro))
    return s


def _sacchi():
    a = _sacco('sA', (-0.20, 0.02), 0.62, 8, 0)
    b = _sacco('sB', (0.22, -0.02), 0.55, -14, 5)
    bpy.context.view_layer.update()
    return C.unisci('P3_SacchiPostali', [a, b])


def _pacco(nome, dim, loc, giro):
    w, d, h = dim
    x, y, z = loc
    p = [C.box(nome + 'cartone', dim, (0, 0, h / 2), 'cartone', smussa=0.006, seg=1)]
    p.append(C.box(nome + 'nastro_su', (w + 0.004, 0.05, 0.004), (0, 0, h + 0.0015), 'p3_nastro', smussa=0))
    p.append(C.box(nome + 'nastro_d', (0.004, 0.05, h * 0.5), (w / 2 + 0.0015, 0, h * 0.75), 'p3_nastro', smussa=0))
    p.append(C.box(nome + 'nastro_s', (0.004, 0.05, h * 0.5), (-w / 2 - 0.0015, 0, h * 0.75), 'p3_nastro', smussa=0))
    p.append(C.box(nome + 'etichetta', (0.10, 0.004, 0.07), (-w * 0.2, -d / 2 - 0.0015, h * 0.55), 'carta', smussa=0))
    s = C.unisci(nome, p)
    s.location = (x, y, z)
    s.rotation_euler.z = math.radians(giro)
    return s


def _pacchi():
    a = _pacco('pA', (0.50, 0.38, 0.26), (0, 0, 0), 0)
    b = _pacco('pB', (0.40, 0.30, 0.20), (0.02, 0.01, 0.262), 6)
    c = _pacco('pC', (0.26, 0.22, 0.11), (-0.04, -0.01, 0.464), -9)
    bpy.context.view_layer.update()
    return C.unisci('P3_Pacchi', [a, b, c])


def _pesalettere():
    p = []
    p.append(C.box('base', (0.17, 0.20, 0.03), (0, 0, 0.015), 'plastica_bianca', smussa=0.01, seg=2))
    p.append(C.box('corpo', (0.12, 0.06, 0.10), (0, -0.05, 0.08), 'plastica_bianca', smussa=0.015, seg=2))
    p.append(C.cil('quadrante', 0.04, 0.004, (0, -0.081, 0.085), 'bianco_smalto', asse='Y', seg=16))
    p.append(C.box('lancetta', (0.003, 0.003, 0.03), (0.006, -0.0845, 0.094), 'rosso_sicurezza', smussa=0, rot=(0, math.radians(25), 0)))
    p.append(C.cil('colonna', 0.012, 0.09, (0, 0.03, 0.075), 'inox', seg=8))
    p.append(C.cil('piatto', 0.075, 0.008, (0, 0.03, 0.124), 'inox', seg=16))
    p.append(C.box('lettera', (0.11, 0.16, 0.004), (0.005, 0.03, 0.130), 'carta', smussa=0, rot=(0, 0, math.radians(10))))
    return C.unisci('P3_Pesalettere', p)


def _cassa():
    p = []
    p.append(C.box('stampante', (0.16, 0.15, 0.09), (-0.03, 0.0, 0.045), 'plastica_nera', smussa=0.012, seg=2))
    p.append(C.cil('rotolo', 0.032, 0.11, (-0.03, 0.025, 0.083), 'carta', asse='X', seg=10))
    p.append(C.box('scontrino', (0.08, 0.004, 0.05), (-0.03, -0.03, 0.105), 'carta', smussa=0, rot=(math.radians(-15), 0, 0)))
    p.append(C.box('tastiera', (0.07, 0.11, 0.025), (0.08, -0.01, 0.0125), 'plastica_grigia', smussa=0.006, seg=1, rot=(math.radians(-6), 0, 0)))
    for i in range(3):
        for j in range(3):
            p.append(C.box(f'tasto{i}{j}', (0.016, 0.018, 0.006), (0.06 + 0.02 * i, -0.04 + 0.024 * j, 0.0265 + 0.0025 * j),
                           'plastica_bianca', smussa=0))
    p.append(C.cil('braccio', 0.010, 0.12, (-0.03, 0.04, 0.15), 'plastica_nera', seg=8))
    p.append(C.box('display', (0.15, 0.03, 0.10), (-0.03, 0.03, 0.235), 'plastica_nera', smussa=0.008, seg=1, rot=(math.radians(10), 0, 0)))
    p.append(C.box('schermo', (0.13, 0.004, 0.08), (-0.03, 0.0135, 0.2375), 'schermo_verde', smussa=0, rot=(math.radians(10), 0, 0)))
    return C.unisci('P3_Cassa', p)


def _cassetta(nome, z, bottiglie):
    """Cassetta da 0,40 × 0,30 alta 0,28 con le pareti forate in alto (maniglie) e il contenuto."""
    W, D, H, T = 0.40, 0.30, 0.28, 0.012
    p = []
    p.append(C.box(nome + 'fondo', (W, D, T), (0, 0, z + T / 2), 'p3_cassetta', smussa=0.004, seg=1))
    for s in (-1, 1):
        p.append(C.box(nome + f'lungo{s}', (W, T, H), (0, s * (D / 2 - T / 2), z + H / 2), 'p3_cassetta', smussa=0.004, seg=1))
        p.append(C.box(nome + f'corto{s}', (T, D - 2 * T, H), (s * (W / 2 - T / 2), 0, z + H / 2), 'p3_cassetta', smussa=0.004, seg=1))
    # il contenuto si vede solo nella cassetta di sopra: quelle sotto sono chiuse dalle pareti e dal fondo dell'altra
    for i in range(4 if bottiglie is not None else 0):
        for j in range(3):
            x, y = -0.15 + 0.10 * i, -0.09 + 0.09 * j
            if bottiglie:
                p.append(C.cil(nome + f'b{i}{j}', 0.032, 0.20, (x, y, z + T + 0.10), 'p3_vetro_verde', seg=7))
                p.append(C.cil(nome + f'c{i}{j}', 0.030, 0.05, (x, y, z + T + 0.225), 'p3_vetro_verde', seg=6, r2=0.013))
                p.append(C.cil(nome + f't{i}{j}', 0.015, 0.012, (x, y, z + T + 0.255), 'giallo_sicurezza', seg=6))
            else:
                p.append(C.cil(nome + f'l{i}{j}', 0.033, 0.12, (x, y, z + T + 0.06), ('alluminio', 'rosso_sicurezza', 'plastica_blu')[(i + j) % 3], seg=8))
    return p


def _cassette():
    p = _cassetta('a', 0.0, None) + _cassetta('b', 0.285, None) + _cassetta('c', 0.57, True)
    return C.unisci('P3_CassetteBibite', p)


def _lavagnetta():
    p = []
    p.append(C.box('tavoletta', (0.30, 0.20, 0.010), (0, 0, 0.005), 'plastica_nera', smussa=0.004, seg=1))
    p.append(C.box('cornice', (0.30, 0.012, 0.012), (0, 0.094, 0.006), 'legno_chiaro', smussa=0.002, seg=1))
    p.append(C.box('cornice2', (0.30, 0.012, 0.012), (0, -0.094, 0.006), 'legno_chiaro', smussa=0.002, seg=1))
    # righe di lettere bianche (nome, numero di matricola, data): tratti in rilievo
    for r, (n, s) in enumerate(((7, 0.022), (6, 0.018), (8, 0.014))):
        y = 0.05 - r * 0.045
        for i in range(n):
            x = (i - (n - 1) / 2) * s * 1.6
            p.append(C.box(f'l{r}{i}', (s, s * 1.3, 0.003), (x, y, 0.0115), 'bianco_smalto', smussa=0))
    return C.unisci('P3_Lavagnetta', p)


def _scatole():
    p = []
    z = 0.0
    for i, (w, d, h, g) in enumerate(((0.42, 0.32, 0.25, 0), (0.40, 0.31, 0.25, 3), (0.42, 0.32, 0.22, -2), (0.36, 0.28, 0.22, 5))):
        s = []
        s.append(C.box(f's{i}', (w, d, h), (0, 0, h / 2), 'p3_scatola', smussa=0.006, seg=1))
        s.append(C.box(f'coperchio{i}', (w + 0.012, d + 0.012, 0.05), (0, 0, h - 0.022), 'p3_scatola', smussa=0.006, seg=1))
        s.append(C.box(f'etichetta{i}', (0.12, 0.004, 0.07), (0.08, -d / 2 - 0.0035, h * 0.45), 'carta', smussa=0))
        s.append(C.box(f'numero{i}', (0.07, 0.003, 0.018), (0.08, -d / 2 - 0.007, h * 0.45 + 0.012), 'inchiostro', smussa=0))
        o = C.unisci(f'scatola{i}', s)
        o.location = (0.006 * (i % 2), 0.004 * i, z)
        o.rotation_euler.z = math.radians(g)
        p.append(o)
        z += h + 0.006
    bpy.context.view_layer.update()
    return C.unisci('P3_ScatoleEffetti', p)


def costruisci(contorno=True):
    C.collezione('P3 Posta spaccio matricola')
    radici = [_sacchi(), _pacchi(), _pesalettere(), _cassa(), _cassette(), _lavagnetta(), _scatole()]
    sacchi, pacchi, pesa, cassa, cassette, lavagna, scatole = radici
    cont = []
    if contorno:
        cont = C.plastico(-2.0, -1.0, 2.0, 0.0, muri=('N',), alto=1.4)
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('banco', (0.25, -0.75, 0.70), (1.25, -0.35, 0.75), 'legno_chiaro', smussa=0.01))
        C.collezione('P3 Posta spaccio matricola')

    def posa():
        sacchi.location = (-1.5, -0.35, 0)
        pacchi.location = (-0.8, -0.3, 0)
        cassette.location = (-0.2, -0.25, 0)
        pesa.location = (0.45, -0.55, 0.75)
        cassa.location = (0.8, -0.55, 0.75)
        lavagna.location = (1.1, -0.55, 0.75)
        scatole.location = (1.65, -0.3, 0)
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=20, quota=18, lente=45, posa=posa, inquadra=radici, margine=0.9, lato=(1400, 900))],
    }
