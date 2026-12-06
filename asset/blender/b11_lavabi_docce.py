# B11 · Lavabi delle docce dei detenuti (testata ovest dell'Ala A, locale docce 10,60 × 5,60 m). Dalla pianta:
# tre lavabi sul muro di fronte alle docce, a 1 m l'uno dall'altro. Stile da carcere, antivandalo, tutto inox:
# lavabo sospeso con la vasca arrotondata (0,50 × 0,40 m, bordo a 0,85 m), il ripiano dietro la vasca con
# l'alzatina paraspruzzi, sifone a bottiglia e scarico a vista che entra nel muro; rubinetto temporizzato a muro
# (corpo a muro, bocca corta, pulsante tondo grosso sopra). Sopra, lo specchio da carcere: lastra d'acciaio lucido
# con gli angoli arrotondati e quattro viti antivandalo, con la mensolina per il sapone. Accanto, il dispenser.
#
# Oggetti per il gioco (quattro radici, ognuna esportata nell'origine; il muro è il piano y = 0, sporgono verso -Y):
#   B11_Lavabo     origine sul muro (y = 0) a livello del pavimento, sotto l'asse del lavabo: le quote sono vere
#                  (bordo a 0,85 m, rubinetto a 1,02 m); sporge 0,40 m verso -Y
#   B11_Pulsante   figlio del lavabo, il pulsante del rubinetto: origine al centro della sua base; si preme
#                  scorrendo su Z da 0 a -0,006 m e torna su da solo (l'acqua scorre per qualche secondo)
#   B11_Specchio   origine sul muro al centro della lastra; va a 1,55 m da terra (centro). La mensolina per il sapone
#                  fa parte dello specchio, 0,33 m sotto l'origine (piano a z = -0,333)
#   B11_Dispenser  dispenser di sapone liquido a muro: origine sul muro al centro del dorso. Va a circa 1,25 m da
#                  terra, a destra dello specchio
#   B11_Saponetta  da raccogliere: origine al centro della faccia di sotto. Sta sulla mensolina dello specchio
import math
import bpy
import bmesh
import comune as C

NOME = 'B11-lavabi-docce'

C.colori({
    'b11_specchio': ('#BFD5E3', 0.06, 0),     # acciaio lucido a specchio: grigio-azzurro chiaro
    'b11_riflesso': ('#F2F7FA', 0.05, 0),     # le strisce del riflesso, come nei cartoni
    'b11_sapone':   ('#A8D49C', 0.55, 0),
})

ZB = 0.85                  # bordo del lavabo
ZT = 1.02                  # asse del rubinetto
YT = -0.115                # asse della testa del rubinetto (pulsante)
YV = -0.24                 # centro della vasca (e dello scarico)
ZS = 1.55                  # centro dello specchio (solo anteprima: si esporta nell'origine)
ZP = 0.038                 # base del pulsante sopra l'asse del rubinetto


