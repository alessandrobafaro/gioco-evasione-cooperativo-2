# D12 · Pannello a sagome degli attrezzi dell'officina, sul muro di fondo della gabbia (D3).
# Tavola verde scura di 3,34 × 0,96 m (misure vere) staccata dal muro con due listelli, cornice di legno chiaro, e per
# ogni attrezzo la sua sagoma gialla e il piolo a cui si appende. Gli attrezzi NON sono nel modello: sono oggetti del
# gioco (gioco/dati/oggetti.json), ognuno nel contenitore del suo posto («officina_pannello_<attrezzo>»), disegnato con
# il suo modello (L3, L24, L25) nel punto e con la rotazione che questo file calcola. Quando un attrezzo manca resta la
# sagoma vuota col piolo. Il piede di porco ha la sua sagoma in D11, che ha la stessa origine.
#
# Le sagome si ricavano dai modelli veri degli attrezzi appesi: la loro ombra sul pannello (i triangoli proiettati),
# allargata di SCARTO, senza buchi, divisa in rettangoli (una griglia da 2 mm).
#
# Oggetti per il gioco:
#   D12_Pannello  origine sul muro (piano y = 0) al centro della tavola, a terra (z = 0); sporge verso -Y di 5,6 cm.
#                 Fisso. Va messo con scala uniforme (K, K, K), non specchiato, contro il muro sud della gabbia
#                 (arredi genera.js: x = X0_PIANTA). La faccia della tavola è a y = YP.
# I posti degli attrezzi (riferimento del modello in Godot: x = x, y = z, z = -y; gradi, ordine YXZ di
# Basis.from_euler) li stampa `python asset/blender/genera.py D12` e vanno nei contenitori di oggetti.json.
import math
import json
import numpy as np
from mathutils import Matrix, Vector
import comune as C
import l3_attrezzi as L3
import l24_oggetti_lavoro as L24
import l25_attrezzi_officina as L25

NOME = 'D12-pannello-attrezzi'
K = 0.8446                     # Mondo.SCALA_ALTEZZE: il pannello va in gioco a scala uniforme K
X0_PIANTA = 24.21              # x di pianta dell'origine (muro sud della gabbia, x 22,80–25,62 in pianta)
LX, Z0, Z1 = 1.67, 1.15, 2.05  # mezza larghezza e quote della tavola
YB0, YB1 = -0.006, -0.030      # listelli dietro la tavola (6 mm dal muro)
YP = -0.048                    # faccia della tavola (spessa 18 mm)
YS = YP - 0.003                # faccia delle sagome: 3 mm davanti alla tavola (2,5 mm in gioco)
YA = YP - 0.012                # retro degli attrezzi appesi
Z_CIMA = 1.95                  # dove arriva la cima degli attrezzi appesi
SCARTO = 0.010                 # la sagoma è più grande dell'attrezzo
GRIGLIA = 0.002
PASSO = 0.19 / K               # fra un posto e l'altro: 19 cm in gioco
X_PRIMO = (X0_PIANTA - 22.92) / K
X_LEVA = (X0_PIANTA - 25.42) / K   # la leva di D11

C.colori({
    'd12_pannello': ('#3F5E55', 0.70, 0),
    'd12_sagoma':   ('#F2C230', 0.60, 0),
})

# dalla posa di riferimento degli oggetti da raccogliere (adagiati, la punta verso +X, la faccia di sopra +Z) al
# pannello: la punta in basso (X → -Z), la faccia di sopra verso chi guarda (Z → -Y), Y → +X
GIU = Matrix(((0, 1, 0), (0, 0, -1), (-1, 0, 0)))
# gli attrezzi da impugnare di L24 (il manico lungo +Z, la testa in alto) stanno già dritti
DRITTO = Matrix.Identity(3)

