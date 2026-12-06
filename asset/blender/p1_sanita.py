# P1 · Infermeria e degenza: gli attrezzi del mestiere che mancavano (il lettino da visita è E1, il paravento E1, la
# bilancia E11, il carrello dei farmaci E11).
#
# Oggetti per il gioco (un kit: le radici sono esportate nell'origine; nessuna parte mobile):
#   P1_SediaRotelle     sedia a rotelle pieghevole da reparto: telaio cromato, sedile e schienale di tela blu, ruote
#                       grandi Ø 60 cm con il corrimano, ruotine davanti Ø 18 cm, pedane. 0,65 × 1,00 m, alta 0,92 m.
#                       A terra, origine al centro dell'ingombro, il davanti (le pedane) verso -Y.
#   P1_Stampelle        due stampelle canadesi d'alluminio appoggiate al muro (inclinate di 12°: il puntale a 28 cm dal
#                       muro, la cima che lo tocca): alte 1,18 m. Origine sul muro (y = 0) a terra, sporgono verso -Y.
#   P1_TabellaOculistica tabella ottometrica 0,36 × 0,60 m su un pannello di 8 mm: righe di lettere che scendono di
#                       misura (le prime tre fatte a lettera, le altre a tratti), la riga rossa e la verde. Origine sul
#                       muro al centro del pannello.
#   P1_Defibrillatore   defibrillatore semiautomatico sulla sua staffa aperta (piastra verde, il DAE giallo con la
#                       maniglia) e sopra il cartello verde col cuore bianco e il fulmine. 0,34 × 0,62 m, sporge 13 cm.
#                       Origine sul muro al centro.
#   P1_Sfigmomanometro  misuratore di pressione a muro: quadrante Ø 15 cm sulla piastra, cestello col bracciale
#                       arrotolato e la pompetta, il tubo a spirale. 0,20 × 0,34 m. Origine sul muro al centro.
#   P1_RifiutiSanitari  contenitore per i rifiuti sanitari a rischio infettivo: scatola gialla rigida col coperchio
#                       rosso e la maniglia, 0,32 × 0,30 × 0,52 m. A terra, origine al centro, il davanti verso -Y.
#   P1_PortaCartelle    portadocumenti a muro con tre tasche inclinate piene di cartelle cliniche colorate,
#                       0,36 × 0,46 m, sporge 11 cm. Origine sul muro al centro.
#   P1_Cartelle         pila di cinque cartelle cliniche sul tavolo (una aperta di sbieco sopra), 0,34 × 0,26 m,
#                       alta 6 cm. Origine al centro della faccia di sotto.
import math
import bpy
from mathutils import Vector
import comune as C

NOME = 'P1-sanita'

C.colori({
    'p1_tela': ('#3F6FA8', 0.90, 0),
    'p1_dae': ('#F2C230', 0.45, 0),
    'p1_verde_dae': ('#1F9D55', 0.45, 0),
    'p1_quadrante': ('#F7F5EE', 0.40, 0),
})


def asta(nome, p0, p1, r, mat, seg=8):
    """Cilindro da p0 a p1 (tubi del telaio)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    ob = C._oggetto(nome, C._cil(r, d.length, seg), mat, (p0 + p1) / 2, (0, 0, 0), 0, 1)
    ob.rotation_mode = 'QUATERNION'
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    return ob


def ruota(nome, R, r, loc, mat, seg=20, tubo=6):
    """Toro sull'asse X (ruote, corrimano)."""
    return C._oggetto(nome, C._toro(R, r, seg, tubo), mat, loc, (0, math.pi / 2, 0), 0, 1)


