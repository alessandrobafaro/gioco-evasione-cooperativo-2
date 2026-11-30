# B9 · Carrello di tela della biancheria (locale biancheria della testata ovest, lavanderia, arrivo dello scivolo).
# In pianta 0,70 × 1,10 m. Telaio di tubo zincato su quattro ruote piroettanti, maniglia di spinta su un lato corto e
# un sacco di tela grezza appeso al telaio con l'orlo risvoltato sui tubi. Il sacco è profondo 0,70 m (≈ 0,45 m³):
# un detenuto rannicchiato ci sta dentro, sotto la biancheria sporca.
#
# Oggetti per il gioco:
#   B9_Carrello     origine a terra al centro dell'ingombro; lunghezza su X, maniglia dal lato +X. Il sacco è vuoto e
#                   aperto in alto (fondo interno a 0,25 m da terra)
#   B9_Biancheria   figlia del carrello: il mucchio di biancheria sporca nel sacco, origine al centro della sua base
#                   (z = 0,62). Si può nascondere o farla scorrere su Z (fino a -0,35 m) per far posto a chi si nasconde
#   B9_Lenzuolo     figli del mucchio (scendono con lui): tre pezzi buttati sopra il mucchio, adagiati sulle sue gobbe
#   B9_Asciugamano  (il lenzuolo ricade fuori dall'orlo davanti, verso -Y). B9_Divisa è la camicia azzurra da agente
#   B9_Divisa       con le spalline blu, buona per travestirsi. Origine al centro della faccia di sotto; si prendono
import math
import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
import comune as C

NOME = 'B9-carrello-biancheria'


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
LX, LY = 1.10, 0.70            # ingombro del telaio
HT = 0.92                      # tubo in alto
RT = 0.016                     # raggio dei tubi
HX, HY, RC = 0.505, 0.305, 0.09   # bocca del sacco (metà lati) e raggio degli angoli
ZB = 0.62                      # base del mucchio di biancheria

C.colori({'b9_orlo': ('#A8946B', 0.95, 0), 'b9_camicia': ('#9CC3E4', 0.90, 0)})


def _anello(bm, hx, hy, rc, z, n=4):
    """Rettangolo con gli angoli arrotondati alla quota z (vertici in senso antiorario)."""
    pts = []
    for k, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        cx, cy = sx * (hx - rc), sy * (hy - rc)
        for i in range(n + 1):
            a = math.pi / 2 * (k + i / n)
            pts.append(bm.verts.new((cx + rc * math.cos(a), cy + rc * math.sin(a), z)))
    return pts


