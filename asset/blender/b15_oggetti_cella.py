# B15 · Oggetti di cella: nelle carceri italiane in cella si cucina con il fornelletto da campeggio e c'è il televisore.
#   Fornelletto a bomboletta: la bomboletta blu a cupola (Ø 9,6 cm) infilata sotto il corpo basso di alluminio, piede
#   nero, bruciatore, griglia a raggiera a sei bracci con l'anello, manopola davanti; sopra un pentolino (Ø 14 cm)
#   con il sugo e il manico nero. Bomboletta di ricambio uguale a quella montata (blu, fascia bianca senza scritte).
#   Moka piccola: è quella di F6 rimpicciolita (alta 17 cm). Televisore da 24" (0,56 × 0,34 m) su una staffa a muro
#   con il braccio e lo snodo, inclinato di 8° in giù; sullo schermo un paesaggio a colori pieni (cielo, sole, nuvola,
#   colline) fatto con materiali a luce propria. Telecomando nero con i tasti colorati.
#
# Oggetti per il gioco (origine al centro della base, sul piano XY, salvo la TV):
#   B15_Fornelletto  origine al centro del piede; davanti (la manopola) verso -Y
#   B15_Pentolino    figlio del fornelletto, appoggiato sulla griglia: origine al centro del fondo; si toglie
#   B15_Bomboletta   da raccogliere
#   B15_Moka         da raccogliere (la moka di F6 al 75 %)
#   B15_TV           origine sul muro (y = 0) al centro della piastra della staffa; sporge verso -Y. Nella cella va in
#                    alto, con la piastra a circa 1,85 m da terra
#   B15_Telecomando  da raccogliere, lungo X (il trasmettitore verso +X)
import math
import bpy, bmesh
from mathutils import Vector, Matrix
import comune as C

NOME = 'B15-oggetti-cella'

C.colori({
    'b15_blu_gas':   ('#2D62B6', 0.40, 0),
    'b15_fiamma':    ('#6FB8FF', 0.30, 3),
    'b15_cielo':     ('#71C6F2', 0.30, 1.1),
    'b15_sole':      ('#FFD84A', 0.30, 1.4),
    'b15_nuvola':    ('#FFFFFF', 0.30, 1.1),
    'b15_collina':   ('#3E9A57', 0.30, 1.1),
    'b15_prato':     ('#86CF5C', 0.30, 1.1),
    'b15_tetto':     ('#E0583C', 0.30, 1.1),
})

ZP = 0.164           # quota del fondo del pentolino sulla griglia


