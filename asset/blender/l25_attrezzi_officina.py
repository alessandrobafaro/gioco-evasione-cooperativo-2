# L25 · Attrezzi e materiali dell'officina che mancavano: quelli del pannello a sagome (D12) che L3 e L24 non hanno,
# quelli dei banchi, del carrello del tecnico, degli scaffali e della scrivania del capo d'arte. Oggetti da raccogliere
# (gioco/dati/oggetti.json): nel gioco stanno nei contenitori dei loro posti e, presi, in mano o in tasca.
# SCALA: grandezza vera (il gioco li mostra K volte il modello, come gli arredi). Ogni oggetto è adagiato sul piano XY
# come se fosse a terra, con la lunghezza lungo X (punta, lama o bocca verso +X); origine al centro dell'ingombro.
# Nessuna parte mobile.
#   L25_Sega              saracco: lama dentata che si stringe verso la punta, impugnatura chiusa di legno     64 cm
#   L25_TrapanoAMano      trapano a manovella: ruota dentata rossa, manovella, pomolo laterale, mandrino, punta 48 cm
#   L25_ChiaveInglese     chiave regolabile: manico col foro per appenderla, bocca con la ganascia e la vite    25 cm
#   L25_Pinze             pinze universali con le impugnature rosse                                             21 cm
#   L25_Scalpello         scalpello da falegname: lama con lo smusso, ghiera, manico di legno                   26 cm
#   L25_Squadra           squadra da falegname: calcio di legno con i ribattini, lama d'acciaio            26 × 15 cm
#   L25_Metro             metro pieghevole di legno giallo, chiuso                                              24 cm
#   L25_Morsetto          morsetto a F: barra, ganascia fissa, ganascia scorrevole con la vite e il manico      34 cm
#   L25_NastroIsolante    rotolo di nastro isolante nero, Ø 6 cm
#   L25_Tavola            tavola d'abete 135 × 20 × 2 cm, con le venature (sta sui due bracci della rastrelliera)
#   L25_ScatolaViti       scatola di cartone delle viti con l'etichetta (12 × 8 × 5 cm)
#   L25_BarattoloVernice  barattolo di vernice verde da un litro, col manico e una colatura (in piedi)
#   L25_Guanti            un paio di guanti da lavoro di crosta gialla, uno sull'altro
#   L25_Registro          registro degli attrezzi rilegato (34 × 24 × 3 cm), con l'etichetta e il nastro
import math
import bmesh
from mathutils import Vector
import comune as C
import l3_attrezzi as L3

NOME = 'L25-attrezzi-officina'

C.colori({
    'l25_lama':      ('#C9D0D6', 0.30, 0),
    'l25_ruota':     ('#B8352E', 0.45, 0),
    'l25_crosta':    ('#D9B25A', 0.95, 0),
    'l25_polsino':   ('#4F7FB3', 0.90, 0),
    'l25_vernice':   ('#3F8F5A', 0.40, 0),
    'l25_abete':     ('#E3C48E', 0.75, 0),
    'l25_venatura':  ('#C29A60', 0.80, 0),
    'l25_registro':  ('#2F4F7A', 0.80, 0),
})

prisma, asta, fondi = L3.prisma, L3.asta, L3.fondi


def anello(nome, r0, r1, z0, z1, mat, seg=20):
    """Anello piatto attorno a Z (un rotolo, un tubo corto): raggio dentro r0, fuori r1, fra z0 e z1."""
    bm = bmesh.new()
    giri = []
    for r, z in ((r0, z0), (r1, z0), (r1, z1), (r0, z1)):
        giri.append([bm.verts.new((r * math.cos(2 * math.pi * i / seg), r * math.sin(2 * math.pi * i / seg), z)) for i in range(seg)])
    for k in range(4):
        A, B = giri[k], giri[(k + 1) % 4]
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _arco(cx, cy, r, a0, a1, n):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


