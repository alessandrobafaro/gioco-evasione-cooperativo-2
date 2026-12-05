# A24 · Muro di cinta, parapetto del tetto basso e rete anti-lancio sopra il cortile.
# Sul tetto basso dell'Ala B (+3,50) il muro di cinta sale altri 3,50 m, fino a +7,00, su due lati, e in cima porta
# i bracci a Y con tre fili spinati per parte e il rotolo di filo a spirale nel mezzo. Sul lato del cortile c'è solo
# il parapetto (alto 1,10); sopra il cortile, a +7,00, la rete a maglie diagonali tesa su funi d'acciaio, tenuta sul
# lato del tetto basso da pali piantati sul parapetto.
#
# Oggetti per il gioco (quattro radici, tutte esportate nell'origine; niente parti mobili):
#   A24_MuroCinta  modulo lungo 4,00 m sull'asse X, spesso 0,50, alto 3,50 (+ filo spinato fino a 4,35 circa).
#                  Origine a terra (sul tetto basso) al centro; la faccia verso il tetto è a y = -0,25 (verso -Y).
#                  Bracci a x = ±1,00: messi in fila ogni 4,00 m tornano a passo 2,00.
#   A24_Parapetto  modulo lungo 4,00 m sull'asse X, spesso 0,25, alto 1,10. Origine a terra al centro; il tetto è
#                  verso -Y, il cortile (3,50 m più in basso) verso +Y; doccione di scarico verso +Y.
#   A24_PaloRete   palo alto 2,40 da piantare sulla copertina del parapetto (origine alla base): la testa è a +7,00
#                  quando la base è sul parapetto (+3,50 +1,10). Ogni 2,00 m, sotto i giunti dei pannelli.
#   A24_Rete       pannello di rete 2,00 × 2,00 orizzontale, origine al centro sul piano delle funi (z = 0).
#                  Funi sui quattro lati, morsetti agli angoli: i pannelli si accostano bordo a bordo.
import math
from mathutils import Vector
import bmesh
import comune as C

NOME = 'A24-muro-cinta'
LM = 4.00                   # modulo di muro e parapetto
SM, HM = 0.50, 3.50         # spessore e altezza del muro di cinta
SPP, HP = 0.25, 1.10        # spessore e altezza del parapetto
LR = 2.00                   # pannello di rete
HPALO = 2.40


def filo(bm, p0, p1, r, lati=4):
    """Filo dritto a sezione poligonale, senza tappi (pochi triangoli), dentro un bmesh già aperto."""
    p0, p1 = Vector(p0), Vector(p1)
    d = (p1 - p0).normalized()
    a = d.orthogonal().normalized()
    b = d.cross(a)
    giri = []
    for p in (p0, p1):
        giri.append([bm.verts.new(p + (a * math.cos(2 * math.pi * k / lati) + b * math.sin(2 * math.pi * k / lati)) * r) for k in range(lati)])
    for k in range(lati):
        j = (k + 1) % lati
        bm.faces.new((giri[0][k], giri[0][j], giri[1][j], giri[1][k]))


def polilinea(bm, punti, r, lati=4):
    """Filo che segue una spezzata (la spirale del filo spinato), a sezione poligonale."""
    pts = [Vector(p) for p in punti]
    giri = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        a = d.cross(Vector((1, 0, 0)))
        if a.length < 1e-4:
            a = d.orthogonal()
        a.normalize()
        b = d.cross(a)
        giri.append([bm.verts.new(p + (a * math.cos(2 * math.pi * k / lati) + b * math.sin(2 * math.pi * k / lati)) * r) for k in range(lati)])
    for g0, g1 in zip(giri, giri[1:]):
        for k in range(lati):
            j = (k + 1) % lati
            bm.faces.new((g0[k], g0[j], g1[j], g1[k]))


