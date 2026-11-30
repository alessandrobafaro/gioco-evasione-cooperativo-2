# L18 · Biancheria: i pezzi singoli che il gioco dà quando si prende da una pila (scaffali G4 e G5, tavolo G3,
# scaffale B12) o da un letto (B1), e la biancheria sporca da portare in lavanderia.
# Oggetti da raccogliere. SCALA: grandezza vera. Stessi colori dei pezzi di B1 (lenzuolo, coperta marrone con il
# bordo scuro, cuscino bianco), di G4 e di B12 (asciugamano arancio con la balza bianca).
# Sei oggetti, posati sul piano XY; origine al centro della faccia di sotto (z = 0 è dove poggiano). I capi piegati
# sono lunghi lungo X, con la piega tonda da una parte e gli strati dall'altra. Nessuna parte mobile.
#   L18_Lenzuolo         lenzuolo bianco piegato, 40 × 30 cm, alto 5 cm: davanti (-Y) gli strati, dietro la piega
#   L18_Coperta          coperta marrone piegata, 46 × 36 cm, alta 10 cm: davanti gli strati con le righe del bordo
#                        scuro, dietro la piega
#   L18_Cuscino          cuscino con la federa bianca, 60 × 40 cm, alto 11 cm; dalla parte +X la federa è aperta
#                        (orlo più largo) e spunta il cuscino a righine
#   L18_Asciugamano      asciugamano arancio piegato con la balza bianca sulla piega (davanti, -Y), 36 × 30 cm, alto 6 cm
#   L18_LenzuoloSporco   lenzuolo grigiastro appallottolato in un mucchio morbido, con le pieghe e una cocca che
#                        pende a terra; 52 × 36 cm, h 28 cm
#   L18_Fagotto          fagotto di biancheria sporca: un lenzuolo grigiastro chiuso con il nodo in cima (le due cocche
#                        aperte), una manica arancio che pende e un panno blu che spunta; 55 × 44 cm, h 43 cm
import math
import random
import bpy, bmesh
from mathutils import Vector
import comune as C

NOME = 'L18-biancheria'

C.colori({
    'l18_sporco':  ('#CBC5B3', 0.95, 0),     # lenzuolo usato, grigiastro
})


# ---------------------------------------------------------------- attrezzi di questo file
def _oggetto(nome, bm, mats, liscio=False):
    """Mesh da bmesh con più materiali (indice della faccia = posizione in mats), origine nell'origine."""
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(C.materiale(m))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    if liscio:
        me.shade_smooth()
    return ob


