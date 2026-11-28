# L2 · Badge e pass: badge dell'agente, badge del personale civile, pass del visitatore e pass del visitatore falso.
# Oggetti da raccogliere. SCALA 2:1 come la chiave L1: una tessera vera è 54 × 86 mm, qui è 108 × 171 mm.
# Quattro oggetti, uno per tessera, ognuno adagiato sul piano XY con la faccia stampata verso +Z e la clip verso +Y;
# origine al centro dell'ingombro (per farli girare mentre aspettano di essere raccolti). Nessuna parte mobile.
#   L2_BadgeAgente     bianco con la fascia blu, la stella dorata, la foto e il codice a barre; avvolgibile a yo-yo
#   L2_BadgeCivile     bianco con la fascia verde, foto e righe del nome; clip a molla
#   L2_PassVisitatore  bianco con la fascia arancione, la grande V e il numero; clip a molla
#   L2_PassFalso       il pass rifatto in ufficio: fascia gialla (colore sbagliato), scritte a penna storte,
#                      V fatta a pennarello, carta plastificata con il bordo trasparente e un anellino al posto della clip
import math, random
import bmesh
import comune as C

NOME = 'L2-badge-e-pass'
LX, LY, SP = 0.108, 0.171, 0.004       # tessera (2:1, spessore esagerato)
SU = SP / 2                            # faccia stampata
ALTO = 0.0007                          # rilievo degli strati stampati