# ---------------------------------------------------------------- sedia a rotelle
def _sedia_rotelle():
    p = []
    zs = 0.50                                   # sedile
    for s in (-1, 1):
        x = 0.235 * s
        p.append(asta(f'longherone{s}', (x, -0.24, zs), (x, 0.22, zs), 0.013, 'inox'))
        p.append(asta(f'montante{s}', (x, 0.22, 0.26), (x, 0.24, 0.96), 0.013, 'inox'))
        p.append(asta(f'spinta{s}', (x, 0.24, 0.96), (x, 0.36, 0.95), 0.013, 'inox'))
        p.append(C.cil(f'manopola{s}', 0.018, 0.09, (x, 0.37, 0.95), 'gomma_nera', asse='Y', seg=8))
        p.append(asta(f'gamba{s}', (x * 0.86, -0.24, zs), (x * 0.86, -0.40, 0.16), 0.012, 'inox'))
        p.append(asta(f'basso{s}', (x, -0.30, 0.20), (x, 0.22, 0.26), 0.012, 'inox'))
        p.append(asta(f'bracciolo_m{s}', (x, -0.10, zs), (x, -0.10, 0.70), 0.011, 'inox'))
        p.append(asta(f'bracciolo_p{s}', (x, 0.16, zs), (x, 0.16, 0.70), 0.011, 'inox'))
        p.append(C.box(f'bracciolo{s}', (0.05, 0.32, 0.03), (x, 0.03, 0.715), 'gomma_nera', smussa=0.01, seg=1))
        # ruota grande, corrimano e mozzo con tre raggi
        xr = 0.29 * s
        p.append(ruota(f'gomma{s}', 0.285, 0.016, (xr, 0.12, 0.30), 'gomma_nera'))
        p.append(ruota(f'corrimano{s}', 0.255, 0.008, (xr + 0.025 * s, 0.12, 0.30), 'inox', seg=18, tubo=5))
        p.append(C.cil(f'mozzo{s}', 0.035, 0.06, (xr, 0.12, 0.30), 'inox', asse='X', seg=10))
        for k in range(3):
            a = math.radians(30 + 60 * k)
            d = Vector((0, math.cos(a), math.sin(a))) * 0.27
            c = Vector((xr, 0.12, 0.30))
            p.append(asta(f'raggio{s}{k}', c - d, c + d, 0.005, 'inox', seg=5))
        # ruotina davanti con la forcella
        p.append(C.cil(f'ruotina{s}', 0.09, 0.035, (0.21 * s, -0.36, 0.09), 'gomma_nera', asse='X', seg=12))
        p.append(asta(f'forcella{s}', (0.21 * s, -0.36, 0.09), (0.21 * s, -0.33, 0.21), 0.011, 'inox'))
        # pedana
        p.append(C.box(f'pedana{s}', (0.15, 0.12, 0.014), (0.11 * s, -0.45, 0.14), 'gomma_nera', smussa=0.004, seg=1))
    p.append(asta('asse', (-0.27, 0.12, 0.30), (0.27, 0.12, 0.30), 0.012, 'inox'))
    p.append(asta('croce1', (-0.22, 0.0, 0.27), (0.22, 0.0, 0.48), 0.010, 'inox'))
    p.append(asta('croce2', (0.22, 0.0, 0.27), (-0.22, 0.0, 0.48), 0.010, 'inox'))
    p.append(C.box('sedile', (0.46, 0.44, 0.035), (0, -0.02, zs + 0.02), 'p1_tela', smussa=0.012, seg=2))
    p.append(C.box('schienale', (0.46, 0.03, 0.36), (0, 0.235, 0.76), 'p1_tela', smussa=0.012, seg=2))
    return C.unisci('P1_SediaRotelle', p)


# ---------------------------------------------------------------- stampelle
def _stampella(nome, dx, giro):
    p = []
    L = 0.80                                    # dal puntale all'impugnatura
    p.append(C.cil(nome + 'puntale', 0.017, 0.05, (0, 0, 0.025), 'gomma_nera', seg=8))
    p.append(C.cil(nome + 'canna', 0.0115, L, (0, 0, 0.05 + L / 2), 'alluminio', seg=8))
    zi = 0.05 + L
    p.append(C.box(nome + 'impugnatura', (0.03, 0.13, 0.032), (0, -0.055, zi), 'plastica_grigia', smussa=0.012, seg=2))
    p.append(asta(nome + 'alto', (0, 0, zi), (0, 0.025, zi + 0.24), 0.0105, 'alluminio'))
    p.append(C.box(nome + 'bracciale', (0.09, 0.03, 0.07), (0, 0.03, zi + 0.26), 'plastica_grigia', smussa=0.012, seg=2))
    s = C.unisci(nome, p)
    s.rotation_euler = (math.radians(-12), 0, math.radians(giro))
    s.location = (dx, -0.284, 0)                # il bracciale si ferma a 3 mm dal muro
    return s


def _stampelle():
    a = _stampella('stA', -0.055, 4)
    b = _stampella('stB', 0.06, -5)
    bpy.context.view_layer.update()
    return C.unisci('P1_Stampelle', [a, b])


