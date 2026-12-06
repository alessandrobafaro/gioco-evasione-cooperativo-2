# D10 · Arredi dell'officina: scrivania e sedia del capo d'arte, calendario, rastrelliera dei materiali, scaffale delle
# scorte, carrello degli attrezzi del tecnico, cassone dei pezzi finiti, sgabello dei banchi.
# Dalla pianta (Officina, Ala D): la scrivania 1,40 × 0,70 m sta dentro la gabbia degli attrezzi (D3), contro la rete,
# con la sedia davanti: il capo d'arte ci siede guardando l'officina; la rastrelliera a bracci (1,00 × 0,50 m) e lo
# scaffale (1,20 × 0,42 m) contro il muro ovest; il carrello del tecnico nell'angolo sud-ovest; il cassone sotto le
# inferriate del corridoio; uno sgabello tondo Ø 0,34 m davanti a ogni banco (D1).
# Niente di quello che sta sopra o dentro questi mobili è disegnato: il registro, gli attrezzi, i listelli, le tavole,
# le scatole e i barattoli sono oggetti del gioco (gioco/dati/oggetti.json, modelli L24 e L25), nei loro posti.
#
# Oggetti per il gioco (radici separate, tutte esportate nell'origine; davanti verso -Y):
#   D10_Scrivania    scrivania di lamiera grigia 1,40 × 0,70 m, piano a 0,76 m; chi ci siede sta sul lato -Y, la
#                    cassettiera è a destra. Sopra, fissi: il telefono col filo e la lampada a braccio avvitata al piano.
#                    Origine a terra al centro dell'ingombro. Fissa.
#     D10_CassettoScrivania_1…3  figli: i tre cassetti della cassettiera, dall'alto in basso (1 con la serratura).
#                    Scatole vuote, aperte in alto. Origine al centro del frontale chiuso: si aprono scorrendo verso -Y
#                    da 0 a 0,50 m.
#     D10_CassettoCentrale       figlio: il cassetto basso sotto il piano, vuoto. Origine al centro del frontale chiuso:
#                    si apre scorrendo verso -Y da 0 a 0,40 m.
#   D10_Sedia        sedia del capo d'arte, di tubo e similpelle (0,44 × 0,46 m, h 0,90): origine a terra al centro;
#                    lo schienale è verso +Y (alla scrivania si gira di 180°)
#   D10_Calendario   calendario da muro generico, 0,30 × 0,46 m: origine sul muro (piano y = 0) al centro del retro,
#                    sporge verso -Y; si appende con il centro a circa 1,45 m
#   D10_Rastrelliera un modulo di rastrelliera a bracci a sbalzo 1,00 × 0,50 m, h 2,50 m con la targa MATERIALI;
#                    il retro (+Y) va contro il muro. Vuota: i listelli e le tavole sono oggetti, sui bracci. Fissa.
#   D10_Tubo         tubo d'acciaio Ø 48 mm lungo 1,20 m, da raccogliere (fa da leva): origine al centro, asse lungo X,
#                    appoggiato sul piano XY (il fondo del tubo sta a z = -0,024). Non è in officina.
#   D10_Carrello     carrello rosso da officina su ruote, 1,18 × 0,56 m, h 0,99 m: sei cassetti a sinistra, vano a
#                    giorno con un ripiano a destra, maniglia di spinta sul fianco +X, piano di lavoro di legno
#     D10_Cassetto_1…6  figli: i sei cassetti, tutti apribili e vuoti (il tappetino di gomma sul fondo). Origine al
#                    centro del frontale chiuso: si aprono scorrendo verso -Y da 0 a 0,40 m.
#   D10_Sgabello     sgabello a vite dei banchi: seduta tonda di legno Ø 0,34 m a 0,70 m, quattro gambe con
#                    l'anello poggiapiedi; origine a terra al centro. Fisso (la vite non si anima).
#   D10_Scaffale     scaffale di lamiera zincata 1,20 × 0,42 m, h 1,80, quattro ripiani (a 0,10, 0,55, 1,00, 1,45 m)
#                    e il cielo; vuoto. Origine a terra al centro, il retro (+Y) contro il muro. Fisso.
#   D10_Cassone      cassone di legno dei pezzi finiti, 0,90 × 0,60 m, alto 0,60 (sotto il davanzale delle
#                    inferriate), con la scritta PEZZI FINITI. Origine a terra al centro.
#     D10_CoperchioCassone  figlio: il coperchio, perno sulle cerniere dietro (y = +0,29, z = 0,60): si apre ruotando
#                    su X da 0 a -100°. Il gioco lo tiene chiuso (i pezzi finiti non si vedono).
import math
import bpy
import bmesh
from mathutils import Vector
import comune as C