# ---------------------------------------------------------------- saracco
def _sega():
    p = []
    sp = 0.0025
    x0, x1 = -0.16, 0.34                       # tallone (sotto l'impugnatura) e punta
    yd, yt, yp = -0.06, 0.065, -0.012          # filo dei denti, dorso al tallone, dorso alla punta
    passo, dente = 0.0095, 0.0045
    pts = [(x0, yt), (x0, yd)]
    n = int((x1 - x0) / passo)
    for i in range(n):
        x = x0 + i * passo
        pts.append((x + passo * 0.7, yd - dente))
        pts.append((x + passo, yd))
    pts += [(x1, yd), (x1 + 0.006, yd + 0.025), (x1, yp)]
    p.append(prisma('lama', pts, -sp / 2, sp / 2, 'l25_lama'))
    # impugnatura chiusa di legno, con il foro per la mano (passante)
    imp = [(-0.135, -0.05), (-0.13, 0.075), (-0.175, 0.088), (-0.255, 0.085), (-0.305, 0.06), (-0.315, 0.02), (-0.3, -0.03),
           (-0.27, -0.055), (-0.2, -0.062)]
    ob = prisma('impugnatura', imp, -0.012, 0.012, 'legno_chiaro', smussa=0.006, seg=1)
    foro = C.buca(ob, 'foro', (0.09, 0.034, 0.1), (-0.225, 0.02, 0))
    foro.rotation_euler.z = math.radians(-12)
    p.append(ob)
    for x, y in ((-0.15, 0.045), (-0.15, -0.025), (-0.12, 0.012)):
        p.append(C.cil(f'vite{x}{y}', 0.0065, 0.028, (x + 0.012, y, 0), 'ottone', seg=10, smussa=0.002))
    return fondi('L25_Sega', p)


# ---------------------------------------------------------------- trapano a manovella
def _trapano_a_mano():
    p = []
    p.append(C.cil('fusto', 0.0075, 0.25, (0.02, 0, 0), 'ferro_scuro', asse='X', seg=10))
    # impugnatura di testa, a pera, e pomolo laterale
    pera = [(0.0, 0.0), (0.012, 0.0), (0.022, 0.03), (0.026, 0.07), (0.02, 0.11), (0.0, 0.12)]
    p.append(C.tornio('pera', pera, (-0.105, 0, 0), 'legno_scuro', seg=12, rot=(0, math.radians(-90), 0)))
    p.append(C.cil('pomolo_perno', 0.006, 0.05, (0.06, -0.03, 0), 'ferro_scuro', asse='Y', seg=8))
    p.append(C.tornio('pomolo', [(0.0, 0.0), (0.014, 0.0), (0.017, 0.03), (0.012, 0.06), (0.0, 0.065)], (0.06, -0.05, 0), 'legno_scuro', seg=10,
                      rot=(math.radians(90), 0, 0)))
    # ruota dentata con quattro razze, il braccio che la porta e la manovella
    xr, yr, r = 0.03, 0.06, 0.05
    p.append(anello('ruota', r - 0.012, r, -0.004, 0.004, 'l25_ruota', seg=24))
    p[-1].location = (xr, yr, 0)
    for k in range(4):
        a = math.radians(45 + 90 * k)
        p.append(asta(f'razza{k}', (xr, yr, 0), (xr + (r - 0.008) * math.cos(a), yr + (r - 0.008) * math.sin(a), 0), 0.005, 'l25_ruota', seg=6))
    for k in range(24):
        a = 2 * math.pi * k / 24
        p.append(C.box(f'dente{k}', (0.008, 0.007, 0.007), (xr + (r + 0.003) * math.cos(a), yr + (r + 0.003) * math.sin(a), 0), 'l25_ruota', smussa=0,
                       rot=(0, 0, a)))
    p.append(C.cil('mozzo', 0.01, 0.014, (xr, yr, 0), 'ferro_scuro', seg=10))
    p.append(asta('braccio', (xr, 0.004, 0), (xr, yr, 0), 0.0055, 'ferro_scuro', seg=8))
    p.append(C.cil('pignone', 0.012, 0.012, (xr, 0.004, 0), 'ferro_medio', asse='Y', seg=10))
    xm, ym = xr - 0.035, yr + 0.03
    p.append(C.cil('manovella_perno', 0.004, 0.02, (xm, ym, 0.012), 'ferro_scuro', seg=8))
    p.append(C.tornio('manovella', [(0.0, 0.0), (0.009, 0.0), (0.011, 0.025), (0.008, 0.05), (0.0, 0.052)], (xm, ym, 0.02), 'legno_scuro', seg=10))
    # mandrino e punta
    p.append(C.cil('mandrino', 0.017, 0.05, (0.17, 0, 0), 'ferro_medio', asse='X', seg=12, r2=0.011, smussa=0.003))
    p.append(C.cil('punta', 0.0032, 0.07, (0.23, 0, 0), 'acciaio_anello', asse='X', seg=8))
    return fondi('L25_TrapanoAMano', p)