# ---------------------------------------------------------------- tabella oculistica
def _tabella():
    W, H, T = 0.36, 0.60, 0.008
    p = [C.box('pannello', (W, T, H), (0, -T / 2, 0), 'bianco_smalto', smussa=0.004, seg=1)]
    yf = -T - 0.0015                            # le lettere: 3 mm fuori dal pannello
    tl = 0.003

    def tratto(nome, x, z, w, h):
        p.append(C.box(nome, (w, tl, h), (x, yf, z), 'inchiostro', smussa=0))

    def lettera(nome, ch, x, z, s):
        g = s * 0.2                             # spessore del tratto
        if ch == 'E':
            tratto(nome + 'v', x - s / 2 + g / 2, z, g, s)
            for k, zz in enumerate((s / 2 - g / 2, 0, -s / 2 + g / 2)):
                tratto(nome + f'h{k}', x + g / 2, z + zz, s - g, g)
        elif ch == 'F':
            tratto(nome + 'v', x - s / 2 + g / 2, z, g, s)
            tratto(nome + 'h0', x + g / 2, z + s / 2 - g / 2, s - g, g)
            tratto(nome + 'h1', x, z, s - 2 * g, g)
        elif ch == 'P':
            tratto(nome + 'v', x - s / 2 + g / 2, z, g, s)
            tratto(nome + 'h0', x, z + s / 2 - g / 2, s - 2 * g, g)
            tratto(nome + 'h1', x, z, s - 2 * g, g)
            tratto(nome + 'd', x + s / 2 - g / 2 - g / 2, z + s / 4, g, s / 2)
        elif ch == 'T':
            tratto(nome + 'h', x, z + s / 2 - g / 2, s, g)
            tratto(nome + 'v', x, z - g / 2, g, s - g)
        elif ch == 'O':
            tratto(nome + 's', x - s / 2 + g / 2, z, g, s)
            tratto(nome + 'd', x + s / 2 - g / 2, z, g, s)
            tratto(nome + 'a', x, z + s / 2 - g / 2, s - 2 * g, g)
            tratto(nome + 'b', x, z - s / 2 + g / 2, s - 2 * g, g)
        elif ch == 'L':
            tratto(nome + 'v', x - s / 2 + g / 2, z, g, s)
            tratto(nome + 'h', x + g / 2, z - s / 2 + g / 2, s - g, g)
    z = H / 2 - 0.085
    lettera('r1', 'E', 0, z, 0.088)
    z -= 0.10
    for i, ch in enumerate('FP'):
        lettera(f'r2{i}', ch, -0.035 + 0.07 * i, z, 0.052)
    z -= 0.07
    for i, ch in enumerate('TOL'):
        lettera(f'r3{i}', ch, -0.06 + 0.06 * i, z, 0.036)
    # righe più piccole: tratti a forma di lettera (un blocco e una tacca)
    for riga, (n, s) in enumerate(((4, 0.026), (5, 0.020), (6, 0.015), (7, 0.012), (8, 0.009))):
        z -= s + 0.022
        passo = s * 1.9
        for i in range(n):
            x = (i - (n - 1) / 2) * passo
            tratto(f'r{riga + 4}_{i}', x, z, s * 0.8, s)
        if riga == 2:
            p.append(C.box('riga_rossa', (0.26, tl, 0.004), (0, yf, z - s / 2 - 0.008), 'rosso_sicurezza', smussa=0))
        if riga == 4:
            p.append(C.box('riga_verde', (0.26, tl, 0.004), (0, yf, z - s / 2 - 0.008), 'p1_verde_dae', smussa=0))
    return C.unisci('P1_TabellaOculistica', p)


