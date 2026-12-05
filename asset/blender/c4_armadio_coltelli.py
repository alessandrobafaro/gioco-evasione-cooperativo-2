# C4 · Armadio dei coltelli della cucina, a muro, con il pannello a sagome: un coltello che manca si vede subito.
# In pianta è largo 1,60 m: armadietto d'acciaio 1,60 × 1,00 × 0,20 m appeso con il fondo a 1,00 m da terra,
# due ante a rete chiuse da un lucchetto. Dentro, il pannello bianco con le sagome rosse; sette posti, sei coltelli
# appesi e la sagoma vuota del coltello da cuoco.
#
# Oggetti per il gioco (origine sul muro, piano y = 0, a livello del pavimento; l'armadio sporge verso -Y):
#   C4_ArmadioColtelli  fisso, con il pannello, le sagome e i coltelli
#     C4_AntaSinistra   perno sulla cerniera a sinistra: si apre ruotando su Z da 0 a -110°
#     C4_AntaDestra     perno sulla cerniera a destra: si apre ruotando su Z da 0 a +110°
#       C4_Lucchetto    figlio dell'anta destra, origine nel punto in cui l'arco entra nell'occhiello:
#                       si toglie (sfilandolo lungo -Y) prima di aprire
#     C4_Mannaia, C4_ColtelloPane, C4_ColtelloDisosso, C4_Spelucchino, C4_Forchettone, C4_Acciaino
#                       i sei coltelli appesi, oggetti separati (si prendono): origine al centro di ciascuno.
#                       Il coltello da cuoco manca: al suo posto resta la sagoma rossa (posto n. 2).
import math
import bmesh
import comune as C

NOME = 'C4-armadio-coltelli'
W, H, D = 1.60, 1.00, 0.20
Z0 = 1.00                       # fondo dell'armadio
ZP = Z0 + H - 0.16              # quota del gancio dei coltelli (cima dei manici)

C.colori({
    'c4_sagoma':  ('#D9382E', 0.60, 0),
    'c4_pannello': ('#F3F1EA', 0.60, 0),
})

# sagome: (nome, x, [poligono del manico], [poligono della lama]); u in larghezza, v verso il basso dal gancio
COLTELLI = [
    ('mannaia', -0.63, [(-0.016, 0), (0.016, 0), (0.017, -0.12), (-0.017, -0.12)],
     [(-0.02, -0.12), (0.075, -0.12), (0.075, -0.3), (-0.02, -0.3)]),
    ('cuoco', -0.43, [(-0.015, 0), (0.015, 0), (0.017, -0.13), (-0.017, -0.13)],
     [(-0.018, -0.13), (0.03, -0.14), (0.036, -0.2), (0.034, -0.28), (0.024, -0.35), (0.0, -0.41), (-0.012, -0.36), (-0.016, -0.24)]),
    ('pane', -0.24, [(-0.014, 0), (0.014, 0), (0.015, -0.13), (-0.015, -0.13)],
     [(-0.015, -0.13), (0.017, -0.13), (0.018, -0.4), (0.008, -0.43), (-0.01, -0.43), (-0.015, -0.4)]),
    ('disosso', -0.06, [(-0.013, 0), (0.013, 0), (0.015, -0.12), (-0.015, -0.12)],
     [(-0.014, -0.12), (0.016, -0.12), (0.015, -0.2), (0.006, -0.27), (-0.004, -0.29), (-0.008, -0.22)]),
    ('spelucchino', 0.11, [(-0.012, 0), (0.012, 0), (0.013, -0.1), (-0.013, -0.1)],
     [(-0.012, -0.1), (0.016, -0.1), (0.014, -0.16), (0.0, -0.2), (-0.012, -0.16)]),
    ('forchettone', 0.29, [(-0.014, 0), (0.014, 0), (0.015, -0.13), (-0.015, -0.13)],
     [(-0.008, -0.13), (0.008, -0.13), (0.008, -0.22), (0.022, -0.25), (0.022, -0.36), (0.014, -0.39), (0.012, -0.27),
      (-0.012, -0.27), (-0.014, -0.39), (-0.022, -0.36), (-0.022, -0.25), (-0.008, -0.22)]),
    ('acciaino', 0.5, [(-0.015, 0), (0.015, 0), (0.016, -0.12), (0.03, -0.125), (0.03, -0.14), (-0.03, -0.14), (-0.03, -0.125), (-0.016, -0.12)],
     [(-0.009, -0.14), (0.009, -0.14), (0.008, -0.4), (0.0, -0.415), (-0.008, -0.4)]),
]
VUOTO = 'cuoco'
NOMI = {'mannaia': 'C4_Mannaia', 'cuoco': 'C4_ColtelloCuoco', 'pane': 'C4_ColtelloPane', 'disosso': 'C4_ColtelloDisosso',
        'spelucchino': 'C4_Spelucchino', 'forchettone': 'C4_Forchettone', 'acciaino': 'C4_Acciaino'}
