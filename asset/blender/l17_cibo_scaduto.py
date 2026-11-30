# L17 · Cibo scaduto: quello che nessuno ha mai buttato dal frigo della sala ristoro (F17). Deve far ridere:
# colori malati, muffa verde-azzurra a macchie tonde con i ciuffi bianchi, forme gonfie o afflosciate.
# Oggetti da raccogliere. SCALA: grandezza vera o poco più (yogurt e limone 1,3:1, il resto 1:1).
# Sei oggetti, in piedi sul piano XY con il davanti verso -Y; origine al centro della base (z = 0 è dove poggiano).
# Nessuna parte mobile.
#   L17_Yogurt     vasetto con il coperchio di stagnola gonfio a cupola e la muffa che spunta dal bordo (Ø 12 × 17 cm)
#   L17_Latte      cartone da un litro aperto, afflosciato e storto, con la data "12/03" grossa cerchiata in rosso
#                  e il latte cagliato che cola dal beccuccio (8 × 9 × 26 cm)
#   L17_Formaggio  spicchio di formaggio con la crosta, i buchi e le macchie tonde di muffa (12 × 8 × 7 cm)
#   L17_Vaschetta  vaschetta di plastica piena di poltiglia irriconoscibile, con le cupole di muffa che sollevano
#                  il coperchio azzurro (17 × 12 × 10 cm)
#   L17_Limone     mezzo limone rinsecchito e grinzoso, con gli spicchi scuri e una macchia di muffa (Ø 9 × 5 cm)
#   L17_Insalata   busta d'insalata trasparente, sgonfia e storta, con le foglie scure e il fondo di liquame (19 × 25 × 4 cm)
import math, random
import bpy, bmesh
from mathutils import Vector
import comune as C

NOME = 'L17-cibo-scaduto'
DAVANTI = (math.pi / 2, 0, 0)