def _sacco(nome, profilo, mat):
    """Sacco aperto: profilo = [(rientro, z), ...] dal fondo esterno, su per il fuori, l'orlo, e giù per il dentro."""
    bm = bmesh.new()
    anelli = [_anello(bm, HX - d, HY - d, max(0.02, RC - d), z) for d, z in profilo]
    for A, B in zip(anelli, anelli[1:]):
        for i in range(len(A)):
            j = (i + 1) % len(A)
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bm.faces.new(anelli[0])
    bm.faces.new(anelli[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _carrello():
    p = []
    ax, ay = LX / 2 - RT, LY / 2 - RT
    zb = 0.17                  # telaio basso
    # montanti, tubi in alto e telaio basso
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'montante{sx}{sy}', RT, HT - zb, (sx * ax, sy * ay, (HT + zb) / 2), 'acciaio_zincato', seg=10))
            p.append(C.sfera(f'angolo{sx}{sy}', RT * 1.15, (sx * ax, sy * ay, HT), 'acciaio_zincato', seg=10))
            # ruota piroettante: piastra, forcella e ruota
            x, y = sx * (ax - 0.04), sy * (ay - 0.04)
            p.append(C.box(f'piastra{sx}{sy}', (0.08, 0.07, 0.01), (x, y, zb - 0.025), 'ferro_medio', smussa=0.003, seg=1))
            p.append(C.cil(f'perno{sx}{sy}', 0.012, 0.03, (x, y, zb - 0.045), 'ferro_medio', seg=8))
            p.append(C.box(f'forcella{sx}{sy}', (0.035, 0.06, 0.06), (x + 0.012, y, 0.09), 'ferro_medio', smussa=0.008, seg=1))
            p.append(C.cil(f'ruota{sx}{sy}', 0.05, 0.028, (x + 0.02, y, 0.05), 'gomma_nera', asse='Y', seg=14))
            p.append(C.cil(f'mozzo{sx}{sy}', 0.018, 0.034, (x + 0.02, y, 0.05), 'ferro_medio', asse='Y', seg=8))
    for z, r in ((HT, RT), (zb, RT * 1.2)):
        for sy in (-1, 1):
            p.append(C.cil(f'lungo{z}{sy}', r, 2 * ax, (0, sy * ay, z), 'acciaio_zincato', asse='X', seg=10))
        for sx in (-1, 1):
            p.append(C.cil(f'corto{z}{sx}', r, 2 * ay, (sx * ax, 0, z), 'acciaio_zincato', asse='Y', seg=10))
    for x in (-0.18, 0.18):
        p.append(C.cil(f'traverso_basso{x}', RT, 2 * ay, (x, 0, zb), 'acciaio_zincato', asse='Y', seg=10))
    # maniglia di spinta sul lato +X, con l'impugnatura nera
    xm = ax + 0.09
    for sy in (-1, 1):
        p.append(_tubo(f'braccio_maniglia{sy}', [(ax, sy * (ay - 0.08), HT - 0.12), (ax + 0.05, sy * (ay - 0.08), HT - 0.06), (xm, sy * (ay - 0.08), HT + 0.04)], RT, 'acciaio_zincato'))
    p.append(C.cil('maniglia', RT, 2 * (ay - 0.08), (xm, 0, HT + 0.04), 'acciaio_zincato', asse='Y', seg=10))
    p.append(C.cil('impugnatura', RT + 0.008, 2 * (ay - 0.08) - 0.1, (xm, 0, HT + 0.04), 'plastica_nera', asse='Y', smussa=0.006, seg=12))
    # sacco: pancia gonfia sotto i tubi, fondo che pende, interno aperto
    p.append(_sacco('sacco', [(0.10, 0.215), (0.02, 0.27), (-0.015, 0.42), (-0.022, 0.6), (-0.012, 0.8), (0.0, HT - 0.06),
                              (0.025, HT - 0.06), (0.015, 0.8), (0.006, 0.6), (0.012, 0.42), (0.05, 0.29), (0.13, 0.25)], 'tela_grezza'))
    # orlo risvoltato sopra i tubi, con quattro linguette di chiusura
    o = 0.024
    for sy in (-1, 1):
        p.append(C.box_da(f'orlo_lungo{sy}', (-ax + 0.03, sy * ay - o, HT - 0.07), (ax - 0.03, sy * ay + o, HT + 0.022), 'b9_orlo', smussa=0.016, seg=3))
    for sx in (-1, 1):
        p.append(C.box_da(f'orlo_corto{sx}', (sx * ax - o, -ay + 0.03, HT - 0.07), (sx * ax + o, ay - 0.03, HT + 0.022), 'b9_orlo', smussa=0.016, seg=3))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.box(f'linguetta{sx}{sy}', (0.05, 0.012, 0.12), (sx * (ax - 0.14), sy * (ay + o + 0.004), HT - 0.07), 'stoffa_blu', smussa=0.005, seg=1))
    # scritta stampata sul fianco
    p.append(C.testo('scritta', 'LAVANDERIA', 0.075, 0.006, (0, -HY - 0.024, 0.58), (math.pi / 2, 0, 0), 'blu_agenti', grassetto=0.002))
    return C.unisci('B9_Carrello', p, (0, 0, 0))


