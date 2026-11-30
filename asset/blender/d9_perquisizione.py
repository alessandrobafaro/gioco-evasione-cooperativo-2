# D9 · Stanza di perquisizione (Ala D, fra la sala visite e il corridoio; 3,50 × 7,60 m). Il detenuto che torna dal
# colloquio passa di qui: sale sulla pedana con le impronte, l'agente lo controlla con il metal detector a mano e gli
# fa vuotare le tasche nelle vaschette grigie sul bancone d'acciaio. Quello che si porta via va nascosto prima.
# Dalla pianta: bancone 0,90 × 0,60 m, panca 2,00 × 0,45 m lungo il muro. La pedana (0,80 × 0,80 m) in pianta non c'è:
# il rettangolo tratteggiato 1,50 × 1,10 vicino è il tappeto dell'angolo bambini (D5), nella sala visite.
#
# Oggetti per il gioco (un kit: tutte le radici esportate nell'origine):
#   D9_Bancone        tavolo d'acciaio alto 0,90 m: origine a terra al centro, alzatina dietro (+Y), l'agente sta a -Y.
#                     Sopra: due vaschette impilate, una con cintura, portafoglio e sigarette, la scatola dei guanti di
#                     lattice e il registro aperto con la penna; sul ripiano sotto una scatola di cartone.
#   D9_Vaschetta      una vaschetta da raccogliere e spostare (0,40 × 0,28 × 0,075 m): origine al centro dell'ingombro,
#                     appoggiata sul piano XY; sul bancone va a z = 0,90 + 0,0375.
#   D9_Panca          panca 2,00 × 0,45 m con lo schienale a muro e l'appendiabiti a sei ganci sopra (fuso nella panca):
#                     origine a terra al centro, il muro a +Y (y = 0,225).
#   D9_Pedana         pedana di gomma 0,80 × 0,80 × 0,04 m con le due impronte gialle: origine a terra al centro,
#                     chi ci sale guarda verso -Y (le punte delle impronte).
#   D9_MetalDetector  metal detector a mano (44 cm): paletta, collo con la lucina verde e il tasto, impugnatura di
#                     gomma e laccetto. Da raccogliere: origine al centro dell'ingombro, adagiato sul piano XY con la
#                     paletta verso +X e la lucina verso +Z; appoggiato va a z = 0,021.
# Nessuna parte mobile.
import math
import bpy, bmesh
from mathutils import Matrix, Vector
import comune as C

NOME = 'D9-perquisizione'
BW, BD, BH = 0.90, 0.60, 0.90          # bancone
VW, VD, VH = 0.40, 0.28, 0.075         # vaschetta (misure in alto, sul bordo)
PW, PD, PS = 2.00, 0.45, 0.45          # panca: lunghezza, profondità, altezza della seduta
DW, DD, DH = 0.80, 0.80, 0.04          # pedana