MANICI = {'mannaia': 'legno_scuro', 'cuoco': 'plastica_nera', 'pane': 'plastica_blu', 'disosso': 'plastica_gialla',
          'spelucchino': 'plastica_rossa', 'forchettone': 'plastica_nera', 'acciaino': 'legno_scuro'}


def _area(p):
    n = len(p)
    return sum(p[i][0] * p[(i + 1) % n][1] - p[(i + 1) % n][0] * p[i][1] for i in range(n)) / 2


def _allarga(punti, d):
    """Sposta ogni lato del poligono di d verso fuori: la sagoma è un po' più grande del coltello."""
    p = punti if _area(punti) > 0 else punti[::-1]
    n = len(p)
    out = []
    for i in range(n):
        a, b, c = p[i - 1], p[i], p[(i + 1) % n]
        n1 = (b[1] - a[1], -(b[0] - a[0]))
        n2 = (c[1] - b[1], -(c[0] - b[0]))
        l1, l2 = math.hypot(*n1) or 1, math.hypot(*n2) or 1
        n1, n2 = (n1[0] / l1, n1[1] / l1), (n2[0] / l2, n2[1] / l2)
        m = (n1[0] + n2[0], n1[1] + n2[1])
        lm = math.hypot(*m) or 1
        m = (m[0] / lm, m[1] / lm)
        k = d / max(0.4, m[0] * n1[0] + m[1] * n1[1])
        out.append((b[0] + m[0] * k, b[1] + m[1] * k))
    return out


def _piatto(nome, punti, x, z, y0, y1, mat, smussa=0.0):
    """Poligono (u, v) estruso fra y0 e y1, nel piano verticale XZ: u → X, v → Z."""
    bm = bmesh.new()
    vs = [bm.verts.new((x + u, y0, z + v)) for u, v in punti]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    for e in r['geom']:
        if isinstance(e, bmesh.types.BMVert):
            e.co.y = y1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, 1)


def _rete(nome, x0, x1, z0, z1, y, passo, p, filo=0.006):
    """Rete elettrosaldata: fili verticali e orizzontali nel piano y."""
    nx = max(1, round((x1 - x0) / passo))
    nz = max(1, round((z1 - z0) / passo))
    for k in range(1, nx):
        x = x0 + (x1 - x0) * k / nx
        p.append(C.box_da(f'{nome}_v{k}', (x - filo / 2, y - filo / 2, z0), (x + filo / 2, y + filo / 2, z1), 'ferro_medio', smussa=0))
    for k in range(1, nz):
        z = z0 + (z1 - z0) * k / nz
        p.append(C.box_da(f'{nome}_o{k}', (x0, y + filo / 2, z - filo / 2), (x1, y + filo * 1.5, z + filo / 2), 'ferro_medio', smussa=0))