# posti da ovest a est in pianta (da destra a sinistra per chi guarda il pannello): tipo dell'oggetto, costruttore,
# rotazione, piolo (dx, dz dalla cima, in metri veri)
POSTI = [
    ('sega', lambda: L25._sega()[0], GIU, (0.0, -0.06)),
    ('seghetto', lambda: L3._seghetto()[0], GIU, (0.0, -0.07)),
    ('squadra', lambda: L25._squadra()[0], GIU, (-0.03, -0.012)),
    ('martello', lambda: L24.martello(), DRITTO, (0.0, -0.06)),
    ('trapano_a_mano', lambda: L25._trapano_a_mano()[0], GIU, (0.0, -0.05)),
    ('chiave_inglese', lambda: L25._chiave_inglese()[0], GIU, (0.0, -0.02)),
    ('pinze', lambda: L25._pinze()[0], GIU, (0.0, -0.025)),
    ('cacciavite_1', lambda: L3._cacciavite()[0], GIU, (0.0, -0.03)),
    ('cacciavite_2', lambda: L3._cacciavite()[0], GIU, (0.0, -0.03)),
    ('scalpello', lambda: L25._scalpello()[0], GIU, (0.0, -0.03)),
    ('lima', lambda: L3._lima()[0], GIU, (0.0, -0.03)),
    ('metro', lambda: L25._metro()[0], GIU, (0.0, -0.02)),
]


def _ombra(ob):
    """Le celle della griglia (x, z) coperte dall'ombra di `ob` sul pannello, allargata di SCARTO e senza buchi.
    Restituisce (maschera[z, x], x0, z0) con l'angolo della cella (0, 0)."""
    import bpy
    bpy.context.view_layer.update()
    me = ob.data
    me.calc_loop_triangles()
    mw = ob.matrix_world
    v = np.array([(mw @ q.co).to_tuple() for q in me.vertices])
    tri = np.array([t.vertices[:] for t in me.loop_triangles])
    m = int(math.ceil(SCARTO / GRIGLIA)) + 2
    x0, z0 = v[:, 0].min() - m * GRIGLIA, v[:, 2].min() - m * GRIGLIA
    nx = int(math.ceil((v[:, 0].max() - x0) / GRIGLIA)) + m
    nz = int(math.ceil((v[:, 2].max() - z0) / GRIGLIA)) + m
    mask = np.zeros((nz, nx), dtype=bool)
    px = (v[:, 0] - x0) / GRIGLIA
    pz = (v[:, 2] - z0) / GRIGLIA
    for a, b, c in tri:
        xa, xb, xc = px[a], px[b], px[c]
        za, zb, zc = pz[a], pz[b], pz[c]
        den = (zb - zc) * (xa - xc) + (xc - xb) * (za - zc)
        if abs(den) < 1e-9:
            continue
        i0, i1 = int(math.floor(min(xa, xb, xc))), int(math.ceil(max(xa, xb, xc)))
        j0, j1 = int(math.floor(min(za, zb, zc))), int(math.ceil(max(za, zb, zc)))
        gx, gz = np.meshgrid(np.arange(i0, i1 + 1) + 0.5, np.arange(j0, j1 + 1) + 0.5)
        l1 = ((zb - zc) * (gx - xc) + (xc - xb) * (gz - zc)) / den
        l2 = ((zc - za) * (gx - xc) + (xa - xc) * (gz - zc)) / den
        dentro = (l1 >= -0.02) & (l2 >= -0.02) & (1 - l1 - l2 >= -0.02)
        mask[j0:j1 + 1, i0:i1 + 1] |= dentro
    # allarga: un disco di raggio SCARTO
    r = SCARTO / GRIGLIA
    k = int(math.ceil(r))
    pieno = mask.copy()
    for dj in range(-k, k + 1):
        for di in range(-k, k + 1):
            if di * di + dj * dj <= r * r:
                pieno |= np.roll(np.roll(mask, dj, axis=0), di, axis=1)
    # riempie i buchi: fuori è quello che si raggiunge dal bordo senza attraversare la sagoma
    fuori = np.zeros_like(pieno)
    fuori[0, :] = fuori[-1, :] = True
    fuori[:, 0] = fuori[:, -1] = True
    fuori &= ~pieno
    while True:
        n = fuori.copy()
        n[1:, :] |= fuori[:-1, :]
        n[:-1, :] |= fuori[1:, :]
        n[:, 1:] |= fuori[:, :-1]
        n[:, :-1] |= fuori[:, 1:]
        n &= ~pieno
        if (n == fuori).all():
            break
        fuori = n
    return ~fuori, x0, z0


