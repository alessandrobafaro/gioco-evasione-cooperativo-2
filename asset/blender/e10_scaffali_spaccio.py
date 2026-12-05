# E10 · Scaffali dello spaccio: lo scaffale metallico della merce, dietro il banco con la grata (E8), e il grosso
# registro dei conti dei detenuti (non si paga in contanti: si scala dal conto).
# Dalla pianta: scaffali 4,80 × 0,45 m contro il muro di fondo dello spaccio; qui un modulo da 2,40 m, alto 2,00 m
# (due moduli in fila fanno lo scaffale intero). Merce generica, senza marchi: pasta, scatolette, acqua, caffè,
# sigarette, bagnoschiuma, carta igienica, quaderni e buste, accendini, bombolette blu per il fornelletto, pile.
#
# Oggetti per il gioco:
#   E10_Scaffale   origine a terra al centro dell'ingombro, davanti (la merce, i cartellini) verso -Y, retro contro
#                  il muro a +Y. Nessuna parte mobile: la merce è fusa nello scaffale.
#   E10_Registro   il registro dei conti aperto, con la penna: da raccogliere. Origine al centro, disteso sul piano
#                  XY; il dorso corre lungo Y (si legge da -Y). Nell'anteprima sta sul banco di E8, dal lato dello
#                  spaccio, sopra il quaderno che E8 ha già fuso nel banco.
import math
import random
import bmesh
import comune as C

NOME = 'E10-scaffali-spaccio'
SL, SP, SH = 2.40, 0.45, 2.00
LIVELLI = (0.12, 0.52, 0.90, 1.26, 1.62)     # piano d'appoggio di ogni ripiano
C.colori({
    'e10_fondo':      ('#9AA4AB', 0.50, 0),   # pannello di fondo, lamiera grigia
    'e10_pasta':      ('#2A55A0', 0.45, 0),   # pacchi di pasta
    'e10_bottiglia':  ('#BFE2EF', 0.15, 0),   # bottiglie d'acqua
    'e10_caffe':      ('#8E2B23', 0.45, 0),   # pacchi di caffè
    'e10_bomboletta': ('#2763C2', 0.35, 0),   # bombolette del fornelletto da campeggio
    'e10_registro':   ('#7D2A2A', 0.70, 0),   # tela rossa scura del registro
    'e10_riga_rossa': ('#D0453A', 0.60, 0),   # colonne rosse delle pagine
    'e10_riga_blu':   ('#6F93C4', 0.60, 0),   # righe azzurre delle pagine
})


# ---------------------------------------------------------------- merce, un gruppo per mezzo ripiano
def _acqua(p, x0, x1, z):
    """Fardelli d'acqua: si vede la fila davanti, tre bottiglie per fardello, e la maniglia del fardello."""
    k = 0
    x = x0 + 0.02
    while x + 0.27 <= x1:
        for j in range(3):
            xb = x + 0.045 + j * 0.09
            p.append(C.tornio(f'bottiglia{k}{j}', [(0.042, z), (0.042, z + 0.22), (0.016, z + 0.28), (0.016, z + 0.3)], (xb, -0.1, 0), 'e10_bottiglia', seg=8))
            p.append(C.cil(f'tappo{k}{j}', 0.018, 0.022, (xb, -0.1, z + 0.311), 'plastica_blu', seg=6))
        p.append(C.box(f'fardello_fascia{k}', (0.27, 0.19, 0.06), (x + 0.135, -0.05, z + 0.16), 'plastica_blu', smussa=0.006, seg=1))
        k += 1
        x += 0.29


def _carta_igienica(p, x0, x1, z):
    """Pacchi di rotoli coricati, con le testate rotonde e l'anima di cartone verso di noi."""
    k = 0
    x = x0 + 0.1
    while x + 0.24 <= x1:
        for i in range(2):
            for j in range(2):
                xr, zr = x + 0.06 + i * 0.12, z + 0.06 + j * 0.12
                p.append(C.cil(f'rotolo{k}{i}{j}', 0.058, 0.3, (xr, 0.0, zr), 'bianco_smalto', asse='Y', seg=10))
                p.append(C.cil(f'anima{k}{i}{j}', 0.022, 0.304, (xr, 0.0, zr), 'cartone', asse='Y', seg=8))
        p.append(C.box(f'pacco_fascia{k}', (0.245, 0.31, 0.04), (x + 0.12, 0.0, z + 0.24), 'azzurro', smussa=0.008, seg=1))
        k += 1
        x += 0.34