# ---------------------------------------------------------------- chiave inglese
def _chiave_inglese():
    p = []
    sp = 0.012
    manico = [(-0.13, -0.008), (-0.12, -0.014), (0.05, -0.012), (0.06, -0.008), (0.06, 0.012), (0.05, 0.015), (-0.12, 0.014), (-0.13, 0.008)]
    ob = prisma('manico', manico, -sp / 2, sp / 2, 'ferro_medio', smussa=0.003)
    C.buca(ob, 'foro', (0.022, 0.009, 0.05), (-0.11, 0, 0))
    p.append(ob)
    # testa: ganascia fissa a uncino e ganascia mobile, la bocca guarda +X
    testa = [(0.045, -0.02), (0.085, -0.03), (0.115, -0.022), (0.122, -0.006), (0.098, -0.006), (0.098, 0.01), (0.085, 0.02), (0.05, 0.022)]
    p.append(prisma('testa', testa, -sp / 2 - 0.001, sp / 2 + 0.001, 'ferro_medio', smussa=0.003))
    p.append(prisma('ganascia', [(0.098, 0.014), (0.122, 0.014), (0.118, 0.03), (0.098, 0.03)], -sp / 2, sp / 2, 'ferro_medio', smussa=0.002))
    p.append(C.cil('vite', 0.0075, 0.022, (0.07, 0.024, 0), 'ferro_scuro', asse='X', seg=10))
    for k in range(5):
        p.append(C.cil(f'zigrino{k}', 0.0085, 0.002, (0.062 + k * 0.004, 0.024, 0), 'acciaio_anello', asse='X', seg=10))
    return fondi('L25_ChiaveInglese', p)


# ---------------------------------------------------------------- pinze universali
def _pinze():
    p = []
    sp = 0.012
    for s in (1, -1):
        becco = [(0.03, 0.0), (0.1, 0.0), (0.104, 0.004 * s), (0.07, 0.014 * s), (0.035, 0.018 * s)]
        if s < 0:
            becco = becco[::-1]
        p.append(prisma(f'becco{s}', becco, -sp / 2, sp / 2, 'ferro_scuro', smussa=0.002))
        # i manici d'acciaio e le impugnature di plastica rossa, che si aprono a V
        man = [(0.035, 0.002 * s), (0.035, 0.016 * s), (-0.105, 0.03 * s), (-0.105, 0.016 * s)]
        if s < 0:
            man = man[::-1]
        p.append(prisma(f'manico{s}', man, -sp / 2 + 0.001, sp / 2 - 0.001, 'ferro_scuro', smussa=0.002))
        imp = [(0.0, 0.0 * s), (0.0, 0.021 * s), (-0.11, 0.036 * s), (-0.11, 0.012 * s)]
        imp = [(x, y + 0.001 * s) for x, y in imp]
        if s < 0:
            imp = imp[::-1]
        p.append(prisma(f'impugnatura{s}', imp, -sp / 2 - 0.002, sp / 2 + 0.002, 'plastica_rossa', smussa=0.004, seg=2))
    p.append(C.cil('perno', 0.0075, sp + 0.004, (0.04, 0, 0), 'acciaio_anello', seg=10))
    return fondi('L25_Pinze', p)


