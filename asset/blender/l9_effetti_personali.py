# L9 · Effetti personali dalla matricola: il sacco numerato, l'orologio, il telefono e il portafogli.
# Oggetti da raccogliere. SCALA: il sacco a grandezza vera (30 × 22 × 40 cm); l'orologio e il portafogli 2:1 come la
# chiave L1 (cassa vera Ø 4 cm, portafogli vero 11 × 9 cm); il telefono 1,5:1 (vero 15 × 7 cm, qui 22 × 11).
# Quattro oggetti; origine al centro dell'ingombro. Nessuna parte mobile.
#   L9_Sacco         sacco di tela grezza chiuso con il laccio, la toppa bianca con il numero 0417 sul davanti (-Y)
#                    e il cartellino legato al collo; in piedi
#   L9_Orologio      orologio da polso disteso, quadrante bianco con le lancette, cinturino di pelle con la fibbia;
#                    le ore 12 verso +Y
#   L9_Telefono      smartphone disteso con lo schermo acceso (icone colorate) verso +Z, la testa verso +Y
#   L9_Portafogli    portafogli di cuoio chiuso, con le cuciture, una banconota e una tessera che spuntano davanti (-Y)
import math, random
import bmesh
from mathutils import Vector, Euler
import comune as C

NOME = 'L9-effetti-personali'