def _pasta(p, x0, x1, z):
    x = x0 + 0.03
    k = 0
    while x + 0.12 <= x1:
        rz = (k % 3 - 1) * 0.03
        p.append(C.box(f'pasta{k}', (0.12, 0.07, 0.24), (x + 0.06, -0.12, z + 0.12), 'e10_pasta', smussa=0.006, seg=1, rot=(0, 0, rz)))
        p.append(C.box(f'pasta_finestra{k}', (0.06, 0.072, 0.08), (x + 0.06, -0.12, z + 0.1), 'cibo', smussa=0, rot=(0, 0, rz)))
        x += 0.145
        k += 1


def _scatolette(p, x0, x1, z):
    """Pelati in fila e una pila di scatolette di tonno."""
    x = x0 + 0.08
    k = 0
    while x + 0.05 <= x1 - 0.3:
        p.append(C.cil(f'pelati{k}', 0.045, 0.12, (x, -0.12, z + 0.06), 'sugo', seg=10))
        p.append(C.cil(f'pelati_coperchio{k}', 0.046, 0.012, (x, -0.12, z + 0.12), 'alluminio', seg=10))
        x += 0.12
        k += 1
    for j in range(3):
        xt = x1 - 0.14
        p.append(C.cil(f'tonno{j}', 0.055, 0.036, (xt, -0.1, z + 0.018 + j * 0.038), 'plastica_gialla', seg=10))
        p.append(C.cil(f'tonno_coperchio{j}', 0.056, 0.006, (xt, -0.1, z + 0.033 + j * 0.038), 'alluminio', seg=10))


def _caffe(p, x0, x1, z):
    x = x0 + 0.07
    k = 0
    while x + 0.09 <= x1:
        h = 0.14
        for j in range(2 if k % 3 == 1 else 1):
            p.append(C.box(f'caffe{k}{j}', (0.1, 0.065, h), (x + 0.05, -0.12, z + h / 2 + j * h), 'e10_caffe', smussa=0.008, seg=1))
            p.append(C.box(f'caffe_fascia{k}{j}', (0.102, 0.067, 0.026), (x + 0.05, -0.12, z + 0.035 + j * h), 'ottone', smussa=0))
        x += 0.15
        k += 1


def _bagnoschiuma(p, x0, x1, z):
    cols = ('plastica_verde', 'azzurro', 'plastica_arancio', 'plastica_verde', 'azzurro', 'plastica_arancio', 'plastica_verde')
    x = x0 + 0.06
    k = 0
    while x + 0.09 <= x1:
        col = cols[k % len(cols)]
        p.append(C.box(f'flacone{k}', (0.09, 0.05, 0.2), (x + 0.045, -0.12, z + 0.1), col, smussa=0.02, seg=1))
        p.append(C.cil(f'flacone_tappo{k}', 0.02, 0.035, (x + 0.045, -0.12, z + 0.2175), 'plastica_bianca', seg=6))
        x += 0.16
        k += 1


def _bombolette(p, x0, x1, z):
    """Le cartucce blu del fornelletto da campeggio: basse e panciute, con la cupola, la fascia bianca e la valvola."""
    def cartuccia(nome, x, y, zb):
        p.append(C.tornio(nome, [(0.044, zb), (0.046, zb + 0.07), (0.032, zb + 0.092), (0.012, zb + 0.1)], (x, y, 0), 'e10_bomboletta', seg=8))
        p.append(C.cil(nome + '_fascia', 0.0465, 0.026, (x, y, zb + 0.035), 'bianco_smalto', seg=8))
        p.append(C.cil(nome + '_valvola', 0.011, 0.016, (x, y, zb + 0.104), 'alluminio', seg=6))
    # piramide: cinque sotto, quattro sopra
    for k in range(5):
        cartuccia(f'cartuccia{k}', x0 + 0.12 + k * 0.1, -0.12, z)
    for k in range(4):
        cartuccia(f'cartuccia_su{k}', x0 + 0.17 + k * 0.1, -0.12, z + 0.112)
    # e una confezione da quattro, con il cartoncino
    xc = x1 - 0.2
    p.append(C.box_da('cartucce_scatola', (xc - 0.1, -0.2, z), (xc + 0.1, 0.0, z + 0.06), 'cartella_gialla', smussa=0.004, seg=1))
    for i in range(2):
        for j in range(2):
            p.append(C.cil(f'cartucce_scatola{i}{j}', 0.045, 0.05, (xc - 0.05 + i * 0.1, -0.15 + j * 0.1, z + 0.085), 'e10_bomboletta', seg=8))