# ---------------------------------------------------------------- scalpello
def _scalpello():
    p = []
    sp = 0.006
    lama = [(-0.02, -0.009), (0.105, -0.011), (0.12, -0.011), (0.12, 0.011), (0.105, 0.011), (-0.02, 0.009)]
    p.append(prisma('lama', lama, -sp / 2, sp / 2, 'acciaio_anello', smussa=0.0012))
    # lo smusso del filo, un po' più chiaro, sulla faccia di sopra
    p.append(prisma('filo', [(0.1, -0.0105), (0.119, -0.0105), (0.119, 0.0105), (0.1, 0.0105)], sp / 2, sp / 2 + 0.0012, 'l25_lama'))
    p.append(C.cil('ghiera', 0.012, 0.014, (-0.026, 0, 0), 'ottone', asse='X', seg=12, smussa=0.002))
    manico = [(0.0, 0.0), (0.011, 0.0), (0.015, 0.02), (0.016, 0.09), (0.013, 0.11), (0.0, 0.115)]
    p.append(C.tornio('manico', manico, (-0.032, 0, 0), 'legno_chiaro', seg=10, rot=(0, math.radians(-90), 0)))
    return fondi('L25_Scalpello', p)


# ---------------------------------------------------------------- squadra da falegname
def _squadra():
    p = []
    # calcio di legno lungo Y, lama d'acciaio lungo X infilata nel calcio
    p.append(C.box_da('calcio', (-0.022, -0.075, -0.01), (0.008, 0.075, 0.01), 'legno_scuro', smussa=0.003, seg=1))
    p.append(C.box_da('lama', (-0.012, 0.042, -0.0015), (0.24, 0.074, 0.0015), 'l25_lama', smussa=0.0006, seg=1))
    for y in (-0.05, 0.0, 0.055):
        p.append(C.cil(f'ribattino{y}', 0.0045, 0.022, (-0.007, y, 0), 'ottone', seg=8))
    # tacche dei centimetri sulla lama
    for k in range(1, 23):
        lung = 0.012 if k % 5 == 0 else 0.006
        p.append(C.box_da(f'tacca{k}', (0.008 + k * 0.01 - 0.0006, 0.074 - lung, 0.0015), (0.008 + k * 0.01 + 0.0006, 0.074, 0.0027), 'inchiostro', smussa=0))
    return fondi('L25_Squadra', p)


# ---------------------------------------------------------------- metro pieghevole
def _metro():
    p = []
    L, W, H = 0.235, 0.034, 0.03
    p.append(C.box_da('stecche', (-L / 2, -W / 2, -H / 2), (L / 2, W / 2, H / 2), 'giallo_sicurezza', smussa=0.003, seg=1))
    # le dieci stecche si vedono sul fianco: le righe fra l'una e l'altra
    for k in range(1, 10):
        z = -H / 2 + H * k / 10
        for s in (-1, 1):
            p.append(C.box_da(f'riga{k}{s}', (-L / 2 + 0.004, s * W / 2 - 0.0012, z - 0.0006), (L / 2 - 0.004, s * W / 2 + 0.0012, z + 0.0006), 'inchiostro', smussa=0))
    # snodi d'ottone alle due teste, cifre sulla faccia di sopra
    for x in (-L / 2 + 0.008, L / 2 - 0.008):
        p.append(C.cil(f'snodo{x}', 0.006, H + 0.003, (x, 0, 0), 'ottone', seg=10))
    for k in range(9):
        x = -L / 2 + 0.025 + k * 0.022
        lung = 0.014 if k % 2 == 0 else 0.008
        p.append(C.box_da(f'cifra{k}', (x - 0.001, W / 2 - lung - 0.002, H / 2), (x + 0.001, W / 2 - 0.002, H / 2 + 0.0015), 'inchiostro', smussa=0))
    return fondi('L25_Metro', p)