def fili(nome, segmenti, mat, r=0.006):
    """Un oggetto fatto di tanti fili: segmenti = [(p0, p1), ...] o [[punti...]] per le spezzate."""
    bm = bmesh.new()
    for s in segmenti:
        if len(s) == 2:
            filo(bm, s[0], s[1], r)
        else:
            polilinea(bm, s, r)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _muro():
    p = []
    a, t = LM / 2, SM / 2
    p.append(C.box_da('muro', (-a, -t, 0), (a, t, HM), 'cemento', smussa=0.015))
    # lo zoccolo affonda 3 mm nel tetto: il suo fondo e quello del muro stavano sullo stesso piano
    p.append(C.box_da('zoccolo', (-a, -t - 0.02, -0.003), (a, t + 0.02, 0.35), 'cemento_scuro', smussa=0.01))
    p.append(C.box_da('copertina', (-a, -t - 0.04, HM), (a, t + 0.04, HM + 0.08), 'cemento_scuro', smussa=0.012))
    # giunto a metà e segni dei casseri
    for y in (-t - 0.002, t + 0.002):
        p.append(C.box_da(f'giunto{y}', (-0.012, y - 0.004, 0.35), (0.012, y + 0.004, HM), 'cemento_scuro', smussa=0))
        for z in (1.4, 2.45):
            p.append(C.box_da(f'cassero{y}{z}', (-a, y - 0.003, z - 0.008), (a, y + 0.003, z + 0.008), 'cemento_scuro', smussa=0))
    # bracci a Y con i fili spinati, e la spirale nel mezzo
    z0 = HM + 0.08
    L = 0.62
    seg = []
    for x in (-1.0, 1.0):
        p.append(C.box_da(f'piastra{x}', (x - 0.08, -0.1, z0), (x + 0.08, 0.1, z0 + 0.015), 'acciaio_zincato', smussa=0.004))
        p.append(C.box_da(f'gambo{x}', (x - 0.025, -0.025, z0), (x + 0.025, 0.025, z0 + 0.25), 'acciaio_zincato', smussa=0.006))
        for s in (-1, 1):
            q0 = Vector((x, 0, z0 + 0.22))
            q1 = q0 + Vector((0, s * math.sin(math.radians(40)), math.cos(math.radians(40)))) * L
            d = q1 - q0
            br = C.box(f'braccio{x}{s}', (0.04, 0.04, d.length), tuple((q0 + q1) / 2), 'acciaio_zincato', smussa=0.006)
            br.rotation_euler.x = -math.atan2(d.y, d.z)
            p.append(br)
    bracci = []
    for s in (-1, 1):
        for k in (0.35, 0.62, 0.88):
            q = Vector((0, s * math.sin(math.radians(40)), math.cos(math.radians(40)))) * L * k + Vector((0, 0, z0 + 0.22))
            bracci.append(q)
            seg.append(((-LM / 2, q.y, q.z), (LM / 2, q.y, q.z)))
    p.append(fili('fili', seg, 'acciaio_anello', r=0.007))
    # ardiglioni sui fili dritti
    barbe = []
    for q in bracci:
        for i in range(16):
            x = -LM / 2 + 0.125 + i * 0.25
            for ang in (35, -35):
                d = Vector((0.035 * math.cos(math.radians(ang)), 0.035 * math.sin(math.radians(ang)), 0.035 * math.sin(math.radians(ang))))
                barbe.append((tuple(Vector((x, q.y, q.z)) - d), tuple(Vector((x, q.y, q.z)) + d)))
    p.append(fili('ardiglioni', barbe, 'acciaio_anello', r=0.005))
    # spirale (filo spinato a rotolo), appoggiata nella forca
    rc, cz = 0.24, z0 + 0.22 + 0.36
    pts = []
    giri, per = 18, 9
    for i in range(giri * per + 1):
        t = i / per
        an = 2 * math.pi * t
        pts.append((-LM / 2 + 0.02 + (LM - 0.04) * i / (giri * per), rc * math.cos(an), cz + rc * math.sin(an)))
    p.append(fili('spirale', [pts], 'acciaio_anello', r=0.008))
    return C.unisci('A24_MuroCinta', p)


def _parapetto():
    p = []
    a, t = LM / 2, SPP / 2
    p.append(C.box_da('parapetto', (-a, -t, 0), (a, t, HP - 0.07), 'cemento', smussa=0.012))
    p.append(C.box_da('copertina', (-a, -t - 0.04, HP - 0.07), (a, t + 0.04, HP), 'cemento_scuro', smussa=0.012))
    p.append(C.box_da('guaina', (-a, -t - 0.012, 0), (a, -t, 0.18), 'asfalto', smussa=0.004))
    for y in (-t - 0.002, t + 0.002):
        p.append(C.box_da(f'giunto{y}', (-0.012, y - 0.004, 0.0), (0.012, y + 0.004, HP - 0.07), 'cemento_scuro', smussa=0))
    # doccione: bocchetta a filo tetto e beccuccio verso il cortile; la bocchetta affonda 3 mm nel tetto, così il
    # suo fondo non sta sullo stesso piano del fondo della guaina e del parapetto
    d = C.box_da('bocchetta', (0.9, -t - 0.02, -0.003), (1.15, t + 0.02, 0.12), 'ferro_scuro', smussa=0.006)
    p.append(d)
    p.append(C.box_da('beccuccio', (0.93, t, 0.02), (1.12, t + 0.32, 0.1), 'rame', smussa=0.01))
    return C.unisci('A24_Parapetto', p)