def _rettangoli(mask):
    """La maschera divisa in rettangoli (i0, i1, j0, j1), fondendo le righe uguali una sopra l'altra."""
    aperti = {}
    out = []
    for j in range(mask.shape[0] + 1):
        corse = set()
        if j < mask.shape[0]:
            riga = np.concatenate(([False], mask[j], [False]))
            d = np.diff(riga.astype(np.int8))
            corse = set(zip(np.where(d == 1)[0].tolist(), np.where(d == -1)[0].tolist()))
        for c in list(aperti):
            if c not in corse:
                out.append((c[0], c[1], aperti.pop(c), j))
        for c in corse:
            if c not in aperti:
                aperti[c] = j
    return out


def _sagoma(nome, mask, x0, z0):
    """Le facce gialle della sagoma, nel piano YS (verso -Y): un quadrilatero per rettangolo, un po' sovrapposti."""
    import bmesh
    bm = bmesh.new()
    e = 0.0002
    for i0, i1, j0, j1 in _rettangoli(mask):
        xa, xb = x0 + i0 * GRIGLIA - e, x0 + i1 * GRIGLIA + e
        za, zb = z0 + j0 * GRIGLIA - e, z0 + j1 * GRIGLIA + e
        vs = [bm.verts.new((xa, YS, za)), bm.verts.new((xb, YS, za)), bm.verts.new((xb, YS, zb)), bm.verts.new((xa, YS, zb))]
        bm.faces.new(vs)
    # le facce nuove non hanno ancora la normale: senza questo il controllo sotto non girava niente e le sagome
    # guardavano il muro (in gioco, con le facce posteriori scartate, non si vedevano)
    bm.normal_update()
    for f in bm.faces:
        if f.normal.y > 0:
            f.normal_flip()
    return C._oggetto(nome, bm, 'd12_sagoma', (0, 0, 0), (0, 0, 0), 0, 1)


def _appendi(ob, rot, x):
    """Mette l'attrezzo appeso: ruotato, con la cima a Z_CIMA, centrato su x, il retro a YA. Restituisce la matrice."""
    import bpy
    ob.matrix_world = rot.to_4x4()
    bpy.context.view_layer.update()
    pts = C._punti([ob])
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    sposta = Vector((x - (lo.x + hi.x) / 2, YA - hi.y, Z_CIMA - hi.z))
    ob.matrix_world = Matrix.Translation(sposta) @ rot.to_4x4()
    bpy.context.view_layer.update()
    return ob.matrix_world.copy(), lo + sposta, hi + sposta


def _godot(mw):
    """Matrice di Blender (riferimento del pannello) → posto di Godot [x, y, z, rx, ry, rz] (gradi, ordine YXZ)."""
    P = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))
    r = P @ mw.to_3x3() @ P.inverted()
    t = P @ mw.to_translation()
    e = r.to_euler('ZXY')
    return [round(t.x, 4), round(t.y, 4), round(t.z, 4)] + [round(math.degrees(a), 2) + 0.0 for a in (e.x, e.y, e.z)]