# ---------------------------------------------------------------- morsetto a F
def _morsetto():
    p = []
    p.append(C.box_da('barra', (-0.13, -0.004, -0.009), (0.17, 0.016, 0.009), 'acciaio_zincato', smussa=0.002, seg=1))
    # ganascia fissa in punta, con il tampone
    p.append(prisma('fissa', [(0.135, 0.016), (0.17, 0.016), (0.165, -0.1), (0.14, -0.1)], -0.011, 0.011, 'plastica_blu', smussa=0.004))
    p.append(C.box_da('tampone_f', (0.123, -0.1, -0.012), (0.141, -0.07, 0.012), 'plastica_nera', smussa=0.003, seg=1))
    # ganascia scorrevole, con la vite e il manico di legno
    p.append(prisma('scorrevole', [(-0.06, 0.02), (-0.03, 0.02), (-0.035, -0.105), (-0.06, -0.105)], -0.011, 0.011, 'plastica_blu', smussa=0.004))
    p.append(C.cil('vite', 0.006, 0.12, (0.0, -0.088, 0), 'ferro_medio', asse='X', seg=8))
    p.append(C.box_da('tampone_s', (0.06, -0.1, -0.012), (0.075, -0.075, 0.012), 'plastica_nera', smussa=0.003, seg=1))
    manico = [(0.0, 0.0), (0.012, 0.0), (0.015, 0.02), (0.015, 0.09), (0.011, 0.1), (0.0, 0.1)]
    p.append(C.tornio('manico', manico, (-0.06, -0.088, 0), 'legno_scuro', seg=10, rot=(0, math.radians(-90), 0)))
    return fondi('L25_Morsetto', p)


# ---------------------------------------------------------------- nastro isolante
def _nastro_isolante():
    p = [anello('rotolo', 0.019, 0.03, -0.0095, 0.0095, 'plastica_nera', seg=20),
         anello('anima', 0.0165, 0.0192, -0.0098, 0.0098, 'cartone', seg=20)]
    # il capo del nastro, un po' staccato
    p.append(C.box('capo', (0.02, 0.0015, 0.018), (0.012, -0.0312, 0), 'plastica_nera', smussa=0, rot=(0, 0, math.radians(-8))))
    return fondi('L25_NastroIsolante', p)


# ---------------------------------------------------------------- tavola d'abete
def _tavola():
    p = []
    L, W, H = 1.35, 0.2, 0.02
    p.append(C.box_da('tavola', (-L / 2, -W / 2, -H / 2), (L / 2, W / 2, H / 2), 'l25_abete', smussa=0.003, seg=1))
    # venature a 1,5 mm sulla faccia di sopra e qualche nodo
    for k, (y, x0, x1) in enumerate(((-0.07, -0.42, 0.3), (-0.035, -0.2, 0.43), (0.01, -0.43, 0.1), (0.05, -0.1, 0.42), (0.08, -0.38, 0.2))):
        p.append(C.box_da(f'vena{k}', (x0, y - 0.0018, H / 2), (x1, y + 0.0018, H / 2 + 0.0015), 'l25_venatura', smussa=0))
    for k, (x, y) in enumerate(((-0.25, 0.03), (0.22, -0.05))):
        p.append(C.cil(f'nodo{k}', 0.012, 0.0015, (x, y, H / 2 + 0.00075), 'legno_scuro', seg=10))
    return fondi('L25_Tavola', p)