def _accendini_pile(p, x0, x1, z):
    # espositore degli accendini colorati
    xa = x0 + 0.17
    p.append(C.box_da('espositore', (xa - 0.14, -0.2, z), (xa + 0.14, -0.04, z + 0.05), 'cartone', smussa=0.004, seg=1))
    cols = ('plastica_rossa', 'plastica_gialla', 'plastica_verde', 'plastica_blu', 'plastica_arancio')
    for i in range(6):
        for j in range(2):
            col = cols[(i + 2 * j) % len(cols)]
            p.append(C.box(f'accendino{i}{j}', (0.03, 0.016, 0.08), (xa - 0.11 + i * 0.044, -0.16 + j * 0.06, z + 0.06), col, smussa=0))
    p.append(C.box_da('espositore_cartello', (xa - 0.14, -0.04, z), (xa + 0.14, -0.025, z + 0.16), 'cartella_gialla', smussa=0.004, seg=1))
    # vaschetta delle pile, in piedi a file
    xp = x1 - 0.2
    p.append(C.box_da('vaschetta_pile', (xp - 0.14, -0.2, z), (xp + 0.14, -0.04, z + 0.035), 'plastica_rossa', smussa=0.004, seg=1))
    for i in range(3):
        for j in range(2):
            x, y = xp - 0.07 + i * 0.07, -0.16 + j * 0.07
            p.append(C.cil(f'pila{i}{j}', 0.015, 0.06, (x, y, z + 0.035), 'plastica_nera', seg=6))
            p.append(C.cil(f'pila_testa{i}{j}', 0.015, 0.016, (x, y, z + 0.073), 'rame', seg=6))
    p.append(C.box_da('vaschetta_cartello', (xp - 0.14, -0.04, z), (xp + 0.14, -0.025, z + 0.13), 'plastica_nera', smussa=0.004, seg=1))


def _stecche(p, x0, x1, z):
    x = x0 + 0.05
    k = 0
    while x + 0.27 <= x1:
        for j in range(3 if k % 2 == 0 else 2):
            rz = 0.04 * ((j + k) % 3 - 1)
            p.append(C.box(f'stecca{k}{j}', (0.27, 0.09, 0.05), (x + 0.135, -0.1, z + 0.025 + j * 0.05), 'bianco_smalto', smussa=0, rot=(0, 0, rz)))
            p.append(C.box(f'stecca_fascia{k}{j}', (0.272, 0.092, 0.018), (x + 0.135, -0.1, z + 0.034 + j * 0.05), 'plastica_blu', smussa=0, rot=(0, 0, rz)))
        x += 0.3
        k += 1


def _quaderni(p, x0, x1, z):
    cols = ('cartella_azzurra', 'cartella_rossa', 'cartella_gialla', 'plastica_verde')
    for k in range(3):
        xq = x0 + 0.17 + k * 0.25
        for j in range(5):
            p.append(C.box(f'quaderno{k}{j}', (0.21, 0.29, 0.012), (xq, 0.0, z + 0.006 + j * 0.012), cols[(j + k) % 4], smussa=0, rot=(0, 0, 0.03 * ((j % 3) - 1))))
    # pacchi di buste in piedi
    for k in range(2):
        xb = x1 - 0.2 + k * 0.1
        p.append(C.box(f'buste{k}', (0.06, 0.24, 0.13), (xb, -0.02, z + 0.065), 'carta', smussa=0.004, seg=1))
        p.append(C.box(f'buste_fascia{k}', (0.062, 0.242, 0.03), (xb, -0.02, z + 0.07), 'cartella_azzurra', smussa=0))