C.colori({
    'l9_cuoio': ('#9A5A34', 0.60, 0),
    'l9_cucitura': ('#EBD9A8', 0.80, 0),
    'l9_banconota': ('#9CC59A', 0.80, 0),
    'l9_spago': ('#A88B5E', 0.95, 0),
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


def rett_tondo(lx, ly, r, n=3, cx=0.0, cy=0.0):
    pts = []
    for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        ox, oy = cx + sx * (lx / 2 - r), cy + sy * (ly / 2 - r)
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((ox + r * math.cos(a), oy + r * math.sin(a)))
    return pts


def prisma(nome, pts, z0, z1, mat, smussa=0.0, seg=2):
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


# ---------------------------------------------------------------- sacco
def _sacco():
    p = []
    sy = 0.74                                # il sacco è schiacciato davanti e dietro
    corpo = [(0.0, 0.0), (0.11, 0.0), (0.14, 0.018), (0.152, 0.07), (0.15, 0.2), (0.138, 0.26), (0.105, 0.305),
             (0.06, 0.332), (0.034, 0.342), (0.0, 0.342)]
    ob = C.tornio('sacco', corpo, (0, 0, 0), 'tela_grezza', seg=20)
    ob.scale = (1, sy, 1)
    p.append(ob)
    # il collo stretto dal laccio e la stoffa che sbuffa sopra, in pieghe
    p.append(C.cil('collo', 0.034, 0.03, (0, 0, 0.352), 'tela_grezza', seg=12))
    for k in range(7):
        a = 2 * math.pi * k / 7 + 0.3
        f = C.box(f'piega{k}', (0.05, 0.03, 0.065), (0.03 * math.cos(a), 0.03 * math.sin(a) * 0.9, 0.39), 'tela_grezza', smussa=0.013, seg=3,
                  rot=(0, math.radians(18), a))
        p.append(f)
    p.append(toro('laccio', 0.037, 0.0055, (0, 0, 0.352), 'l9_spago', seg=16))
    # cartellino appeso al laccio
    p.append(C.tubo('spago_cartellino', [(0.026, -0.024, 0.352), (0.04, -0.06, 0.322), (0.05, -0.088, 0.29)], 0.002, 'l9_spago', seg=4))
    cart = C.box('cartellino', (0.06, 0.004, 0.036), (0.052, -0.104, 0.268), 'cartella_gialla', smussa=0.002, rot=(math.radians(-30), 0, math.radians(-20)))
    p.append(cart)
    # la scritta sta sulla faccia davanti del cartellino
    rc = Euler((math.radians(-30), 0, math.radians(-20)))
    pos = Vector((0.052, -0.104, 0.268)) + rc.to_matrix() @ Vector((0, -0.0028, 0))
    p.append(scritta('cartellino_n', '417', 0.016, 0.0015, tuple(pos), (math.radians(90 - 30), 0, math.radians(-20)), 'inchiostro', grassetto=0.0007))
    # toppa cucita sul davanti con il numero grande
    yf = -0.152 * sy
    p.append(C.box('toppa', (0.13, 0.016, 0.085), (0, yf + 0.004, 0.15), 'bianco_smalto', smussa=0.004))
    p.append(scritta('numero', '0417', 0.046, 0.003, (0, yf - 0.0045, 0.15), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0015))
    for z in (0.104, 0.196):
        for k in range(6):
            p.append(C.box(f'punto{z}{k}', (0.012, 0.002, 0.0025), (-0.05 + k * 0.02, yf - 0.0045, z), 'stoffa_grigia', smussa=0))
    return fondi('L9_Sacco', p)


# ---------------------------------------------------------------- orologio (2:1)
def _orologio():
    p = []
    R = 0.04
    # cinturino di pelle: due strisce che escono dalla cassa (le 12 verso +Y)
    w, lun, sp = 0.038, 0.13, 0.007
    p.append(C.box_da('cinturino_su', (-w / 2, R - 0.01, 0), (w / 2, R + lun, sp), 'similpelle', smussa=0.003))
    p.append(C.box_da('cinturino_giu', (-w / 2, -R - lun * 0.85, 0), (w / 2, -R + 0.01, sp), 'similpelle', smussa=0.003))
    # buchi sul cinturino lungo e fibbia su quello corto
    for k in range(4):
        p.append(C.cil(f'buco{k}', 0.0032, 0.002, (0, R + 0.05 + k * 0.018, sp), 'inchiostro', seg=8))
    yb = -R - lun * 0.85 + 0.012
    p.append(toro('fibbia', 0.02, 0.0028, (0, yb, sp / 2 + 0.002), 'inox', seg=16, schiaccia=0.7))
    p.append(C.box('fibbia_lingua', (0.004, 0.03, 0.003), (0, yb + 0.008, sp + 0.002), 'inox', smussa=0.001))
    p.append(C.box('passante', (w + 0.004, 0.008, sp + 0.003), (0, yb + 0.03, sp / 2), 'similpelle', smussa=0.002))
    # cassa d'acciaio con la corona a ore 3
    cassa = [(0.0, 0.0), (R - 0.004, 0.0), (R, 0.006), (R, 0.016), (R - 0.004, 0.022), (0.0, 0.022)]
    p.append(C.tornio('cassa', cassa, (0, 0, 0), 'inox', seg=28))
    for s in (1, -1):
        p.append(C.box(f'anse{s}', (0.03, 0.016, 0.01), (0, s * (R - 0.002), 0.008), 'inox', smussa=0.003))
    p.append(C.cil('corona', 0.0055, 0.008, (R + 0.003, 0, 0.012), 'inox', asse='X', seg=10, smussa=0.0015))
    zq = 0.022
    p.append(C.cil('quadrante', R - 0.006, 0.002, (0, 0, zq), 'bianco_smalto', seg=28))
    # indici delle ore e lancette
    for h in range(12):
        a = math.pi / 2 - 2 * math.pi * h / 12
        grande = h % 3 == 0
        l = 0.008 if grande else 0.0045
        rr = R - 0.012 - l / 2
        p.append(C.box(f'indice{h}', (0.0028 if grande else 0.002, l, 0.0012), (rr * math.cos(a), rr * math.sin(a), zq + 0.0012), 'inchiostro', smussa=0,
                       rot=(0, 0, a - math.pi / 2)))
    for nome, ang, l, larg, mat in (('ore', 300, 0.016, 0.0032, 'inchiostro'), ('minuti', 60, 0.026, 0.0024, 'inchiostro'), ('secondi', 200, 0.028, 0.001, 'rosso_etichetta')):
        a = math.radians(90 - ang)
        p.append(C.box(f'lancetta_{nome}', (larg, l, 0.001), (math.cos(a) * l * 0.4, math.sin(a) * l * 0.4, zq + 0.0022 + (0.0008 if nome == 'secondi' else 0)),
                       mat, smussa=0, rot=(0, 0, a - math.pi / 2)))
    p.append(C.cil('perno', 0.0025, 0.003, (0, 0, zq + 0.0025), 'inchiostro', seg=8))
    return fondi('L9_Orologio', p)


# ---------------------------------------------------------------- telefono (1,5:1)
def _telefono():
    p = []
    lx, ly, sp = 0.108, 0.224, 0.014
    p.append(prisma('scocca', rett_tondo(lx, ly, 0.016, n=4), 0, sp, 'plastica_nera', smussa=0.003, seg=3))
    zs = sp
    p.append(prisma('schermo', rett_tondo(lx - 0.012, ly - 0.014, 0.012, n=4), zs, zs + 0.0006, 'schermo_acceso'))
    p.append(C.cil('fotocamera', 0.0035, 0.0012, (0, ly / 2 - 0.016, zs + 0.0008), 'plastica_nera', seg=10))
    p.append(scritta('ora', '12:47', 0.016, 0.0006, (0, ly / 2 - 0.038, zs + 0.0008), (0, 0, 0), 'bianco_smalto', grassetto=0.0006))
    # icone delle app: 4 × 4 quadratini colorati e la barra in basso
    rnd = random.Random(2)
    tinte = ['plastica_rossa', 'plastica_gialla', 'plastica_verde', 'plastica_blu', 'plastica_arancio', 'bianco_smalto']
    q = 0.0155
    for i in range(4):
        for j in range(4):
            if (i, j) in ((3, 3), (2, 3)):
                continue
            x, y = (i - 1.5) * 0.023, 0.02 - j * 0.025
            p.append(C.box(f'icona{i}{j}', (q, q, 0.0008), (x, y, zs + 0.001), rnd.choice(tinte), smussa=0))
    p.append(prisma('barra', rett_tondo(lx - 0.024, 0.024, 0.008, cy=-ly / 2 + 0.024), zs + 0.0006, zs + 0.001, 'schermo'))
    for i in range(4):
        p.append(C.box(f'dock{i}', (q, q, 0.0008), ((i - 1.5) * 0.023, -ly / 2 + 0.024, zs + 0.0014), tinte[i], smussa=0))
    # tasti sul fianco destro
    for y, l in ((0.05, 0.03), (0.0, 0.018)):
        p.append(C.box(f'tasto{y}', (0.003, l, 0.005), (lx / 2 + 0.001, y, sp / 2), 'ferro_scuro', smussa=0.0012))
    return fondi('L9_Telefono', p)


# ---------------------------------------------------------------- portafogli (2:1)
def _portafogli():
    p = []
    lx, ly, sp = 0.22, 0.17, 0.034
    # banconota e tessera che spuntano dal lato aperto (-Y, il davanti)
    p.append(C.box('banconota', (0.15, 0.06, 0.0025), (0.012, -ly / 2 + 0.012, sp / 2 + 0.002), 'l9_banconota', smussa=0.0008, rot=(0, 0, math.radians(4))))
    p.append(scritta('banconota_n', '50', 0.018, 0.0008, (0.065, -ly / 2 - 0.006, sp / 2 + 0.0034), (0, 0, math.radians(4)), 'stoffa_verde', grassetto=0.0008))
    p.append(C.box('tessera', (0.06, 0.05, 0.003), (-0.06, -ly / 2 + 0.006, sp / 2 - 0.004), 'plastica_blu', smussa=0.002, rot=(0, 0, math.radians(-6))))
    # le due metà di cuoio, piegate a libro sul lato +Y
    p.append(prisma('meta_sotto', rett_tondo(lx, ly, 0.018), 0, sp / 2 - 0.001, 'l9_cuoio', smussa=0.006, seg=3))
    p.append(prisma('meta_sopra', rett_tondo(lx, ly, 0.018), sp / 2 - 0.001, sp, 'l9_cuoio', smussa=0.006, seg=3))
    p.append(C.box_da('piega', (-lx / 2 + 0.012, ly / 2 - 0.012, 0.004), (lx / 2 - 0.012, ly / 2 + 0.002, sp - 0.004), 'l9_cuoio', smussa=0.008, seg=3))
    # cucitura tratteggiata sul bordo di sopra
    m = 0.011
    xa, xb, ya, yb = -lx / 2 + m, lx / 2 - m, -ly / 2 + m, ly / 2 - m
    k = 0
    for (x0, y0), (x1, y1) in (((xa, ya), (xb, ya)), ((xb, ya), (xb, yb)), ((xb, yb), (xa, yb)), ((xa, yb), (xa, ya))):
        lun = math.hypot(x1 - x0, y1 - y0)
        n = int(lun / 0.014)
        for i in range(n):
            t = (i + 0.5) / n
            ang = math.atan2(y1 - y0, x1 - x0)
            p.append(C.box(f'punto{k}', (0.0075, 0.0022, 0.001), (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, sp + 0.0002), 'l9_cucitura', smussa=0, rot=(0, 0, ang)))
            k += 1
    return fondi('L9_Portafogli', p)


def costruisci(contorno=True):
    C.collezione('L9 Effetti personali')
    pezzi = [_sacco(), _orologio(), _telefono(), _portafogli()]
    radici = [o for o, _ in pezzi]
    sacco, orologio, telefono, portafogli = radici

    def posa():
        for (o, z), r in zip(pezzi, (-10, 8, -6, 12)):
            o.location.z = z
            o.rotation_euler.z = math.radians(r)
        C.in_fila(radici, spazio=0.08)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=10, quota=42, lente=60, posa=posa, inquadra=radici, margine=0.88, lato=(1400, 900))],
    }