def _anta(nome, xa, xb, cerniera_x):
    """Anta a rete: telaio in tubolare, rete, cerniere; xa < xb."""
    q = []
    y0, y1 = -D - 0.026, -D - 0.004
    za, zb = Z0 + 0.02, Z0 + H - 0.115
    t = 0.032
    q.append(C.box_da(f'{nome}_sx', (xa, y0, za), (xa + t, y1, zb), 'ferro_scuro', smussa=0.006))
    q.append(C.box_da(f'{nome}_dx', (xb - t, y0, za), (xb, y1, zb), 'ferro_scuro', smussa=0.006))
    q.append(C.box_da(f'{nome}_basso', (xa + t, y0, za), (xb - t, y1, za + t), 'ferro_scuro', smussa=0.006))
    q.append(C.box_da(f'{nome}_alto', (xa + t, y0, zb - t), (xb - t, y1, zb), 'ferro_scuro', smussa=0.006))
    _rete(nome, xa + t, xb - t, za + t, zb - t, (y0 + y1) / 2, 0.08, q)
    for z in (za + 0.12, zb - 0.12):
        q.append(C.cil(f'{nome}_cerniera{z}', 0.011, 0.07, (cerniera_x, y0 + 0.004, z), 'ferro_medio', seg=8))
    return q