# ---------------------------------------------------------------- scatola delle viti
def _scatola_viti():
    p = []
    L, W, H = 0.12, 0.08, 0.05
    p.append(C.box_da('scatola', (-L / 2, -W / 2, -H / 2), (L / 2, W / 2, H / 2 - 0.004), 'cartone', smussa=0.003, seg=1))
    p.append(C.box_da('coperchio', (-L / 2 - 0.001, -W / 2 - 0.001, H / 2 - 0.012), (L / 2 + 0.001, W / 2 + 0.001, H / 2), 'cartone', smussa=0.003, seg=1))
    # etichetta bianca con la vite disegnata
    zt = H / 2 + 0.0015
    p.append(C.box_da('etichetta', (-0.045, -0.028, H / 2), (0.045, 0.028, zt), 'plastica_bianca', smussa=0))
    p.append(C.box_da('vite_gambo', (-0.03, -0.003, zt), (0.025, 0.003, zt + 0.0015), 'inchiostro', smussa=0))
    p.append(C.box_da('vite_testa', (-0.036, -0.009, zt), (-0.03, 0.009, zt + 0.0015), 'inchiostro', smussa=0))
    for k in range(4):
        x = -0.02 + k * 0.012
        p.append(C.box_da(f'filetto{k}', (x, -0.006, zt), (x + 0.003, 0.006, zt + 0.0015), 'inchiostro', smussa=0))
    return fondi('L25_ScatolaViti', p)


# ---------------------------------------------------------------- barattolo di vernice
def _barattolo_vernice():
    p = []
    r, h = 0.055, 0.12
    p.append(C.cil('corpo', r, h, (0, 0, h / 2), 'acciaio_zincato', seg=16))
    p.append(C.cil('etichetta', r + 0.0015, 0.07, (0, 0, 0.055), 'l25_vernice', seg=16))
    p.append(C.cil('coperchio', r - 0.004, 0.004, (0, 0, h + 0.002), 'ferro_medio', seg=16))
    p.append(L3.toro('bordo', r - 0.002, 0.003, (0, 0, h), 'acciaio_zincato', seg=16, seg_tubo=6))
    # colatura di vernice dal bordo
    p.append(C.box_da('colatura', (-0.012, -r - 0.003, 0.07), (0.004, -r + 0.004, h + 0.003), 'l25_vernice', smussa=0.002, seg=1))
    # manico di filo d'acciaio con gli attacchi
    for s in (-1, 1):
        p.append(C.cil(f'attacco{s}', 0.008, 0.004, (s * (r + 0.001), 0, h - 0.015), 'ferro_medio', asse='X', seg=8))
    p.append(C.tubo('manico', [(-r - 0.003, 0, h - 0.015), (-r + 0.01, 0, h + 0.05), (0, 0, h + 0.065), (r - 0.01, 0, h + 0.05), (r + 0.003, 0, h - 0.015)],
                    0.0018, 'ferro_medio', seg=4))
    return fondi('L25_BarattoloVernice', p)


# ---------------------------------------------------------------- guanti da lavoro
def _guanto(nome, dx, dy, z, ang, s):
    """Sagoma di un guanto (palmo, quattro dita, pollice) piatta, spessa 1,4 cm; s = 1 destro, -1 sinistro."""
    p = []
    ca, sa = math.cos(ang), math.sin(ang)

    def g(x, y):
        return (dx + x * ca - y * s * sa, dy + x * sa + y * s * ca)
    palmo = [g(x, y) for x, y in ((-0.05, -0.045), (0.05, -0.045), (0.06, 0.045), (-0.05, 0.045))]
    if s < 0:
        palmo = palmo[::-1]
    p.append(prisma(f'{nome}_palmo', palmo, z, z + 0.014, 'l25_crosta', smussa=0.004, seg=1))
    for k, (y, lung) in enumerate(((-0.033, 0.07), (-0.011, 0.08), (0.011, 0.077), (0.033, 0.062))):
        dito = [g(0.05, y - 0.0095), g(0.05 + lung, y - 0.008), g(0.056 + lung, y), g(0.05 + lung, y + 0.008), g(0.05, y + 0.0095)]
        if s < 0:
            dito = dito[::-1]
        p.append(prisma(f'{nome}_dito{k}', dito, z + 0.001, z + 0.013, 'l25_crosta', smussa=0.004, seg=1))
    pollice = [g(0.0, -0.045), g(0.03, -0.05), g(0.07, -0.085), g(0.06, -0.097), g(0.02, -0.075), g(-0.02, -0.05)]
    if s < 0:
        pollice = pollice[::-1]
    p.append(prisma(f'{nome}_pollice', pollice, z + 0.001, z + 0.013, 'l25_crosta', smussa=0.004, seg=1))
    polsino = [g(-0.11, -0.05), g(-0.05, -0.047), g(-0.05, 0.047), g(-0.11, 0.05)]
    if s < 0:
        polsino = polsino[::-1]
    p.append(prisma(f'{nome}_polsino', polsino, z - 0.001, z + 0.015, 'l25_polsino', smussa=0.004, seg=1))
    return p


