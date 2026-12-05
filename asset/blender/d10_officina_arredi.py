# D10 · Arredi dell'officina: scrivania del capo d'arte, rastrelliera dei materiali, carrello degli attrezzi, sgabello.
# Dalla pianta (Officina, Ala D): scrivania 1,80 × 0,70 m con la sedia davanti; rastrelliera a bracci lunga 3,60 m e
# profonda 0,50 contro il muro (due moduli da 1,80 m, con la scritta MATERIALI); carrello 1,20 × 0,70 m; uno sgabello
# tondo Ø 0,34 m davanti a ogni banco (D1). Il capo d'arte è il responsabile dell'officina: dalla sua scrivania tiene il
# registro degli attrezzi che escono dalla gabbia (D3).
#
# Oggetti per il gioco (radici separate, tutte esportate nell'origine; davanti verso -Y):
#   D10_Scrivania    scrivania di lamiera grigia 1,80 × 0,70 m, piano a 0,76 m; chi ci siede sta sul lato -Y, la
#                    cassettiera è a destra. Sopra: registro degli attrezzi aperto, telefono, lampada a braccio,
#                    barattolo delle matite. Origine a terra al centro dell'ingombro. Fissa.
#     D10_CassettoScrivania_1…3  figli: i tre cassetti della cassettiera, dall'alto in basso (1 con la serratura:
#                    moduli e cucitrice; 2 cartelle; 3 thermos e scatola delle viti). Scatole aperte in alto.
#                    Origine al centro del frontale chiuso: si aprono scorrendo verso -Y da 0 a 0,50 m.
#     D10_CassettoCentrale       figlio: il cassetto basso sotto il piano (righello, matite, gomma). Origine al centro
#                    del frontale chiuso: si apre scorrendo verso -Y da 0 a 0,40 m.
#   D10_Sedia        sedia del capo d'arte, di tubo e similpelle (0,44 × 0,46 m, h 0,90): origine a terra al centro;
#                    lo schienale è verso +Y (alla scrivania si gira di 180°)
#   D10_Calendario   calendario da muro generico, 0,30 × 0,46 m: origine sul muro (piano y = 0) al centro del retro,
#                    sporge verso -Y; si appende con il centro a circa 1,45 m, dietro la scrivania
#   D10_Rastrelliera un modulo di rastrelliera a bracci a sbalzo 1,80 × 0,50 m, h 2,50 m con la targa MATERIALI;
#                    il retro (+Y) va contro il muro, due moduli affiancati fanno la pianta. Carica di barre e tubi di
#                    ferro, listelli e tavole di legno, lamiere sulla base e appoggiate davanti. Fissa.
#   D10_Tubo         tubo d'acciaio Ø 48 mm lungo 1,20 m, da raccogliere (fa da leva): origine al centro, asse lungo X,
#                    appoggiato sul piano XY (il fondo del tubo sta a z = -0,024)
#   D10_Carrello     carrello rosso da officina su ruote, 1,18 × 0,56 m, h 0,99 m: sei cassetti a sinistra, vano a
#                    giorno con un ripiano a destra, maniglia di spinta sul fianco +X, piano di lavoro di legno
#     D10_Cassetto_1…6  figli: i sei cassetti, tutti apribili. I nomi 1 e 2 sono quelli di prima, gli altri sono
#                    stati aggiunti dopo; dall'alto in basso: 1 (chiavi fisse), 3 (bussole e cricchetto), 4 (martello,
#                    lima e metro), 2 (cacciaviti e pinze), 5 (trapano a batteria e scatola delle punte), 6 (bomboletta,
#                    nastro e scatola delle viti). Origine al centro del frontale chiuso: si aprono scorrendo verso -Y
#                    da 0 a 0,40 m.
#   D10_Sgabello     sgabello a vite dei banchi: seduta tonda di legno Ø 0,34 m a 0,70 m, quattro gambe con
#                    l'anello poggiapiedi; origine a terra al centro. Fisso (la vite non si anima).
import math
import bpy
import bmesh
from mathutils import Vector
import comune as C

NOME = 'D10-officina-arredi'