C.colori({
    'd9_vaschetta': ('#78818B', 0.45, 0),
    'd9_guanti':    ('#8FC3E8', 0.60, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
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


def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva: per ganci, cordini e laccetti."""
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


def lastra(nome, punti, z0, z1, mat, smussa=0.0, seg=2):
    """Prisma verticale dal poligono punti [(x, y), ...] (piano XY) fra le quote z0 e z1."""
    bm = bmesh.new()
    a = [bm.verts.new((x, y, z0)) for x, y in punti]
    b = [bm.verts.new((x, y, z1)) for x, y in punti]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(punti)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


def faccia(nome, punti, z, mat):
    """Faccia piatta orizzontale alla quota z, rivolta in alto: punti [(x, y), ...] (le impronte disegnate)."""
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, y, z)) for x, y in punti])
    bm.normal_update()
    if f.normal.z < 0:
        f.normal_flip()
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def ovale(cx, cy, rx, ry, n=14, a0=0.0, a1=2 * math.pi):
    return [(cx + rx * math.cos(a0 + (a1 - a0) * k / n), cy + ry * math.sin(a0 + (a1 - a0) * k / n)) for k in range(n)]


def stadio(x0, x1, r, n=7):
    """Contorno a pista (due mezzi cerchi di raggio r uniti da due rette), lungo X da x0 a x1, centrato su y = 0."""
    pts = []
    for k in range(n + 1):
        a = -math.pi / 2 + math.pi * k / n
        pts.append((x1 - r + r * math.cos(a), r * math.sin(a)))
    for k in range(n + 1):
        a = math.pi / 2 + math.pi * k / n
        pts.append((x0 + r + r * math.cos(a), r * math.sin(a)))
    return pts


def vasca(nome, w, d, h, loc, mat, sp=0.006, svasa=0.012, smussa=0.006, seg=2):
    """Vaschetta aperta: bordo in alto w × d, fondo più stretto di svasa per lato, pareti spesse sp.
    loc è il centro del fondo, a terra."""
    bm = bmesh.new()
    def rett(a, b, z):
        return [bm.verts.new((s * a, t * b, z)) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    fe = rett(w / 2 - svasa, d / 2 - svasa, 0)              # fondo, fuori
    be = rett(w / 2, d / 2, h)                              # bordo, fuori
    bi = rett(w / 2 - sp, d / 2 - sp, h)                    # bordo, dentro
    fi = rett(w / 2 - svasa - sp, d / 2 - svasa - sp, sp)   # fondo, dentro
    bm.faces.new(fe[::-1])
    bm.faces.new(fi)
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((fe[i], fe[j], be[j], be[i]))
        bm.faces.new((be[i], be[j], bi[j], bi[i]))
        bm.faces.new((bi[i], bi[j], fi[j], fi[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, loc, (0, 0, 0), smussa, seg)


def centra(ob, M=None):
    """Applica M alla mesh, porta l'origine al centro dell'ingombro e l'oggetto nell'origine.
    Restituisce la quota a cui va messo per stare appoggiato a terra."""
    if M is not None:
        ob.data.transform(M)
    vs = [v.co for v in ob.data.vertices]
    lo = Vector([min(v[i] for v in vs) for i in range(3)])
    hi = Vector([max(v[i] for v in vs) for i in range(3)])
    c = (lo + hi) / 2
    ob.data.transform(Matrix.Translation(-c))
    ob.location = (0, 0, 0)
    return c.z - lo.z


# ---------------------------------------------------------------- bancone
def _registro(p, x, y, z, ang):
    """Registro aperto appoggiato in piano, con la penna; (x, y, z) è il centro sotto la copertina."""
    rz = math.radians(ang)
    c, s = math.cos(rz), math.sin(rz)
    def q(u, v, h):
        return (x + u * c - v * s, y + u * s + v * c, z + h)
    rot = (0, 0, rz)
    p.append(C.box('reg_copertina', (0.36, 0.25, 0.008), q(0, 0, 0.004), 'cartella_rossa', smussa=0.003, seg=1, rot=rot))
    for k in (-1, 1):
        p.append(C.box(f'reg_pagine{k}', (0.172, 0.236, 0.012), q(k * 0.088, 0, 0.012), 'carta', smussa=0.005, seg=2, rot=rot))
        for j in range(5 if k < 0 else 6):
            p.append(C.box(f'reg_riga{k}{j}', (0.13, 0.005, 0.002), q(k * 0.09, (0.05 if k < 0 else 0.085) - j * 0.03, 0.0185), 'inchiostro', smussa=0, rot=rot))
    p.append(scritta('reg_titolo', 'PERQUISIZIONI', 0.02, q(-0.088, 0.088, 0.0186), rot, 'rosso_etichetta'))
    pen = C.cil('reg_penna', 0.0055, 0.14, q(0.1, -0.07, 0.024), 'plastica_blu', asse='X', seg=8)
    pen.rotation_euler = (0, math.radians(90), rz + math.radians(30))
    p.append(pen)


def _guanti(p, x, y, z):
    """Scatola dei guanti di lattice con il guanto che esce dalla fessura in alto."""
    w, d, h = 0.24, 0.125, 0.09
    p.append(C.box('scatola_guanti', (w, d, h), (x, y, z + h / 2), 'bianco_smalto', smussa=0.008, seg=2))
    p.append(C.box('fascia_guanti', (w + 0.004, d + 0.004, 0.03), (x, y, z + 0.035), 'plastica_blu', smussa=0.004, seg=1))
    p.append(scritta('scritta_guanti', 'GUANTI', 0.022, (x, y - d / 2 - 0.0035, z + 0.035), (math.pi / 2, 0, 0), 'bianco_smalto'))
    p.append(faccia('fessura', ovale(x, y, 0.075, 0.03, n=14), z + h + 0.001, 'ferro_scuro'))
    # il guanto tirato fuori a metà: un cuscinetto e tre dita afflosciate
    p.append(C.sfera('guanto', 0.03, (x + 0.01, y, z + h + 0.012), 'd9_guanti', seg=10, scala=(1.5, 0.8, 0.6)))
    for k, (dx, a) in enumerate(((-0.022, -35), (0.0, -55), (0.022, -75))):
        dito = C.sfera(f'dito{k}', 0.03, (x + 0.045 + dx * 0.3, y - 0.012 + dx, z + h + 0.014), 'd9_guanti', seg=8, scala=(1, 0.28, 0.25))
        dito.rotation_euler = (0, math.radians(-15), math.radians(a))
        p.append(dito)


def _vaschetta_piena(p, x, y, z):
    """Vaschetta con quello che il detenuto ha vuotato dalle tasche: cintura arrotolata, portafoglio, sigarette."""
    p.append(vasca('vasca_piena', VW, VD, VH, (x, y, z), 'd9_vaschetta', seg=1))
    zf = z + 0.006
    p.append(C._oggetto('cintura', C._toro(0.055, 0.011, 14, 6, 0.5), 'similpelle', (x - 0.08, y + 0.02, zf + 0.006), (0, 0, 0), 0, 1))
    p.append(C.box('fibbia', (0.035, 0.03, 0.008), (x - 0.08, y - 0.04, zf + 0.012), 'acciaio_anello', smussa=0.003, seg=1))
    p.append(C.box('portafoglio', (0.1, 0.085, 0.02), (x + 0.06, y + 0.04, zf + 0.01), 'similpelle', smussa=0.006, seg=2, rot=(0, 0, math.radians(12))))
    p.append(C.box('sigarette', (0.055, 0.088, 0.022), (x + 0.1, y - 0.06, zf + 0.011), 'bianco_smalto', smussa=0.004, seg=1, rot=(0, 0, math.radians(-20))))
    p.append(C.box('sigarette_tappo', (0.057, 0.03, 0.024), (x + 0.1 + 0.03 * math.sin(math.radians(20)), y - 0.06 + 0.03 * math.cos(math.radians(20)), zf + 0.011),
                   'plastica_rossa', smussa=0.004, seg=1, rot=(0, 0, math.radians(-20))))


def _bancone():
    p = []
    a, b = BW / 2, BD / 2
    # piano d'acciaio con l'alzatina dietro e il grembiule davanti
    p.append(C.box_da('piano', (-a, -b, BH - 0.04), (a, b, BH), 'inox', smussa=0.01, seg=2))
    p.append(C.box_da('alzatina', (-a, b - 0.03, BH), (a, b, BH + 0.09), 'inox', smussa=0.01, seg=2))
    p.append(C.box_da('grembiule', (-a + 0.03, -b + 0.01, BH - 0.12), (a - 0.03, -b + 0.03, BH - 0.04), 'inox', smussa=0.006, seg=1))
    # gambe a tubo quadro con i piedini e il ripiano sotto
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (a - 0.045), sy * (b - 0.045)
            p.append(C.box_da(f'gamba{sx}{sy}', (x - 0.02, y - 0.02, 0.025), (x + 0.02, y + 0.02, BH - 0.04), 'inox', smussa=0.006, seg=1))
            p.append(C.cil(f'piede{sx}{sy}', 0.022, 0.025, (x, y, 0.0125), 'gomma_nera', seg=8))
    p.append(C.box_da('ripiano', (-a + 0.03, -b + 0.03, 0.17), (a - 0.03, b - 0.03, 0.2), 'inox', smussa=0.008, seg=1))
    p.append(C.box_da('scatolone', (-0.36, -0.18, 0.2), (-0.02, 0.2, 0.42), 'cartone', smussa=0.008, seg=1))
    p.append(C.box_da('nastro', (-0.36, -0.03, 0.416), (-0.02, 0.03, 0.422), 'cartella_gialla', smussa=0, seg=1))
    # sul piano: due vaschette vuote impilate (dietro a sinistra) e una piena (davanti)
    z = BH
    p.append(vasca('vasca_sotto', VW, VD, VH, (-0.21, 0.12, z), 'd9_vaschetta', seg=1))
    p.append(vasca('vasca_sopra', VW, VD, VH, (-0.21, 0.12, z + 0.02), 'd9_vaschetta', seg=1))
    _vaschetta_piena(p, -0.215, -0.15, z)
    _guanti(p, 0.27, 0.18, z)
    _registro(p, 0.22, -0.1, z, -8)
    return C.unisci('D9_Bancone', p, (0, 0, 0))


def _vaschetta():
    v = vasca('vasca', VW, VD, VH, (0, 0, 0), 'd9_vaschetta')
    ob = C.unisci('D9_Vaschetta', [v], (0, 0, 0))
    centra(ob)
    return ob


# ---------------------------------------------------------------- panca con l'appendiabiti
def _panca():
    p = []
    a, b = PW / 2, PD / 2
    zs = PS
    # telaio di tubo quadro: tre coppie di gambe, traversi sotto la seduta e un correntino basso
    for x in (-a + 0.06, 0.0, a - 0.06):
        for y in (-b + 0.05, b - 0.07):
            p.append(C.box_da(f'gamba{x}{y}', (x - 0.02, y - 0.02, 0), (x + 0.02, y + 0.02, zs - 0.035), 'ferro_scuro', smussa=0.006, seg=1))
        p.append(C.box_da(f'traverso{x}', (x - 0.02, -b + 0.03, zs - 0.075), (x + 0.02, b - 0.05, zs - 0.035), 'ferro_scuro', smussa=0.006, seg=1))
        p.append(C.box_da(f'piedino{x}', (x - 0.025, -b + 0.025, 0.07), (x + 0.025, b - 0.045, 0.1), 'ferro_scuro', smussa=0.006, seg=1))
    # tre listoni di legno della seduta
    for k, y in enumerate((-0.14, 0.0, 0.14)):
        p.append(C.box_da(f'listone{k}', (-a, y - 0.065, zs - 0.035), (a, y + 0.065, zs), 'legno_chiaro', smussa=0.012, seg=1))
    # schienale a muro
    p.append(C.box_da('schienale', (-a, b - 0.03, 0.62), (a, b, 0.78), 'legno_chiaro', smussa=0.01, seg=2))
    for x in (-a + 0.1, 0.0, a - 0.1):
        p.append(C.cil(f'vite_schienale{x}', 0.009, 0.004, (x, b - 0.032, 0.7), 'ferro_medio', asse='Y', seg=8))
    # appendiabiti: asse di legno con sei ganci a doppia punta
    za = 1.6
    p.append(C.box_da('asse_ganci', (-a, b - 0.03, za - 0.07), (a, b, za + 0.07), 'legno_scuro', smussa=0.01, seg=2))
    for k in range(6):
        x = -a + 0.17 + k * (PW - 0.34) / 5
        y0 = b - 0.03
        p.append(C.box_da(f'piastrina{k}', (x - 0.016, y0 - 0.006, za - 0.04), (x + 0.016, y0, za + 0.04), 'ferro_medio', smussa=0.003, seg=1))
        p.append(_tubo(f'gancio{k}', [(x, y0 - 0.004, za), (x, y0 - 0.075, za - 0.04), (x, y0 - 0.105, za - 0.005)], 0.008, 'ferro_medio', passi=3))
        p.append(C.cil(f'punta{k}', 0.011, 0.012, (x, y0 - 0.105, za + 0.0), 'ferro_medio', seg=8))
    return C.unisci('D9_Panca', p, (0, 0, 0))


# ---------------------------------------------------------------- pedana con le impronte
def _impronta(nome, x, y, z, destra, k=1.2):
    """Impronta di scarpa (un po' più grande del vero): suola e tacco, la punta verso -Y. Chi guarda verso -Y ha la
    destra verso -X: il piede destro va a sinistra (x < 0) e ha l'alluce verso +X."""
    s = 1 if destra else -1
    suola = [(x + s * k * u, y + k * v) for u, v in
             [(0.015, -0.165), (0.04, -0.155), (0.055, -0.13), (0.058, -0.095), (0.05, -0.06), (0.035, -0.025), (0.03, 0.01),
              (-0.035, 0.01), (-0.045, -0.025), (-0.055, -0.06), (-0.055, -0.1), (-0.045, -0.135), (-0.02, -0.16)]]
    tacco = ovale(x - s * k * 0.004, y + k * 0.075, k * 0.04, k * 0.048, n=12)
    return [faccia(nome + '_suola', suola, z, 'giallo_sicurezza'), faccia(nome + '_tacco', tacco, z, 'giallo_sicurezza')]


def _pedana():
    p = []
    p.append(C.box_da('tappeto', (-DW / 2, -DD / 2, 0), (DW / 2, DD / 2, DH), 'gomma_nera', smussa=0.016, seg=2))
    zt = DH + 0.0015
    # bordino giallo a filo del piano
    m, t = 0.06, 0.03
    for nome, q0, q1 in (('b_davanti', (-DW / 2 + m, -DD / 2 + m), (DW / 2 - m, -DD / 2 + m + t)),
                         ('b_dietro', (-DW / 2 + m, DD / 2 - m - t), (DW / 2 - m, DD / 2 - m)),
                         ('b_sx', (-DW / 2 + m, -DD / 2 + m + t), (-DW / 2 + m + t, DD / 2 - m - t)),
                         ('b_dx', (DW / 2 - m - t, -DD / 2 + m + t), (DW / 2 - m, DD / 2 - m - t))):
        p.append(faccia(nome, [(q0[0], q0[1]), (q1[0], q0[1]), (q1[0], q1[1]), (q0[0], q1[1])], zt, 'giallo_sicurezza'))
    # le due impronte, a spalle larghe
    p += _impronta('dx', -0.15, 0.025, zt, True)
    p += _impronta('sx', 0.15, 0.025, zt, False)
    return C.unisci('D9_Pedana', p, (0, 0, 0))


# ---------------------------------------------------------------- metal detector a mano
def _metal_detector():
    p = []
    zt = 0.015                       # mezzo spessore della paletta
    # paletta a pista con l'inserto grigio della parte sensibile
    p.append(lastra('paletta', stadio(-0.01, 0.215, 0.044, n=8), -zt, zt, 'plastica_nera', smussa=0.008, seg=2))
    p.append(lastra('inserto', stadio(0.025, 0.19, 0.027, n=6), zt - 0.001, zt + 0.0025, 'plastica_grigia', smussa=0.0015, seg=1))
    # collo che si stringe verso il manico, con la lucina e il tasto
    p.append(lastra('collo', [(-0.075, -0.021), (0.0, -0.034), (0.0, 0.034), (-0.075, 0.021)], -0.016, 0.016, 'plastica_nera', smussa=0.007, seg=2))
    p.append(C.sfera('lucina', 0.0075, (-0.012, 0.0, 0.0165), 'led_verde', seg=8, scala=(1, 1, 0.7)))
    p.append(C.cil('tasto', 0.009, 0.007, (-0.045, 0.0, 0.0165), 'plastica_gialla', seg=10))
    # impugnatura di gomma con gli anelli e il tappo in fondo
    p.append(C.cil('impugnatura', 0.019, 0.15, (-0.145, 0, 0), 'gomma_nera', asse='X', seg=12, smussa=0.006))
    for k in range(3):
        p.append(C.cil(f'anello{k}', 0.0205, 0.008, (-0.115 - k * 0.03, 0, 0), 'gomma_nera', asse='X', seg=12))
    p.append(C.cil('tappo', 0.0175, 0.014, (-0.225, 0, 0), 'plastica_nera', asse='X', seg=12))
    # laccetto in coda
    p.append(_tubo('laccetto', [(-0.231, 0.004, 0.0), (-0.265, 0.024, -0.012), (-0.295, 0.0, -0.0155),
                                (-0.265, -0.024, -0.012), (-0.231, -0.004, 0.0)], 0.0035, 'gomma_nera', passi=2))
    md = C.unisci('D9_MetalDetector', p, (0, 0, 0))
    z = centra(md)
    return md, z


# ---------------------------------------------------------------- anteprima
def _giacca(x, y, z):
    """Giacca appesa a un gancio (solo anteprima): (x, y, z) è il punto del gancio."""
    from f4_armeria import prisma
    q = []
    q.append(prisma('giacca_corpo', [(-0.17, z - 0.06), (0.17, z - 0.06), (0.24, z - 0.2), (0.23, z - 0.78), (-0.23, z - 0.78), (-0.24, z - 0.2)],
                    y - 0.12, y - 0.04, 'stoffa_verde', asse='Y', smussa=0.03, seg=3))
    for s in (-1, 1):
        q.append(C.box(f'manica{s}', (0.1, 0.07, 0.56), (s * 0.24, y - 0.065, z - 0.48), 'stoffa_verde', smussa=0.03, seg=3, rot=(0, math.radians(s * 4), 0)))
    q.append(C.box('colletto', (0.22, 0.08, 0.06), (0, y - 0.08, z - 0.06), 'stoffa_verde', smussa=0.025, seg=3))
    q.append(C.box('cerniera', (0.012, 0.004, 0.66), (0, y - 0.121, z - 0.44), 'ferro_scuro', smussa=0))
    for k in range(2):
        q.append(C.box(f'tasca{k}', (0.13, 0.006, 0.12), ((k - 0.5) * 0.24, y - 0.122, z - 0.6), 'stoffa_verde', smussa=0.01, seg=1))
    for o in q:
        o.location.x += x
    return q


def costruisci(contorno=True):
    C.collezione('D9 Perquisizione')
    bancone = _bancone()
    vaschetta = _vaschetta()
    panca = _panca()
    pedana = _pedana()
    md, zmd = _metal_detector()
    radici = [bancone, vaschetta, panca, pedana, md]

    # pianta → plastico: X = 41,0 - y, Y = 27,9 - x (la panca va sul muro N, il bancone vicino al muro W)
    cont = []
    if contorno:
        cont += C.plastico(-2.7, -1.6, 1.5, 1.6, muri=('N', 'W'), alto=2.6)
        C.collezione('Anteprima (non si esporta)')
        cont += _giacca(-1.5 + 0.498, 1.6, 1.6 - 0.02)     # sul quinto gancio

    def posa():
        panca.location = (-1.5, 1.6 - PD / 2, 0)
        bancone.location = (-2.0, -0.85, 0)
        bancone.rotation_euler.z = math.radians(90)
        pedana.location = (0.3, -0.2, 0)
        vaschetta.location = (-0.55, 1.6 - PD / 2 - 0.02, PS + VH / 2)
        vaschetta.rotation_euler.z = math.radians(6)
        md.location = (-2.12, -1.04, BH + 0.02 + VH + zmd)      # posato sulle vaschette vuote
        md.rotation_euler.z = math.radians(80)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=30, quota=24, lente=50, posa=posa, inquadra=radici + cont, margine=0.95, lato=(1300, 1050)),
                  dict(nome='bancone', azimut=62, quota=38, lente=50, posa=posa, inquadra=[bancone, md], margine=0.9, lato=(1100, 1000))],
    }