def _guanti():
    p = _guanto('destro', -0.005, 0.01, 0.0, math.radians(4), 1) + _guanto('sinistro', 0.01, -0.006, 0.0145, math.radians(-8), -1)
    return fondi('L25_Guanti', p)


# ---------------------------------------------------------------- registro degli attrezzi
def _registro():
    p = []
    L, W, H = 0.34, 0.24, 0.03
    p.append(C.box_da('copertina', (-L / 2, -W / 2, -H / 2), (L / 2, W / 2, H / 2), 'l25_registro', smussa=0.003, seg=1))
    # le pagine si vedono sui tre lati aperti (la copertina sporge 3 mm)
    p.append(C.box_da('pagine', (-L / 2 + 0.012, -W / 2 - 0.0015, -H / 2 + 0.0035), (L / 2 + 0.0015, W / 2 + 0.0015, H / 2 - 0.0035), 'carta', smussa=0.001, seg=1))
    p.append(C.box_da('dorso', (-L / 2 - 0.004, -W / 2 - 0.001, -H / 2 - 0.001), (-L / 2 + 0.03, W / 2 + 0.001, H / 2 + 0.001), 'plastica_nera', smussa=0.004, seg=1))
    # etichetta con le righe scritte, nastro segnapagina rosso
    zt = H / 2 + 0.0015
    p.append(C.box_da('etichetta', (-0.04, -0.05, H / 2), (0.1, 0.05, zt), 'plastica_bianca', smussa=0))
    for k in range(3):
        p.append(C.box_da(f'riga{k}', (-0.025, 0.025 - k * 0.022 - 0.0025, zt), (0.085 - k * 0.025, 0.025 - k * 0.022 + 0.0025, zt + 0.0015), 'inchiostro', smussa=0))
    p.append(C.box_da('nastro', (0.12, -W / 2 - 0.035, -0.002), (0.13, -W / 2 + 0.01, 0.002), 'rosso_etichetta', smussa=0))
    return fondi('L25_Registro', p)


def costruisci(contorno=True):
    C.collezione('L25 Attrezzi dell\'officina')
    pezzi = [_sega(), _trapano_a_mano(), _chiave_inglese(), _pinze(), _scalpello(), _squadra(), _metro(), _morsetto(), _nastro_isolante(),
             _tavola(), _scatola_viti(), _barattolo_vernice(), _guanti(), _registro()]
    radici = [o for o, _ in pezzi]
    file_attrezzi = pezzi[:8]
    file_materiali = pezzi[8:]

    def posa():
        # come sul banco: gli attrezzi in fila con le punte in alto, i materiali dietro
        for o, z in file_attrezzi:
            o.location.z = z
            o.rotation_euler.z = math.radians(90)
        for o, z in file_materiali:
            o.location.z = z
        C.in_fila([o for o, _ in file_attrezzi], spazio=0.05, y=0.0)
        C.in_fila([o for o, _ in file_materiali], spazio=0.06, y=0.42)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=10, quota=50, lente=50, posa=posa, inquadra=radici, margine=0.92, lato=(1500, 1100))],
    }
