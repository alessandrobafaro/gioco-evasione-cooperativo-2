# L12 · Dalla mensa e dallo spaccio: vassoio a scomparti, posate di plastica, pacchetto di sigarette, pacco di caffè.
# Oggetti da raccogliere (le sigarette e il caffè sono la moneta del carcere). Nessun marchio: confezioni generiche.
# SCALA: vassoio e posate a grandezza vera (46 × 34 cm, 17 cm); il pacchetto di sigarette 2:1 come la chiave L1
# (vero 5,5 × 2,2 × 8,8 cm, qui 11 × 4,4 × 17,6); il pacco di caffè da 250 g 1,5:1 (vero 8,5 × 5,5 × 13 cm).
# Quattro oggetti; origine al centro dell'ingombro. Nessuna parte mobile (il coperchio delle sigarette è aperto e fuso).
#   L12_Vassoio     vassoio di plastica azzurro con cinque scomparti, disteso
#   L12_Posate      forchetta, coltello e cucchiaio di plastica bianca tenuti dalla fascetta di carta, distesi lungo X
#   L12_Sigarette   pacchetto in piedi, bianco con la fascia blu, l'avvertenza "IL FUMO UCCIDE", il coperchio aperto
#                   all'indietro (+Y) e tre sigarette che spuntano
#   L12_Caffe       pacco sottovuoto in piedi, rosso scuro con la fascia d'oro, la scritta "CAFFÈ" e il chicco sul davanti (-Y)
import math
import bmesh
import comune as C

NOME = 'L12-mensa-spaccio'