# ---------------------------------------------------------------- scaffale
def _scaffale():
    p = []
    a, b = SL / 2, SP / 2
    t = 0.04
    # montanti a L: due di testa e uno a metà, davanti e dietro, con la fila di asole
    for x in (-a + t / 2, 0.0, a - t / 2):
        for y in (-b + t / 2, b - t / 2):
            p.append(C.box_da(f'montante{x}{y}', (x - t / 2, y - t / 2, 0), (x + t / 2, y + t / 2, SH), 'ferro_scuro', smussa=0.006, seg=1))
        p.append(C.box_da(f'asole{x}', (x - 0.007, -b - 0.001, 0.15), (x + 0.007, -b + 0.002, SH - 0.06), 'inchiostro', smussa=0))
        # crociera sul fianco
        if abs(x) > 0.1:
            for z0, z1 in ((0.15, 1.05), (1.05, 1.95)):
                l = math.hypot(SP - 2 * t, z1 - z0)
                ang = math.atan2(z1 - z0, SP - 2 * t)
                p.append(C.box(f'crociera{x}{z0}', (0.012, l, 0.025), (x, 0, (z0 + z1) / 2), 'ferro_scuro', smussa=0, rot=(ang if z0 < 1 else -ang, 0, 0)))
    # pannelli di fondo
    for s in (-1, 1):
        p.append(C.box_da(f'fondo{s}', (s * 0.02 if s > 0 else -a + t, b - t - 0.008, 0.02), (a - t if s > 0 else -0.02, b - t + 0.004, SH - 0.02), 'e10_fondo', smussa=0))
    # zoccolo, ripiani con il bordo portaprezzi, cielo
    p.append(C.box_da('zoccolo', (-a + t, -b, 0), (a - t, -b + 0.02, LIVELLI[0] - 0.03), 'ferro_scuro', smussa=0.004, seg=1))
    for k, z in enumerate(LIVELLI + (SH,)):
        p.append(C.box_da(f'ripiano{k}', (-a + 0.005, -b + 0.005, z - 0.03), (a - 0.005, b - t, z), 'grigio_armadio', smussa=0.006, seg=1))
        p.append(C.box_da(f'bordo{k}', (-a + t, -b - 0.012, z - 0.055), (a - t, -b + 0.01, z + (0.005 if k < 5 else 0)), 'grigio_armadio', smussa=0))
    # la merce: (gruppo a sinistra, gruppo a destra) per ripiano, dal basso
    merce = [(_acqua, _carta_igienica), (_pasta, _scatolette), (_caffe, _bagnoschiuma), (_bombolette, _accendini_pile), (_stecche, _quaderni)]
    rnd = random.Random(10)
    for k, (sx, dx) in enumerate(merce):
        z = LIVELLI[k]
        sx(p, -a + t, -0.02, z)
        dx(p, 0.02, a - t, z)
        # i cartellini dei prezzi sul bordo, sotto ogni gruppo di merce
        for x in (-0.95, -0.5, 0.25, 0.75):
            x += rnd.uniform(-0.06, 0.06)
            p.append(C.box(f'prezzo{k}{x}', (0.07, 0.004, 0.032), (x, -b - 0.014, z - 0.026), 'plastica_gialla', smussa=0))
    return C.unisci('E10_Scaffale', p)