def costruisci(contorno=True):
    C.collezione('C4 Armadio dei coltelli')
    p = []
    a = W / 2
    # cassa d'acciaio: schiena, fianchi, cielo, fondo e la testata con la scritta
    p.append(C.box_da('schiena', (-a, -0.02, Z0), (a, 0, Z0 + H), 'grigio_armadio', smussa=0.008))
    for s in (-1, 1):
        p.append(C.box_da(f'fianco{s}', (s * a - (0.025 if s > 0 else 0), -D, Z0), (s * a + (0.025 if s < 0 else 0), 0, Z0 + H), 'grigio_armadio', smussa=0.008))
    p.append(C.box_da('fondo', (-a, -D, Z0), (a, 0, Z0 + 0.025), 'grigio_armadio', smussa=0.008))
    p.append(C.box_da('testata', (-a, -D - 0.005, Z0 + H - 0.11), (a, 0, Z0 + H), 'grigio_armadio', smussa=0.01))
    p.append(C.box_da('targa', (-0.3, -D - 0.012, Z0 + H - 0.095), (0.3, -D - 0.004, Z0 + H - 0.018), 'targhetta', smussa=0.006, seg=1))
    p.append(C.testo('scritta', 'COLTELLI', 0.06, 0.004, (0, -D - 0.014, Z0 + H - 0.056), (math.pi / 2, 0, 0), 'rosso_sicurezza', grassetto=0.0015))
    for s in (-1, 1):
        p.append(C.cil(f'tassello{s}', 0.018, 0.012, (s * (a - 0.1), -D - 0.008, Z0 + H - 0.056), 'ferro_medio', asse='Y', seg=8))
    # pannello bianco con le sagome rosse, i ganci e i coltelli
    yp = -0.035
    p.append(C.box_da('pannello', (-a + 0.03, yp, Z0 + 0.03), (a - 0.03, -0.02, Z0 + H - 0.11), 'c4_pannello', smussa=0.004, seg=1))
    for nome, x, manico, lama in COLTELLI:
        for k, poli in enumerate((manico, lama)):
            # le sagome sporgono 2,4 mm dal pannello (2 mm dopo la scala): con 2 mm sfarfallavano da lontano
            p.append(_piatto(f'sagoma_{nome}{k}', _allarga(poli, 0.009), x, ZP, yp, yp - 0.0024, 'c4_sagoma'))
        p.append(C.box_da(f'gancio_{nome}', (x - 0.03, yp - 0.026, ZP - 0.03), (x + 0.03, yp - 0.002, ZP - 0.012), 'ferro_medio', smussa=0.004, seg=1))
    # numeri dei posti
    for i, (nome, x, manico, lama) in enumerate(COLTELLI):
        p.append(C.testo(f'numero{i}', str(i + 1), 0.05, 0.002, (x, yp - 0.002, Z0 + 0.12), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0012))
    armadio = C.unisci('C4_ArmadioColtelli', p, (0, 0, 0))

    # coltelli: ognuno è un oggetto a parte, appeso al suo gancio, perché si possono prendere
    coltelli = {}
    for nome, x, manico, lama in COLTELLI:
        if nome == VUOTO:
            continue
        us = [u for u, v in manico + lama]
        vs = [v for u, v in manico + lama]
        centro = (x + (min(us) + max(us)) / 2, yp - 0.0125, ZP + (min(vs) + max(vs)) / 2)
        k = C.unisci(NOMI[nome], [_piatto(f'manico_{nome}', manico, x, ZP, yp - 0.006, yp - 0.02, MANICI[nome], smussa=0.003),
                                  _piatto(f'lama_{nome}', lama, x, ZP, yp - 0.009, yp - 0.015, 'inox', smussa=0.0015)], centro)
        C.figlio(k, armadio)
        coltelli[nome] = k

    gap = 0.004
    sx = C.unisci('C4_AntaSinistra', _anta('anta_s', -a + 0.006, -gap, -a + 0.006) + [
        C.box_da('occhiello_piastra', (-0.07, -D - 0.032, Z0 + 0.42), (-0.01, -D - 0.026, Z0 + 0.5), 'ferro_medio', smussa=0.003, seg=1),
        C.toro('occhiello', 0.018, 0.005, (-0.02, -D - 0.042, Z0 + 0.46), 'ferro_medio', rot=(0, math.pi / 2, 0), seg=12),
    ], (-a + 0.006, -D - 0.015, 0))
    dx_parti = _anta('anta_d', gap, a - 0.006, a - 0.006)
    dx_parti.append(C.box_da('fermo', (0.0, -D - 0.034, Z0 + 0.43), (0.09, -D - 0.026, Z0 + 0.49), 'ferro_medio', smussa=0.003, seg=1))
    dx = C.unisci('C4_AntaDestra', dx_parti, (a - 0.006, -D - 0.015, 0))

    # lucchetto: corpo d'ottone e arco d'acciaio infilato nell'occhiello
    yl, zl = -D - 0.042, Z0 + 0.46
    lp = [C.box_da('lucchetto_corpo', (-0.032, yl - 0.012, zl - 0.085), (0.032, yl + 0.012, zl - 0.03), 'ottone', smussa=0.008, seg=2),
          C.toro('lucchetto_arco', 0.021, 0.0055, (0, yl, zl - 0.03), 'acciaio_anello', rot=(math.pi / 2, 0, 0), seg=14),
          C.cil('lucchetto_toppa', 0.008, 0.004, (0, yl - 0.013, zl - 0.06), 'inchiostro', asse='Y', seg=8)]
    lucchetto = C.unisci('C4_Lucchetto', lp, (0, yl, zl - 0.01))
    C.figlio(sx, armadio)
    C.figlio(dx, armadio)
    C.figlio(lucchetto, dx)

    cont = []
    if contorno:
        cont = C.plastico(-1.25, -0.9, 1.25, 0.0, muri=('N',), alto=2.4, zoccolo=1.2)

    def posa(aperto):
        def f():
            sx.rotation_euler.z = math.radians(-105 if aperto else 0)
            dx.rotation_euler.z = math.radians(105 if aperto else 0)
            lucchetto.hide_render = aperto
        return f

    tutti = [armadio, sx, dx, lucchetto] + cont
    return {
        'nome': NOME, 'radici': [armadio], 'contorno': cont,
        'pezzi': {'anta_sinistra': sx, 'anta_destra': dx, 'lucchetto': lucchetto, **coltelli},
        'viste': [
            dict(nome='chiuso', azimut=24, quota=12, lente=50, posa=posa(False), inquadra=[armadio, sx, dx], margine=0.9, lato=(1200, 1000)),
            dict(nome='aperto', azimut=18, quota=10, lente=50, posa=posa(True), inquadra=[armadio, sx, dx], margine=0.9, lato=(1200, 1000)),
        ],
    }
