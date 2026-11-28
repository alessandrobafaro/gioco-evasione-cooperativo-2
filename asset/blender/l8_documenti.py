# L8 · Carte d'ufficio: fascicolo del detenuto, planimetria arrotolata, ordine di scarcerazione e timbro.
# Oggetti da raccogliere. SCALA: fascicolo, planimetria e ordine a grandezza vera (cartellina A4, rotolo da 60 cm,
# foglio A4); il timbro 2:1 come la chiave L1 (vero 4 × 6 × 7,5 cm, qui 8 × 12 × 15).
# Quattro oggetti; origine al centro dell'ingombro. Nessuna parte mobile.
#   L8_Fascicolo      cartellina gialla chiusa con gli elastici agli angoli, l'etichetta "N. 0417", la foto segnaletica
#                     fermata con la graffetta, il timbro rosso "RISERVATO" e i fogli che spuntano; distesa, testa a +Y
#   L8_Planimetria    rotolo di carta azzurra lungo X, con un lembo srotolato a terra verso -Y che mostra la pianta
#                     a linee bianche
#   L8_Ordine         foglio A4 disteso (testa a +Y): "ORDINE DI SCARCERAZIONE", righe di testo, timbro viola e firma blu
#   L8_Timbro         timbro di gomma in piedi: pomolo di legno scuro, base di legno chiaro, gomma inchiostrata viola
import math
import bmesh
import comune as C

NOME = 'L8-documenti'