C.colori({
    'l12_vassoio': ('#5C8FB0', 0.45, 0),
    'l12_blu': ('#2F5D9E', 0.50, 0),
    'l12_filtro': ('#D9893B', 0.80, 0),
    'l12_pacco': ('#8E2B23', 0.45, 0),
    'l12_chicco': ('#6B3E26', 0.60, 0),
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


def rett_tondo(lx, ly, r, n=3, cx=0.0, cy=0.0):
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


# ---------------------------------------------------------------- vassoio
def _vassoio():
    h, fondo = 0.025, 0.008
    v = prisma('vassoio', rett_tondo(0.46, 0.34, 0.035, n=4), 0, h, 'l12_vassoio', smussa=0.005)
    zc = fondo + 0.025
    for nome, (dx, dy), (cx, cy) in (('grande', (0.18, 0.29), (0.12, 0.0)), ('largo', (0.225, 0.14), (-0.0975, -0.08)),
                                     ('piccolo1', (0.105, 0.13), (-0.1525, 0.08)), ('piccolo2', (0.105, 0.13), (-0.0375, 0.08))):
        C.buca(v, f'scomparto_{nome}', (dx, dy, 0.05), (cx, cy, zc))
    return fondi('L12_Vassoio', [v])


# ---------------------------------------------------------------- posate
def _posate():
    p = []
    sp = 0.004
    # cucchiaio
    y = 0.032
    p.append(prisma('cucchiaio_manico', [(-0.085, y - 0.006), (0.02, y - 0.0035), (0.02, y + 0.0035), (-0.085, y + 0.006)], 0, sp, 'plastica_bianca', smussa=0.0015))
    p.append(C.sfera('cucchiaio_coppa', 0.02, (0.045, y, sp / 2), 'plastica_bianca', seg=14, scala=(1.4, 1.0, 0.22)))
    # forchetta con quattro rebbi
    y = 0.0
    p.append(prisma('forchetta_manico', [(-0.085, y - 0.006), (0.02, y - 0.0035), (0.02, y + 0.0035), (-0.085, y + 0.006)], 0, sp, 'plastica_bianca', smussa=0.0015))
    testa = [(0.018, y - 0.004), (0.034, y - 0.0115), (0.085, y - 0.0115), (0.085, y - 0.0075), (0.05, y - 0.007), (0.05, y - 0.0045),
             (0.085, y - 0.0045), (0.085, y - 0.0005), (0.05, y - 0.0005), (0.05, y + 0.0005), (0.085, y + 0.0005), (0.085, y + 0.0045),
             (0.05, y + 0.0045), (0.05, y + 0.007), (0.085, y + 0.0075), (0.085, y + 0.0115), (0.034, y + 0.0115), (0.018, y + 0.004)]
    p.append(prisma('forchetta_testa', testa, 0, sp, 'plastica_bianca', smussa=0.001))
    # coltello seghettato
    y = -0.032
    p.append(prisma('coltello_manico', [(-0.085, y - 0.006), (0.0, y - 0.005), (0.0, y + 0.005), (-0.085, y + 0.006)], 0, sp, 'plastica_bianca', smussa=0.0015))
    lama = [(0.0, y - 0.006)]
    for k in range(7):
        x = 0.006 + k * 0.01
        lama += [(x, y - 0.0085), (x + 0.005, y - 0.0068)]
    lama += [(0.08, y - 0.006), (0.088, y - 0.002), (0.088, y + 0.003), (0.08, y + 0.0055), (0.0, y + 0.0055)]
    p.append(prisma('coltello_lama', lama, 0, sp * 0.8, 'plastica_bianca', smussa=0.0008))
    # fascetta di carta attorno alle tre posate
    p.append(C.box('fascetta', (0.034, 0.1, 0.011), (-0.035, 0.0, 0.004), 'cartone', smussa=0.004, seg=3))
    return fondi('L12_Posate', p)


# ---------------------------------------------------------------- sigarette (2:1)
def _sigarette():
    p = []
    w, d, hc = 0.11, 0.044, 0.13           # hc: dove si apre il coperchio
    p.append(C.box_da('scatola', (-w / 2, -d / 2, 0), (w / 2, d / 2, hc), 'bianco_smalto', smussa=0.003))
    p.append(C.box_da('fascia', (-w / 2 - 0.0004, -d / 2 - 0.0004, hc - 0.03), (w / 2 + 0.0004, d / 2 + 0.0004, hc - 0.0005), 'l12_blu', smussa=0.0025))
    # avvertenza sul davanti
    yf = -d / 2
    p.append(C.box_da('avviso_bordo', (-0.048, yf - 0.001, 0.016), (0.048, yf + 0.001, 0.084), 'inchiostro', smussa=0))
    p.append(C.box_da('avviso', (-0.044, yf - 0.0016, 0.02), (0.044, yf, 0.08), 'bianco_smalto', smussa=0))
    p.append(scritta('avviso_t1', 'IL FUMO', 0.0145, 0.001, (0, yf - 0.0018, 0.06), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0009))
    p.append(scritta('avviso_t2', 'UCCIDE', 0.0145, 0.001, (0, yf - 0.0018, 0.038), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0009))
    # collarino interno, stagnola e filtri delle sigarette rimaste
    p.append(C.box_da('collarino', (-w / 2 + 0.003, -d / 2 + 0.0015, hc - 0.01), (w / 2 - 0.003, -d / 2 + 0.004, hc + 0.016), 'bianco_smalto', smussa=0.0012))
    p.append(C.box_da('stagnola', (-w / 2 + 0.004, -d / 2 + 0.004, hc - 0.004), (w / 2 - 0.004, d / 2 - 0.004, hc + 0.002), 'alluminio', smussa=0.001))
    for k, x in enumerate((-0.04, -0.024, 0.032, 0.046)):
        p.append(C.cil(f'filtro_dentro{k}', 0.0076, 0.01, (x, 0.006, hc + 0.004), 'l12_filtro', seg=10))
    # tre sigarette che spuntano
    for k, (x, alto) in enumerate(((-0.008, 0.046), (0.008, 0.034), (0.022, 0.024))):
        top = hc + alto
        p.append(C.cil(f'sigaretta{k}', 0.0076, top - 0.022 - hc + 0.02, (x, 0.004, (top - 0.022 + hc - 0.02) / 2), 'bianco_smalto', seg=10))
        p.append(C.cil(f'filtro{k}', 0.0078, 0.022, (x, 0.004, top - 0.011), 'l12_filtro', seg=10, smussa=0.0015))
    # coperchio aperto all'indietro, girato sulla cerniera (dorso, in alto)
    th = math.radians(-105)
    ry, rz = -0.022, 0.023                  # centro del coperchio chiuso rispetto alla cerniera
    cy = d / 2 + ry * math.cos(th) - rz * math.sin(th)
    cz = hc + ry * math.sin(th) + rz * math.cos(th)
    p.append(C.box('coperchio', (w, d, 0.046), (0, cy, cz), 'l12_blu', smussa=0.003, rot=(th, 0, 0)))
    return fondi('L12_Sigarette', p)


# ---------------------------------------------------------------- caffè (1,5:1)
def _caffe():
    p = []
    w, d, h = 0.128, 0.083, 0.195
    p.append(C.box_da('pacco', (-w / 2, -d / 2, 0), (w / 2, d / 2, h), 'l12_pacco', smussa=0.007, seg=3))
    # la piega del sottovuoto in cima
    p.append(C.box_da('piega', (-w / 2 + 0.008, -0.006, h - 0.004), (w / 2 - 0.008, 0.006, h + 0.01), 'l12_pacco', smussa=0.004))
    for s in (1, -1):
        p.append(C.box(f'orecchia{s}', (0.03, d - 0.01, 0.006), (s * (w / 2 - 0.02), 0, h + 0.001), 'l12_pacco', smussa=0.0025,
                       rot=(0, math.radians(-8 * s), 0)))
    p.append(C.box_da('fascia', (-w / 2 - 0.0005, -d / 2 - 0.0005, 0.038), (w / 2 + 0.0005, d / 2 + 0.0005, 0.062), 'ottone', smussa=0.004))
    yf = -d / 2
    p.append(scritta('scritta', 'CAFFÈ', 0.027, 0.0016, (0, yf - 0.0012, 0.148), (math.pi / 2, 0, 0), 'targhetta', grassetto=0.0012))
    # il chicco: ovale con il solco
    p.append(C.sfera('chicco', 0.022, (0, yf - 0.002, 0.098), 'l12_chicco', seg=16, scala=(0.75, 0.3, 1.0)))
    p.append(C.tubo('solco', [(0.002, yf - 0.0085, 0.08), (-0.004, yf - 0.0094, 0.092), (0.004, yf - 0.0094, 0.105), (-0.002, yf - 0.0085, 0.116)],
                    0.0018, 'targhetta', seg=4))
    p.append(scritta('peso', '250 g', 0.011, 0.001, (0, yf - 0.0012, 0.05), (math.pi / 2, 0, 0), 'l12_pacco', grassetto=0.0006))
    return fondi('L12_Caffe', p)


def costruisci(contorno=True):
    C.collezione('L12 Mensa e spaccio')
    pezzi = [_vassoio(), _posate(), _sigarette(), _caffe()]
    radici = [o for o, _ in pezzi]

    def posa():
        for (o, z), r in zip(pezzi, (-6, 70, -12, 14)):
            o.location.z = z
            o.rotation_euler.z = math.radians(r)
        C.in_fila(radici, spazio=0.07)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=10, quota=36, lente=60, posa=posa, inquadra=radici, margine=0.88, lato=(1400, 850))],
    }