def _lastra(nome, punti, y, mat, sp=0.001):
    """Sagoma piatta nel piano XZ (punti in senso antiorario guardando da -Y), spessa sp, con la faccia a y."""
    bm = bmesh.new()
    a = [bm.verts.new((x, y, z)) for x, z in punti]
    b = [bm.verts.new((x, y + sp, z)) for x, z in punti]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(punti)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], b[i], b[j], a[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _disco(cx, cz, r, n=16, z0=None):
    return [(cx + r * math.cos(2 * math.pi * i / n), cz + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


def _asta(nome, a, b, r, mat, seg=8):
    a, b = Vector(a), Vector(b)
    d = b - a
    ob = C.cil(nome, r, d.length, tuple((a + b) / 2), mat, seg=seg)
    ob.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    return ob


def _cartuccia(p, z0, suff=''):
    """Bomboletta blu a cupola con il collo per la valvola, appoggiata a z0."""
    p.append(C.tornio('cartuccia' + suff, [(0.0, z0), (0.044, z0), (0.048, z0 + 0.006), (0.048, z0 + 0.07), (0.043, z0 + 0.086),
                                           (0.03, z0 + 0.097), (0.012, z0 + 0.102), (0.0, z0 + 0.103)], (0, 0, 0), 'b15_blu_gas', seg=16))


def _fornelletto():
    p = []
    # piede nero e bomboletta
    p.append(C.cil('piede', 0.08, 0.014, (0, 0, 0.007), 'plastica_nera', smussa=0.005, seg=16))
    _cartuccia(p, 0.012)
    # corpo basso di alluminio che stringe la bomboletta, con la manopola davanti
    p.append(C.cil('corpo', 0.058, 0.032, (0, 0, 0.112), 'alluminio', smussa=0.007, seg=16))
    p.append(C.cil('perno_manopola', 0.007, 0.03, (0, -0.07, 0.11), 'ferro_medio', asse='Y', seg=8))
    p.append(C.cil('manopola', 0.018, 0.02, (0, -0.088, 0.11), 'plastica_nera', asse='Y', smussa=0.004, seg=12))
    p.append(C.box('aletta', (0.03, 0.016, 0.008), (0, -0.092, 0.11), 'plastica_nera', smussa=0.003, seg=1))
    # bruciatore
    p.append(C.tornio('bruciatore', [(0.016, 0.127), (0.024, 0.132), (0.03, 0.146), (0.027, 0.152), (0.0, 0.153)], (0, 0, 0), 'ferro_scuro', seg=12))
    # griglia a raggiera: sei bracci, l'anello e tre gambe sul corpo
    for k in range(6):
        a = math.radians(30 + 60 * k)
        c, s = math.cos(a), math.sin(a)
        p.append(C.box(f'braccio{k}', (0.06, 0.008, 0.008), (0.062 * c, 0.062 * s, 0.16), 'ferro_scuro', smussa=0, rot=(0, 0, a)))
        p.append(C.box(f'dente{k}', (0.012, 0.009, 0.01), (0.04 * c, 0.04 * s, 0.165), 'ferro_scuro', smussa=0, rot=(0, 0, a)))
        if k % 2 == 0:
            p.append(_asta(f'gamba{k}', (0.05 * c, 0.05 * s, 0.118), (0.088 * c, 0.088 * s, 0.158), 0.0045, 'ferro_scuro'))
    p.append(C._oggetto('anello', C._toro(0.092, 0.005, 24, 6), 'ferro_scuro', (0, 0, 0.16), (0, 0, 0), 0, 1))
    forn = C.unisci('B15_Fornelletto', p, (0, 0, 0))

    # pentolino d'alluminio con il sugo e il manico nero (verso +X)
    q = []
    z = ZP
    q.append(C.tornio('pentola', [(0.0, z), (0.062, z), (0.07, z + 0.008), (0.07, z + 0.07), (0.074, z + 0.075), (0.066, z + 0.075),
                                  (0.064, z + 0.068), (0.064, z + 0.01), (0.0, z + 0.008)], (0, 0, 0), 'alluminio', seg=20))
    q.append(C.cil('sugo', 0.064, 0.006, (0, 0, z + 0.048), 'sugo', seg=20))
    q.append(C.box('attacco', (0.03, 0.026, 0.026), (0.078, 0, z + 0.058), 'alluminio', smussa=0.005, seg=1))
    q.append(C.box('manico', (0.13, 0.024, 0.014), (0.15, 0, z + 0.072), 'plastica_nera', smussa=0.006, seg=2, rot=(0, math.radians(-12), 0)))
    q.append(C.cil('foro_manico', 0.007, 0.016, (0.198, 0, z + 0.082), 'ferro_scuro', seg=8))
    pent = C.unisci('B15_Pentolino', q, (0, 0, ZP))
    C.figlio(pent, forn)
    return forn, pent


def _bomboletta():
    p = []
    _cartuccia(p, 0.0)
    # fascia bianca senza scritte e la valvola in cima
    p.append(C.cil('fascia', 0.0485, 0.032, (0, 0, 0.04), 'plastica_bianca', seg=16))
    p.append(C.cil('striscia', 0.049, 0.006, (0, 0, 0.04), 'b15_blu_gas', seg=16))
    p.append(C.cil('valvola', 0.009, 0.012, (0, 0, 0.106), 'alluminio', smussa=0.003, seg=10))
    return C.unisci('B15_Bomboletta', p, (0, 0, 0))


def _moka():
    """La moka di F6, rimpicciolita al 75 % e con l'origine al centro della base."""
    import f6_ristoro_agenti as F6
    m = F6._moka()
    m.name = m.data.name = 'B15_Moka'
    m.data.transform(Matrix.Scale(0.75, 4) @ Matrix.Translation((-0.004, 0, 0.111)))
    m.data.update()
    m.location = (0, 0, 0)
    return m


def _tv():
    p = []
    # staffa: piastra a muro con le viti, braccio, snodo di inclinazione
    p.append(C.box_da('piastra', (-0.05, -0.012, -0.08), (0.05, 0, 0.08), 'ferro_scuro', smussa=0.005, seg=2))
    for x in (-0.03, 0.03):
        for z in (-0.055, 0.055):
            p.append(C.cil(f'vite{x}{z}', 0.007, 0.006, (x, -0.014, z), 'ferro_medio', asse='Y', seg=8))
    p.append(C.box_da('braccio', (-0.018, -0.15, -0.014), (0.018, -0.01, 0.014), 'ferro_scuro', smussa=0.006, seg=2))
    p.append(C.cil('snodo', 0.017, 0.07, (0, -0.15, 0), 'ferro_medio', asse='X', smussa=0.004, seg=12))
    # televisore, costruito dritto e poi inclinato attorno allo snodo
    t = []
    yb = -0.165                                   # retro della piastra VESA
    t.append(C.box_da('vesa', (-0.06, yb - 0.008, -0.06), (0.06, yb, 0.06), 'ferro_scuro', smussa=0.003, seg=1))
    t.append(C.box_da('gobba', (-0.17, yb - 0.04, -0.11), (0.17, yb - 0.008, 0.1), 'plastica_nera', smussa=0.02, seg=2))
    ys = yb - 0.07                                # faccia dello schermo
    t.append(C.box_da('cornice', (-0.28, ys, -0.17), (0.28, yb - 0.035, 0.17), 'plastica_nera', smussa=0.008, seg=2))
    # Schermo e paesaggio a strati, ogni strato SP davanti a quello sotto: due facce verso chi guarda a meno di un paio
    # di millimetri si contendono i pixel (z-fighting) già a 10-20 m, e la TV si vede fino a 24 m (Arredi.DISTANZE).
    # Cielo, collina e prato sono un mosaico sullo stesso piano (ognuno solo dove si vede); sole, nuvole e casa uno
    # strato più avanti.
    SP = 0.003
    t.append(C.box_da('schermo', (-0.262, ys - SP, -0.148), (0.262, ys + 0.002, 0.155), 'schermo', smussa=0))
    t.append(C.cil('led', 0.004, 0.004, (0.24, ys - 0.001, -0.16), 'led_verde', asse='Y', seg=8))
    # il paesaggio sullo schermo
    x0, x1, z0, z1 = -0.255, 0.255, -0.141, 0.148
    y = ys - 2 * SP
    colle = [(x0, 0.01), (-0.2, 0.02), (-0.1, -0.03), (0.0, -0.04), (0.09, 0.0), (0.18, 0.01), (x1, -0.02)]   # da ovest a est
    prato = [(x0, -0.08), (-0.12, -0.1), (0.0, -0.075), (0.12, -0.06), (x1, -0.09)]
    t.append(_lastra('cielo', colle + [(x1, z1), (x0, z1)], y, 'b15_cielo', sp=SP))
    t.append(_lastra('collina', prato + colle[::-1], y, 'b15_collina', sp=SP))
    t.append(_lastra('prato', [(x0, z0), (x1, z0)] + prato[::-1], y, 'b15_prato', sp=SP))
    y -= SP
    t.append(_lastra('sole', _disco(0.15, 0.075, 0.04), y, 'b15_sole', sp=SP))
    for k, (cx, cz, r) in enumerate(((-0.13, 0.09, 0.028), (-0.095, 0.1, 0.034), (-0.06, 0.088, 0.024))):
        t.append(_lastra(f'nuvola{k}', _disco(cx, cz, r, 12), y, 'b15_nuvola', sp=SP))
    t.append(_lastra('casa', [(-0.07, -0.085), (-0.02, -0.085), (-0.02, -0.045), (-0.07, -0.045)], y, 'plastica_bianca', sp=SP))
    t.append(_lastra('tetto', [(-0.078, -0.045), (-0.012, -0.045), (-0.045, -0.02)], y, 'b15_tetto', sp=SP))
    bpy.context.view_layer.update()
    m = Matrix.Translation((0, -0.15, 0)) @ Matrix.Rotation(math.radians(8), 4, 'X') @ Matrix.Translation((0, 0.15, 0))
    for o in t:
        o.matrix_world = m @ o.matrix_world
    bpy.context.view_layer.update()
    return C.unisci('B15_TV', p + t, (0, 0, 0))


def _telecomando():
    p = []
    L, W, H = 0.17, 0.048, 0.018
    p.append(C.box('corpo', (L, W, H), (0, 0, H / 2), 'plastica_nera', smussa=0.008, seg=2))
    zt = H
    p.append(C.cil('accensione', 0.0065, 0.006, (L / 2 - 0.02, 0.011, zt), 'plastica_rossa', seg=10))
    p.append(C.cil('croce', 0.014, 0.004, (0.02, 0, zt), 'plastica_grigia', seg=12))
    p.append(C.cil('ok', 0.006, 0.006, (0.02, 0, zt + 0.001), 'ferro_medio', seg=8))
    for s in (-1, 1):
        p.append(C.box(f'bilanciere{s}', (0.04, 0.009, 0.005), (0.02, s * 0.017, zt), 'plastica_grigia', smussa=0))
    for i in range(4):
        for j in range(3):
            p.append(C.box(f'tasto{i}{j}', (0.009, 0.009, 0.004), (-0.022 - 0.014 * i, (j - 1) * 0.013, zt), 'plastica_grigia', smussa=0))
    for k, m in enumerate(('plastica_rossa', 'plastica_verde', 'plastica_gialla', 'plastica_blu')):
        p.append(C.box(f'colore{k}', (0.006, 0.008, 0.004), (L / 2 - 0.036, (k - 1.5) * 0.01, zt), m, smussa=0))
    p.append(C.box('trasmettitore', (0.004, 0.026, 0.008), (L / 2 + 0.001, 0, H / 2), 'lente', smussa=0))
    return C.unisci('B15_Telecomando', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('B15 Oggetti di cella')
    forn, pent = _fornelletto()
    bomb = _bomboletta()
    moka = _moka()
    tv = _tv()
    tele = _telecomando()
    radici = [forn, bomb, moka, tv, tele]

    cont = []
    fiamma = None
    if contorno:
        import b3_tavolo_cella as B3
        cont += C.plastico(-0.85, -0.85, 1.0, B3.P / 2, muri=('N', 'W'), alto=2.1)
        C.collezione('Anteprima (non si esporta)')
        tavolo = B3._tavolo()
        sgabello = B3._sgabello()
        sgabello.location = (0.05, -0.57, 0)
        cont += [tavolo, sgabello]
        C.collezione('Anteprima (non si esporta)')
        # la fiamma accesa sotto il pentolino
        fiamma = C._oggetto('fiamma', C._toro(0.03, 0.007, 16, 6), 'b15_fiamma', (0, 0, 0.157), (0, 0, 0), 0, 1)
        fiamma.scale = (1, 1, 1.6)
        cont.append(fiamma)

    def posa():
        zt = 0.75
        C.figlio(fiamma, forn)         # solo nell'anteprima, dopo l'esportazione
        forn.location = (0.02, 0.03, zt)
        forn.rotation_euler.z = math.radians(-20)
        moka.location = (0.33, 0.08, zt)
        moka.rotation_euler.z = math.radians(200)
        bomb.location = (0.52, -0.06, zt)
        tele.location = (-0.3, -0.12, zt)
        tele.rotation_euler.z = math.radians(28)
        tv.location = (-0.42, 0.25, 1.68)

    tutto = radici + [pent] + cont
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont, 'pezzi': {'pentolino': pent},
        'viste': [dict(nome='', azimut=28, quota=18, lente=50, posa=posa, inquadra=tutto, margine=0.96, lato=(1200, 1100)),
                  dict(nome='tavolo', azimut=22, quota=24, lente=50, posa=posa, inquadra=[forn, pent, bomb, moka, tele], margine=0.9, lato=(1200, 900))],
    }