def costruisci(contorno=True):
    import bpy
    C.collezione('D12 Pannello degli attrezzi')
    p = []
    # listelli dietro, tavola, cornice
    for z in (Z0 + 0.1, Z1 - 0.1):
        p.append(C.box_da(f'listello{z}', (-LX + 0.1, YB1, z - 0.035), (LX - 0.1, YB0, z + 0.035), 'legno_chiaro', smussa=0.004, seg=1))
    # la tavola entra 2 mm nei listelli: con il retro sul loro davanti, i due legni si contendevano i pixel
    p.append(C.box_da('tavola', (-LX, YB1 + 0.002, Z0), (LX, YP, Z1), 'd12_pannello', smussa=0.004, seg=1))
    # la cornice: davanti 4 mm oltre la faccia della tavola, dietro 6 mm prima del suo retro (a 2 mm il retro verde e
    # quello della cornice stavano quasi sullo stesso piano)
    c0, c1 = YB1 + 0.008, YP - 0.004
    for nome, q0, q1 in (('cornice_su', (-LX - 0.012, c0, Z1 - 0.018), (LX + 0.012, c1, Z1 + 0.012)),
                         ('cornice_giu', (-LX - 0.012, c0, Z0 - 0.012), (LX + 0.012, c1, Z0 + 0.018)),
                         ('cornice_sx', (-LX - 0.012, c0, Z0 + 0.016), (-LX + 0.018, c1, Z1 - 0.016)),
                         ('cornice_dx', (LX - 0.018, c0, Z0 + 0.016), (LX + 0.012, c1, Z1 - 0.016))):
        p.append(C.box_da(nome, q0, q1, 'legno_chiaro', smussa=0.004, seg=1))

    posti, appesi = [], []
    for k, (tipo, fai, rot, (pdx, pdz)) in enumerate(POSTI):
        x = X_PRIMO - k * PASSO
        ob = fai()
        ob.name = f'appeso_{tipo}'
        mw, lo, hi = _appendi(ob, rot, x)
        mask, mx, mz = _ombra(ob)
        p.append(_sagoma(f'sagoma_{tipo}', mask, mx, mz))
        # il piolo, dalla tavola fino a 6 mm davanti all'attrezzo
        xp, zp = x + pdx, Z_CIMA + pdz
        yf = lo.y - 0.006
        p.append(C.cil(f'piolo_{tipo}', 0.0045, YP + 0.004 - yf, (xp, (YP + 0.004 + yf) / 2, zp), 'ferro_medio', asse='Y', seg=8))
        p.append(C.cil(f'piolo_testa_{tipo}', 0.007, 0.004, (xp, yf - 0.002, zp), 'ferro_medio', asse='Y', seg=8))
        centro = (lo + hi) / 2
        punto = [round(centro.x, 3), round(centro.z, 3), round(-lo.y + 0.03, 3)]
        posti.append({'tipo': tipo, 'posto': _godot(mw), 'punto': punto, 'x_pianta': round(X0_PIANTA - K * x, 3)})
        appesi.append(ob)
    pannello = C.unisci('D12_Pannello', p, (0, 0, 0))
    # gli attrezzi appesi vanno solo nell'anteprima
    ant = C.collezione('Anteprima (non si esporta)')
    for ob in appesi:
        for c in list(ob.users_collection):
            c.objects.unlink(ob)
        ant.objects.link(ob)
    print('D12 posti (oggetti.json):')
    for v in posti:
        print('  ' + json.dumps(v))
    print('D12 leva (D11): x =', round(X_LEVA, 4))

    cont = []
    if contorno:
        cont = C.parete(-LX - 0.4, LX + 0.4, 0.0, 2.6, y=0.0, verso=-1) + appesi
        import d11_sagoma_piede_di_porco as D11
        d11 = D11.costruisci(contorno=False)
        for o in [r for r in d11['radici']] + [c for r in d11['radici'] for c in r.children_recursive]:
            for c in list(o.users_collection):
                c.objects.unlink(o)
            ant.objects.link(o)
            cont.append(o)
        C.collezione('D12 Pannello degli attrezzi')

    def posa(senza=None):
        def f():
            for ob in appesi:
                ob.hide_render = ob.name == f'appeso_{senza}'
        return f

    return {
        'nome': NOME, 'radici': [pannello], 'contorno': cont,
        'viste': [dict(nome='', azimut=10, quota=6, lente=40, posa=posa(), inquadra=[pannello], margine=0.95, lato=(1600, 700)),
                  dict(nome='senza-martello', azimut=0, quota=4, lente=60, posa=posa('martello'), inquadra=[pannello], margine=0.95, lato=(1600, 600))],
    }
