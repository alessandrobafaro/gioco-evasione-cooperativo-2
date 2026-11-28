# L6 · Il sonnifero e il caffè della guardia: boccetta di gocce per dormire e tazzina di caffè con il piattino.
# Oggetti da raccogliere. SCALA 2:1 come la chiave L1 (sono più piccoli di 15 cm): la boccetta vera è alta 10 cm,
# qui 20; la tazzina vera è Ø 6,5 cm con il piattino da 12, qui 13 e 24.
# Due oggetti, in piedi sul piano XY; origine al centro dell'ingombro. Nessuna parte mobile.
#   L6_Sonnifero   boccetta di vetro ambrato con il contagocce nero e l'etichetta bianca con la luna e "Zz"
#   L6_Caffe       tazzina bianca con il caffè, sul piattino; il manico verso +X
import math
import bmesh
from mathutils import Vector
import comune as C

NOME = 'L6-sonnifero-caffe'

C.colori({
    'l6_ambra': ('#B0612A', 0.15, 0),
    'l6_caffe': ('#4A2A1A', 0.25, 0),
    'l6_crema': ('#B98250', 0.60, 0),
})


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


def sagoma_su_cilindro(nome, pts, r, z0, sp, mat, ang0=-math.pi / 2):
    """Figura piatta (pts in metri: x lungo la circonferenza, y in altezza) incollata su un cilindro di raggio r,
    centrata sull'angolo ang0 (-90° = davanti, verso -Y), con spessore sp verso fuori."""
    bm = bmesh.new()

    def su(x, y, rr):
        a = ang0 + x / r
        return bm.verts.new((rr * math.cos(a), rr * math.sin(a), z0 + y))
    vi = [su(x, y, r - 0.0005) for x, y in pts]
    vo = [su(x, y, r + sp) for x, y in pts]
    bm.faces.new(vi)
    bm.faces.new(vo)
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((vi[i], vi[j], vo[j], vo[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def luna(R, cx, cy, n=12):
    """Falce di luna: arco esterno e arco interno di un cerchio spostato."""
    pts = []
    for i in range(n + 1):
        a = math.radians(60 + 240 * i / n)
        pts.append((cx + R * math.cos(a), cy + R * math.sin(a)))
    for i in range(n + 1):
        a = math.radians(300 - 240 * i / n)
        r2 = R * 0.82
        pts.append((cx + R * 0.45 + r2 * math.cos(a) * 0.95, cy + r2 * math.sin(a) * 0.9))
    return pts


# ---------------------------------------------------------------- boccetta
def _sonnifero():
    p = []
    r = 0.032
    corpo = [(0.0, 0.0), (0.029, 0.0), (r, 0.004), (r, 0.096), (0.03, 0.106), (0.021, 0.116), (0.0135, 0.121), (0.0135, 0.13), (0.0, 0.13)]
    p.append(C.tornio('vetro', corpo, (0, 0, 0), 'l6_ambra', seg=20))
    # etichetta bianca con la luna, le stelline e "Zz"
    p.append(C.cil('etichetta', r + 0.0012, 0.058, (0, 0, 0.052), 'bianco_smalto', seg=20))
    p.append(C.cil('etichetta_riga', r + 0.0018, 0.008, (0, 0, 0.03), 'plastica_blu', seg=20))
    p.append(sagoma_su_cilindro('luna', luna(0.014, -0.009, 0.0), r + 0.0012, 0.058, 0.0012, 'plastica_blu'))
    zz = scritta('zz', 'Zz', 0.016, 0.0012, (0, 0, 0), (math.pi / 2, 0, 0), 'plastica_blu', grassetto=0.0009)
    a = -math.pi / 2 + 0.014 / r
    zz.location = ((r + 0.0018) * math.cos(a), (r + 0.0018) * math.sin(a), 0.06)
    zz.rotation_euler = (math.pi / 2, 0, a + math.pi / 2)
    p.append(zz)
    # contagocce: ghiera nera, collo e tettarella di gomma
    p.append(C.cil('ghiera', 0.0175, 0.024, (0, 0, 0.13), 'plastica_nera', seg=16, smussa=0.003))
    for z in (0.123, 0.13, 0.137):
        p.append(toro(f'zigrino{z}', 0.0178, 0.0018, (0, 0, z), 'plastica_nera', seg=16))
    tett = [(0.0, 0.14), (0.011, 0.14), (0.0113, 0.147), (0.0098, 0.154), (0.0102, 0.161), (0.0118, 0.169), (0.0128, 0.178),
            (0.0124, 0.187), (0.0104, 0.194), (0.0062, 0.1985), (0.0, 0.2)]
    p.append(C.tornio('tettarella', tett, (0, 0, 0), 'gomma_nera', seg=16))
    return fondi('L6_Sonnifero', p)


# ---------------------------------------------------------------- tazzina sul piattino
def _caffe():
    p = []
    piatto = [(0.0, 0.0), (0.055, 0.0), (0.06, 0.005), (0.09, 0.012), (0.116, 0.022), (0.121, 0.028), (0.117, 0.03),
              (0.09, 0.019), (0.05, 0.014), (0.0, 0.014)]
    p.append(C.tornio('piattino', piatto, (0, 0, 0), 'ceramica', seg=32))
    p.append(toro('piattino_filo', 0.104, 0.0018, (0, 0, 0.0215), 'ottone', seg=32, schiaccia=0.5))
    z0 = 0.014
    tazza = [(0.0, 0.0), (0.034, 0.0), (0.037, 0.006), (0.043, 0.012), (0.052, 0.035), (0.06, 0.07), (0.0645, 0.098),
             (0.065, 0.104), (0.06, 0.104), (0.0575, 0.09), (0.05, 0.055), (0.04, 0.026), (0.0, 0.022)]
    p.append(C.tornio('tazzina', [(r, z + z0) for r, z in tazza], (0, 0, 0), 'ceramica', seg=32))
    p.append(toro('tazzina_filo', 0.0638, 0.0016, (0, 0, z0 + 0.094), 'ottone', seg=32, schiaccia=0.6))
    # caffè con la crema sul bordo
    zc = z0 + 0.086
    p.append(C.cil('caffe', 0.056, 0.004, (0, 0, zc), 'l6_caffe', seg=32))
    p.append(toro('crema', 0.051, 0.0042, (0, 0, zc + 0.002), 'l6_crema', seg=32, schiaccia=0.45))
    # manico ad orecchio
    p.append(C.tubo('manico', [(0.05, 0, z0 + 0.082), (0.078, 0, z0 + 0.088), (0.094, 0, z0 + 0.068), (0.08, 0, z0 + 0.044), (0.054, 0, z0 + 0.044)],
                    0.0075, 'ceramica', seg=8))
    return fondi('L6_Caffe', p)


def costruisci(contorno=True):
    C.collezione('L6 Sonnifero e caffè')
    pezzi = [_sonnifero(), _caffe()]
    radici = [o for o, _ in pezzi]

    def posa():
        for (o, z), r in zip(pezzi, (-12, 20)):
            o.location.z = z
            o.rotation_euler.z = math.radians(r)
        C.in_fila(radici, spazio=0.08)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=12, quota=30, lente=60, posa=posa, inquadra=radici, margine=0.84, lato=(1100, 900))],
    }