def _palo():
    p = []
    p.append(C.box_da('piastra', (-0.11, -0.09, 0), (0.11, 0.09, 0.02), 'acciaio_zincato', smussa=0.006))
    for x in (-0.075, 0.075):
        for y in (-0.055, 0.055):
            p.append(C.cil(f'tirafondo{x}{y}', 0.012, 0.03, (x, y, 0.03), 'ferro_scuro', seg=6))
    p.append(C.cil('palo', 0.05, HPALO - 0.02, (0, 0, (HPALO + 0.02) / 2), 'acciaio_zincato', seg=14))
    p.append(C.cil('cappello', 0.06, 0.04, (0, 0, HPALO + 0.02), 'acciaio_zincato', smussa=0.01, seg=14))
    # occhiello in testa per le funi e fazzoletti alla base
    p.append(C.toro('occhiello', 0.045, 0.012, (0, 0, HPALO + 0.1), 'acciaio_anello', rot=(math.pi / 2, 0, 0), seg=16))
    for a in (0, 90):
        f = C.box(f'fazzoletto{a}', (0.20, 0.012, 0.16), (0, 0, 0.09), 'acciaio_zincato', smussa=0.003, rot=(0, 0, math.radians(a)))
        p.append(f)
    return C.unisci('A24_PaloRete', p)


def _rete():
    p = []
    a = LR / 2
    # funi sui quattro lati
    for nome, q0, q1 in (('s', (-a, -a), (a, -a)), ('n', (-a, a), (a, a)), ('w', (-a, -a), (-a, a)), ('e', (a, -a), (a, a))):
        q0, q1 = Vector((q0[0], q0[1], 0)), Vector((q1[0], q1[1], 0))
        d = q1 - q0
        f = C.cil(f'fune_{nome}', 0.013, d.length, tuple((q0 + q1) / 2), 'acciaio_anello', seg=8)
        f.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
        p.append(f)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.box(f'morsetto{sx}{sy}', (0.07, 0.07, 0.045), (sx * a, sy * a, 0), 'ferro_scuro', smussa=0.008, seg=1))
    # maglie diagonali: fili a 45° nei due versi, passo 0,40
    seg = []
    passo = 0.4
    n = int(2 * LR / passo)
    for k in range(1, n):
        c = -LR + k * passo           # retta x + y = c (e x - y = c)
        for verso in (1, -1):
            pts = []
            for x in (-a, a):
                y = (c - x) if verso > 0 else (x - c)
                if -a <= y <= a:
                    pts.append((x, y))
            for y in (-a, a):
                x = (c - y) if verso > 0 else (c + y)
                if -a <= x <= a:
                    pts.append((x, y))
            pts = sorted(set((round(u, 5), round(v, 5)) for u, v in pts))
            if len(pts) >= 2:
                (x0, y0), (x1, y1) = pts[0], pts[-1]
                seg.append(((x0, y0, -0.004), (x1, y1, -0.004)))
    p.append(fili('maglie', seg, 'acciaio_zincato', r=0.008))
    return C.unisci('A24_Rete', p)


def costruisci(contorno=True):
    C.collezione('A24 Muro di cinta e rete')
    muro = _muro()
    par = _parapetto()
    palo = _palo()
    rete = _rete()
    radici = [muro, par, palo, rete]

    cont, copie = [], {}
    Z0 = 3.5                 # il tetto basso nell'anteprima sta alla sua quota vera (sotto lo zero non si vede niente)
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        # angolo del tetto basso: blocco dell'edificio, cortile 3,50 m più in basso, a destra
        cont.append(C.box_da('ala_b', (-4.0, -4.0, 0.0), (0.0, 0.0, Z0), 'intonaco', smussa=0.02))
        cont.append(C.box_da('tetto', (-4.0, -4.0, Z0 - 0.01), (0.0, 0.0, Z0 + 0.005), 'pavimento', smussa=0.005))
        cont.append(C.box_da('cortile', (0.0, -4.0, 0.0), (4.6, 0.5, 0.03), 'asfalto', smussa=0.01))
        for nome, sorg in (('palo2', palo), ('rete2', rete), ('rete3', rete), ('rete4', rete)):
            c = sorg.copy()
            c.name = nome
            C._coll.objects.link(c)
            copie[nome] = c
            cont.append(c)
        cont.append(C.manichino((-2.2, -2.0, Z0)))

    def posa():
        k = copie
        muro.location = (-2.0, SM / 2, Z0)                  # lungo il retro del tetto basso
        par.location = (-SPP / 2, -2.0, Z0)                 # lungo il lato del cortile
        par.rotation_euler.z = math.radians(-90)
        palo.location = (-SPP / 2, -0.55, Z0 + HP)
        k['palo2'].location = (-SPP / 2, -2.55, Z0 + HP)
        zr = Z0 + HP + HPALO
        x0, y0 = -SPP / 2 + LR / 2, -0.55 + LR / 2
        rete.location = (x0, y0 - LR, zr)
        k['rete2'].location = (x0, y0 - 2 * LR, zr)
        k['rete3'].location = (x0 + LR, y0 - LR, zr)
        k['rete4'].location = (x0 + LR, y0 - 2 * LR, zr)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=-38, quota=22, lente=45, posa=posa, inquadra=radici + [c for c in cont if c.name not in ('ala_b', 'cortile')], margine=0.9, lato=(1400, 1100))],
    }
