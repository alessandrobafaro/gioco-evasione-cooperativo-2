# L4 · Dal deposito: corda di lenzuola annodate (arrotolata), rotolo di fil di ferro, latta di vernice.
# Oggetti da raccogliere. SCALA: grandezza vera (sono tutti più grandi di 15 cm).
# Tre oggetti, ognuno appoggiato sul piano XY; origine al centro dell'ingombro. Nessuna parte mobile.
#   L4_CordaLenzuola   corda fatta di lenzuola bianche e azzurre annodate, arrotolata a spirale a terra:
#                      Ø 50 cm, alta 9 cm; i nodi hanno le cocche che sporgono
#   L4_FilDiFerro      matassa di fil di ferro zincato Ø 22 cm, legata in tre punti, con il capo libero
#   L4_Vernice         latta da 2,5 l (Ø 17 × 19 cm) con il manico a filo, il coperchio, l'etichetta
#                      e le colature di vernice verde
import math, random
import bmesh
from mathutils import Vector
import comune as C

NOME = 'L4-corda-filo-vernice'


# ---------------------------------------------------------------- attrezzi di questo file
def scritta(nome, s, alto, spessore, loc, rot, mat, grassetto=0.0006, ris=2):
    """Come C.testo, ma con le curve delle lettere più rade: la metà dei triangoli."""
    import bpy
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = ris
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