NOME = 'D10-officina-arredi'

C.colori({
    'd10_piano':    ('#5F7469', 0.55, 0),     # linoleum del piano della scrivania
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
SL, SP, SH = 1.40, 0.70, 0.76


SX0, SX1 = 0.20, SL / 2 - 0.02          # cassettiera della scrivania
CASSETTI_SCRIVANIA = ((0.53, 0.69), (0.33, 0.51), (0.07, 0.31))
CX0, CX1 = -SL / 2 + 0.1, SX0 - 0.1      # cassetto centrale, sotto il piano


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
        xm = (x0 + x1) / 2
        q.append(C.box_da('maniglia', (xm - 0.09, -b - 0.012, z1 - 0.045), (xm + 0.09, -b + 0.005, z1 - 0.02), 'ferro_scuro', smussa=0.006, seg=1))
        q.append(C.box_da('cartellino', (xm - 0.05, -b + 0.002, z1 - 0.09), (xm + 0.05, -b + 0.006, z1 - 0.06), 'targhetta', smussa=0))
        if k == 0:
            q.append(C.cil('serratura', 0.012, 0.012, (x1 - 0.05, -b - 0.001, 0.665), 'ottone', asse='Y', seg=10))
        xi0, xi1, yi0, yi1 = x0 + 0.03, x1 - 0.03, -b + 0.02, b - 0.06
        zb = z0 + 0.012
        _cassa('cassa', xi0, xi1, yi0, yi1, zb, z1 - 0.03, q)
        c = C.unisci(f'D10_CassettoScrivania_{k + 1}', q, ((x0 + x1) / 2, -b + 0.0125, (z0 + z1) / 2))
        C.figlio(c, scrivania)
        out.append(c)
    # cassetto centrale, basso, sotto il piano
    q = []
    q.append(C.box_da('frontale', (CX0, -b + 0.015, zp - 0.095), (CX1, -b + 0.03, zp - 0.026), 'grigio_armadio', smussa=0.005, seg=1))
    xm = (CX0 + CX1) / 2
    q.append(C.box_da('maniglia', (xm - 0.09, -b + 0.0, zp - 0.07), (xm + 0.09, -b + 0.015, zp - 0.05), 'ferro_scuro', smussa=0.005, seg=1))
    zb = zp - 0.088
    _cassa('cassa', CX0 + 0.015, CX1 - 0.015, -b + 0.03, b - 0.08, zb, zp - 0.035, q, sp=0.008)
    c = C.unisci('D10_CassettoCentrale', q, (xm, -b + 0.0225, zp - 0.0605))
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
                         ('guscio_fascia_sx', (-a + 0.05, -b + 0.03, zg), (CX0, -b + 0.05, zc)), ('guscio_fascia_dx', (CX1, -b + 0.03, zg), (x0, -b + 0.05, zc))):
        p.append(C.box_da(nome, q0, q1, 'grigio_armadio', smussa=0.003, seg=1))
    for nome, q0, q1 in (('zoccolo_dx', (x0 + 0.01, -b + 0.04, 0), (x1 - 0.01, b - 0.04, 0.05)), ('zoccolo_sx', (-a + 0.015, -b + 0.04, 0), (-a + 0.055, b - 0.04, 0.05))):
        p.append(C.box_da(nome, q0, q1, 'ferro_scuro', smussa=0.006, seg=1))

    # sul piano, fissi: il telefono e la lampada (il registro degli attrezzi è un oggetto del gioco: la lampada lo
    # illumina, a sinistra del centro)
    zs = SH
    xr, yr = -0.22, -0.1
    # telefono da tavolo con la cornetta e il filo
    xt, yt = 0.45, 0.14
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
RL, RP, RH = 1.00, 0.50, 2.30          # modulo, profondità, cima dei montanti
XC = 0.42                              # asse dei montanti: i listelli (1,20 m, in gioco 1,01) e le tavole poggiano su tutti e due i bracci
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
    # vano a giorno con il ripiano
    p.append(C.box_da('ripiano', (KXD + 0.01, KY0 + 0.01, 0.52), (KX1 - T, KY1 - T, 0.54), 'rosso_sicurezza', smussa=0.004, seg=1))
    # maniglia di spinta sul fianco destro
    xm, zm = KX1 + 0.1, 0.84
    p.append(C.cil('maniglia', 0.016, 0.46, (xm, 0, zm), 'acciaio_anello', asse='Y', seg=10))
    for y in (-0.2, 0.2):
        p.append(C.cil(f'maniglia_braccio{y}', 0.013, 0.1, (KX1 + 0.05, y, zm), 'acciaio_anello', asse='X', seg=8))
        p.append(C.cil(f'maniglia_rosetta{y}', 0.024, 0.012, (KX1 + 0.006, y, zm), 'ferro_scuro', asse='X', seg=10))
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
        # delle sponde, il ferro e il rosso si contendevano i pixel; per lo stesso motivo i suoi fianchi e il suo retro
        # stanno 3 mm dentro le sponde (spesse 8 mm), non sulle loro facce di fuori
        q.append(C.box_da('fondo', (xi0 + 0.003, KY0 - 0.003, z0 + 0.006), (xi1 - 0.003, yi1 - 0.003, z0 + 0.012), 'ferro_scuro', smussa=0.002, seg=1))
        for nome, q0, q1 in (('sponda_sx', (xi0, KY0, z0 + 0.004), (xi0 + 0.008, yi1, z0 + h)), ('sponda_dx', (xi1 - 0.008, KY0, z0 + 0.004), (xi1, yi1, z0 + h)),
                             ('sponda_retro', (xi0, yi1 - 0.008, z0 + 0.004), (xi1, yi1, z0 + h))):
            q.append(C.box_da(nome, q0, q1, 'rosso_sicurezza', smussa=0.002, seg=1))
        q.append(C.box_da('tappetino', (xi0 + 0.008, KY0 + 0.005, z0 + 0.012), (xi1 - 0.008, yi1 - 0.008, z0 + 0.018), 'gomma_nera', smussa=0))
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


# ---------------------------------------------------------------- scaffale delle scorte
FL, FP, FH = 1.20, 0.42, 1.80
RIPIANI = (0.10, 0.55, 1.00, 1.45)


def _scaffale():
    p = []
    a, b = FL / 2, FP / 2
    # montanti ad angolo con i fori, piedini
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (a - 0.02), sy * (b - 0.02)
            p.append(C.box_da(f'montante{sx}{sy}', (x - 0.02, y - 0.02, 0.008), (x + 0.02, y + 0.02, FH), 'acciaio_zincato', smussa=0.003, seg=1))
            p.append(C.box_da(f'piedino{sx}{sy}', (x - 0.025, y - 0.025, 0), (x + 0.025, y + 0.025, 0.01), 'plastica_nera', smussa=0.003, seg=1))
            for k in range(14):
                z = 0.2 + k * 0.11
                p.append(C.box_da(f'foro{sx}{sy}{k}', (x - 0.006, y - sy * 0.0215, z), (x + 0.006, y - sy * 0.019, z + 0.03), 'ferro_scuro', smussa=0))
    # ripiani di lamiera col bordo piegato, e il cielo
    for k, z in enumerate(RIPIANI + (FH - 0.03,)):
        p.append(C.box_da(f'ripiano{k}', (-a + 0.004, -b + 0.004, z), (a - 0.004, b - 0.004, z + 0.02), 'acciaio_zincato', smussa=0.004, seg=1))
        p.append(C.box_da(f'bordo{k}', (-a + 0.04, -b - 0.004, z - 0.03), (a - 0.04, -b + 0.012, z + 0.02), 'acciaio_zincato', smussa=0.003, seg=1))
    # crociera dietro, per la stabilità
    lung = math.hypot(FL - 0.08, FH - 0.2)
    ang = math.atan2(FH - 0.2, FL - 0.08)
    for s in (-1, 1):
        p.append(C.box(f'crociera{s}', (lung, 0.006, 0.025), (0, b - 0.012, FH / 2), 'ferro_medio', smussa=0, rot=(0, s * ang, 0)))
    return C.unisci('D10_Scaffale', p, (0, 0, 0))


# ---------------------------------------------------------------- cassone dei pezzi finiti
OL, OP, OH = 0.90, 0.60, 0.60


def _cassone():
    p = []
    a, b, h = OL / 2, OP / 2, OH - 0.03
    # fondo, quattro fianchi a doghe con i listelli d'angolo, piedini
    p.append(C.box_da('fondo', (-a + 0.02, -b + 0.02, 0.06), (a - 0.02, b - 0.02, 0.08), 'compensato', smussa=0.003, seg=1))
    for k in range(3):
        z0 = 0.06 + k * 0.17
        z1 = z0 + 0.16
        for nome, q0, q1 in (('davanti', (-a + 0.02, -b, z0), (a - 0.02, -b + 0.02, z1)), ('dietro', (-a + 0.02, b - 0.02, z0), (a - 0.02, b, z1)),
                             ('sx', (-a, -b + 0.02, z0), (-a + 0.02, b - 0.02, z1)), ('dx', (a - 0.02, -b + 0.02, z0), (a, b - 0.02, z1))):
            p.append(C.box_da(f'doga_{nome}{k}', q0, q1, 'legno_chiaro', smussa=0.004, seg=1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (a - 0.02), sy * (b - 0.02)
            p.append(C.box_da(f'angolo{sx}{sy}', (x - 0.025, y - 0.025, 0.05), (x + 0.025, y + 0.025, h), 'legno_scuro', smussa=0.005, seg=1))
            p.append(C.box_da(f'piede{sx}{sy}', (x - 0.03, y - 0.03, 0), (x + 0.03, y + 0.03, 0.06), 'legno_scuro', smussa=0.006, seg=1))
    # scritta a stampo sul davanti, 2,4 mm fuori dalle doghe
    p.append(scritta('scritta', 'PEZZI FINITI', 0.07, (0, -b - 0.0024, 0.3), DAVANTI, 'inchiostro'))
    cassone = C.unisci('D10_Cassone', p, (0, 0, 0))
    q = [C.box_da('coperchio', (-a - 0.01, -b - 0.01, h), (a + 0.01, b + 0.01, OH), 'legno_chiaro', smussa=0.006, seg=1)]
    for x in (-a + 0.12, a - 0.12):
        q.append(C.box_da(f'traverso{x}', (x - 0.035, -b, OH), (x + 0.035, b, OH + 0.015), 'legno_scuro', smussa=0.004, seg=1))
        q.append(C.cil(f'cerniera{x}', 0.012, 0.08, (x, b + 0.012, h), 'ferro_medio', asse='X', seg=8))
    q.append(C.box_da('maniglia', (-0.08, -b - 0.035, OH - 0.02), (0.08, -b - 0.01, OH - 0.004), 'ferro_scuro', smussa=0.005, seg=1))
    coperchio = C.unisci('D10_CoperchioCassone', q, (0, b, h))
    C.figlio(coperchio, cassone)
    return cassone, coperchio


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
    scaffale = _scaffale()
    cassone, coperchio = _cassone()
    radici = [scrivania, sedia, calendario, rastrelliera, tubo, carrello, sgabello, scaffale, cassone]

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
        scaffale.location = (-3.0, -1.3, 0)
        scaffale.rotation_euler.z = math.radians(-90)
        cassone.location = (2.4, -1.9, 0)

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
        coperchio.rotation_euler.x = math.radians(-100)

    tutti = radici + cassetti + cassetti_s + [coperchio] + cont
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'pezzi': {'coperchio_cassone': coperchio, **{f'cassetto_{k + 1}': c for k, c in enumerate(cassetti)},
                  **{f'cassetto_scrivania_{k + 1}': c for k, c in enumerate(cassetti_s[:3])}, 'cassetto_centrale': cassetti_s[3]},
        'viste': [dict(nome='', azimut=22, quota=20, lente=45, posa=posa, inquadra=tutti, margine=0.96, lato=(1400, 1000)),
                  dict(nome='aperto', azimut=14, quota=46, lente=45, posa=posa_aperto, inquadra=[scrivania, carrello, cassone, coperchio] + cassetti + cassetti_s,
                       margine=0.92, lato=(1400, 900))],
    }