# ---------------------------------------------------------------- registro dei conti
def _prisma(nome, pts, z0, z1, mat):
    """Prisma verticale dal poligono pts (piano XY) fra le quote z0 e z1."""
    bm = bmesh.new()
    vb = [bm.verts.new((x, y, z0)) for x, y in pts]
    vt = [bm.verts.new((x, y, z1)) for x, y in pts]
    bm.faces.new(vb)
    bm.faces.new(vt)
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((vb[i], vb[j], vt[j], vt[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


RL, RW = 0.46, 0.30          # registro aperto


def _registro():
    p = []
    sp = 0.022                # spessore di ciascun blocco di pagine
    # copertina rigida in tela, con gli angoli e il dorso neri, come i libri mastri (gli angoli sporgono 2,4 mm sopra la
    # tela, non meno: più sottili sfarfallano)
    p.append(C.box('copertina', (RL, RW, 0.006), (0, 0, 0.003), 'e10_registro', smussa=0.002, seg=1))
    # il dorso comincia 2 mm sopra il fondo della copertina, dentro: con i due fondi sullo stesso piano si contendevano
    # i pixel; gli angoli sporgono 2,5 mm dai bordi e 2,4 mm sotto il fondo (con 1 e 0,4 mm erano troppo vicini)
    p.append(C.box('dorso', (0.04, RW + 0.002, 0.006), (0, 0, 0.005), 'plastica_nera', smussa=0.002, seg=1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = sx * (RL / 2 + 0.0025), sy * (RW / 2 + 0.0025)
            p.append(_prisma(f'angolo{sx}{sy}', [(cx, cy), (cx - sx * 0.055, cy), (cx, cy - sy * 0.055)], -0.0024, 0.0084, 'plastica_nera'))
    # due blocchi di pagine, alti verso il dorso e un po' più bassi verso l'esterno
    inc = math.radians(3.5)
    for s in (-1, 1):
        xc = s * (RL / 4 - 0.002)
        lw = RL / 2 - 0.02
        zc = 0.006 + sp / 2
        rot = (0, s * inc, 0)
        p.append(C.box(f'pagine{s}', (lw, RW - 0.02, sp), (xc, 0, zc), 'carta', smussa=0.004, seg=1, rot=rot))
        # centro dei segni sulla pagina: le righe blu finiscono 2 mm sopra la pagina, le colonne rosse 3,2 mm, la scritta
        # 4,4 mm, e cominciano 0,4, 1,6 e 2,8 mm sotto (dove si incrociano, a 0,2 mm o sullo stesso piano i colori si
        # contendevano i pixel: 1,2 mm del sorgente sono 1 mm dopo la scala, quanto basta su una faccia orizzontale)
        zt = zc + sp / 2 + 0.0008

        def su(dx, dy, dim, mat, nome):
            # pezzo appoggiato sulla pagina inclinata: dx dal centro del blocco
            p.append(C.box(nome, dim, (xc + dx * math.cos(inc), dy, zt - s * dx * math.sin(inc) * 1.0), mat, smussa=0, rot=rot))
        for r in range(7):
            su(0, RW / 2 - 0.045 - r * 0.033, (lw - 0.03, 0.0035, 0.0024), 'e10_riga_blu', f'riga{s}{r}')
        for dx in (-lw / 2 + 0.045, lw / 2 - 0.05):
            su(dx, -0.005, (0.0035, RW - 0.06, 0.0048), 'e10_riga_rossa', f'colonna{s}{dx}')
        # le registrazioni scritte a mano
        for r in range(5 if s < 0 else 3):
            l = (0.11, 0.08, 0.12, 0.07, 0.1)[r]
            su(-lw / 2 + 0.055 + l / 2, RW / 2 - 0.06 - r * 0.033, (l, 0.006, 0.0072), 'inchiostro', f'scritto{s}{r}')
            su(lw / 2 - 0.03, RW / 2 - 0.06 - r * 0.033, (0.03, 0.006, 0.0072), 'inchiostro', f'cifra{s}{r}')
    # il segnalibro che pende dal fondo
    p.append(C.box('segnalibro', (0.012, 0.06, 0.0015), (0.004, -RW / 2 - 0.02, 0.003), 'plastica_gialla', smussa=0, rot=(0, 0, 0.15)))
    # la penna di traverso sulla pagina destra
    zp = 0.006 + sp + 0.008
    p.append(C.cil('penna', 0.006, 0.14, (0.12, -0.02, zp), 'plastica_blu', asse='X', seg=8))
    p[-1].rotation_euler = (0, math.pi / 2, 0.55)
    p.append(C.cil('penna_punta', 0.006, 0.02, (0.12 - 0.077 * math.cos(0.55), -0.02 - 0.077 * math.sin(0.55), zp), 'acciaio_anello', seg=8, r2=0.0015))
    p[-1].rotation_euler = (0, -math.pi / 2, 0.55)
    p.append(C.box('penna_clip', (0.04, 0.004, 0.004), (0.12 + 0.045 * math.cos(0.55), -0.02 + 0.045 * math.sin(0.55), zp + 0.006), 'alluminio', smussa=0, rot=(0, 0, 0.55)))
    reg = C.unisci('E10_Registro', p, (0, 0, 0.02))
    reg.location = (0, 0, 0)
    return reg


def costruisci(contorno=True):
    C.collezione('E10 Scaffali dello spaccio')
    scaffale = _scaffale()
    registro = _registro()
    radici = [scaffale, registro]

    cont = []
    if contorno:
        # il banco con la grata di E8, davanti allo scaffale (i detenuti stanno a -Y)
        import e8_spaccio_distributori as E8
        C.collezione('Anteprima (non si esporta)')
        banco, sportello = E8._banco()
        cont = C.plastico(-1.45, -1.1, 1.45, 2.02, muri=('N', 'E'), alto=2.7, zoccolo=1.2)
        cont += [banco, sportello]
        C.collezione('E10 Scaffali dello spaccio')

    def posa():
        scaffale.location = (0, 2.02 - SP / 2 - 0.01, 0)
        # sul banco, dal lato dello spaccio, sopra il quaderno blu di E8
        registro.location = (-0.55, 0.031 + RW / 2 + 0.005, 1.024 + 0.02)
        registro.rotation_euler.z = math.radians(-3)

    tutti = radici + cont
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=-32, quota=16, lente=50, posa=posa, inquadra=tutti, margine=0.95, lato=(1300, 1100)),
                  # il registro sul banco, visto da dietro, dal posto dello spacciatore
                  dict(nome='registro', azimut=200, quota=38, lente=50, posa=posa, inquadra=[registro], margine=0.62, lato=(1100, 800))],
    }