C.colori({
    'd10_piano':    ('#5F7469', 0.55, 0),     # linoleum del piano della scrivania
    'd10_registro': ('#8C3A33', 0.80, 0),     # tela della copertina del registro
    'd10_telefono': ('#D9CEB4', 0.40, 0),
    'd10_faggio':   ('#D9AD72', 0.70, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
def _asta(nome, a, b, r, mat, seg=8):
    """Cilindro da a a b (direzione qualsiasi)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    o = C.cil(nome, r, d.length, tuple((a + b) / 2), mat, seg=seg)
    o.rotation_euler = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_euler()
    return o


def _tubo_cavo(nome, r, sp, lung, loc, mat, seg=12):
    """Tubo vuoto lungo X (si vede il buco alle estremità)."""
    bm = bmesh.new()
    giri = []
    for x, rr in ((-lung / 2, r - sp), (-lung / 2, r), (lung / 2, r), (lung / 2, r - sp)):
        giri.append([bm.verts.new((x, rr * math.cos(2 * math.pi * i / seg), rr * math.sin(2 * math.pi * i / seg))) for i in range(seg)])
    for k in range(4):
        A, B = giri[k], giri[(k + 1) % 4]
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, loc, (0, 0, 0), 0, 1)


def _anello(nome, R, r, loc, mat, seg=14, seg_tubo=5):
    """Toro leggero (C.toro ha sempre 10 lati nel tubo)."""
    bm = bmesh.new()
    giri = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        giri.append([bm.verts.new(((R + r * math.cos(2 * math.pi * j / seg_tubo)) * math.cos(a), (R + r * math.cos(2 * math.pi * j / seg_tubo)) * math.sin(a),
                                   r * math.sin(2 * math.pi * j / seg_tubo))) for j in range(seg_tubo)])
    for i in range(seg):
        A, B = giri[i], giri[(i + 1) % seg]
        for j in range(seg_tubo):
            k = (j + 1) % seg_tubo
            bm.faces.new((A[j], B[j], B[k], A[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, loc, (0, 0, 0), 0, 1)


def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva (cavi e fili piccoli)."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 1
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


def scritta(nome, s, alto, loc, rot, mat, res=2):
    """Scritta piatta (una faccia sola, pochi triangoli): va staccata di un paio di millimetri dalla superficie."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = res
    tmp = bpy.data.objects.new(nome + '_t', cu)
    C._coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    me.materials.clear()
    me.materials.append(C.materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def _piatto(nome, punti, y, mat):
    """Poligono (x, z) piatto, nel piano verticale y, faccia verso -Y."""
    bm = bmesh.new()
    vs = [bm.verts.new((x, y, z)) for x, z in punti]
    f = bm.faces.new(vs)
    if f.normal.y > 0:
        f.normal_flip()
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


DAVANTI = (math.pi / 2, 0, 0)       # rotazione delle scritte piatte che guardano -Y


# ---------------------------------------------------------------- scrivania del capo d'arte
SL, SP, SH = 1.80, 0.70, 0.76


SX0, SX1 = 0.40, SL / 2 - 0.02          # cassettiera della scrivania
CASSETTI_SCRIVANIA = ((0.53, 0.69), (0.33, 0.51), (0.07, 0.31))


def _cassa(nome, x0, x1, y0, y1, z0, z1, q, sp=0.01, mat='grigio_armadio'):
    """Cassa di un cassetto, aperta in alto: fondo e tre sponde (il davanti è il frontale)."""
    q.append(C.box_da(nome + '_fondo', (x0, y0, z0), (x1, y1, z0 + sp), mat, smussa=0.002, seg=1))
    for lato, q0, q1 in (('sx', (x0, y0, z0), (x0 + sp, y1, z1)), ('dx', (x1 - sp, y0, z0), (x1, y1, z1)), ('retro', (x0, y1 - sp, z0), (x1, y1, z1))):
        q.append(C.box_da(f'{nome}_{lato}', q0, q1, mat, smussa=0.002, seg=1))


def _cassetti_scrivania(scrivania):
    a, b = SL / 2, SP / 2
    zp = SH - 0.03
    x0, x1 = SX0, SX1
    out = []
    for k, (z0, z1) in enumerate(CASSETTI_SCRIVANIA):
        q = []
        q.append(C.box_da('frontale', (x0 + 0.02, -b + 0.005, z0), (x1 - 0.02, -b + 0.02, z1), 'grigio_armadio', smussa=0.006, seg=1))
        q.append(C.box_da('maniglia', (0.56, -b - 0.012, z1 - 0.045), (0.74, -b + 0.005, z1 - 0.02), 'ferro_scuro', smussa=0.006, seg=1))
        q.append(C.box_da('cartellino', (0.6, -b + 0.002, z1 - 0.09), (0.7, -b + 0.006, z1 - 0.06), 'targhetta', smussa=0))
        if k == 0:
            q.append(C.cil('serratura', 0.012, 0.012, (x1 - 0.05, -b - 0.001, 0.665), 'ottone', asse='Y', seg=10))
        xi0, xi1, yi0, yi1 = x0 + 0.03, x1 - 0.03, -b + 0.02, b - 0.06
        zb = z0 + 0.012
        _cassa('cassa', xi0, xi1, yi0, yi1, zb, z1 - 0.03, q)
        zf = zb + 0.01
        if k == 0:
            # moduli del carico e scarico e la cucitrice
            q.append(C.box_da('moduli', (xi0 + 0.03, -0.25, zf), (xi0 + 0.24, 0.05, zf + 0.025), 'carta', smussa=0.003, seg=1))
            q.append(C.box_da('cucitrice', (xi1 - 0.1, -0.2, zf), (xi1 - 0.05, -0.05, zf + 0.04), 'plastica_nera', smussa=0.012, seg=1))
        elif k == 1:
            # cartelle in piedi, appoggiate di sbieco
            for j, mat in enumerate(('cartella_gialla', 'cartella_azzurra', 'cartella_rossa', 'cartella_gialla')):
                q.append(C.box(f'cartella{j}', (0.36, 0.012, 0.15), (0.64, -0.2 + j * 0.07, zf + 0.075), mat, smussa=0.003, seg=1,
                               rot=(math.radians(-14), 0, 0)))
        else:
            # thermos e scatola delle viti
            q.append(C.cil('thermos', 0.045, 0.2, (xi0 + 0.09, -0.15, zf + 0.1), 'plastica_verde', seg=10))
            q.append(C.cil('thermos_tappo', 0.04, 0.03, (xi0 + 0.09, -0.15, zf + 0.215), 'plastica_nera', seg=10))
            q.append(C.box_da('scatola_viti', (xi1 - 0.22, -0.05, zf), (xi1 - 0.04, 0.15, zf + 0.09), 'cartone', smussa=0.006, seg=1))
        c = C.unisci(f'D10_CassettoScrivania_{k + 1}', q, ((x0 + x1) / 2, -b + 0.0125, (z0 + z1) / 2))
        C.figlio(c, scrivania)
        out.append(c)
    # cassetto centrale, basso, sotto il piano
    q = []
    q.append(C.box_da('frontale', (-0.6, -b + 0.015, zp - 0.095), (0.3, -b + 0.03, zp - 0.026), 'grigio_armadio', smussa=0.005, seg=1))
    q.append(C.box_da('maniglia', (-0.24, -b + 0.0, zp - 0.07), (-0.06, -b + 0.015, zp - 0.05), 'ferro_scuro', smussa=0.005, seg=1))
    zb = zp - 0.088
    _cassa('cassa', -0.585, 0.285, -b + 0.03, b - 0.08, zb, zp - 0.035, q, sp=0.008)
    zf = zb + 0.008
    q.append(C.box_da('righello', (-0.5, -0.25, zf), (-0.1, -0.22, zf + 0.004), 'alluminio', smussa=0))
    for j, (x, mat) in enumerate(((-0.02, 'plastica_gialla'), (0.03, 'plastica_rossa'), (0.08, 'plastica_blu'))):
        q.append(C.cil(f'matita{j}', 0.0055, 0.17, (x, -0.1, zf + 0.0055), mat, asse='Y', seg=6))
    q.append(C.box_da('gomma', (0.15, 0.0, zf), (0.2, 0.025, zf + 0.012), 'rosso_etichetta', smussa=0.003, seg=1))
    c = C.unisci('D10_CassettoCentrale', q, (-0.15, -b + 0.0225, zp - 0.0605))
    C.figlio(c, scrivania)
    out.append(c)
    return out


def _scrivania():
    p = []
    a, b = SL / 2, SP / 2
    zp = SH - 0.03
    # piano di linoleum con il bordo di lamiera
    p.append(C.box_da('piano', (-a, -b, zp), (a, b, SH), 'd10_piano', smussa=0.008, seg=2))
    p.append(C.box_da('bordo', (-a - 0.005, -b - 0.005, zp - 0.022), (a + 0.005, b + 0.005, zp + 0.012), 'ferro_scuro', smussa=0.005, seg=1))
    # cassettiera a destra: un vano di pannelli con i traversi fra i cassetti (i cassetti sono a parte),
    # fianco pieno a sinistra, pannello di fondo, zoccoli
    x0, x1 = SX0, SX1
    zc = zp - 0.022
    for nome, q0, q1 in (('cass_fianco_sx', (x0, -b + 0.02, 0.05), (x0 + 0.02, b - 0.02, zc)), ('cass_fianco_dx', (x1 - 0.02, -b + 0.02, 0.05), (x1, b - 0.02, zc)),
                         ('cass_schiena', (x0, b - 0.04, 0.05), (x1, b - 0.02, zc)), ('cass_fondo', (x0, -b + 0.02, 0.05), (x1, b - 0.02, 0.07)),
                         ('cass_cielo', (x0, -b + 0.02, zc - 0.02), (x1, b - 0.02, zc))):
        p.append(C.box_da(nome, q0, q1, 'grigio_armadio', smussa=0.006, seg=1))
    for k, (z0, z1) in enumerate(((0.69, zc), (0.51, 0.53), (0.31, 0.33))):
        p.append(C.box_da(f'cass_traverso{k}', (x0, -b + 0.02, z0), (x1, -b + 0.04, z1), 'grigio_armadio', smussa=0.003, seg=1))
    p.append(C.box_da('fianco', (-a + 0.02, -b + 0.02, 0.05), (-a + 0.05, b - 0.02, zp - 0.022), 'grigio_armadio', smussa=0.008, seg=2))
    p.append(C.box_da('fondo', (-a + 0.05, b - 0.05, 0.2), (x0, b - 0.03, zp - 0.022), 'grigio_armadio', smussa=0.005, seg=1))
    # vano del cassetto centrale sotto il piano: fondo, schiena e le due fasce ai lati del frontale
    zg = zp - 0.1
    for nome, q0, q1 in (('guscio_fondo', (-a + 0.05, -b + 0.03, zg), (x0, b - 0.05, zg + 0.01)), ('guscio_schiena', (-a + 0.05, b - 0.07, zg), (x0, b - 0.05, zc)),
                         ('guscio_fascia_sx', (-a + 0.05, -b + 0.03, zg), (-0.6, -b + 0.05, zc)), ('guscio_fascia_dx', (0.3, -b + 0.03, zg), (x0, -b + 0.05, zc))):
        p.append(C.box_da(nome, q0, q1, 'grigio_armadio', smussa=0.003, seg=1))
    for nome, q0, q1 in (('zoccolo_dx', (x0 + 0.01, -b + 0.04, 0), (x1 - 0.01, b - 0.04, 0.05)), ('zoccolo_sx', (-a + 0.015, -b + 0.04, 0), (-a + 0.055, b - 0.04, 0.05))):
        p.append(C.box_da(nome, q0, q1, 'ferro_scuro', smussa=0.006, seg=1))

    # sul piano: registro degli attrezzi aperto, con le righe e la penna
    zs = SH
    xr, yr, ang = -0.22, -0.1, math.radians(-5)
    ca, sa = math.cos(ang), math.sin(ang)

    def ruota(u, v):
        return (xr + u * ca - v * sa, yr + u * sa + v * ca)
    rz = (0, 0, ang)
    p.append(C.box('copertina', (0.5, 0.34, 0.008), (*ruota(0, 0), zs + 0.004), 'd10_registro', smussa=0.003, seg=1, rot=rz))
    for s in (-1, 1):
        p.append(C.box(f'pagine{s}', (0.225, 0.31, 0.014), (*ruota(s * 0.118, 0), zs + 0.014), 'carta', smussa=0.004, seg=1,
                       rot=(0, math.radians(-3 * s), ang)))
        for k in range(6):
            v = 0.11 - k * 0.04
            p.append(C.box(f'riga{s}{k}', (0.18, 0.003, 0.002), (*ruota(s * 0.118, v), zs + 0.0225), 'cartella_azzurra', smussa=0, rot=(0, math.radians(-3 * s), ang)))
        p.append(C.box(f'margine{s}', (0.004, 0.27, 0.002), (*ruota(s * 0.118 - 0.06, 0), zs + 0.0225), 'rosso_etichetta', smussa=0, rot=(0, math.radians(-3 * s), ang)))
    p.append(C.box('dorso', (0.012, 0.31, 0.02), (*ruota(0, 0), zs + 0.011), 'carta', smussa=0.004, seg=1, rot=rz))
    p.append(_asta('penna', (xr + 0.16, yr - 0.06, zs + 0.03), (xr + 0.3, yr + 0.05, zs + 0.03), 0.006, 'plastica_blu', seg=6))
    # telefono da tavolo con la cornetta e il filo
    xt, yt = 0.58, 0.14
    p.append(C.box('telefono', (0.2, 0.2, 0.06), (xt, yt, zs + 0.035), 'd10_telefono', smussa=0.018, seg=2, rot=(math.radians(-7), 0, 0)))
    p.append(C.box('tastiera', (0.09, 0.08, 0.01), (xt + 0.03, yt - 0.04, zs + 0.065), 'plastica_grigia', smussa=0.003, seg=1, rot=(math.radians(-7), 0, 0)))
    for i in range(3):
        for j in range(3):
            p.append(C.box(f'tasto{i}{j}', (0.018, 0.016, 0.01), (xt + 0.003 + i * 0.027, yt - 0.064 + j * 0.024, zs + 0.071 - j * 0.003), 'bianco_smalto', smussa=0, rot=(math.radians(-7), 0, 0)))
    zc = zs + 0.09
    p.append(C.box('cornetta', (0.2, 0.045, 0.03), (xt, yt + 0.045, zc), 'd10_telefono', smussa=0.012, seg=2))
    for s in (-1, 1):
        p.append(C.box(f'cornetta_capo{s}', (0.06, 0.065, 0.04), (xt + s * 0.085, yt + 0.045, zc - 0.012), 'd10_telefono', smussa=0.016, seg=2))
    p.append(_tubo('filo', [(xt - 0.115, yt + 0.045, zc - 0.02), (xt - 0.15, yt + 0.0, zs + 0.03), (xt - 0.14, yt - 0.06, zs + 0.006),
                           (xt - 0.11, yt - 0.06, zs + 0.012), (xt - 0.1, yt - 0.02, zs + 0.03)], 0.005, 'plastica_grigia', passi=3))
    # lampada a braccio, fissata all'angolo di dietro a sinistra
    xl, yl = -a + 0.12, b - 0.12
    p.append(C.cil('lampada_base', 0.06, 0.025, (xl, yl, zs + 0.0125), 'plastica_nera', seg=14, smussa=0.006))
    g1 = (xl, yl, zs + 0.05)
    g2 = (xl + 0.1, yl - 0.08, zs + 0.43)
    g3 = (xl + 0.33, yl - 0.22, zs + 0.36)
    p.append(_asta('lampada_colonnina', (xl, yl, zs + 0.02), g1, 0.016, 'plastica_nera', seg=8))
    p.append(_asta('braccio1', g1, g2, 0.011, 'acciaio_anello', seg=8))
    p.append(_asta('braccio2', g2, g3, 0.011, 'acciaio_anello', seg=8))
    p.append(_asta('molla1', (g1[0] + 0.02, g1[1], g1[2] + 0.05), (g2[0] + 0.02, g2[1], g2[2] - 0.08), 0.005, 'ferro_scuro', seg=6))
    p.append(C.sfera('snodo', 0.022, g2, 'plastica_nera', seg=10))
    p.append(C.sfera('snodo2', 0.02, g3, 'plastica_nera', seg=10))
    # paralume conico che guarda il registro
    d = (Vector((xr, yr, zs)) - Vector(g3)).normalized()
    cono = C.cil('paralume', 0.05, 0.15, tuple(Vector(g3) + d * 0.075), 'plastica_nera', seg=14, r2=0.1)
    cono.rotation_euler = Vector((0, 0, 1)).rotation_difference(d).to_euler()
    p.append(cono)
    # il disco della luce sporge 2,4 mm dalla bocca del paralume (con 1 mm il giallo e il nero si contendevano i pixel)
    luce = C.cil('lampadina', 0.088, 0.006, tuple(Vector(g3) + d * 0.1494), 'luce_gialla', seg=14)
    luce.rotation_euler = cono.rotation_euler
    p.append(luce)
    # barattolo delle matite e due cartelle
    xb, yb = 0.18, 0.22
    p.append(C.cil('barattolo', 0.038, 0.11, (xb, yb, zs + 0.055), 'acciaio_zincato', seg=12))
    for k, (dx, dy, mat) in enumerate(((0.012, 0.0, 'plastica_gialla'), (-0.012, 0.01, 'plastica_rossa'), (0.0, -0.014, 'plastica_blu'), (-0.006, 0.012, 'plastica_verde'))):
        p.append(_asta(f'matita{k}', (xb + dx * 0.5, yb + dy * 0.5, zs + 0.02), (xb + dx * 4, yb + dy * 4, zs + 0.18), 0.0055, mat, seg=6))
    p.append(C.box('cartella1', (0.24, 0.32, 0.02), (0.6, -0.16, zs + 0.01), 'cartella_gialla', smussa=0.004, seg=1, rot=(0, 0, math.radians(8))))
    p.append(C.box('cartella2', (0.24, 0.32, 0.015), (0.61, -0.15, zs + 0.027), 'cartella_azzurra', smussa=0.004, seg=1, rot=(0, 0, math.radians(-4))))
    return C.unisci('D10_Scrivania', p, (0, 0, 0))


def _sedia():
    p = []
    a, b, zs = 0.2, 0.19, 0.45
    for sx in (-1, 1):
        p.append(_asta(f'gamba_davanti{sx}', (sx * a, -b, 0.015), (sx * a, -b, zs - 0.02), 0.013, 'ferro_scuro', seg=8))
        p.append(_asta(f'gamba_dietro{sx}', (sx * a, b, 0.015), (sx * a, b + 0.05, 0.9), 0.013, 'ferro_scuro', seg=8))
        for y in (-b, b):
            p.append(C.cil(f'piedino{sx}{y}', 0.016, 0.02, (sx * a, y, 0.01), 'gomma_nera', seg=8))
        p.append(_asta(f'traverso{sx}', (sx * a, -b, 0.16), (sx * a, b + 0.008, 0.16), 0.009, 'ferro_scuro', seg=6))
    p.append(C.box_da('telaio_seduta', (-a - 0.015, -b - 0.015, zs - 0.03), (a + 0.015, b + 0.03, zs), 'ferro_scuro', smussa=0.008, seg=1))
    p.append(C.box_da('seduta', (-a - 0.02, -b - 0.03, zs), (a + 0.02, b + 0.04, zs + 0.06), 'similpelle', smussa=0.025, seg=3))
    p.append(C.box('schienale', (0.42, 0.045, 0.22), (0, b + 0.045, 0.76), 'similpelle', smussa=0.02, seg=3, rot=(math.radians(-4), 0, 0)))
    return C.unisci('D10_Sedia', p, (0, 0, 0))


def _calendario():
    p = []
    w, h = 0.30, 0.46
    p.append(C.box_da('cartoncino', (-w / 2, -0.005, -h / 2), (w / 2, 0, h / 2), 'carta', smussa=0.002, seg=1))
    # figura: cielo, sole, montagne con la neve, prato. Ogni strato sta S davanti a quello sotto (2 mm dopo la scala):
    # con 1-2 mm i colori si contendevano i pixel guardando il calendario da lontano
    S = 0.0024
    yf = -0.005 - S
    # il cielo finisce sotto e ai lati 2 mm dentro il prato e dietro 1 mm più a fondo nel cartoncino: con i fianchi, il
    # sotto e il dietro sugli stessi piani del prato, i due colori si contendevano i pixel
    p.append(C.box_da('cielo', (-w / 2 + 0.022, yf, 0.022), (w / 2 - 0.022, -0.003, h / 2 - 0.035), 'azzurro', smussa=0))
    p.append(C.cil('sole', 0.025, S + 0.0005, (0.08, yf - S / 2 + 0.00025, 0.15), 'plastica_gialla', asse='Y', seg=12))
    p.append(_piatto('monte1', [(-w / 2 + 0.02, 0.02), (-0.03, 0.17), (0.06, 0.06), (0.12, 0.13), (w / 2 - 0.02, 0.07), (w / 2 - 0.02, 0.02)], yf - S, 'verde_istituto'))
    p.append(_piatto('neve', [(-0.07, 0.13), (-0.03, 0.17), (0.005, 0.135), (-0.03, 0.145)], yf - 2 * S, 'bianco_smalto'))
    p.append(C.box_da('prato', (-w / 2 + 0.02, yf - 2 * S, 0.02), (w / 2 - 0.02, -0.004, 0.045), 'stoffa_verde', smussa=0))
    # pagina del mese: testata rossa e la griglia dei giorni, un giorno segnato
    p.append(C.box_da('testata', (-w / 2 + 0.02, yf, -0.03), (w / 2 - 0.02, -0.004, -0.005), 'rosso_etichetta', smussa=0))
    zg0, zg1 = -h / 2 + 0.02, -0.04
    for k in range(6):
        z = zg0 + (zg1 - zg0) * k / 5
        p.append(C.box_da(f'riga{k}', (-w / 2 + 0.02, yf, z - 0.0015), (w / 2 - 0.02, -0.004, z + 0.0015), 'inchiostro', smussa=0))
    for k in range(8):
        x = -w / 2 + 0.02 + (w - 0.04) * k / 7
        p.append(C.box_da(f'colonna{k}', (x - 0.0015, yf, zg0), (x + 0.0015, -0.004, zg1), 'inchiostro', smussa=0))
    cw, ch = (w - 0.04) / 7, (zg1 - zg0) / 5
    x, z = -w / 2 + 0.02 + 4 * cw, zg0 + 2 * ch
    p.append(C.box_da('giorno', (x + 0.006, yf, z + 0.006), (x + cw - 0.006, -0.004, z + ch - 0.006), 'rosso_sicurezza', smussa=0))
    # spirale, occhiello e chiodo
    p.append(C.cil('spirale', 0.006, w - 0.02, (0, -0.007, h / 2 - 0.012), 'ferro_medio', asse='X', seg=8))
    p.append(C.cil('chiodo', 0.006, 0.03, (0, -0.012, h / 2 + 0.012), 'ferro_scuro', asse='Y', seg=8))
    p.append(C.cil('chiodo_testa', 0.011, 0.005, (0, -0.027, h / 2 + 0.012), 'ferro_scuro', asse='Y', seg=8))
    return C.unisci('D10_Calendario', p, (0, 0, 0))


# ---------------------------------------------------------------- rastrelliera dei materiali
RL, RP, RH = 1.80, 0.50, 2.30          # modulo, profondità, cima dei montanti
XC = 0.62                              # asse dei montanti
YC0, YC1 = 0.10, 0.22                  # faccia davanti e faccia dietro dei montanti
YB = -0.235                            # punta dei bracci e della base
LIVELLI = (0.62, 1.10, 1.58, 2.06)     # quota dei bracci
SB = 0.055                             # altezza dei bracci


def _rastrelliera():
    p = []
    zb = 0.09                          # piano della base
    for s in (-1, 1):
        x = s * XC
        # montante a doppio T: due ali e l'anima
        p.append(C.box_da(f'ala_davanti{s}', (x - 0.045, YC0, zb), (x + 0.045, YC0 + 0.016, RH), 'arancio', smussa=0.005, seg=1))
        p.append(C.box_da(f'ala_dietro{s}', (x - 0.045, YC1 - 0.016, zb), (x + 0.045, YC1, RH), 'arancio', smussa=0.005, seg=1))
        p.append(C.box_da(f'anima{s}', (x - 0.008, YC0 + 0.016, zb), (x + 0.008, YC1 - 0.016, RH), 'arancio', smussa=0, seg=1))
        p.append(C.box_da(f'tappo{s}', (x - 0.05, YC0 - 0.005, RH), (x + 0.05, YC1 + 0.005, RH + 0.015), 'plastica_nera', smussa=0.005, seg=1))
        # base a terra con la piastra e i tasselli
        p.append(C.box_da(f'base{s}', (x - 0.05, YB, 0), (x + 0.05, RP / 2, zb), 'arancio', smussa=0.008, seg=1))
        # puntale e piastra affondano 3 mm nel pavimento: con i fondi sullo stesso piano di quello della base, i colori
        # si contendevano i pixel
        p.append(C.box_da(f'puntale{s}', (x - 0.055, YB - 0.012, -0.003), (x + 0.055, YB + 0.02, zb + 0.02), 'plastica_nera', smussa=0.006, seg=1))
        for y in (YB + 0.06, RP / 2 - 0.05):
            p.append(C.cil(f'tassello{s}{y}', 0.012, 0.01, (x + 0.065, y, 0.005), 'ferro_scuro', seg=6))
        p.append(C.box_da(f'piastra{s}', (x - 0.08, YB + 0.03, -0.003), (x + 0.08, RP / 2, 0.008), 'ferro_scuro', smussa=0.003, seg=1))
        # bracci a sbalzo con il fermo in punta
        for k, z in enumerate(LIVELLI):
            p.append(C.box_da(f'braccio{s}{k}', (x - 0.03, YB, z - SB / 2), (x + 0.03, YC0, z + SB / 2), 'arancio', smussa=0.006, seg=1))
            p.append(C.box_da(f'attacco{s}{k}', (x - 0.05, YC0 - 0.02, z - 0.07), (x + 0.05, YC0, z + SB / 2), 'arancio', smussa=0.005, seg=1))
            p.append(C.cil(f'fermo{s}{k}', 0.013, 0.05, (x, YB + 0.015, z + SB / 2 + 0.025), 'plastica_nera', seg=6))
    # controventi dietro, traversa in cima con la targa MATERIALI
    yc = YC1 + 0.008
    for z in (0.35, 2.15):
        p.append(C.box_da(f'corrente{z}', (-XC, yc - 0.008, z - 0.02), (XC, yc + 0.008, z + 0.02), 'arancio', smussa=0))
    lung = math.hypot(2 * XC, 1.8)
    ang = math.atan2(1.8, 2 * XC)
    for s in (-1, 1):
        p.append(C.box(f'diagonale{s}', (lung, 0.008, 0.035), (0, yc, 1.25), 'arancio', smussa=0, rot=(0, s * ang, 0)))
    p.append(C.box_da('traversa', (-XC - 0.05, YC0 - 0.005, RH + 0.015), (XC + 0.05, YC0 + 0.05, RH + 0.06), 'arancio', smussa=0.008, seg=1))
    p.append(C.box_da('targa', (-0.42, YC0 - 0.012, RH + 0.06), (0.42, YC0 + 0.003, RH + 0.22), 'giallo_sicurezza', smussa=0.01, seg=1))
    p.append(scritta('scritta', 'MATERIALI', 0.11, (0, YC0 - 0.014, RH + 0.14), DAVANTI, 'inchiostro'))

    xs = 0.89                          # le barre non escono dal modulo: due moduli affiancati si toccano
    ya, yz = YB + 0.03, YC0 - 0.012    # spazio utile sui bracci
    # base: lamiere distese, e due lamiere ritte appoggiate davanti ai bracci bassi
    for k in range(3):
        p.append(C.box_da(f'lamiera{k}', (-xs + 0.06 + k * 0.03, ya + k * 0.01, zb + k * 0.007), (xs - 0.05 - k * 0.04, yz - 0.02 + k * 0.005, zb + 0.006 + k * 0.007),
                          ['acciaio_zincato', 'ferro_medio', 'acciaio_zincato'][k], smussa=0.002, seg=1))
    for k, (x0, x1, mat) in enumerate(((-0.5, -0.02, 'acciaio_zincato'), (-0.24, 0.3, 'ferro_medio'))):
        alto = LIVELLI[0] - 0.04 - k * 0.06
        t = math.atan2(0.03, alto)
        p.append(C.box(f'lamiera_ritta{k}', (x1 - x0, 0.006, alto), ((x0 + x1) / 2, YB - 0.006 - k * 0.008 + 0.015, alto / 2), mat, smussa=0.002, seg=1, rot=(t, 0, 0)))
    # primo livello: tubi zincati
    z = LIVELLI[0] + SB / 2
    r = 0.025
    for k in range(5):
        y = ya + r + k * (2 * r + 0.004)
        p.append(_tubo_cavo(f'tubo{k}', r, 0.004, 1.74 - (k % 2) * 0.06, ((k % 3 - 1) * 0.03, y, z + r), 'acciaio_zincato', seg=10))
    for k in range(3):
        y = ya + 2 * r + 0.002 + k * (2 * r + 0.004)
        p.append(_tubo_cavo(f'tubo_su{k}', r, 0.004, 1.7 - k * 0.04, ((k - 1) * 0.04, y, z + r + 0.044), 'acciaio_zincato', seg=10))
    # secondo livello: tondini, quadri, angolari e piatti di ferro
    z = LIVELLI[1] + SB / 2
    for k in range(6):
        y = ya + 0.012 + k * 0.026
        p.append(C.cil(f'tondino{k}', 0.011, 1.76 - (k % 3) * 0.04, ((k % 2) * 0.03, y, z + 0.011), 'ferro_scuro' if k % 4 else 'ruggine', asse='X', seg=8))
    for k in range(3):
        y = ya + 0.16 + k * 0.03
        p.append(C.box_da(f'quadro{k}', (-xs + 0.02 + k * 0.03, y, z), (xs - 0.04, y + 0.024, z + 0.024), 'ferro_scuro', smussa=0.002, seg=1))
    for k in range(2):
        y = ya + 0.03 + k * 0.08
        p.append(C.box_da(f'angolare_a{k}', (-xs + 0.04, y, z + 0.024), (xs - 0.02, y + 0.045, z + 0.03), 'ferro_medio', smussa=0))
        p.append(C.box_da(f'angolare_b{k}', (-xs + 0.04, y, z + 0.03), (xs - 0.02, y + 0.006, z + 0.075), 'ferro_medio', smussa=0))
    p.append(C.box_da('piatto', (-xs + 0.1, ya + 0.17, z + 0.024), (xs - 0.08, ya + 0.24, z + 0.032), 'ruggine', smussa=0))
    # terzo livello: listelli di legno su due strati
    z = LIVELLI[2] + SB / 2
    for k in range(6):
        y = ya + k * 0.048
        p.append(C.box_da(f'listello{k}', (-xs + 0.03 * (k % 2), y, z), (xs - 0.03 * ((k + 1) % 2), y + 0.044, z + 0.032), 'legno_chiaro', smussa=0.004, seg=1))
    for k in range(4):
        y = ya + 0.024 + k * 0.06
        p.append(C.box_da(f'listello_su{k}', (-xs + 0.08, y, z + 0.032), (xs - 0.02, y + 0.044, z + 0.064), 'd10_faggio', smussa=0.004, seg=1))
    # quarto livello: tavole
    z = LIVELLI[3] + SB / 2
    for k in range(3):
        y0 = ya + (0.08 if k == 1 else 0.0) + k * 0.01
        p.append(C.box_da(f'tavola{k}', (-xs + 0.01 * k, y0, z + k * 0.026), (xs - 0.02 * k, y0 + 0.2, z + k * 0.026 + 0.025),
                          ['compensato', 'legno_chiaro', 'compensato'][k], smussa=0.005, seg=1))
    return C.unisci('D10_Rastrelliera', p, (0, 0, 0))


def _tubo_leva():
    t = _tubo_cavo('tubo', 0.024, 0.0045, 1.2, (0, 0, 0), 'acciaio_zincato', seg=12)
    return C.unisci('D10_Tubo', [t], (0, 0, 0))


# ---------------------------------------------------------------- carrello degli attrezzi
KX0, KX1, KXD = -0.58, 0.46, 0.14       # fianchi e divisorio fra cassetti e vano a giorno
KY0, KY1 = -0.25, 0.25
KZ0, KZ1 = 0.13, 0.92                   # fondo e cielo del mobile
FESSURE = [(0.835, 0.905), (0.755, 0.83), (0.65, 0.75), (0.53, 0.645), (0.36, 0.525), (0.155, 0.355)]
MOBILI = (0, 3, 1, 2, 4, 5)             # cassetti in ordine di nome: i primi due sono D10_Cassetto_1 e _2, quelli di prima
T = 0.02


def _frontale(nome, z0, z1, q, y=KY0):
    xi0, xi1 = KX0 + 0.023, KXD - 0.003
    q.append(C.box_da(nome, (xi0, y - 0.02, z0), (xi1, y, z1), 'rosso_sicurezza', smussa=0.005, seg=1))
    q.append(C.box_da(nome + '_maniglia', (xi0 + 0.06, y - 0.034, z1 - 0.026), (xi1 - 0.06, y - 0.016, z1 - 0.008), 'alluminio', smussa=0.005, seg=1))


def _carrello():
    p = []
    # ruote piroettanti
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = (KX0 + 0.08 if sx < 0 else KX1 - 0.08), sy * (KY1 - 0.07)
            p.append(C.cil(f'ruota{sx}{sy}', 0.048, 0.035, (x, y, 0.048), 'gomma_nera', asse='Y', seg=12))
            p.append(C.cil(f'mozzo{sx}{sy}', 0.022, 0.04, (x, y, 0.048), 'ferro_medio', asse='Y', seg=8))
            p.append(C.box_da(f'forcella{sx}{sy}', (x - 0.03, y - 0.026, 0.05), (x + 0.03, y + 0.026, 0.115), 'ferro_scuro', smussa=0.008, seg=1))
            p.append(C.box_da(f'piastra{sx}{sy}', (x - 0.045, y - 0.045, 0.115), (x + 0.045, y + 0.045, KZ0), 'ferro_scuro', smussa=0.004, seg=1))
    # mobile: fianchi, divisorio, fondo, cielo, schiena
    for nome, q0, q1 in (('fianco_sx', (KX0, KY0, KZ0), (KX0 + T, KY1, KZ1)), ('fianco_dx', (KX1 - T, KY0, KZ0), (KX1, KY1, KZ1)),
                         ('divisorio', (KXD - 0.01, KY0, KZ0), (KXD + 0.01, KY1, KZ1)), ('fondo', (KX0, KY0, KZ0), (KX1, KY1, KZ0 + T)),
                         ('cielo', (KX0, KY0, KZ1 - T), (KX1, KY1, KZ1)), ('schiena', (KX0, KY1 - T, KZ0), (KX1, KY1, KZ1))):
        p.append(C.box_da(nome, q0, q1, 'rosso_sicurezza', smussa=0.008, seg=1))
    # guide fra le fessure dei cassetti mobili (si vedono quando sono aperti)
    for i in MOBILI:
        z0, z1 = FESSURE[i]
        p.append(C.box_da(f'vano{i}', (KX0 + T, KY1 - T - 0.01, z0), (KXD - 0.01, KY1 - T, z1), 'ferro_scuro', smussa=0))
    for i, (z0, z1) in enumerate(FESSURE):
        if i not in MOBILI:
            _frontale(f'frontale{i}', z0, z1, p)
    # piano di lavoro di legno con il bordino
    p.append(C.box_da('piano', (KX0 - 0.02, KY0 - 0.03, KZ1), (KX1 + 0.02, KY1 + 0.02, KZ1 + 0.035), 'd10_faggio', smussa=0.01, seg=2))
    p.append(C.box_da('bordino', (KX0 - 0.02, KY1 - 0.0, KZ1 + 0.035), (KX1 + 0.02, KY1 + 0.02, KZ1 + 0.07), 'rosso_sicurezza', smussa=0.006, seg=1))
    # vano a giorno: ripiano, valigetta nera, latta d'olio e stracci
    p.append(C.box_da('ripiano', (KXD + 0.01, KY0 + 0.01, 0.52), (KX1 - T, KY1 - T, 0.54), 'rosso_sicurezza', smussa=0.004, seg=1))
    p.append(C.box_da('valigetta', (KXD + 0.03, -0.17, KZ0 + T), (KX1 - 0.04, 0.17, KZ0 + T + 0.15), 'plastica_nera', smussa=0.02, seg=2))
    p.append(C.box_da('valigetta_chiusura', (0.27, -0.177, 0.26), (0.33, -0.165, 0.29), 'ferro_medio', smussa=0.004, seg=1))
    p.append(C.cil('latta', 0.06, 0.16, (0.23, 0.02, 0.62), 'giallo_sicurezza', seg=12))
    p.append(_asta('beccuccio', (0.23, 0.02, 0.7), (0.23, -0.1, 0.8), 0.008, 'ferro_medio', seg=6))
    p.append(C.box('stracci', (0.13, 0.2, 0.07), (0.37, -0.03, 0.575), 'stoffa_blu', smussa=0.03, seg=2, rot=(0, 0, math.radians(10))))
    # maniglia di spinta sul fianco destro
    xm, zm = KX1 + 0.1, 0.84
    p.append(C.cil('maniglia', 0.016, 0.46, (xm, 0, zm), 'acciaio_anello', asse='Y', seg=10))
    for y in (-0.2, 0.2):
        p.append(C.cil(f'maniglia_braccio{y}', 0.013, 0.1, (KX1 + 0.05, y, zm), 'acciaio_anello', asse='X', seg=8))
        p.append(C.cil(f'maniglia_rosetta{y}', 0.024, 0.012, (KX1 + 0.006, y, zm), 'ferro_scuro', asse='X', seg=10))
    # sul piano: martello e chiave inglese
    zt = KZ1 + 0.035
    p.append(_asta('martello_manico', (-0.42, -0.12, zt + 0.014), (-0.12, -0.05, zt + 0.014), 0.013, 'legno_scuro', seg=8))
    p.append(C.box('martello_testa', (0.035, 0.11, 0.035), (-0.43, -0.12, zt + 0.0175), 'ferro_scuro', smussa=0.006, seg=1, rot=(0, 0, math.radians(13))))
    p.append(C.box('chiave', (0.22, 0.026, 0.008), (-0.12, 0.1, zt + 0.004), 'acciaio_anello', smussa=0.003, seg=1, rot=(0, 0, math.radians(-20))))
    for s in (-1, 1):
        a = math.radians(-20)
        p.append(C.cil(f'chiave_testa{s}', 0.024, 0.009, (-0.12 + s * 0.11 * math.cos(a), 0.1 + s * 0.11 * math.sin(a), zt + 0.0045), 'acciaio_anello', seg=10))
    carrello = C.unisci('D10_Carrello', p, (0, 0, 0))

    cassetti = []
    for n, i in enumerate(MOBILI):
        z0, z1 = FESSURE[i]
        q = []
        _frontale('frontale', z0, z1, q)
        xi0, xi1 = KX0 + T + 0.006, KXD - 0.016
        yi1 = KY1 - T - 0.015
        h = z1 - z0 - 0.015
        # il fondo entra 3 mm nel frontale e comincia 2 mm sopra le sponde: con il davanti e il sotto sugli stessi piani
        # delle sponde, il ferro e il rosso si contendevano i pixel
        q.append(C.box_da('fondo', (xi0, KY0 - 0.003, z0 + 0.006), (xi1, yi1, z0 + 0.012), 'ferro_scuro', smussa=0.002, seg=1))
        for nome, q0, q1 in (('sponda_sx', (xi0, KY0, z0 + 0.004), (xi0 + 0.008, yi1, z0 + h)), ('sponda_dx', (xi1 - 0.008, KY0, z0 + 0.004), (xi1, yi1, z0 + h)),
                             ('sponda_retro', (xi0, yi1 - 0.008, z0 + 0.004), (xi1, yi1, z0 + h))):
            q.append(C.box_da(nome, q0, q1, 'rosso_sicurezza', smussa=0.002, seg=1))
        q.append(C.box_da('tappetino', (xi0 + 0.008, KY0 + 0.005, z0 + 0.012), (xi1 - 0.008, yi1 - 0.008, z0 + 0.018), 'gomma_nera', smussa=0))
        zf = z0 + 0.018
        if i == 0:
            # chiavi fisse in fila, dalla più piccola alla più grande
            for k in range(6):
                x = xi0 + 0.06 + k * 0.095
                lung = 0.14 + k * 0.02
                q.append(C.box(f'chiave{k}', (0.018 + k * 0.002, lung, 0.006), (x, -0.06, zf + 0.003), 'acciaio_anello', smussa=0.002, seg=1))
                for s in (-1, 1):
                    q.append(C.cil(f'chiave{k}{s}', 0.018 + k * 0.002, 0.007, (x, -0.06 + s * lung / 2, zf + 0.0035), 'acciaio_anello', seg=8))
        elif i == 1:
            # bussole in fila sulla loro barretta e il cricchetto
            q.append(C.box_da('barretta', (xi0 + 0.04, -0.17, zf), (xi0 + 0.44, -0.14, zf + 0.008), 'rosso_etichetta', smussa=0))
            for k in range(7):
                q.append(C.cil(f'bussola{k}', 0.011 + k * 0.0018, 0.035, (xi0 + 0.07 + k * 0.055, -0.155, zf + 0.026), 'acciaio_anello', seg=8))
            q.append(_asta('cricchetto', (xi0 + 0.1, -0.02, zf + 0.012), (xi0 + 0.36, 0.06, zf + 0.012), 0.011, 'acciaio_anello', seg=6))
            q.append(C.cil('cricchetto_testa', 0.025, 0.02, (xi0 + 0.38, 0.065, zf + 0.012), 'acciaio_anello', seg=8))
        elif i == 2:
            # martello, lima e metro a nastro
            q.append(_asta('martello_manico', (xi0 + 0.05, -0.2, zf + 0.014), (xi0 + 0.33, -0.12, zf + 0.014), 0.013, 'legno_scuro', seg=8))
            q.append(C.box('martello_testa', (0.035, 0.11, 0.032), (xi0 + 0.35, -0.115, zf + 0.016), 'ferro_scuro', smussa=0.006, seg=1, rot=(0, 0, math.radians(16))))
            q.append(C.box_da('lima', (xi0 + 0.06, 0.0, zf), (xi0 + 0.36, 0.02, zf + 0.006), 'ferro_medio', smussa=0))
            q.append(C.box_da('lima_manico', (xi0 + 0.36, -0.002, zf), (xi0 + 0.45, 0.022, zf + 0.022), 'legno_chiaro', smussa=0.006, seg=1))
            q.append(C.cil('metro', 0.035, 0.03, (xi1 - 0.1, 0.1, zf + 0.015), 'giallo_sicurezza', seg=10))
        elif i == 4:
            # trapano a batteria e la scatola delle punte
            xt = xi0 + 0.16
            q.append(C.box_da('trapano_corpo', (xt - 0.04, -0.2, zf + 0.06), (xt + 0.04, -0.02, zf + 0.12), 'plastica_verde', smussa=0.02, seg=2))
            q.append(C.box_da('trapano_impugnatura', (xt - 0.025, -0.07, zf + 0.04), (xt + 0.025, -0.03, zf + 0.12), 'plastica_nera', smussa=0.012, seg=1))
            q.append(C.box_da('trapano_batteria', (xt - 0.04, -0.09, zf), (xt + 0.04, -0.01, zf + 0.045), 'plastica_nera', smussa=0.01, seg=1))
            q.append(C.cil('trapano_mandrino', 0.016, 0.05, (xt, -0.225, zf + 0.09), 'ferro_scuro', asse='Y', seg=8))
            q.append(C.box_da('scatola_punte', (xi1 - 0.2, -0.15, zf), (xi1 - 0.05, 0.05, zf + 0.04), 'plastica_rossa', smussa=0.008, seg=1))
        elif i == 5:
            # bomboletta, rotolo di nastro, scatola delle viti
            q.append(C.cil('bomboletta', 0.033, 0.19, (xi0 + 0.07, -0.15, zf + 0.095), 'plastica_blu', seg=10))
            q.append(C.cil('bomboletta_tappo', 0.025, 0.03, (xi0 + 0.07, -0.15, zf + 0.2), 'plastica_bianca', seg=10))
            q.append(C.cil('nastro', 0.05, 0.05, (xi0 + 0.2, -0.1, zf + 0.025), 'plastica_grigia', seg=12))
            q.append(C.cil('nastro_anima', 0.035, 0.052, (xi0 + 0.2, -0.1, zf + 0.025), 'cartone', seg=12))
            q.append(C.box_da('scatola_viti', (xi1 - 0.22, -0.05, zf), (xi1 - 0.05, 0.15, zf + 0.09), 'cartone', smussa=0.006, seg=1))
        else:
            # cacciaviti col manico colorato e un paio di pinze
            for k, mat in enumerate(('plastica_gialla', 'plastica_rossa', 'plastica_blu', 'plastica_gialla')):
                x = xi0 + 0.06 + k * 0.06
                q.append(_asta(f'manico{k}', (x, -0.2, zf + 0.016), (x, -0.08, zf + 0.016), 0.016, mat, seg=8))
                q.append(_asta(f'lama{k}', (x, -0.08, zf + 0.016), (x, 0.08 - k * 0.02, zf + 0.016), 0.005, 'acciaio_anello', seg=6))
            xp = xi1 - 0.15
            for s in (-1, 1):
                q.append(_asta(f'pinza{s}', (xp, -0.18, zf + 0.012), (xp + s * 0.035, 0.0, zf + 0.012), 0.011, 'rosso_etichetta', seg=6))
                q.append(_asta(f'becco{s}', (xp + s * 0.035, 0.0, zf + 0.01), (xp + s * 0.008, 0.1, zf + 0.01), 0.008, 'ferro_scuro', seg=6))
        c = C.unisci(f'D10_Cassetto_{n + 1}', q, (((KX0 + 0.023) + (KXD - 0.003)) / 2, KY0 - 0.01, (z0 + z1) / 2))
        C.figlio(c, carrello)
        cassetti.append(c)
    return carrello, cassetti


# ---------------------------------------------------------------- sgabello a vite
def _sgabello():
    p = []
    zs = 0.70
    p.append(C.cil('seduta', 0.17, 0.038, (0, 0, zs - 0.019), 'd10_faggio', seg=18, smussa=0.012))
    p.append(C.cil('piattello', 0.07, 0.018, (0, 0, zs - 0.047), 'ferro_scuro', seg=10))
    # vite con i filetti, dado e colonna
    p.append(C.cil('vite', 0.017, 0.2, (0, 0, zs - 0.15), 'acciaio_anello', seg=8))
    for k in range(4):
        p.append(C.cil(f'filetto{k}', 0.021, 0.008, (0, 0, zs - 0.09 - k * 0.032), 'acciaio_anello', seg=8))
    p.append(C.cil('dado', 0.034, 0.045, (0, 0, zs - 0.235), 'ferro_scuro', seg=6))
    p.append(C.cil('colonna', 0.028, 0.16, (0, 0, zs - 0.335), 'ferro_scuro', seg=10))
    # quattro gambe aperte con i piedini e l'anello poggiapiedi
    zc = zs - 0.39
    for k in range(4):
        a = math.radians(45 + 90 * k)
        c, s = math.cos(a), math.sin(a)
        p.append(_asta(f'gamba{k}', (0.02 * c, 0.02 * s, zc + 0.03), (0.185 * c, 0.185 * s, 0.015), 0.013, 'ferro_scuro', seg=6))
        p.append(C.cil(f'piedino{k}', 0.018, 0.016, (0.19 * c, 0.19 * s, 0.008), 'gomma_nera', seg=6))
    za = 0.17
    ra = 0.02 + (zc + 0.03 - za) / (zc + 0.015) * 0.165       # raggio delle gambe a quella quota
    p.append(_anello('anello', ra, 0.009, (0, 0, za), 'ferro_medio', seg=14, seg_tubo=5))
    return C.unisci('D10_Sgabello', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('D10 Arredi dell\'officina')
    scrivania = _scrivania()
    cassetti_s = _cassetti_scrivania(scrivania)
    sedia = _sedia()
    calendario = _calendario()
    rastrelliera = _rastrelliera()
    tubo = _tubo_leva()
    carrello, cassetti = _carrello()
    sgabello = _sgabello()
    radici = [scrivania, sedia, calendario, rastrelliera, tubo, carrello, sgabello]

    cont, banco = [], []
    YM = 0.35                          # faccia del muro di fondo nel plastico
    if contorno:
        cont = C.plastico(-3.75, -2.45, 3.7, YM, muri=('N', 'W'), alto=2.7, zoccolo=1.2)
        # un banco del falegname (D1), solo per l'anteprima
        import d1_banco_falegname as D1
        d1 = D1.costruisci(contorno=False)
        banco = [d1['radici'][0]] + list(d1['radici'][0].children)
        cont += banco
        C.collezione('D10 Arredi dell\'officina')

    y1, y2 = cassetti[0].location.y, cassetti[1].location.y
    yc = [c.location.y for c in cassetti]
    ys = [c.location.y for c in cassetti_s]

    def posa():
        rastrelliera.location = (-2.82, YM - RP / 2, 0)
        tubo.location = (-1.76, YM - 0.12, 0.6)
        tubo.rotation_euler = (0, math.radians(-74), math.radians(8))
        carrello.location = (-0.95, YM - 0.3, 0)
        cassetti[0].location.y = y1 - 0.3
        cassetti[1].location.y = y2 - 0.16
        scrivania.location = (2.6, YM - SP / 2 - 0.02, 0)
        sedia.location = (2.35, YM - 0.95, 0)
        sedia.rotation_euler.z = math.radians(160)
        calendario.location = (3.2, YM, 1.42)
        if banco:
            banco[0].location = (0.85, -1.6, 0)
        sgabello.location = (0.2, -2.25, 0)

    def posa_aperto():
        posa()
        # la scrivania con tutti i cassetti aperti e, accanto, il carrello con i suoi sei cassetti aperti a scalare
        for c, y, d in zip(cassetti_s, ys, (0.16, 0.3, 0.44, 0.3)):
            c.location.y = y - d
        carrello.location = (1.05, YM - 0.42, 0)
        for c, y, i in zip(cassetti, yc, MOBILI):
            c.location.y = y - (0.08, 0.14, 0.2, 0.26, 0.32, 0.38)[i]
        sedia.location = (-3.0, -1.2, 0)
        if banco:
            banco[0].location = (-1.2, -1.6, 0)
        sgabello.location = (-2.0, -2.0, 0)

    tutti = radici + cassetti + cassetti_s + cont
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'pezzi': {**{f'cassetto_{k + 1}': c for k, c in enumerate(cassetti)},
                  **{f'cassetto_scrivania_{k + 1}': c for k, c in enumerate(cassetti_s[:3])}, 'cassetto_centrale': cassetti_s[3]},
        'viste': [dict(nome='', azimut=22, quota=20, lente=45, posa=posa, inquadra=tutti, margine=0.96, lato=(1400, 1000)),
                  dict(nome='aperto', azimut=14, quota=46, lente=45, posa=posa_aperto, inquadra=[scrivania, carrello] + cassetti + cassetti_s,
                       margine=0.92, lato=(1400, 900))],
    }