def _biancheria():
    p = []
    roba = [  # (dimensioni, centro, rotazione z, colore)
        ((0.5, 0.36, 0.16), (-0.18, -0.05, ZB + 0.08), 12, 'lenzuolo'),
        ((0.46, 0.3, 0.15), (0.2, 0.06, ZB + 0.07), -20, 'stoffa_grigia'),
        ((0.38, 0.28, 0.14), (0.02, 0.0, ZB + 0.19), 35, 'lenzuolo'),
        ((0.3, 0.2, 0.1), (-0.3, 0.12, ZB + 0.19), -10, 'stoffa_arancio'),
        ((0.28, 0.22, 0.1), (0.3, -0.12, ZB + 0.17), 25, 'stoffa_blu'),
        ((0.34, 0.12, 0.08), (0.06, -0.16, ZB + 0.27), -30, 'lenzuolo'),
        ((0.24, 0.16, 0.09), (-0.12, 0.17, ZB + 0.28), 50, 'stoffa_grigia'),
    ]
    for i, (dim, c, rz, m) in enumerate(roba):
        p.append(C.box(f'panno{i}', dim, c, m, smussa=min(dim) * 0.45, seg=3, rot=(math.radians(6 * (-1) ** i), math.radians(4 * (-1) ** (i // 2)), math.radians(rz))))
    # una manica che pende fuori dall'orlo
    p.append(_tubo('manica', [(0.12, -0.2, ZB + 0.2), (0.16, -0.3, ZB + 0.27), (0.18, -0.36, ZB + 0.2), (0.19, -0.37, ZB + 0.05)], 0.035, 'stoffa_arancio'))
    return C.unisci('B9_Biancheria', p, (0, 0, ZB))


def _albero(oggetti):
    """BVH delle mesh (con i modificatori) in coordinate di mondo, per adagiarci sopra i panni."""
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    verts, facce = [], []
    for o in oggetti:
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        n = len(verts)
        verts += [o.matrix_world @ v.co for v in me.vertices]
        facce += [[n + i for i in p.vertices] for p in me.polygons]
        ev.to_mesh_clear()
    return BVHTree.FromPolygons(verts, facce)


def _panno(nome, albero, centro, rz, lx, ly, passo, sp, dentro, colore, mats, cede=0.0015):
    """Panno adagiato sulla roba che c'è sotto: griglia lx × ly (passo) girata di rz attorno a centro, tenuta solo nelle
    celle dove dentro(u, v) dà un indice di materiale (None = fuori); ogni vertice cade sulla superficie che trova sotto,
    poi il telo si liscia senza entrare nelle cose (fra un appoggio e l'altro pende di più quanto più è grande cede).
    Spessore sp."""
    nu, nv = round(lx / passo), round(ly / passo)
    c, s = math.cos(rz), math.sin(rz)
    celle = {}
    for i in range(nu):
        for j in range(nv):
            u, v = -lx / 2 + (i + 0.5) * passo, -ly / 2 + (j + 0.5) * passo
            m = dentro(u, v)
            if m is not None:
                celle[(i, j)] = m
    usati = {(i + di, j + dj) for i, j in celle for di in (0, 1) for dj in (0, 1)}
    xy = {}
    base = {}
    for i, j in usati:
        u, v = -lx / 2 + i * passo, -ly / 2 + j * passo
        x, y = centro[0] + c * u - s * v, centro[1] + s * u + c * v
        hit = albero.ray_cast(Vector((x, y, 2.0)), Vector((0, 0, -1)))
        xy[(i, j)] = (x, y)
        base[(i, j)] = (hit[0].z if hit[0] is not None else 0.0) + 0.004
    h = dict(base)
    for _ in range(60):
        n = {}
        for k in h:
            vic = [h[(k[0] + a, k[1] + b)] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (k[0] + a, k[1] + b) in h]
            n[k] = max(base[k], sum(vic) / len(vic) - cede) if vic else h[k]
        h = n
    bm = bmesh.new()
    V = {k: bm.verts.new((xy[k][0], xy[k][1], h[k] + sp)) for k in h}
    for (i, j), m in celle.items():
        f = bm.faces.new((V[(i, j)], V[(i + 1, j)], V[(i + 1, j + 1)], V[(i, j + 1)]))
        f.material_index = m
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(C.materiale(m))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    so = ob.modifiers.new('Spessore', 'SOLIDIFY')
    so.thickness = sp
    so.offset = -1
    so.use_even_offset = True
    bpy.context.view_layer.update()
    pts = C._punti([ob])
    perno = ((min(p.x for p in pts) + max(p.x for p in pts)) / 2, (min(p.y for p in pts) + max(p.y for p in pts)) / 2, min(p.z for p in pts))
    return C.unisci(nome, [ob], perno)


def _pezzi_sopra(carrello, biancheria):
    """Lenzuolo, asciugamano e divisa buttati sul mucchio, ognuno adagiato su quello che c'è già."""
    sotto = [carrello, biancheria]
    # lenzuolo bianco, un lembo ricade fuori dall'orlo davanti
    lenz = _panno('B9_Lenzuolo', _albero(sotto), (-0.2, -0.1), math.radians(8), 0.56, 0.5, 0.056, 0.012,
                  lambda u, v: 0, 'lenzuolo', ['lenzuolo'], cede=0.004)
    sotto.append(lenz)
    # asciugamano arancio piegato in quattro, con la balza bianca
    asc = _panno('B9_Asciugamano', _albero(sotto), (0.25, -0.02), math.radians(-20), 0.32, 0.2, 0.04, 0.03,
                 lambda u, v: 1 if 0.08 < u < 0.12 else 0, 'stoffa_arancio', ['stoffa_arancio', 'lenzuolo'], cede=0.0025)
    sotto.append(asc)

    # camicia della divisa da agente stesa: corpo, maniche corte, scollo, spalline blu
    def camicia(u, v):
        au = abs(u)
        if au < 0.04 and v > 0.12:
            return None                      # scollo
        if au <= 0.16 and -0.2 <= v <= 0.16:
            return 1 if au >= 0.08 and v >= 0.12 else 0
        if au <= 0.28 and 0.04 <= v <= 0.16:
            return 0                         # maniche
        return None
    div = _panno('B9_Divisa', _albero(sotto), (-0.02, 0.1), math.radians(24), 0.56, 0.4, 0.04, 0.014, camicia, 'b9_camicia', ['b9_camicia', 'blu_agenti'], cede=0.003)
    return [lenz, asc, div]


def costruisci(contorno=True):
    C.collezione('B9 Carrello della biancheria')
    carrello = _carrello()
    biancheria = _biancheria()
    C.figlio(biancheria, carrello)
    pezzi = _pezzi_sopra(carrello, biancheria)
    for o in pezzi:
        C.figlio(o, biancheria)

    cont = []
    if contorno:
        cont += C.plastico(-1.0, -0.85, 1.05, 0.6, muri=('N',), alto=1.9)

    def aperto():
        # il lenzuolo e la divisa tolti e buttati per terra davanti al carrello
        bpy.context.view_layer.update()
        pezzi[0].matrix_world = Matrix.Translation((-0.45, -0.62, 0.0)) @ Matrix.Rotation(math.radians(-10), 4, 'Z')
        pezzi[2].matrix_world = Matrix.Translation((0.4, -0.6, 0.0)) @ Matrix.Rotation(math.radians(20), 4, 'Z')

    return {
        'nome': NOME, 'radici': [carrello], 'contorno': cont, 'pezzi': {'biancheria': biancheria, **{o.name: o for o in pezzi}},
        'viste': [dict(nome='', azimut=30, quota=26, lente=50, inquadra=[carrello, biancheria] + cont, margine=0.94, lato=(1200, 1000)),
                  dict(nome='aperto', azimut=30, quota=26, lente=50, posa=aperto, inquadra=[carrello, biancheria] + cont, margine=0.94, lato=(1200, 1000))],
    }