C.colori({
    'l8_blu': ('#2F5FA8', 0.80, 0),
    'l8_retro': ('#A9C6E8', 0.85, 0),
    'l8_testo': ('#8A9099', 0.80, 0),
    'l8_timbro': ('#6B4FA0', 0.70, 0),
    'l8_biro': ('#2D4FB0', 0.60, 0),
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


def anello_piatto(nome, r0, r1, cx, cy, z0, z1, mat, n=24):
    """Corona circolare piatta (il bordo di un timbro)."""
    bm = bmesh.new()
    giri = []
    for r in (r0, r1):
        for z in (z0, z1):
            giri.append([bm.verts.new((cx + r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n), z)) for i in range(n)])
    ib, it, ob, ot = giri
    for i in range(n):
        j = (i + 1) % n
        for A, B in ((ib, ob), (it, ot), (ib, it), (ob, ot)):
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def stella(r1, r2, n=5, cx=0.0, cy=0.0):
    return [(cx + (r1 if i % 2 == 0 else r2) * math.cos(math.pi / 2 + math.pi * i / n),
             cy + (r1 if i % 2 == 0 else r2) * math.sin(math.pi / 2 + math.pi * i / n)) for i in range(2 * n)]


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


def timbro_viola(nome, cx, cy, z, r=0.024, rot=0.0):
    """L'impronta di un timbro tondo: due corone e una stella (nessuno stemma vero)."""
    t = 0.0005
    return [anello_piatto(f'{nome}_fuori', r * 0.8, r, cx, cy, z, z + t, 'l8_timbro'),
            anello_piatto(f'{nome}_dentro', r * 0.5, r * 0.58, cx, cy, z, z + t, 'l8_timbro'),
            prisma(f'{nome}_stella', stella(r * 0.38, r * 0.16, cx=cx, cy=cy), z, z + t, 'l8_timbro', rot=rot, centro=(cx, cy))]


# ---------------------------------------------------------------- fascicolo
def _fascicolo():
    p = []
    lx, ly = 0.245, 0.32
    p.append(prisma('piatto_sotto', rett_tondo(lx, ly, 0.006), 0, 0.0025, 'cartella_gialla', smussa=0.0008))
    # fogli dentro, uno che spunta di lato e uno in basso
    p.append(prisma('fogli', rett_tondo(0.232, 0.305, 0.002, cx=0.002), 0.0025, 0.0135, 'carta', smussa=0.0008))
    p.append(prisma('foglio_fuori', rett_tondo(0.21, 0.297, 0.002, cx=0.03, cy=-0.004), 0.0085, 0.0105, 'carta', rot=math.radians(4), centro=(0.03, 0)))
    p.append(prisma('foglio_giu', rett_tondo(0.2, 0.29, 0.002, cx=-0.004, cy=-0.022), 0.0045, 0.0065, 'carta', rot=math.radians(-2.5), centro=(0, -0.022)))
    p.append(prisma('piatto_sopra', rett_tondo(lx, ly, 0.006), 0.0135, 0.016, 'cartella_gialla', smussa=0.0008))
    p.append(C.box_da('dorso', (-lx / 2 - 0.003, -ly / 2 + 0.002, 0), (-lx / 2 + 0.004, ly / 2 - 0.002, 0.016), 'cartella_gialla', smussa=0.006, seg=3))
    zt = 0.016
    # elastici agli angoli dalla parte che si apre
    for sy in (1, -1):
        cx, cy = lx / 2 - 0.028, sy * (ly / 2 - 0.028)
        p.append(C.box('elastico_%d' % sy, (0.088, 0.007, 0.003), (cx, cy, zt + 0.0012), 'gomma_nera', smussa=0.001,
                       rot=(0, 0, math.radians(-45 * sy))))
    # etichetta con il numero
    p.append(prisma('etichetta', rett_tondo(0.13, 0.056, 0.004, cx=0.012, cy=0.1), zt, zt + 0.0008, 'targhetta'))
    p.append(scritta('etichetta_t1', 'FASCICOLO', 0.0125, 0.0008, (0.012, 0.113, zt + 0.0012), (0, 0, 0), 'inchiostro', grassetto=0.0005))
    p.append(scritta('etichetta_t2', 'N. 0417', 0.017, 0.0008, (0.012, 0.088, zt + 0.0012), (0, 0, 0), 'inchiostro', grassetto=0.0008))
    # foto segnaletica con la graffetta
    fx, fy, fr = -0.05, -0.0, math.radians(7)
    p.append(prisma('foto_bordo', rett_tondo(0.062, 0.078, 0.002, cx=fx, cy=fy), zt, zt + 0.0012, 'bianco_smalto', rot=fr, centro=(fx, fy)))
    p.append(prisma('foto_fondo', rett_tondo(0.052, 0.06, 0.001, cx=fx, cy=fy + 0.004), zt + 0.0012, zt + 0.0016, 'stoffa_grigia', rot=fr, centro=(fx, fy)))
    ct, st = math.cos(fr), math.sin(fr)

    def ruota(x, y):
        return (fx + (x - fx) * ct - (y - fy) * st, fy + (x - fx) * st + (y - fy) * ct)
    tx, ty = ruota(fx, fy + 0.008)
    p.append(C.cil('foto_testa', 0.0115, 0.0008, (tx, ty, zt + 0.002), 'pelle_3', seg=16))
    spalle = [ruota(fx + 0.021 * math.cos(math.pi * i / 10), fy - 0.026 + 0.016 * math.sin(math.pi * i / 10)) for i in range(11)]
    p.append(prisma('foto_spalle', spalle, zt + 0.0016, zt + 0.0024, 'arancio'))
    gx, gy = ruota(fx - 0.014, fy + 0.03)
    z = zt + 0.0028
    clip = [(0.004, 0.006), (0.004, 0.026), (0.008, 0.031), (0.012, 0.026), (0.012, -0.003), (0.006, -0.009), (0.0, -0.003),
            (0.0, 0.032), (0.008, 0.039), (0.016, 0.032), (0.016, 0.012)]
    p.append(C.tubo('graffetta', [(gx + x, gy + y - 0.02, z) for x, y in clip], 0.0013, 'acciaio_anello', seg=4))
    # timbro rosso "RISERVATO" di traverso
    rx, ry, rr = 0.06, -0.09, math.radians(18)
    tela = prisma('riservato_fuori', rett_tondo(0.11, 0.03, 0.003, cx=rx, cy=ry), zt, zt + 0.0006, 'rosso_etichetta', rot=rr, centro=(rx, ry))
    p.append(tela)
    p.append(prisma('riservato_dentro', rett_tondo(0.102, 0.022, 0.002, cx=rx, cy=ry), zt + 0.0006, zt + 0.0009, 'cartella_gialla', rot=rr, centro=(rx, ry)))
    p.append(scritta('riservato', 'RISERVATO', 0.0125, 0.0006, (rx, ry, zt + 0.0012), (0, 0, rr), 'rosso_etichetta', grassetto=0.0007))
    return fondi('L8_Fascicolo', p)


# ---------------------------------------------------------------- planimetria arrotolata
def _planimetria():
    p = []
    L, r = 0.6, 0.032
    p.append(C.cil('rotolo', r, L, (0, 0, r), 'l8_retro', asse='X', seg=20))
    # le teste del rotolo: i giri della carta e il buco in mezzo
    for s in (1, -1):
        x = s * (L / 2 + 0.0004)
        for k, (rr, mat) in enumerate(((0.025, 'l8_blu'), (0.017, 'l8_retro'), (0.009, 'l8_blu'))):
            p.append(toro(f'giro{s}{k}', rr, 0.0018, (x, 0, r), mat, rot=(0, math.radians(90), 0), seg=20, schiaccia=0.4))
        p.append(C.cil(f'buco{s}', 0.0045, 0.002, (x, 0, r), 'inchiostro', asse='X', seg=10))
    # lembo srotolato a terra, con il disegno della pianta a linee bianche
    y0, y1 = -0.175, 0.0
    p.append(C.box_da('lembo', (-L / 2 + 0.004, y0, 0), (L / 2 - 0.004, y1, 0.0016), 'l8_blu', smussa=0.0005))
    z0, z1 = 0.0016, 0.0024
    w = 0.0028

    def linea(nome, a, b):
        (xa, ya), (xb, yb) = a, b
        p.append(C.box_da(nome, (min(xa, xb) - w / 2, min(ya, yb) - w / 2, z0), (max(xa, xb) + w / 2, max(ya, yb) + w / 2, z1), 'linee_campo', smussa=0))
    # cornice del disegno e cartiglio
    m = 0.012
    xa, xb, ya, yb = -L / 2 + m, L / 2 - m, y0 + m, -0.04
    for n, a, b in (('c1', (xa, ya), (xb, ya)), ('c2', (xa, yb), (xb, yb)), ('c3', (xa, ya), (xa, yb)), ('c4', (xb, ya), (xb, yb)),
                    ('cart1', (0.19, ya), (0.19, ya + 0.04)), ('cart2', (0.19, ya + 0.04), (xb, ya + 0.04))):
        linea(n, a, b)
    # muri delle stanze (un corridoio lungo e le celle), con le porte
    ma, mb = ya + 0.018, yb - 0.018
    xs = [-0.26, -0.18, -0.1, -0.02, 0.06, 0.14]
    linea('muro_giu', (-0.26, ma), (0.14, ma))
    linea('muro_su', (-0.26, mb), (0.14, mb))
    linea('corr', (-0.26, (ma + mb) / 2 - 0.012), (0.14, (ma + mb) / 2 - 0.012))
    for i, x in enumerate(xs):
        linea(f'cella{i}', (x, (ma + mb) / 2 - 0.012), (x, mb))
        if i < len(xs) - 1:
            linea(f'cella_b{i}', (x, ma), (x, (ma + mb) / 2 - 0.035))
    # una crocetta rossa: il punto segnato a mano
    for k, a in enumerate((45, -45)):
        p.append(C.box(f'croce{k}', (0.022, 0.004, 0.0008), (-0.06, (ma + mb) / 2 + 0.01, z1 + 0.0002), 'plastica_rossa', smussa=0, rot=(0, 0, math.radians(a))))
    return fondi('L8_Planimetria', p)


# ---------------------------------------------------------------- ordine di scarcerazione
def _ordine():
    p = []
    lx, ly, sp = 0.21, 0.297, 0.002
    p.append(C.box('foglio', (lx, ly, sp), (0, 0, sp / 2), 'carta', smussa=0.0006))
    z = sp
    p.append(scritta('titolo1', 'ORDINE DI', 0.0135, 0.0008, (0, 0.118, z + 0.0004), (0, 0, 0), 'inchiostro', grassetto=0.0007))
    p.append(scritta('titolo2', 'SCARCERAZIONE', 0.0155, 0.0008, (0, 0.098, z + 0.0004), (0, 0, 0), 'inchiostro', grassetto=0.0008))
    p.append(C.box_da('filetto', (-0.08, 0.084, z), (0.08, 0.0855, z + 0.0006), 'inchiostro', smussa=0))
    # righe di testo
    lun = [0.17, 0.16, 0.17, 0.12, 0.0, 0.17, 0.15, 0.17, 0.09, 0.0, 0.16, 0.1]
    for i, l in enumerate(lun):
        if l:
            y = 0.066 - i * 0.0115
            p.append(C.box_da(f'riga{i}', (-0.085, y, z), (-0.085 + l, y + 0.0042, z + 0.0005), 'l8_testo', smussa=0))
    # nome in evidenza e data
    p.append(scritta('numero', 'N. 0417', 0.012, 0.0008, (-0.055, -0.088, z + 0.0004), (0, 0, 0), 'inchiostro', grassetto=0.0006))
    # timbro viola e firma
    p += timbro_viola('timbro', 0.045, -0.095, z, r=0.026, rot=0.3)
    firma = [(-0.0, -0.118), (0.012, -0.108), (0.018, -0.122), (0.028, -0.104), (0.034, -0.12), (0.045, -0.106), (0.05, -0.116),
             (0.062, -0.11), (0.08, -0.114)]
    p.append(C.tubo('firma', [(x, y, z + 0.0008) for x, y in firma], 0.0012, 'l8_biro', seg=4))
    return fondi('L8_Ordine', p)


# ---------------------------------------------------------------- timbro (2:1)
def _timbro():
    p = []
    bx, by = 0.08, 0.12
    p.append(C.box_da('gomma_inchiostro', (-bx / 2 + 0.004, -by / 2 + 0.004, 0), (bx / 2 - 0.004, by / 2 - 0.004, 0.004), 'l8_timbro', smussa=0.001))
    p.append(C.box_da('cuscinetto', (-bx / 2 + 0.002, -by / 2 + 0.002, 0.004), (bx / 2 - 0.002, by / 2 - 0.002, 0.009), 'gomma_nera', smussa=0.0015))
    p.append(C.box_da('base', (-bx / 2, -by / 2, 0.009), (bx / 2, by / 2, 0.034), 'legno_chiaro', smussa=0.004))
    # cartellino sopra la base con l'impronta del timbro
    p.append(C.box_da('cartellino', (-bx / 2 + 0.008, -by / 2 + 0.008, 0.034), (bx / 2 - 0.008, by / 2 - 0.008, 0.0348), 'carta', smussa=0))
    p += timbro_viola('impronta', 0.0, -0.032, 0.0348, r=0.018)
    manico = [(0.0, 0.034), (0.022, 0.034), (0.02, 0.04), (0.012, 0.052), (0.0095, 0.075), (0.011, 0.092), (0.019, 0.105),
              (0.024, 0.118), (0.023, 0.132), (0.016, 0.144), (0.0, 0.148)]
    p.append(C.tornio('manico', manico, (0, 0, 0), 'legno_scuro', seg=16))
    return fondi('L8_Timbro', p)


def costruisci(contorno=True):
    C.collezione('L8 Documenti')
    pezzi = [_fascicolo(), _planimetria(), _ordine(), _timbro()]
    radici = [o for o, _ in pezzi]
    fasc, plan, ordine, timbro = radici

    def posa():
        for (o, z), r in zip(pezzi, (-6, 4, 8, -18)):
            o.location.z = z
            o.rotation_euler.z = math.radians(r)
        C.in_fila([plan], y=0.2)
        C.in_fila([fasc, ordine, timbro], spazio=0.07, y=-0.14)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=8, quota=50, lente=60, posa=posa, inquadra=radici, margine=0.88, lato=(1200, 1000))],
    }