C.colori({
    'l17_muffa':        ('#6FC0AA', 0.95, 0),
    'l17_muffa_scura':  ('#3F8F7E', 0.95, 0),
    'l17_muffa_bianca': ('#E4F1E8', 0.95, 0),
    'l17_rosa':         ('#E7B2BE', 0.50, 0),
    'l17_crema':        ('#F0E8CF', 0.50, 0),
    'l17_cartone':      ('#EFE9D2', 0.80, 0),
    'l17_cagliato':     ('#EADFA6', 0.60, 0),
    'l17_formaggio':    ('#E9D37C', 0.75, 0),
    'l17_crosta':       ('#B58A3E', 0.80, 0),
    'l17_buco':         ('#CDB25A', 0.80, 0),
    'l17_trasparente':  ('#E6EEE4', 0.20, 0, 0.5),
    'l17_poltiglia':    ('#8C7A45', 0.90, 0),
    'l17_limone':       ('#C4AD3E', 0.70, 0),
    'l17_limone_dentro': ('#BE8F3C', 0.70, 0),
    'l17_marcio':       ('#7E5E2A', 0.85, 0),
    'l17_busta':        ('#E2EEE0', 0.15, 0, 0.3),
    'l17_foglia':       ('#4C7A2C', 0.90, 0),
    'l17_foglia_gialla': ('#A2A044', 0.90, 0),
    'l17_foglia_marcia': ('#6C5726', 0.90, 0),
    'l17_liquame':      ('#7A6532', 0.40, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
def scritta(nome, s, alto, loc, rot, mat, res=2, grassetto=0.0):
    """Scritta piatta (una faccia sola, pochi triangoli): va staccata di un paio di millimetri dalla superficie."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.offset = grassetto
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


def prisma(nome, pts, z0, z1, mat, smussa=0.0, seg=2):
    """Prisma verticale dal poligono pts (piano XY) fra le quote z0 e z1."""
    bm = bmesh.new()
    vb = [bm.verts.new((x, y, z0)) for x, y in pts]
    vt = [bm.verts.new((x, y, z1)) for x, y in pts]
    bm.faces.new(vb)
    bm.faces.new(vt)
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((vb[i], vb[j], vt[j], vt[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


def anello(nome, rx, rz, spessore, loc, mat, seg=20, rot=(math.pi / 2, 0, 0), seme=0):
    """Cerchio a pennarello: corona piatta un po' storta (una faccia sola). Di base sta nel piano XZ, verso -Y."""
    rnd = random.Random(seme)
    bm = bmesh.new()
    fuori, dentro = [], []
    for i in range(seg + 1):
        a = 2 * math.pi * i / seg * 1.08          # gira un po' più di un giro: il tratto si accavalla
        k = 1 + rnd.uniform(-0.04, 0.04) + 0.05 * i / seg
        fuori.append(bm.verts.new((math.cos(a) * rx * k, math.sin(a) * rz * k, 0)))
        dentro.append(bm.verts.new((math.cos(a) * (rx * k - spessore), math.sin(a) * (rz * k - spessore), 0)))
    for i in range(seg):
        bm.faces.new((fuori[i], fuori[i + 1], dentro[i + 1], dentro[i]))
    return C._oggetto(nome, bm, mat, loc, rot, 0, 1)


def grinzoso(ob, ampiezza, seme, ferma=None):
    """Smuove a caso i vertici di un oggetto appena fatto (prima dei modificatori): pelle rinsecchita, plastica sgualcita."""
    rnd = random.Random(seme)
    for v in ob.data.vertices:
        if ferma and ferma(v.co):
            continue
        v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * ampiezza
    return ob


def muffa(nome, x, y, z, r, p, normale=(0, 0, 1), ciuffi=1, seme=0, chiara=False):
    """Macchia tonda di muffa: disco verde-azzurro schiacciato sulla superficie e uno o due ciuffi bianchi sopra."""
    rnd = random.Random(seme)
    n = Vector(normale).normalized()
    rot = n.to_track_quat('Z', 'Y').to_euler()
    d = C.cil(nome, r, 0.003, (x, y, z), 'l17_muffa_scura' if not chiara else 'l17_muffa', seg=10)
    d.rotation_euler = rot
    p.append(d)
    m = C.sfera(nome + '_cupola', r * 0.78, Vector((x, y, z)) + n * 0.0015, 'l17_muffa' if not chiara else 'l17_muffa_bianca', seg=8, scala=(1, 1, 0.45))
    m.rotation_euler = rot
    p.append(m)
    for i in range(ciuffi):
        a = rnd.uniform(0, 2 * math.pi)
        u = n.orthogonal().normalized()
        w = n.cross(u)
        q = Vector((x, y, z)) + n * (r * 0.3) + (u * math.cos(a) + w * math.sin(a)) * r * 0.35
        p.append(C.sfera(f'{nome}_ciuffo{i}', r * 0.38, q, 'l17_muffa_bianca', seg=8))


def fondi(nome, parti):
    """Fonde i pezzi con l'origine al centro della base (centro dell'ingombro in pianta, quota più bassa)
    e lo riporta nell'origine: così poggia sul piano XY."""
    bpy.context.view_layer.update()
    pts = C._punti(parti)
    lo = [min(q[i] for q in pts) for i in range(3)]
    hi = [max(q[i] for q in pts) for i in range(3)]
    base = ((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2])
    ob = C.unisci(nome, parti, base)
    ob.location = (0, 0, 0)
    return ob


# ---------------------------------------------------------------- yogurt col coperchio gonfio (1,3:1)
def _yogurt():
    p = []
    h = 0.095
    p.append(C.tornio('vasetto', [(0.0, 0.0), (0.034, 0.0), (0.037, 0.005), (0.047, h - 0.006), (0.051, h - 0.002), (0.051, h + 0.002), (0.0, h + 0.002)],
                      (0, 0, 0), 'l17_crema', seg=16))
    p.append(C.tornio('etichetta', [(0.0405, 0.025), (0.0455, 0.075)], (0, 0, 0), 'l17_rosa', seg=16))
    # la fragola stinta sul davanti
    p.append(C.sfera('fragola', 0.012, (0, -0.0435, 0.05), 'sugo', seg=8, scala=(1, 0.35, 1.2)))
    # coperchio di stagnola gonfio a cupola, con la linguetta
    p.append(C.tornio('coperchio', [(0.053, h), (0.053, h + 0.006), (0.048, h + 0.026), (0.036, h + 0.044), (0.019, h + 0.054), (0.0, h + 0.057)],
                      (0, 0, 0), 'l17_rosa', seg=16))
    p.append(C.box('linguetta', (0.026, 0.02, 0.003), (0.06, -0.012, h + 0.004), 'l17_rosa', smussa=0, rot=(0, math.radians(-12), math.radians(-20))))
    # muffa che spunta da sotto il bordo del coperchio
    for i, (a, r) in enumerate(((200, 0.012), (240, 0.009), (110, 0.01))):
        t = math.radians(a)
        muffa(f'muffa{i}', 0.052 * math.cos(t), 0.052 * math.sin(t), h + 0.004, r, p, normale=(math.cos(t), math.sin(t), 0.6), seme=i)
    return fondi('L17_Yogurt', p)


# ---------------------------------------------------------------- cartone del latte
def _latte():
    p = []
    w, h, hg = 0.072, 0.195, 0.042                   # lato, corpo, timpano
    # corpo afflosciato: dritto fino a 11 cm (lì ci sono le scritte), poi si strozza e la cima pende verso destra
    bm = bmesh.new()
    anelli = []
    for z, kx, ky, dx in ((0.0, 1.0, 1.0, 0.0), (0.11, 1.0, 1.0, 0.0), (0.15, 0.92, 0.86, 0.006), (h, 0.95, 0.93, 0.022)):
        anelli.append([bm.verts.new((x * w / 2 * kx + dx, y * w / 2 * ky, z)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for A, B in zip(anelli, anelli[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bm.faces.new(anelli[0][::-1])
    bm.faces.new(anelli[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    p.append(C._oggetto('cartone', bm, 'l17_cartone', (0, 0, 0), (0, 0, 0), 0.004, 2))
    # timpano blu con la cresta, un po' piegato; il beccuccio aperto sul davanti a destra
    dx, a, ay = 0.022, w / 2 * 0.95, w / 2 * 0.93
    gr = math.radians(12)
    g = C._oggetto('timpano', _timpano(a, ay, hg), 'plastica_blu', (dx, 0, h - 0.001), (0, gr, 0), 0.003, 1)
    p.append(g)
    p.append(C.box('cresta', (2 * a + 0.004, 0.006, 0.018), (dx + (hg + 0.006) * math.sin(gr), 0, h + (hg + 0.006) * math.cos(gr)), 'plastica_blu',
                   smussa=0.002, seg=1, rot=(0, gr, 0)))
    becco = bmesh.new()
    vv = [becco.verts.new(c) for c in ((0.0, 0.0, 0.0), (-0.024, 0.0, 0.0), (-0.012, 0.0, 0.03), (-0.012, -0.026, 0.012))]
    for f in ((0, 1, 2), (0, 3, 1), (1, 3, 2), (2, 3, 0)):
        becco.faces.new([vv[i] for i in f])
    bmesh.ops.recalc_face_normals(becco, faces=becco.faces)
    p.append(C._oggetto('becco', becco, 'l17_cartone', (dx + a - 0.004, -ay + 0.002, h + 0.006), (0, 0, 0), 0.002, 1))
    # latte cagliato che cola dal becco lungo il davanti
    p.append(C.sfera('grumo', 0.009, (dx + a - 0.016, -ay - 0.012, h + 0.008), 'l17_cagliato', seg=8, scala=(1.2, 1, 0.7)))
    p.append(C.sfera('colata', 0.007, (dx + a - 0.016, -ay - 0.002, h - 0.022), 'l17_cagliato', seg=8, scala=(0.8, 0.5, 3.2)))
    # davanti (dritto): fascia blu, "LATTE", la data grossa cerchiata in rosso
    yf = -w / 2
    p.append(C.box_da('fascia', (-w / 2 + 0.004, yf - 0.0012, 0.008), (w / 2 - 0.004, yf + 0.002, 0.022), 'plastica_blu', smussa=0, seg=1))
    p.append(scritta('marca', 'LATTE', 0.019, (0.0, yf - 0.0015, 0.096), DAVANTI, 'plastica_blu', grassetto=0.0012))
    p.append(scritta('scad', 'SCAD.', 0.009, (0.0, yf - 0.0015, 0.068), DAVANTI, 'inchiostro', grassetto=0.0006))
    p.append(scritta('data', '12/03', 0.021, (0.0, yf - 0.0015, 0.05), DAVANTI, 'inchiostro', grassetto=0.0012))
    p.append(anello('cerchio', 0.034, 0.023, 0.0035, (0.0, yf - 0.0022, 0.056), 'rosso_etichetta', seme=2))
    return fondi('L17_Latte', p)


def _timpano(a, ay, hg):
    """Il tetto del cartone: due falde che salgono alla cresta (lungo X) e i triangoli piegati sui lati."""
    bm = bmesh.new()
    b = [bm.verts.new(c) for c in ((-a, -ay, 0), (a, -ay, 0), (a, ay, 0), (-a, ay, 0))]
    t = [bm.verts.new(c) for c in ((-a, 0, hg), (a, 0, hg))]
    for f in ((b[0], b[1], t[1], t[0]), (b[2], b[3], t[0], t[1]), (b[1], b[2], t[1]), (b[3], b[0], t[0]), (b[3], b[2], b[1], b[0])):
        bm.faces.new(f)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


# ---------------------------------------------------------------- spicchio di formaggio
def _formaggio():
    p = []
    R, h = 0.12, 0.068
    a0, a1 = math.radians(-20), math.radians(20)
    arco = [(R * math.cos(a0 + (a1 - a0) * i / 6), R * math.sin(a0 + (a1 - a0) * i / 6)) for i in range(7)]
    dentro = [(x * (R - 0.012) / R, y * (R - 0.012) / R) for x, y in arco]
    p.append(prisma('pasta', [(0.0, 0.0)] + dentro, 0, h, 'l17_formaggio', smussa=0.004, seg=1))
    p.append(prisma('crosta', arco + dentro[::-1], 0, h, 'l17_crosta', smussa=0.004, seg=1))
    # due buchi sulle facce tagliate
    for i, (u, z, r, lato) in enumerate(((0.05, 0.035, 0.009, -1), (0.085, 0.022, 0.007, -1), (0.07, 0.045, 0.008, 1))):
        a = a0 if lato < 0 else a1
        nx, ny = math.sin(a) * (-lato), -math.cos(a) * (-lato)
        b = C.cil(f'buco{i}', r, 0.003, (u * math.cos(a) + nx * 0.0005, u * math.sin(a) + ny * 0.0005, z), 'l17_buco', seg=10)
        b.rotation_euler = Vector((nx, ny, 0)).to_track_quat('Z', 'Y').to_euler()
        p.append(b)
    # macchie tonde di muffa sopra e sui fianchi
    muffa('muffa0', 0.07, 0.008, h, 0.016, p, normale=(0, 0, 1), ciuffi=2, seme=1)
    muffa('muffa1', 0.035, -0.004, h, 0.01, p, normale=(0, 0, 1), seme=2, chiara=True)
    a = a0
    muffa('muffa2', 0.095 * math.cos(a), 0.095 * math.sin(a), 0.03, 0.013, p, normale=(math.sin(a), -math.cos(a), 0), seme=3)
    muffa('muffa3', R * math.cos(0.12), R * math.sin(0.12), 0.042, 0.014, p, normale=(math.cos(0.12), math.sin(0.12), 0), seme=4, chiara=True)
    return fondi('L17_Formaggio', p)


# ---------------------------------------------------------------- vaschetta con la poltiglia
def _vaschetta():
    p = []
    w, d, h, s = 0.165, 0.12, 0.06, 0.004
    p.append(C.box_da('fondo', (-w / 2, -d / 2, 0), (w / 2, d / 2, s), 'l17_trasparente', smussa=0.003, seg=1))
    for nome, q0, q1 in (('parete_d', (-w / 2, -d / 2, 0), (w / 2, -d / 2 + s, h)), ('parete_r', (-w / 2, d / 2 - s, 0), (w / 2, d / 2, h)),
                         ('parete_s', (-w / 2, -d / 2 + s, 0), (-w / 2 + s, d / 2 - s, h)), ('parete_e', (w / 2 - s, -d / 2 + s, 0), (w / 2, d / 2 - s, h))):
        p.append(C.box_da(nome, q0, q1, 'l17_trasparente', smussa=0.002, seg=1))
    p.append(C.box_da('orlo', (-w / 2 - 0.003, -d / 2 - 0.003, h - 0.005), (w / 2 + 0.003, d / 2 + 0.003, h), 'l17_trasparente', smussa=0.002, seg=1))
    # poltiglia color fango che riempie la vaschetta
    p.append(C.box_da('poltiglia', (-w / 2 + s, -d / 2 + s, s), (w / 2 - s, d / 2 - s, h - 0.012), 'l17_poltiglia', smussa=0.0, seg=1))
    # cupole di muffa: la grande davanti solleva il coperchio
    zm = h - 0.014
    for i, (x, y, r, k, mat) in enumerate(((0.0, -0.012, 0.038, 1.55, 'l17_muffa'), (-0.05, 0.02, 0.026, 0.7, 'l17_muffa_scura'),
                                           (0.05, 0.015, 0.024, 0.65, 'l17_muffa'), (0.055, -0.035, 0.016, 0.6, 'l17_muffa_bianca'),
                                           (-0.052, -0.036, 0.015, 0.6, 'l17_muffa_scura'))):
        p.append(C.sfera(f'cupola{i}', r, (x, y, zm), mat, seg=8 if r < 0.03 else 10, scala=(1, 1, k)))
    for i, (x, y, z, r) in enumerate(((-0.012, -0.03, zm + 0.04, 0.012), (0.014, -0.022, zm + 0.048, 0.01), (-0.045, 0.03, zm + 0.015, 0.009),
                                      (0.045, 0.024, zm + 0.013, 0.008))):
        p.append(C.sfera(f'ciuffo{i}', r, (x, y, z), 'l17_muffa_bianca', seg=8))
    # coperchio azzurro: incernierato al bordo dietro, sollevato davanti dalla cupola
    g = math.radians(-30)
    L = d + 0.008
    yr, zr = d / 2 + 0.004, h + 0.004
    p.append(C.box('coperchio', (w + 0.008, L, 0.008), (0, yr - L / 2 * math.cos(g), zr - L / 2 * math.sin(g)), 'azzurro', smussa=0.004, seg=1,
                   rot=(g, 0, 0)))
    return fondi('L17_Vaschetta', p)


# ---------------------------------------------------------------- mezzo limone rinsecchito (1,3:1)
def _limone():
    p = []
    R = 0.045
    # buccia: mezza sfera grinzosa, con il bordo che si arriccia in su e il pizzo sotto
    prof = [(0.0, 0.0), (0.012, 0.002), (0.026, 0.008), (0.036, 0.017), (0.043, 0.029), (R, 0.042), (R - 0.001, 0.05), (R - 0.006, 0.052),
            (R - 0.008, 0.045), (0.0, 0.045)]
    b = C.tornio('buccia', prof, (0, 0, 0), 'l17_limone', seg=14)
    grinzoso(b, 0.0025, 5, ferma=lambda co: co.z < 0.001 or (co.z > 0.044 and co.x * co.x + co.y * co.y < 0.038 ** 2))
    p.append(b)
    p.append(C.cil('pizzo', 0.008, 0.008, (0, 0, 0.004), 'l17_marcio', seg=8, r2=0.004))
    # polpa: disco infossato, più scuro, con gli spicchi
    zp = 0.044
    p.append(C.cil('bianco', R - 0.008, 0.004, (0, 0, zp + 0.002), 'l17_crema', seg=14))
    p.append(C.cil('polpa', R - 0.013, 0.004, (0, 0, zp + 0.0025), 'l17_limone_dentro', seg=14))
    for i in range(8):
        a = 2 * math.pi * i / 8
        p.append(C.box(f'spicchio{i}', (R - 0.016, 0.0025, 0.002), ((R - 0.016) / 2 * math.cos(a), (R - 0.016) / 2 * math.sin(a), zp + 0.0048),
                       'l17_marcio', smussa=0, rot=(0, 0, a)))
    p.append(C.cil('centro', 0.006, 0.003, (0, 0, zp + 0.005), 'l17_crema', seg=8))
    # macchie marroni sulla buccia e una di muffa sulla polpa
    for i, (a, z) in enumerate(((-100, 0.02), (30, 0.032))):
        t = math.radians(a)
        rr = 0.036 if z < 0.025 else 0.043
        m = C.sfera(f'marcio{i}', 0.012, (rr * math.cos(t), rr * math.sin(t), z), 'l17_marcio', seg=8, scala=(1, 1, 0.3))
        m.rotation_euler = Vector((math.cos(t), math.sin(t), 0.3)).to_track_quat('Z', 'Y').to_euler()
        p.append(m)
    muffa('muffa', 0.014, -0.01, zp + 0.005, 0.013, p, normale=(0, 0, 1), ciuffi=1, seme=8)
    return fondi('L17_Limone', p)


# ---------------------------------------------------------------- busta d'insalata
def _insalata():
    p = []
    a, b = 0.09, 0.115
    # cuscino sgonfio: griglia con l'altezza che cala verso i bordi, un po' storta
    nx, ny = 6, 8
    rnd = random.Random(4)
    bm = bmesh.new()
    sopra, sotto = {}, {}
    for i in range(nx + 1):
        for j in range(ny + 1):
            u, v = -1 + 2 * i / nx, -1 + 2 * j / ny
            f = max(0.0, (1 - abs(u) ** 3) * (1 - abs(v) ** 4))
            x, y = u * a * (1 - 0.06 * f), v * b
            zt = 0.003 + 0.048 * f * (0.75 + 0.25 * (v + 1) / 2) + rnd.uniform(-0.003, 0.003) * f
            sopra[i, j] = bm.verts.new((x, y, zt))
            sotto[i, j] = bm.verts.new((x, y, 0.0)) if 0 < i < nx and 0 < j < ny else sopra[i, j]
    for i in range(nx):
        for j in range(ny):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            bm.faces.new([sopra[k] for k in q])
            fs = [sotto[k] for k in q[::-1]]
            if len(set(fs)) >= 3:
                fs2 = []
                for v in fs:
                    if v not in fs2:
                        fs2.append(v)
                bm.faces.new(fs2)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    busta = C._oggetto('busta', bm, 'l17_busta', (0, 0, 0), (0, 0, 0), 0, 1)
    p.append(busta)
    # saldature alle due estremità, con le righine
    for s in (-1, 1):
        y0, y1 = sorted((s * (b - 0.01), s * (b + 0.014)))
        p.append(C.box_da(f'saldatura{s}', (-a, y0, 0.0), (a, y1, 0.004), 'l17_busta', smussa=0, seg=1))
        for k in range(2):
            yy = s * (b + 0.003 + k * 0.006)
            p.append(C.box_da(f'righina{s}{k}', (-a + 0.004, yy - 0.001, 0.004), (a - 0.004, yy + 0.001, 0.0048), 'plastica_bianca', smussa=0, seg=1))
    # foglie scure e marce dentro, e il liquame sul fondo da una parte
    for i, (x, y, z, r, mat) in enumerate(((-0.04, -0.05, 0.012, 0.035, 'l17_foglia'), (0.03, -0.045, 0.012, 0.03, 'l17_foglia_marcia'),
                                           (0.0, 0.0, 0.016, 0.042, 'l17_foglia'), (-0.035, 0.06, 0.014, 0.032, 'l17_foglia_gialla'),
                                           (0.04, 0.055, 0.014, 0.032, 'l17_foglia'), (0.035, 0.0, 0.026, 0.026, 'l17_foglia_marcia'),
                                           (-0.03, 0.01, 0.028, 0.026, 'l17_foglia_gialla'))):
        f = C.sfera(f'foglia{i}', r, (x, y, z), mat, seg=8, scala=(1.25, 0.9, 0.36))
        f.rotation_euler.z = i * 0.9
        p.append(f)
    p.append(C.sfera('liquame', 0.07, (0.0, -0.085, 0.006), 'l17_liquame', seg=10, scala=(1.1, 0.35, 0.08)))
    # etichetta verde sbiadita al centro, sopra
    p.append(C.box('etichetta', (0.13, 0.05, 0.002), (0.0, 0.02, 0.0505), 'stoffa_verde', smussa=0, rot=(0, 0, math.radians(3))))
    p.append(scritta('scritta', 'INSALATA', 0.02, (0.0, 0.02, 0.052), (0, 0, math.radians(3)), 'plastica_bianca', grassetto=0.0012))
    return fondi('L17_Insalata', p)


def pezzi():
    """Costruisce i sei oggetti (nell'origine) e li restituisce per nome: servono anche all'anteprima di F17."""
    return {o.name: o for o in (_yogurt(), _latte(), _formaggio(), _vaschetta(), _limone(), _insalata())}


def costruisci(contorno=True):
    C.collezione('L17 Cibo scaduto')
    tutti = pezzi()
    radici = list(tutti.values())

    def posa():
        for o, r in zip(radici, (0, -12, 25, 8, 0, 4)):
            o.rotation_euler.z = math.radians(r)
        C.in_fila(radici, spazio=0.05)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=14, quota=26, lente=60, posa=posa, inquadra=radici, margine=0.88, lato=(1400, 800))],
    }