# ---------------------------------------------------------------- defibrillatore
def _defibrillatore():
    p = []
    # piastra e staffa
    p.append(C.box('piastra', (0.34, 0.012, 0.40), (0, -0.006, -0.08), 'p1_verde_dae', smussa=0.008, seg=1))
    p.append(C.box('mensola', (0.30, 0.10, 0.02), (0, -0.062, -0.255), 'bianco_smalto', smussa=0.005, seg=1))
    for s in (-1, 1):
        p.append(C.box(f'fianco{s}', (0.02, 0.10, 0.10), (0.14 * s, -0.062, -0.205), 'bianco_smalto', smussa=0.005, seg=1))
    # il DAE: corpo giallo, maniglia, tasto e frontale grigio
    p.append(C.box('dae', (0.26, 0.09, 0.30), (0, -0.064, -0.095), 'p1_dae', smussa=0.022, seg=2))
    p.append(C.box('frontale', (0.20, 0.006, 0.17), (0, -0.111, -0.12), 'plastica_grigia', smussa=0.004, seg=1))
    p.append(C.cil('tasto', 0.022, 0.012, (0, -0.118, -0.11), 'rosso_sicurezza', asse='Y', seg=12))
    p.append(C.box('maniglia', (0.14, 0.03, 0.03), (0, -0.064, 0.075), 'plastica_nera', smussa=0.01, seg=1))
    for s in (-1, 1):
        p.append(C.box(f'attacco{s}', (0.025, 0.03, 0.03), (0.07 * s, -0.064, 0.05), 'plastica_nera', smussa=0.006, seg=1))
    # cartello: verde, cuore bianco con il fulmine verde
    p.append(C.box('cartello', (0.20, 0.008, 0.20), (0, -0.004, 0.21), 'p1_verde_dae', smussa=0.004, seg=1))
    for s in (-1, 1):
        p.append(C.sfera(f'lobo{s}', 0.032, (0.029 * s, -0.0095, 0.235), 'bianco_smalto', seg=8, scala=(1, 0.12, 1)))
    p.append(C.box('punta', (0.064, 0.004, 0.064), (0, -0.0095, 0.205), 'bianco_smalto', smussa=0, rot=(0, math.radians(45), 0)))
    p.append(C.box('fulmine1', (0.012, 0.004, 0.05), (0.004, -0.0125, 0.225), 'p1_verde_dae', smussa=0, rot=(0, math.radians(-25), 0)))
    p.append(C.box('fulmine2', (0.012, 0.004, 0.05), (-0.004, -0.0125, 0.20), 'p1_verde_dae', smussa=0, rot=(0, math.radians(-25), 0)))
    return C.unisci('P1_Defibrillatore', p)


# ---------------------------------------------------------------- sfigmomanometro a muro
def _sfigmomanometro():
    p = []
    p.append(C.box('piastra', (0.20, 0.012, 0.34), (0, -0.006, 0), 'bianco_smalto', smussa=0.006, seg=1))
    p.append(C.cil('cassa', 0.078, 0.045, (0, -0.034, 0.075), 'plastica_grigia', asse='Y', seg=14))
    p.append(C.cil('quadrante', 0.066, 0.004, (0, -0.058, 0.075), 'p1_quadrante', asse='Y', seg=14))
    for k in range(7):
        a = math.radians(-135 + 270 * k / 6)
        p.append(C.box(f'tacca{k}', (0.004, 0.003, 0.012), (0.052 * math.sin(a), -0.0615, 0.075 + 0.052 * math.cos(a)),
                       'inchiostro', smussa=0, rot=(0, a, 0)))
    p.append(C.box('lancetta', (0.004, 0.003, 0.05), (0.012, -0.0645, 0.093), 'rosso_sicurezza', smussa=0, rot=(0, math.radians(35), 0)))
    # cestello col bracciale arrotolato e la pompetta
    p.append(C.box('cesto_fondo', (0.16, 0.08, 0.008), (0, -0.05, -0.135), 'ferro_medio', smussa=0.003, seg=1))
    p.append(C.box('cesto_davanti', (0.16, 0.008, 0.05), (0, -0.088, -0.115), 'ferro_medio', smussa=0.003, seg=1))
    for s in (-1, 1):
        p.append(C.box(f'cesto_fianco{s}', (0.008, 0.08, 0.05), (0.076 * s, -0.05, -0.115), 'ferro_medio', smussa=0.002, seg=1))
    p.append(C.cil('bracciale', 0.03, 0.12, (-0.015, -0.05, -0.10), 'stoffa_blu', asse='X', seg=8))
    p.append(C.sfera('pompetta', 0.026, (0.05, -0.05, -0.095), 'gomma_nera', seg=8, scala=(1, 1, 1.3)))
    # tubo a spirale: tre spire dal quadrante al cestello
    for k in range(4):
        p.append(C._oggetto(f'spira{k}', C._toro(0.022, 0.0035, 8, 4), 'gomma_nera', (0.06, -0.03, 0.0 - k * 0.022),
                            (math.radians(80), 0, 0), 0, 1))
    return C.unisci('P1_Sfigmomanometro', p)


