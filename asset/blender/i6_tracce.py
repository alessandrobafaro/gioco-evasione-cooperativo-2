# I6 · Tracce sul pavimento (via di fuga 1): la strada che il portiere ha fatto correndo dalla portineria al bagno
# dell'atrio, quando il lassativo ha fatto effetto. Con garbo da cartone: macchie marroni tonde e lucide, come pozzette di
# cioccolata, con qualche goccia intorno; niente di più. In pianta sono sei, da (47,7, 37,5) a (51,6, 41,7) del piano terra.
# Decalcomanie in rilievo: alte 3 mm, si posano sul pavimento.
#
# Oggetti per il gioco (tre radici, tutte esportate nell'origine; nessuna parte mobile): origine a terra (z = 0 è dove
# poggiano) al centro della macchia. Si alternano lungo il percorso, girate nel verso della corsa (+X).
#   I6_Macchia_1   macchia larga 26 × 19 cm con tre gocce
#   I6_Macchia_2   colatura allungata 32 × 11 cm, con le gocce che la seguono verso +X (il verso della corsa)
#   I6_Macchia_3   macchia piccola 15 × 13 cm con due gocce
import math
import random
import bmesh
import comune as C

NOME = 'I6-tracce'
HZ = 0.003

C.colori({
    'i6_macchia': ('#7B4A26', 0.30, 0),
    'i6_lucido':  ('#B07A47', 0.20, 0),
})


def _chiazza(nome, rx, ry, mat, z0, h, ondine, seme, cx=0.0, cy=0.0, n=28):
    """Chiazza piatta dal contorno mosso: ellisse rx × ry con `ondine` gobbe, spessa h, da z0 in su."""
    rnd = random.Random(seme)
    fasi = [rnd.uniform(0, 2 * math.pi) for _ in range(3)]
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        k = 1 + 0.12 * math.sin(ondine * a + fasi[0]) + 0.06 * math.sin((ondine + 2) * a + fasi[1])
        pts.append((cx + rx * k * math.cos(a), cy + ry * k * math.sin(a)))
    bm = bmesh.new()
    giu = [bm.verts.new((x, y, z0)) for x, y in pts]
    su = [bm.verts.new((x, y, z0 + h)) for x, y in pts]
    bm.faces.new(giu[::-1])
    bm.faces.new(su)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((giu[i], giu[j], su[j], su[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), min(h * 0.45, 0.0014), 1)


def _goccia(nome, x, y, r):
    return C.sfera(nome, r, (x, y, 0.0), 'i6_macchia', seg=10, scala=(1.0, 1.0, HZ / r * 0.9))


def _macchia(nome, rx, ry, ondine, seme, gocce, colatura=False):
    p = [_chiazza('chiazza', rx, ry, 'i6_macchia', 0.0, HZ, ondine, seme)]
    # il lucido sopra, spostato verso la luce
    p.append(_chiazza('lucido', rx * 0.32, ry * 0.26, 'i6_lucido', HZ - 0.0002, 0.0005, 3, seme + 1, cx=-rx * 0.3, cy=ry * 0.28, n=14))
    if colatura:
        p.append(_chiazza('coda', rx * 0.55, ry * 0.45, 'i6_macchia', 0.0, HZ, 2, seme + 2, cx=rx * 0.9))
    for k, (x, y, r) in enumerate(gocce):
        p.append(_goccia(f'goccia{k}', x, y, r))
    return C.unisci(nome, p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('I6 Tracce')
    radici = [
        _macchia('I6_Macchia_1', 0.105, 0.075, 5, 3, ((0.15, 0.06, 0.016), (0.16, -0.05, 0.011), (-0.13, -0.07, 0.009))),
        _macchia('I6_Macchia_2', 0.1, 0.045, 3, 8, ((0.24, 0.01, 0.014), (0.29, -0.025, 0.01), (0.33, 0.02, 0.008)), colatura=True),
        _macchia('I6_Macchia_3', 0.06, 0.05, 4, 12, ((0.09, 0.04, 0.012), (-0.08, -0.05, 0.009))),
    ]
    cont = []
    if contorno:
        cont = C.plastico(-0.9, -0.5, 0.9, 0.5, muri=(), alto=0.1)

    def posa():
        C.in_fila(radici, spazio=0.18)
        for o, a in zip(radici, (10, -15, 25)):
            o.rotation_euler.z = math.radians(a)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=12, quota=42, lente=50, posa=posa, inquadra=radici, margine=0.86, lato=(1200, 700))],
    }