C.colori({
    'l2_biro': ('#2D4FB0', 0.60, 0),
    'l2_pennarello': ('#E8833A', 0.60, 0),
    'l2_plastificato': ('#D9EEF5', 0.05, 0, 0.35),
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


def rett_tondo(lx, ly, r, n=4, cx=0.0, cy=0.0):
    """Contorno di un rettangolo con gli angoli arrotondati (in senso antiorario)."""
    pts = []
    for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        ox, oy = cx + sx * (lx / 2 - r), cy + sy * (ly / 2 - r)
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((ox + r * math.cos(a), oy + r * math.sin(a)))
    return pts


def prisma(nome, pts, z0, z1, mat, smussa=0.0, seg=2, rot=0.0, centro=(0, 0)):
    """Prisma verticale dal poligono pts (piano XY) fra le quote z0 e z1; rot ruota il poligono attorno a centro."""
    cr, sr = math.cos(rot), math.sin(rot)
    pts = [(centro[0] + (x - centro[0]) * cr - (y - centro[1]) * sr, centro[1] + (x - centro[0]) * sr + (y - centro[1]) * cr) for x, y in pts]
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


def stella(r1, r2, n=5, cx=0.0, cy=0.0):
    return [(cx + (r1 if i % 2 == 0 else r2) * math.cos(math.pi / 2 + math.pi * i / n),
             cy + (r1 if i % 2 == 0 else r2) * math.sin(math.pi / 2 + math.pi * i / n)) for i in range(2 * n)]


def a_mano(nome, s, alto, x0, y, z, mat, seme=1, passo=0.64):
    """Scritta fatta a mano: lettere una per una, un po' storte e di misura diversa."""
    rnd = random.Random(seme)
    out = []
    x = x0 - passo * alto * (len(s) - 1) / 2
    for i, ch in enumerate(s):
        if ch != ' ':
            h = alto * rnd.uniform(0.88, 1.15)
            out.append(scritta(f'{nome}{i}', ch, h, 0.0006, (x + rnd.uniform(-0.1, 0.1) * alto, y + rnd.uniform(-0.12, 0.12) * alto, z),
                               (0, 0, math.radians(rnd.uniform(-10, 10))), mat, grassetto=0.0004))
        x += passo * alto * rnd.uniform(0.92, 1.08)
    return out


def fondi(nome, parti):
    """Fonde i pezzi (costruiti con la faccia di sotto a z = 0) con l'origine al centro dell'ingombro, e lo riporta
    nell'origine. Restituisce l'oggetto e la quota a cui va messo per stare appoggiato a terra."""
    import bpy
    bpy.context.view_layer.update()
    pts = C._punti(parti)
    lo = [min(p[i] for p in pts) for i in range(3)]
    hi = [max(p[i] for p in pts) for i in range(3)]
    centro = tuple((a + b) / 2 for a, b in zip(lo, hi))
    ob = C.unisci(nome, parti, centro)
    ob.location = (0, 0, 0)
    return ob, centro[2] - lo[2]


# ---------------------------------------------------------------- pezzi comuni alle tessere
def tessera(nome, colore_fascia, corpo='plastica_bianca'):
    """Tessera bianca con la fascia colorata in alto e l'asola per la clip."""
    p = []
    t = prisma(f'{nome}_tessera', rett_tondo(LX, LY, 0.009), 0, SP, corpo, smussa=0.0012)
    C.buca(t, f'{nome}_asola', (0.03, 0.0075, 0.02), (0, LY / 2 - 0.012, SP / 2))
    p.append(t)
    # fascia in alto (sotto l'asola) e filetto in basso
    p.append(prisma(f'{nome}_fascia', rett_tondo(LX - 0.008, 0.042, 0.005, cy=LY / 2 - 0.047), SP, SP + ALTO, colore_fascia))
    p.append(prisma(f'{nome}_filetto', rett_tondo(LX - 0.008, 0.008, 0.003, cy=-LY / 2 + 0.008), SP, SP + ALTO, colore_fascia))
    return p


def foto(nome, cx, cy, vestito):
    """Fototessera: fondo azzurro, testa e spalle."""
    w, h = 0.038, 0.046
    z = SP + ALTO
    p = [prisma(f'{nome}_foto', rett_tondo(w, h, 0.002, cx=cx, cy=cy), SP, z, 'azzurro')]
    p.append(C.cil(f'{nome}_testa', 0.0085, ALTO, (cx, cy + 0.006, z + ALTO / 2), 'pelle_2', seg=16))
    p.append(C.cil(f'{nome}_capelli', 0.0088, ALTO, (cx, cy + 0.0085, z + ALTO / 2 + 0.0001), 'capelli_castani', seg=16))
    spalle = [(cx + 0.016 * math.cos(math.pi * i / 10), cy - h / 2 + 0.0015 + 0.013 * math.sin(math.pi * i / 10)) for i in range(11)]
    p.append(prisma(f'{nome}_spalle', spalle, z, z + ALTO, vestito))
    return p


def righe(nome, x0, y0, lunghe, mat='plastica_grigia', passo=0.0085):
    return [prisma(f'{nome}_riga{i}', rett_tondo(l, 0.0038, 0.0015, cx=x0 + l / 2, cy=y0 - i * passo), SP, SP + ALTO, mat)
            for i, l in enumerate(lunghe)]


def clip(nome):
    """Linguetta trasparente che passa nell'asola, con il bottone a pressione e la pinza di metallo."""
    yA = LY / 2 - 0.012
    p = [C.box_da(f'{nome}_linguetta', (-0.0075, yA - 0.006, SP), (0.0075, LY / 2 + 0.03, SP + 0.0016), 'plastica_grigia', smussa=0.0006),
         C.cil(f'{nome}_bottone', 0.0045, 0.003, (0, LY / 2 + 0.006, SP + 0.002), 'acciaio_anello', seg=12, smussa=0.0008),
         C.box_da(f'{nome}_pinza', (-0.011, LY / 2 + 0.022, SP - 0.0005), (0.011, LY / 2 + 0.056, SP + 0.0045), 'acciaio_anello', smussa=0.0018),
         C.box_da(f'{nome}_pinza_lingua', (-0.006, LY / 2 + 0.03, SP + 0.0045), (0.006, LY / 2 + 0.05, SP + 0.0065), 'acciaio_anello', smussa=0.001)]
    return p


# ---------------------------------------------------------------- le quattro tessere
def _agente():
    n = 'ag'
    p = tessera(n, 'blu_agenti')
    p.append(prisma(f'{n}_stella', stella(0.0095, 0.004, cx=-0.036, cy=LY / 2 - 0.047), SP + ALTO, SP + 2.5 * ALTO, 'ottone', smussa=0.0003))
    p.append(scritta(f'{n}_titolo', 'AGENTE', 0.0155, 0.0008, (0.011, LY / 2 - 0.047, SP + ALTO + 0.0004), (0, 0, 0), 'targhetta', grassetto=0.0006))
    p += foto(n, -0.024, -0.01, 'blu_agenti')
    p += righe(n, 0.0, 0.005, (0.04, 0.03, 0.036, 0.022), mat='inchiostro')
    # codice a barre
    rnd = random.Random(3)
    x = -0.04
    while x < 0.038:
        w = rnd.choice((0.0012, 0.0012, 0.0022, 0.0032))
        p.append(C.box_da(f'{n}_barra{x:.4f}', (x, -0.07, SP), (x + w, -0.046, SP + ALTO), 'inchiostro', smussa=0))
        x += w + rnd.choice((0.0012, 0.0018, 0.0026))
    p += clip(n)
    # avvolgibile a yo-yo in cima alla clip
    yy = LY / 2 + 0.062
    p.append(C.cil(f'{n}_yoyo', 0.026, 0.011, (0, yy + 0.026, 0.0055), 'plastica_nera', seg=24, smussa=0.003))
    p.append(C.cil(f'{n}_yoyo_tappo', 0.012, 0.003, (0, yy + 0.026, 0.0115), 'acciaio_anello', seg=16, smussa=0.001))
    p.append(C.box_da(f'{n}_cordino', (-0.0012, LY / 2 + 0.05, 0.003), (0.0012, yy + 0.002, 0.0055), 'gomma_nera', smussa=0.0005))
    return fondi('L2_BadgeAgente', p)


def _civile():
    n = 'ci'
    p = tessera(n, 'plastica_verde')
    p.append(scritta(f'{n}_titolo', 'PERSONALE', 0.0128, 0.0008, (0, LY / 2 - 0.047, SP + ALTO + 0.0004), (0, 0, 0), 'targhetta', grassetto=0.0005))
    p += foto(n, -0.024, -0.01, 'stoffa_grigia')
    p += righe(n, 0.0, 0.005, (0.042, 0.028, 0.036, 0.03), mat='inchiostro')
    p.append(scritta(f'{n}_numero', 'C 214', 0.016, 0.0008, (0, -0.056, SP + 0.0004), (0, 0, 0), 'plastica_verde', grassetto=0.0006))
    p += clip(n)
    return fondi('L2_BadgeCivile', p)


def _visitatore():
    n = 'vi'
    p = tessera(n, 'plastica_arancio')
    p.append(scritta(f'{n}_titolo', 'VISITATORE', 0.0118, 0.0008, (0, LY / 2 - 0.047, SP + ALTO + 0.0004), (0, 0, 0), 'targhetta', grassetto=0.0005))
    p.append(scritta(f'{n}_V', 'V', 0.072, 0.0012, (0, -0.012, SP + 0.0006), (0, 0, 0), 'plastica_arancio', grassetto=0.0018))
    p.append(scritta(f'{n}_numero', 'N. 07', 0.0135, 0.0008, (0, -0.062, SP + 0.0004), (0, 0, 0), 'inchiostro', grassetto=0.0005))
    p += clip(n)
    return fondi('L2_PassVisitatore', p)


def _falso():
    """Il pass rifatto: carta tagliata a mano un po' storta, chiusa nella plastica trasparente; scritte a penna."""
    n = 'fa'
    p = []
    rot = math.radians(2.5)                     # la carta sta storta dentro la plastica
    # plastificazione: busta trasparente più grande della carta, con l'occhiello tondo fatto col punzone
    pl = prisma(f'{n}_plastica', rett_tondo(LX + 0.012, LY + 0.01, 0.006), 0, SP, 'l2_plastificato', smussa=0.0012)
    C.buca(pl, f'{n}_foro', (0.009, 0.009, 0.02), (0, LY / 2 - 0.008, SP / 2))
    p.append(pl)
    # carta (dentro la plastica): taglio a mano, con un angolo un po' mangiato
    carta = [(-0.051, -0.083), (0.052, -0.081), (0.05, 0.072), (0.041, 0.081), (-0.05, 0.08)]
    p.append(prisma(f'{n}_carta', carta, 0.0012, SP - 0.0012, 'carta', rot=rot))
    # fascia del colore sbagliato (gialla invece che arancione), stampata storta sulla carta
    fascia = [(-0.046, 0.022), (0.047, 0.024), (0.046, 0.064), (-0.047, 0.063)]
    p.append(prisma(f'{n}_fascia', fascia, SP, SP + ALTO, 'plastica_gialla', rot=rot))
    p += a_mano(f'{n}_titolo', 'VISITATORE', 0.0125, 0.0, LY / 2 - 0.045, SP + ALTO + 0.0003, 'l2_biro', seme=5)
    # la V fatta a pennarello: due tratti un po' tremolanti
    z = SP + 0.0008
    p.append(C.tubo(f'{n}_V1', [(-0.026, 0.012, z), (-0.016, -0.012, z), (-0.006, -0.04, z), (-0.001, -0.046, z)], 0.0035, 'l2_pennarello', seg=4))
    p.append(C.tubo(f'{n}_V2', [(-0.001, -0.046, z), (0.008, -0.022, z), (0.018, 0.0, z), (0.028, 0.014, z)], 0.0035, 'l2_pennarello', seg=4))
    p += a_mano(f'{n}_numero', 'N. 07', 0.013, 0.004, -0.064, SP + 0.0003, 'l2_biro', seme=11)
    # anellino al posto della clip
    p.append(toro(f'{n}_anello', 0.013, 0.0018, (0, LY / 2 + 0.004, SP / 2 + 0.001), 'acciaio_anello', rot=(math.radians(-12), 0, 0), seg=20))
    return fondi('L2_PassFalso', p)


def costruisci(contorno=True):
    C.collezione('L2 Badge e pass')
    tessere = [_agente(), _civile(), _visitatore(), _falso()]
    radici = [t for t, _ in tessere]

    def posa():
        for (t, z), r in zip(tessere, (-6, 4, -3, 7)):
            t.location.z = z
            t.rotation_euler.z = math.radians(r)
        C.in_fila(radici, spazio=0.05)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=8, quota=55, lente=60, posa=posa, inquadra=radici, margine=0.88, lato=(1400, 820))],
    }