def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma leggero (8 lati, pochi passi lungo la curva): per le pieghe e le maniche."""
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


def _piegato(nome, larg, prof, alto, stoffa, balza, strati=0, piega=-1, righe=False):
    """Capo piegato (come gli asciugamani di B12): lastra lunga X con la piega tonda da una parte (piega = -1: verso -Y,
    +1: verso +Y), gli angoli smussati e, dall'altra parte, le righe degli strati. La balza colorata va sulla piega e,
    con righe=True, anche nelle righe fra gli strati. Base a z = 0."""
    r = alto / 2
    n = 5
    pts, mi = [], []
    for i in range(n + 1):                      # piega: mezzo cerchio da sopra a sotto
        a = math.pi / 2 + math.pi * i / n
        pts.append((-prof / 2 + r + r * math.cos(a), r * math.sin(a)))
        mi.append(1 if i == n // 2 else 0)
    # il lato aperto, dal basso in alto, con le tacche fra uno strato e l'altro
    pts.append((prof / 2, -r * 0.85))
    mi[-1] = 0
    mi.append(0)
    for k in range(1, strati + 1):
        z = -r * 0.85 + 1.7 * r * k / (strati + 1)
        pts += [(prof / 2, z - 0.006), (prof / 2 - 0.009, z), (prof / 2, z + 0.006)]
        mi += [1 if righe else 0, 1 if righe else 0, 0]
    pts.append((prof / 2, r * 0.85))
    mi.append(0)
    pts = [(-y, z) for y, z in pts] if piega > 0 else pts
    e = min(0.032, larg * 0.1)                  # smusso delle estremità
    ky = 1 - 1.4 * e / prof
    bm = bmesh.new()
    anelli = []
    for x, ky_, kz in ((-larg / 2, ky, 0.5), (-larg / 2 + e, 1, 1), (larg / 2 - e, 1, 1), (larg / 2, ky, 0.5)):
        anelli.append([bm.verts.new((x, y * ky_, r + z * kz)) for y, z in pts])
    m = len(pts)
    for A, B in zip(anelli, anelli[1:]):
        for i in range(m):
            j = (i + 1) % m
            f = bm.faces.new((A[i], A[j], B[j], B[i]))
            f.material_index = mi[i]
    bm.faces.new(anelli[0])
    bm.faces.new(list(reversed(anelli[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _oggetto(nome, bm, [stoffa, balza])


def _grumo(nome, dim, mat, seme, sudd=3, solchi=4, piatto=0.3, ruga=0.07):
    """Palla di stoffa appallottolata (come lo straccio di A27): icosfera alle misure date con pieghe e bozzi a caso,
    schiacciata sotto dove poggia. Base a z = 0."""
    rnd = random.Random(seme)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sudd, radius=1.0)
    sl = [(Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))).normalized(), rnd.uniform(0.6, 1.4)) for _ in range(solchi)]
    for v in bm.verts:
        d = v.co.normalized()
        k = 1 + rnd.uniform(-0.05, 0.05)
        for a, f in sl:
            k += ruga * math.sin(f * 7 * d.dot(a))
        v.co = Vector((v.co.x * dim[0] / 2 * k, v.co.y * dim[1] / 2 * k, v.co.z * dim[2] / 2 * k))
    zmin = -dim[2] / 2 * (1 - piatto)
    for v in bm.verts:
        v.co.z = max(v.co.z, zmin) - zmin
    return _oggetto(nome, bm, [mat], liscio=True)


def _cuscino(nome):
    """Cuscino nella federa: le facce si chiudono sulla cucitura tutt'attorno (gli angoli sottili, il centro gonfio);
    da +X la federa finisce con l'orlo e spunta il cuscino a righine. Sotto è più piatto. Base a z = 0."""
    L, W, H = 0.6, 0.4, 0.17
    nv = 9                                       # punti lungo Y, dalla cucitura alla cucitura
    xs = [(-0.3, 0.0, 0), (-0.285, 0.42, 0), (-0.25, 0.72, 0), (-0.18, 0.92, 0), (-0.08, 1.0, 0), (0.12, 1.0, 0),
          (0.21, 1.0, 0), (0.212, 1.07, 0), (0.238, 1.07, 0), (0.24, 0.97, 1), (0.27, 0.8, 1), (0.29, 0.5, 1), (0.3, 0.0, 1)]
    bm = bmesh.new()
    anelli = []
    for x, f, _ in xs:
        giro = []
        for i in range(nv):                      # sopra, da -Y a +Y
            v = -1 + 2 * i / (nv - 1)
            g = 1 - abs(v) ** 3
            giro.append((x, v * W / 2 * (0.6 + 0.4 * f) * (1.03 if f > 1 else 1), H / 2 * f * g))
        for i in range(nv - 2, 0, -1):           # sotto, da +Y a -Y (più piatto)
            v = -1 + 2 * i / (nv - 1)
            g = 1 - abs(v) ** 3
            giro.append((x, v * W / 2 * (0.6 + 0.4 * f) * (1.03 if f > 1 else 1), -H / 2 * 0.35 * f * g))
        anelli.append([bm.verts.new(p) for p in giro])
    m = len(anelli[0])
    for k, (A, B) in enumerate(zip(anelli, anelli[1:])):
        for i in range(m):
            j = (i + 1) % m
            fc = bm.faces.new((A[i], A[j], B[j], B[i]))
            fc.material_index = xs[k + 1][2]
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    zmin = min(v.co.z for v in bm.verts)
    for v in bm.verts:
        v.co.z -= zmin
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = _oggetto(nome, bm, ['lenzuolo', 'righe_materasso'], liscio=True)
    ob.data.set_sharp_from_angle(angle=math.radians(50))
    return ob


# ---------------------------------------------------------------- i sei pezzi
def _lenzuolo():
    return _piegato('L18_Lenzuolo', 0.4, 0.3, 0.05, 'lenzuolo', 'lenzuolo', strati=3, piega=1)