def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva: per tubetti, ganci e cavi piccoli (un terzo dei triangoli)."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 2
    cu.use_fill_caps = True
    sp = cu.splines.new('BEZIER')
    sp.bezier_points.add(len(punti) - 1)
    for bp, p in zip(sp.bezier_points, punti):
        bp.co = p
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
    cu.resolution_u = passi
    tmp = bpy.data.objects.new(nome + '_curva', cu)
    C._coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    me.materials.clear()
    me.materials.append(C.materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    return ob


def _vasca(nome, anelli, mat, seg=32):
    """Come C.tornio, ma ogni anello è un rettangolo arrotondato (superellisse) con il suo centro su Y:
    anelli = [(cy, ax, ay, z, n), ...] dal fondo di fuori al fondo di dentro; ax = 0 chiude a punta.
    Così la vasca può stare più avanti del guscio e lasciare dietro il ripiano piatto."""
    bm = bmesh.new()
    giri = []
    for cy, ax, ay, z, n in anelli:
        if ax <= 1e-6:
            giri.append([bm.verts.new((0, cy, z))])
            continue
        g = []
        for i in range(seg):
            t = 2 * math.pi * (i + 0.5) / seg
            c, s = math.cos(t), math.sin(t)
            g.append(bm.verts.new((ax * math.copysign(abs(c) ** (2 / n), c), cy + ay * math.copysign(abs(s) ** (2 / n), s), z)))
        giri.append(g)
    for A, B in zip(giri, giri[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            if len(B) == 1:
                bm.faces.new((A[i], A[j], B[0]))
            elif len(A) == 1:
                bm.faces.new((A[0], B[j], B[i]))
            else:
                bm.faces.new((A[i], A[j], B[j], B[i]))
    for g in (giri[0], giri[-1]):
        if len(g) > 2:
            bm.faces.new(g)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _lastra(nome, w, h, s, r, loc, mat, seg=5, smussa=0.0):
    """Lastra con gli angoli arrotondati nel piano XZ, centrata in loc; il dorso sta sul piano y = loc.y e lo
    spessore s va verso -Y (specchi, piastre a muro)."""
    bm = bmesh.new()
    pts = []
    for cx, cz, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for k in range(seg + 1):
            a = math.radians(a0 + 90 * k / seg)
            pts.append((cx + r * math.cos(a), cz + r * math.sin(a)))
    dietro = [bm.verts.new((x, 0, z)) for x, z in pts]
    davanti = [bm.verts.new((x, -s, z)) for x, z in pts]
    bm.faces.new(dietro)
    bm.faces.new(davanti)
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((dietro[i], dietro[j], davanti[j], davanti[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, loc, (0, 0, 0), smussa, 1)


def _striscia(nome, x0, x1, z0, z1, c0, c1, y, s, mat):
    """Riflesso: la fascia diagonale z - x fra c0 e c1, ritagliata nel rettangolo [x0, x1] × [z0, z1]."""
    poli = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]

    def taglia(poli, f):              # tiene la parte dove f(x, z) <= 0 (Sutherland-Hodgman)
        out = []
        for i in range(len(poli)):
            a, b = poli[i], poli[(i + 1) % len(poli)]
            fa, fb = f(*a), f(*b)
            if fa <= 0:
                out.append(a)
            if (fa < 0) != (fb < 0) and fa != fb:
                t = fa / (fa - fb)
                out.append((a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])))
        return out
    poli = taglia(poli, lambda x, z: c0 - (z - x))
    poli = taglia(poli, lambda x, z: (z - x) - c1)
    bm = bmesh.new()
    dietro = [bm.verts.new((x, y, z)) for x, z in poli]
    davanti = [bm.verts.new((x, y - s, z)) for x, z in poli]
    bm.faces.new(dietro)
    bm.faces.new(davanti)
    for i in range(len(poli)):
        j = (i + 1) % len(poli)
        bm.faces.new((dietro[i], dietro[j], davanti[j], davanti[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _vite(nome, loc, r=0.011):
    """Vite antivandalo a testa tonda, che guarda verso -Y."""
    return C.tornio(nome, [(r, 0.0), (r * 0.8, r * 0.42), (0.0, r * 0.68)], loc, 'ferro_scuro', seg=8, rot=(math.pi / 2, 0, 0))


def _lavabo():
    p = []
    # vasca: guscio squadrato con il grembiule dritto, vasca tonda spostata in avanti; dietro resta il ripiano piatto
    p.append(_vasca('vasca', [
        (-0.21, 0.20, 0.16, ZB - 0.16, 3.0),        # fondo di fuori
        (-0.205, 0.235, 0.189, ZB - 0.147, 3.5),
        (-0.20, 0.25, 0.20, ZB - 0.12, 4.0),        # grembiule
        (-0.20, 0.25, 0.20, ZB - 0.012, 4.0),
        (-0.20, 0.246, 0.196, ZB, 4.0),             # orlo arrotondato
        (YV, 0.219, 0.144, ZB, 3.0),                # orlo della vasca
        (YV, 0.212, 0.137, ZB - 0.008, 3.0),
        (YV, 0.200, 0.127, ZB - 0.06, 3.0),
        (YV, 0.165, 0.104, ZB - 0.113, 2.6),
        (YV, 0.095, 0.068, ZB - 0.138, 2.2),
        (YV, 0.035, 0.035, ZB - 0.144, 2.0),
        (YV, 0.0, 0.0, ZB - 0.145, 2.0),
    ], 'inox'))
    # piletta a griglia fissa (niente tappo)
    p.append(C.cil('piletta', 0.03, 0.005, (0, YV, ZB - 0.142), 'acciaio_anello', seg=16))
    # il fondo nero del foro comincia 1,5 mm sopra il fondo della piletta, non 0,5: due fondi così vicini sfarfallano
    p.append(C.cil('piletta_foro', 0.018, 0.005, (0, YV, ZB - 0.1405), 'inchiostro', seg=12))
    # la croce comincia 2 mm sopra il fondo del foro (con 1 mm il nero e l'acciaio si contendevano i pixel)
    p.append(C.box('piletta_croce_a', (0.036, 0.007, 0.005), (0, YV, ZB - 0.1385), 'acciaio_anello', smussa=0))
    p.append(C.box('piletta_croce_b', (0.007, 0.036, 0.005), (0, YV, ZB - 0.1385), 'acciaio_anello', smussa=0))
    # piastra a muro: sotto regge la vasca, sopra fa da alzatina paraspruzzi dietro il ripiano
    p.append(_lastra('piastra', 0.50, 0.34, 0.018, 0.03, (0, 0, 0.79), 'inox', smussa=0.004))
    for x in (-0.215, 0.215):
        for z in (0.65, 0.925):
            p.append(_vite(f'vite{x}{z}', (x, -0.018, z)))
    # sifone a bottiglia e scarico a vista che entra nel muro
    p.append(C.cil('codolo', 0.016, 0.1, (0, YV, ZB - 0.21), 'inox', seg=12))
    p.append(C.cil('ghiera_sifone', 0.026, 0.018, (0, YV, 0.59), 'inox', smussa=0.005, seg=14))
    p.append(C.tornio('sifone', [(0.0, 0.455), (0.02, 0.457), (0.031, 0.468), (0.034, 0.487), (0.034, 0.572), (0.025, 0.582)],
                      (0, YV, 0), 'inox', seg=14))
    # lo scarico finisce 3,5 mm dentro il rosone, non a 0,5 mm dal suo retro (le due facce, verso il muro, stavano
    # quasi sullo stesso piano: sepolte, ma la prova dei complanari le contava a seconda dei punti che sceglieva)
    p.append(C.cil('scarico', 0.016, 0.212, (0, YV / 2 + 0.0105, 0.55), 'acciaio_zincato', asse='Y', seg=12))
    p.append(C.cil('rosone_scarico', 0.032, 0.01, (0, -0.005, 0.55), 'inox', asse='Y', smussa=0.003, seg=16))
    # rubinetto temporizzato a muro: rosone, braccio, testa con il pulsante sopra e bocca corta
    p.append(C.cil('rosone', 0.034, 0.012, (0, -0.006, ZT), 'inox', asse='Y', smussa=0.004, seg=16))
    p.append(C.cil('braccio', 0.017, 0.09, (0, -0.055, ZT), 'inox', asse='Y', seg=12))
    p.append(C.cil('testa', 0.028, 0.06, (0, YT, ZT), 'inox', smussa=0.007, seg=16))
    p.append(C.cil('ghiera', 0.031, 0.008, (0, YT, ZT + ZP - 0.004), 'ferro_scuro', smussa=0.002, seg=16))
    p.append(_tubo('bocca', [(0, YT - 0.015, ZT - 0.008), (0, YT - 0.042, ZT - 0.014), (0, YT - 0.052, ZT - 0.04)], 0.011, 'inox'))
    p.append(C.cil('rompigetto', 0.013, 0.014, (0, YT - 0.052, ZT - 0.045), 'acciaio_anello', seg=12))
    lavabo = C.unisci('B11_Lavabo', p, (0, 0, 0))

    # pulsante tondo e grosso, a fungo, più largo della testa
    q = [C.tornio('pulsante', [(0.033, 0.004), (0.036, 0.01), (0.035, 0.018), (0.025, 0.027), (0.0, 0.03)], (0, YT, ZT + ZP),
                  'acciaio_anello', seg=16),
         C.cil('pulsante_gambo', 0.02, 0.006, (0, YT, ZT + ZP + 0.003), 'ferro_medio', seg=12)]
    pulsante = C.unisci('B11_Pulsante', q, (0, YT, ZT + ZP))
    C.figlio(pulsante, lavabo)
    return lavabo, pulsante


def _specchio():
    p = []
    W, H = 0.44, 0.56
    p.append(_lastra('cornice', W, H, 0.01, 0.045, (0, 0, 0), 'inox', smussa=0.003))
    w, h = W - 0.04, H - 0.04
    p.append(_lastra('lastra', w, h, 0.004, 0.028, (0, -0.01, 0), 'b11_specchio'))
    # due strisce di riflesso in diagonale, in alto a sinistra: entrano 1 mm nella lastra e ne sporgono 2,4 mm (con
    # 1,5 mm i due grigi si contendevano i pixel guardando lo specchio da lontano)
    for k, (c0, c1) in enumerate(((0.02, 0.12), (0.17, 0.205))):
        p.append(_striscia(f'riflesso{k}', -w / 2 + 0.03, w / 2 - 0.03, -h / 2 + 0.03, h / 2 - 0.03, c0, c1, -0.013, 0.0034, 'b11_riflesso'))
    for x in (-w / 2 + 0.025, w / 2 - 0.025):
        for z in (-h / 2 + 0.025, h / 2 - 0.025):
            p.append(_vite(f'vite{x}{z}', (x, -0.014, z)))
    # mensolina per il sapone, con l'orlo davanti e la piastrina a muro
    z = -0.333
    p.append(C.box_da('mensola', (-0.15, -0.11, z - 0.012), (0.15, -0.006, z), 'inox', smussa=0.004, seg=1))
    p.append(C.box_da('mensola_orlo', (-0.15, -0.116, z - 0.012), (0.15, -0.104, z + 0.016), 'inox', smussa=0.005, seg=1))
    p.append(C.box_da('mensola_piastrina', (-0.15, -0.008, z - 0.04), (0.15, 0, z + 0.025), 'inox', smussa=0.003, seg=1))
    return C.unisci('B11_Specchio', p, (0, 0, 0))


def _dispenser():
    p = []
    p.append(C.box_da('corpo', (-0.055, -0.08, -0.09), (0.055, 0, 0.09), 'inox', smussa=0.02, seg=3))
    p.append(C.box_da('finestrella', (-0.022, -0.083, -0.005), (0.022, -0.076, 0.06), 'b11_sapone', smussa=0.004, seg=1))
    p.append(C.box_da('spingi', (-0.038, -0.088, -0.078), (0.038, -0.074, -0.03), 'acciaio_anello', smussa=0.006, seg=1))
    p.append(C.cil('beccuccio', 0.007, 0.02, (0, -0.045, -0.098), 'ferro_scuro', seg=8))
    p.append(C.cil('serratura', 0.007, 0.006, (0, -0.081, 0.074), 'inchiostro', asse='Y', seg=8))
    return C.unisci('B11_Dispenser', p, (0, 0, 0))


def _saponetta():
    p = [C.box('sapone', (0.085, 0.055, 0.028), (0, 0, 0.014), 'b11_sapone', smussa=0.011, seg=3)]
    return C.unisci('B11_Saponetta', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('B11 Lavabi delle docce')
    lavabo, pulsante = _lavabo()
    specchio = _specchio()
    dispenser = _dispenser()
    saponetta = _saponetta()

    yp = -0.014                # faccia delle piastrelle (le fughe sporgono fino a qui)
    cont = []
    if contorno:
        x0, x1 = -1.55, 1.6
        cont += C.plastico(x0, -0.95, x1, 0, muri=('N', 'W'), alto=2.5)
        C.collezione('Anteprima (non si esporta)')
        # parete piastrellata 20 × 20 cm, come quella delle docce (B8)
        cont.append(C.box_da('piastrelle', (x0, -0.012, 0), (x1, 0, 2.2), 'piastrella', smussa=0))
        for k in range(1, 11):
            z = 0.2 * k
            cont.append(C.box_da(f'fuga_o{k}', (x0, -0.014, z - 0.003), (x1, -0.011, z + 0.003), 'cemento', smussa=0))
        for k in range(1, 20):
            x = x0 + 0.2 * k
            if x < x1 - 0.01:
                cont.append(C.box_da(f'fuga_v{k}', (x - 0.003, -0.014, 0), (x + 0.003, -0.011, 2.2), 'cemento', smussa=0))
        cont.append(C.box_da('coprifilo', (x0, -0.03, 2.2), (x1, 0, 2.23), 'piastrella', smussa=0.008))
        # gli altri due lavabi, a 1 m
        for k, dx in enumerate((-1.0, 1.0)):
            l2, _ = _lavabo()
            s2 = _specchio()
            d2 = _dispenser()
            for o, n, z in ((l2, 'lavabo', 0), (s2, 'specchio', ZS), (d2, 'dispenser', 1.25)):
                o.name = f'{n}_{k + 2}'
                o.location = (dx + (0.36 if n == 'dispenser' else 0), yp, z)
                cont.append(o)
        sp2 = _saponetta()
        sp2.name = 'saponetta_2'
        sp2.location = (-1.04, yp - 0.06, ZS - 0.333)
        sp2.rotation_euler.z = math.radians(-8)
        cont.append(sp2)

    def posa():
        lavabo.location = (0, yp, 0)
        specchio.location = (0, yp, ZS)
        dispenser.location = (0.36, yp, 1.25)
        saponetta.location = (0.05, yp - 0.058, ZS - 0.333)
        saponetta.rotation_euler.z = math.radians(12)

    radici = [lavabo, specchio, dispenser, saponetta]
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont, 'pezzi': {'pulsante': pulsante},
        'viste': [dict(nome='', azimut=30, quota=20, lente=50, posa=posa, inquadra=radici + cont, margine=0.95, lato=(1200, 1100))],
    }