def toro(nome, R, r, loc, mat, rot=(0, 0, 0), schiaccia=1.0, seg=24, seg_tubo=6):
    """Come C.toro, ma con meno facce attorno al tubo (gli anelli sottili non ne hanno bisogno)."""
    bm = bmesh.new()
    anelli = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        giro = []
        for j in range(seg_tubo):
            b = 2 * math.pi * j / seg_tubo
            rr = R + r * math.cos(b)
            giro.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), r * math.sin(b) * schiaccia)))
        anelli.append(giro)
    for i in range(seg):
        A, B = anelli[i], anelli[(i + 1) % seg]
        for j in range(seg_tubo):
            bm.faces.new((A[j], B[j], B[(j + 1) % seg_tubo], A[(j + 1) % seg_tubo]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, loc, rot, 0, 1)


def fondi(nome, parti):
    """Fonde i pezzi con l'origine al centro dell'ingombro e lo riporta nell'origine.
    Restituisce l'oggetto e la quota a cui va messo per stare appoggiato a terra."""
    import bpy
    bpy.context.view_layer.update()
    pts = C._punti(parti)
    lo = [min(p[i] for p in pts) for i in range(3)]
    hi = [max(p[i] for p in pts) for i in range(3)]
    centro = tuple((a + b) / 2 for a, b in zip(lo, hi))
    ob = C.unisci(nome, parti, centro)
    ob.location = (0, 0, 0)
    return ob, centro[2] - lo[2]


def anello(nome, punti, r, mat, seg_tubo=5):
    """Tubo chiuso che passa per i punti dati (un giro di filo), con poche facce."""
    bm = bmesh.new()
    n = len(punti)
    giri = []
    for i in range(n):
        p = Vector(punti[i])
        t = (Vector(punti[(i + 1) % n]) - Vector(punti[i - 1])).normalized()
        a = Vector((0, 0, 1)).cross(t).normalized() if abs(t.z) < 0.9 else Vector((1, 0, 0))
        b = t.cross(a).normalized()
        giri.append([bm.verts.new(p + r * (math.cos(2 * math.pi * j / seg_tubo) * a + math.sin(2 * math.pi * j / seg_tubo) * b))
                     for j in range(seg_tubo)])
    for i in range(n):
        A, B = giri[i], giri[(i + 1) % n]
        for j in range(seg_tubo):
            bm.faces.new((A[j], B[j], B[(j + 1) % seg_tubo], A[(j + 1) % seg_tubo]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def tubo_var(nome, punti, raggi, r, mat, seg=8):
    """Come C.tubo, ma con il raggio che cambia da un punto all'altro (raggi: fattori per ogni punto)."""
    import bpy
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = max(1, seg // 4)
    cu.use_fill_caps = True
    sp = cu.splines.new('BEZIER')
    sp.bezier_points.add(len(punti) - 1)
    for bp, q, k in zip(sp.bezier_points, punti, raggi):
        bp.co = q
        bp.radius = k
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
    cu.resolution_u = 3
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


# ---------------------------------------------------------------- corda di lenzuola
def cocca(nome, base, d, lungo, largo, mat, alza=0.0):
    """Cocca di lenzuolo che sporge da un nodo: una linguetta di stoffa che si stringe in punta."""
    d = Vector((d.x, d.y, 0)).normalized()
    n = Vector((-d.y, d.x, 0))
    pts = [base + n * largo / 2, base + d * lungo * 0.7 + n * largo * 0.42, base + d * lungo + n * largo * 0.12,
           base + d * lungo - n * largo * 0.12, base + d * lungo * 0.7 - n * largo * 0.42, base - n * largo / 2]
    bm = bmesh.new()
    sp = 0.009
    su = [alza * max(0.0, (q - base).dot(d)) / lungo for q in pts]          # la cocca si alza verso la punta
    vb = [bm.verts.new((q.x, q.y, q.z - sp / 2 + k)) for q, k in zip(pts, su)]
    vt = [bm.verts.new((q.x, q.y, q.z + sp / 2 + k)) for q, k in zip(pts, su)]
    bm.faces.new(vb)
    bm.faces.new(vt)
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((vb[i], vb[j], vt[j], vt[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0.004, 3)


def _corda():
    p = []
    rnd = random.Random(4)
    rt = 0.024                                   # raggio della "treccia" di lenzuolo
    giri, r0, r1 = 2.25, 0.075, 0.2

    def punto(t):                                # t in giri, dal centro verso fuori
        a = 2 * math.pi * t
        r = r0 + (r1 - r0) * t / giri + 0.005 * math.sin(4.3 * a)
        return Vector((r * math.cos(a), r * math.sin(a), rt))

    # il capo esterno esce dalla spirale e resta libero a terra
    def percorso(t):
        if t <= giri:
            return punto(t)
        q = punto(giri)
        a = 2 * math.pi * giri
        tang = Vector((-math.sin(a), math.cos(a), 0))
        fuori = Vector((math.cos(a), math.sin(a), 0))
        k = (t - giri) / 0.25
        return q + tang * 0.17 * k + fuori * 0.07 * k * k

    nodi = [0.0, 0.62, 1.3, 1.95, giri + 0.25]
    colori = ['lenzuolo', 'azzurro', 'lenzuolo', 'azzurro']
    for k in range(len(nodi) - 1):
        t0, t1 = nodi[k] + (0.0 if k == 0 else 0.03), nodi[k + 1] - (0.0 if k == len(nodi) - 2 else 0.03)
        n = max(4, int((t1 - t0) * 16))
        pts, raggi = [], []
        for i in range(n + 1):
            q = percorso(t0 + (t1 - t0) * i / n)
            raggi.append(1.0 + 0.1 * math.sin(i * 2.1 + k))     # il lenzuolo attorcigliato non è un tubo perfetto
            pts.append(tuple(q))
        p.append(tubo_var(f'tratto{k}', pts, raggi, rt, colori[k], seg=8))
    # nodi: un groppo, con le due cocche dei lenzuoli legati che sporgono di traverso
    for k, t in enumerate(nodi):
        q = percorso(t)
        d = (percorso(t + 0.02) - percorso(t - 0.02))
        d.z = 0
        d.normalize()
        n = Vector((-d.y, d.x, 0))
        prima, dopo = colori[max(k - 1, 0)], colori[min(k, len(colori) - 1)]
        ang = math.atan2(d.y, d.x)
        if k in (0, len(nodi) - 1):
            # ai due capi niente nodo: il lenzuolo finisce con il suo angolo, schiacciato a terra
            verso = -d if k == 0 else d
            col = colori[0] if k == 0 else colori[-1]
            p.append(cocca(f'capo{k}', q - verso * 0.01 + Vector((0, 0, -0.008)), verso, 0.085, 0.05, col, alza=-0.006))
            continue
        nodo = C.sfera(f'nodo{k}', rt * 1.7, tuple(q + Vector((0, 0, 0.006))), dopo, seg=12, scala=(1.35, 1.0, 0.85))
        nodo.rotation_euler.z = ang
        p.append(nodo)
        p.append(toro(f'giro{k}', rt * 1.25, rt * 0.55, tuple(q + d * rt * 0.9 + Vector((0, 0, 0.004))), prima,
                        rot=(0, math.radians(90), ang), seg=12))
        # le due cocche escono dalla parte di fuori della spirale, aperte a V
        fuori = Vector((q.x, q.y, 0)).normalized()
        base = q + fuori * rt * 0.7 + Vector((0, 0, 0.012))
        p.append(cocca(f'cocca{k}a', base - d * 0.012, fuori - d * 0.8, 0.07, 0.042, prima, alza=0.028))
        p.append(cocca(f'cocca{k}b', base + d * 0.012, fuori + d * 0.8, 0.066, 0.04, dopo, alza=0.022))
    return fondi('L4_CordaLenzuola', p)


# ---------------------------------------------------------------- fil di ferro
def _filo():
    p = []
    rnd = random.Random(9)
    R, rf = 0.1, 0.0035
    # la matassa: un'anima schiacciata e qualche giro di filo che ne esce
    p.append(toro('matassa', R, 0.014, (0, 0, 0.008), 'acciaio_zincato', schiaccia=0.55, seg=32))
    for k in range(4):
        dx, dy = rnd.uniform(-0.006, 0.006), rnd.uniform(-0.006, 0.006)
        rr = R + (-0.011, 0.012, -0.002, 0.006)[k]
        z = 0.012 + rnd.uniform(-0.001, 0.002)
        f = rnd.uniform(0, 2 * math.pi)
        pts = [(dx + rr * math.cos(2 * math.pi * i / 24), dy + rr * math.sin(2 * math.pi * i / 24),
                z + 0.002 * math.sin(3 * 2 * math.pi * i / 24 + f)) for i in range(24)]
        p.append(anello(f'giro{k}', pts, rf, 'acciaio_zincato', seg_tubo=5))
    # tre legature: giri stretti attorno alla matassa
    for k, a in enumerate((0.3, 2.4, 4.5)):
        c = Vector((R * math.cos(a), R * math.sin(a), 0.008))
        u = Vector((math.cos(a), math.sin(a), 0))
        pts = [tuple(c + 0.02 * math.cos(2 * math.pi * i / 10) * u + Vector((0, 0, 0.0115 * math.sin(2 * math.pi * i / 10)))) for i in range(10)]
        p.append(anello(f'legatura{k}', pts, 0.0026, 'ferro_scuro', seg_tubo=4))
    # capo libero che esce dalla matassa
    a = 1.3
    p.append(C.tubo('capo', [(R * math.cos(a), R * math.sin(a), 0.004), (0.13 * math.cos(a + 0.12), 0.13 * math.sin(a + 0.12), 0.004),
                              (0.16 * math.cos(a + 0.05), 0.16 * math.sin(a + 0.05), rf)], rf, 'acciaio_zincato', seg=4))
    return fondi('L4_FilDiFerro', p)


# ---------------------------------------------------------------- latta di vernice
def _vernice():
    p = []
    r, h = 0.085, 0.19
    p.append(C.cil('corpo', r, h - 0.012, (0, 0, 0.006 + (h - 0.012) / 2), 'alluminio', seg=28))
    for z in (0.006, h - 0.006):
        p.append(toro(f'orlo{z}', r - 0.001, 0.006, (0, 0, z), 'alluminio', seg=28))
    # coperchio con la scanalatura, e la vernice colata sull'orlo
    p.append(C.cil('coperchio', r - 0.006, 0.006, (0, 0, h - 0.004), 'acciaio_zincato', seg=28))
    p.append(toro('coperchio_anello', r - 0.018, 0.003, (0, 0, h - 0.0005), 'acciaio_zincato', seg=28))
    # etichetta bianca con la pennellata verde e la scritta
    p.append(C.cil('etichetta', r + 0.0015, 0.11, (0, 0, 0.095), 'bianco_smalto', seg=28))
    p.append(C.cil('fascia_colore', r + 0.003, 0.034, (0, 0, 0.06), 'plastica_verde', seg=28))
    p.append(scritta('scritta', 'VERNICE', 0.024, 0.003, (0, -(r + 0.002), 0.112), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.001))
    # colature dal bordo
    for i, (a, l) in enumerate(((-32, 0.035), (-8, 0.052), (30, 0.028), (150, 0.045))):
        a = math.radians(a)
        d = Vector((math.sin(a), -math.cos(a), 0))
        x, y = d.x * (r + 0.004), d.y * (r + 0.004)
        p.append(C.cil(f'colatura{i}', 0.0055, l, (x, y, h - l / 2), 'plastica_verde', seg=8))
        p.append(C.sfera(f'goccia{i}', 0.0078, (x, y, h - l), 'plastica_verde', seg=8))
    p.append(toro('colata_orlo', r - 0.002, 0.0072, (0, 0, h - 0.003), 'plastica_verde', seg=28, schiaccia=0.8))
    # manico a filo con la presa di legno, sulle orecchie laterali
    for s in (1, -1):
        p.append(C.box(f'orecchio{s}', (0.008, 0.03, 0.032), (s * (r + 0.004), 0, h - 0.03), 'alluminio', smussa=0.003))
    pts = [(-(r + 0.01), 0, h - 0.03), (-(r + 0.01), -0.01, h + 0.04), (-0.05, -0.016, h + 0.085), (0.0, -0.018, h + 0.097),
           (0.05, -0.016, h + 0.085), (r + 0.01, -0.01, h + 0.04), (r + 0.01, 0, h - 0.03)]
    p.append(C.tubo('manico', pts, 0.0028, 'ferro_medio', seg=6))
    p.append(C.cil('presa', 0.009, 0.06, (0, -0.018, h + 0.097), 'legno_chiaro', asse='X', seg=10, smussa=0.003))
    return fondi('L4_Vernice', p)


def costruisci(contorno=True):
    C.collezione('L4 Corda, filo e vernice')
    pezzi = [_corda(), _filo(), _vernice()]
    radici = [o for o, _ in pezzi]

    def posa():
        for (o, z), r in zip(pezzi, (0, 20, -25)):
            o.location.z = z
            o.rotation_euler.z = math.radians(r)
        C.in_fila(radici, spazio=0.1)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=14, quota=40, lente=60, posa=posa, inquadra=radici, margine=0.88, lato=(1400, 900))],
    }