# ---------------------------------------------------------------- rifiuti sanitari
def _rifiuti():
    p = []
    p.append(C.box('scatola', (0.32, 0.30, 0.46), (0, 0, 0.23), 'giallo_sicurezza', smussa=0.015, seg=2))
    p.append(C.box('coperchio', (0.335, 0.315, 0.05), (0, 0, 0.485), 'rosso_sicurezza', smussa=0.012, seg=2))
    p.append(C.box('maniglia', (0.14, 0.03, 0.025), (0, 0, 0.522), 'rosso_sicurezza', smussa=0.008, seg=1))
    # etichetta col simbolo del rischio biologico (tre cerchi neri) sul davanti
    p.append(C.box('etichetta', (0.16, 0.004, 0.14), (0, -0.151, 0.27), 'bianco_smalto', smussa=0))
    for k in range(3):
        a = math.radians(90 + 120 * k)
        p.append(C.cil(f'cerchio{k}', 0.025, 0.003, (0.022 * math.cos(a), -0.1545, 0.265 + 0.022 * math.sin(a)), 'inchiostro', asse='Y', seg=10))
    return C.unisci('P1_RifiutiSanitari', p)


# ---------------------------------------------------------------- porta cartelle a muro
def _porta_cartelle():
    p = []
    p.append(C.box('schiena', (0.36, 0.010, 0.46), (0, -0.005, 0), 'grigio_armadio', smussa=0.005, seg=1))
    colori = (('cartella_azzurra', 'cartella_gialla', 'cartella_rossa'), ('cartella_gialla', 'cartella_rossa', 'cartella_azzurra'),
              ('cartella_rossa', 'cartella_azzurra', 'cartella_gialla'))
    for i, z in enumerate((-0.17, -0.02, 0.13)):
        # la tasca: un fondo e un davanti inclinato
        p.append(C.box(f'fondo{i}', (0.34, 0.09, 0.008), (0, -0.055, z - 0.05), 'grigio_armadio', smussa=0.002, seg=1))
        p.append(C.box(f'davanti{i}', (0.34, 0.008, 0.10), (0, -0.098, z), 'grigio_armadio', smussa=0.002, seg=1, rot=(math.radians(-10), 0, 0)))
        for k, mat in enumerate(colori[i]):
            p.append(C.box(f'cartella{i}{k}', (0.30 - 0.02 * k, 0.012, 0.15 - 0.012 * k), (0.01 * k - 0.01, -0.03 - 0.022 * k, z + 0.02 - 0.006 * k),
                           mat, smussa=0.002, seg=1, rot=(math.radians(-6), 0, 0)))
    return C.unisci('P1_PortaCartelle', p)


# ---------------------------------------------------------------- pila di cartelle sul tavolo
def _cartelle():
    p = []
    mats = ('cartella_azzurra', 'cartella_gialla', 'cartella_rossa', 'cartella_azzurra', 'cartella_gialla')
    z = 0
    for i, m in enumerate(mats):
        h = 0.010
        p.append(C.box(f'c{i}', (0.32, 0.24, h), (0.004 * (i % 2) - 0.002, 0.003 * i - 0.006, z + h / 2), m, smussa=0.002, seg=1,
                       rot=(0, 0, math.radians((-3, 2, -1, 4, -2)[i]))))
        z += h
    # quella aperta in cima, di sbieco, con i fogli
    p.append(C.box('aperta', (0.30, 0.22, 0.004), (0.02, 0.0, z + 0.002), 'cartella_rossa', smussa=0.001, seg=1, rot=(0, 0, math.radians(12))))
    p.append(C.box('fogli', (0.20, 0.27, 0.004), (0.02, 0.0, z + 0.0062), 'carta', smussa=0.001, seg=1, rot=(0, 0, math.radians(12))))
    return C.unisci('P1_Cartelle', p)


def costruisci(contorno=True):
    C.collezione('P1 Sanita')
    radici = [_sedia_rotelle(), _stampelle(), _tabella(), _defibrillatore(), _sfigmomanometro(), _rifiuti(), _porta_cartelle(), _cartelle()]
    sedia, stampelle, tabella, dae, sfigmo, rifiuti, porta, cartelle = radici
    cont = []
    if contorno:
        cont = C.plastico(-2.2, -1.2, 2.2, 0.0, muri=('N',), alto=2.0)

    def posa():
        sedia.location = (-1.55, -0.65, 0)
        sedia.rotation_euler.z = math.radians(25)
        stampelle.location = (-0.75, 0, 0)
        tabella.location = (-0.25, 0, 1.45)
        dae.location = (0.30, 0, 1.30)
        sfigmo.location = (0.75, 0, 1.35)
        porta.location = (1.25, 0, 1.30)
        rifiuti.location = (1.25, -0.25, 0)
        cartelle.location = (1.8, -0.5, 0)
        cartelle.rotation_euler.z = math.radians(-20)
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=20, quota=16, lente=45, posa=posa, inquadra=radici, margine=0.92, lato=(1500, 900))],
    }