def _coperta():
    return _piegato('L18_Coperta', 0.46, 0.36, 0.1, 'coperta', 'coperta_bordo', strati=3, piega=1, righe=True)


def _asciugamano():
    return _piegato('L18_Asciugamano', 0.36, 0.3, 0.06, 'stoffa_arancio', 'lenzuolo', strati=1)


def _sporco():
    p = []
    # un mucchio morbido di tre bozzi, con le pieghe fra l'uno e l'altro
    roba = [((0.42, 0.32, 0.14), (0.0, 0.0, 0.07), (0, 0, 12)),
            ((0.3, 0.25, 0.13), (0.05, 0.03, 0.165), (8, -6, -28)),
            ((0.22, 0.19, 0.11), (-0.07, -0.035, 0.235), (-7, 9, 35))]
    for i, (dim, c, r) in enumerate(roba):
        p.append(C.box(f'bozzo{i}', dim, c, 'l18_sporco', smussa=min(dim) * 0.46, seg=3, rot=tuple(math.radians(a) for a in r)))
    for i, pts in enumerate((((-0.17, -0.1, 0.11), (-0.05, -0.15, 0.15), (0.08, -0.12, 0.13)),
                             ((0.12, 0.1, 0.2), (0.16, -0.01, 0.2), (0.15, -0.1, 0.16)))):
        p.append(_tubo(f'piega{i}', pts, 0.018, 'l18_sporco', passi=2))
    # una cocca che pende dal fianco e si posa a terra
    p.append(C.box('cocca', (0.13, 0.13, 0.016), (0.225, -0.03, 0.075), 'l18_sporco', smussa=0.007, seg=1, rot=(0, math.radians(58), math.radians(-8))))
    p.append(C.box('cocca_terra', (0.1, 0.12, 0.014), (0.3, -0.04, 0.007), 'l18_sporco', smussa=0.006, seg=1, rot=(0, 0, math.radians(14))))
    return C.unisci('L18_LenzuoloSporco', p, (0, 0, 0))


def _fagotto():
    p = [_grumo('sacco', (0.5, 0.44, 0.38), 'l18_sporco', 3, solchi=3, piatto=0.35)]
    zt = 0.36
    # il nodo in cima e le due cocche aperte
    p.append(C.sfera('nodo', 0.06, (0.0, 0.0, zt), 'l18_sporco', seg=8, scala=(1.2, 0.9, 0.8)))
    for s in (-1, 1):
        c = C.cil(f'cocca{s}', 0.05, 0.12, (s * 0.075, 0.0, zt + 0.045), 'l18_sporco', seg=8, r2=0.012)
        c.scale = (1, 0.4, 1)
        c.rotation_euler = (0, math.radians(s * 58), 0)
        p.append(c)
    # quello che spunta dal fagotto: una manica arancio che pende e un panno blu sotto il nodo
    p.append(_tubo('manica', [(0.12, -0.17, 0.2), (0.2, -0.24, 0.16), (0.25, -0.27, 0.06), (0.27, -0.27, 0.02)], 0.032, 'stoffa_arancio'))
    blu = _grumo('panno_blu', (0.16, 0.12, 0.09), 'stoffa_blu', 11, sudd=2, solchi=3)
    blu.location = (-0.06, -0.1, zt - 0.1)
    blu.rotation_euler = (math.radians(-30), 0, math.radians(20))
    p.append(blu)
    return C.unisci('L18_Fagotto', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('L18 Biancheria')
    radici = [_lenzuolo(), _coperta(), _cuscino('L18_Cuscino'), _asciugamano(), _sporco(), _fagotto()]

    def posa():
        for o, r in zip(radici, (-4, 5, -3, 6, 0, -8)):
            o.rotation_euler.z = math.radians(r)
        lenz, cop, cusc, asc, sporco, fag = radici
        C.in_fila([lenz, cop, asc], spazio=0.16, y=-0.32)      # davanti i capi piegati, dietro quelli più alti
        C.in_fila([cusc, sporco, fag], spazio=0.16, y=0.42)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=16, quota=32, lente=60, posa=posa, inquadra=radici, margine=0.9, lato=(1400, 1000))],
    }
