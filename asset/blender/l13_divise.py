# L13 · Divise piegate per i travestimenti: agente, lavorante, cuoco, camice del medico.
# Oggetti da raccogliere. SCALA: grandezza vera (pile di 30 × 24 cm, alte 9–20 cm con il cappello).
# Divise generiche: nessuno stemma vero (il fregio del berretto è un ovale dorato con una stella).
# Quattro oggetti, ognuno una pila appoggiata sul piano XY con il colletto verso -Y; origine al centro dell'ingombro.
# Nessuna parte mobile.
#   L13_DivisaAgente      pantaloni blu, camicia azzurra con le spalline blu, i taschini e i bottoni, berretto con visiera
#   L13_DivisaLavorante   pantaloni e giubbotto verdi da lavoro con la cerniera e le tasche, guanti gialli di gomma sopra
#   L13_DivisaCuoco       pantaloni a quadretti, giacca bianca a doppio petto coi bottoni neri, cappello da cuoco a pieghe
#   L13_CamiceMedico      camice bianco con i revers, il taschino con due penne, i bottoni e lo stetoscopio sopra
import math
import bmesh
from mathutils import Vector
import comune as C

NOME = 'L13-divise'
LX, LY = 0.30, 0.24

C.colori({
    'l13_azzurro_camicia': ('#9CC3E4', 0.90, 0),
    'l13_verde_scuro': ('#4C7349', 0.95, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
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


def capo(nome, z0, spessore, mat, lx=LX, ly=LY, strati=2, dx=0.0, dy=0.0):
    """Un capo piegato: due o tre strati di stoffa morbida, appena sfalsati perché si vedano le pieghe."""
    out = []
    s = spessore / strati
    for k in range(strati):
        o = 0.004 * (1 if k % 2 else -1)
        out.append(C.box(f'{nome}{k}', (lx - 0.006 * k, ly - 0.004 * k, s + 0.002), (dx + o, dy - 0.002 * k, z0 + s * (k + 0.5)), mat,
                         smussa=min(0.4 * s, 0.012), seg=2))
    return out, z0 + spessore


def bottone(nome, x, y, z, mat, r=0.0055):
    return C.cil(nome, r, 0.003, (x, y, z + 0.0012), mat, seg=10, smussa=0.001)


def colletto(nome, z, mat, larg=0.13, punte=True, y0=-LY / 2 + 0.006):
    """Collo di camicia visto da sopra: la fascia e le due punte che scendono verso il petto (+Y)."""
    out = [C.box_da(f'{nome}_fascia', (-larg / 2, y0, z - 0.004), (larg / 2, y0 + 0.022, z + 0.01), mat, smussa=0.005, seg=3)]
    if punte:
        for s in (1, -1):
            pts = [(s * 0.004, y0 + 0.02), (s * larg / 2, y0 + 0.016), (s * 0.03, y0 + 0.07)]
            if s < 0:
                pts = pts[::-1]
            out.append(prisma(f'{nome}_punta{s}', pts, z, z + 0.006, mat, smussa=0.0025))
    return out


# ---------------------------------------------------------------- agente
def _agente():
    p = []
    q, z = capo('pantaloni', 0.0, 0.034, 'blu_agenti')
    p += q
    q, z = capo('camicia', z, 0.03, 'l13_azzurro_camicia', lx=LX - 0.02, ly=LY - 0.016)
    p += q
    p += colletto('collo', z, 'l13_azzurro_camicia')
    # abbottonatura, taschini con la patta e spalline blu
    p.append(C.box_da('abbottonatura', (-0.011, -LY / 2 + 0.03, z), (0.011, LY / 2 - 0.02, z + 0.003), 'l13_azzurro_camicia', smussa=0.001))
    for k in range(4):
        p.append(bottone(f'bottone{k}', 0, -LY / 2 + 0.05 + k * 0.045, z + 0.002, 'bianco_smalto', r=0.0045))
    for s in (1, -1):
        p.append(C.box_da(f'tasca{s}', (s * 0.03, -0.045, z), (s * 0.095, 0.03, z + 0.003), 'l13_azzurro_camicia', smussa=0.0012))
        p.append(C.box_da(f'patta{s}', (s * 0.028, -0.052, z + 0.003), (s * 0.097, -0.028, z + 0.008), 'l13_azzurro_camicia', smussa=0.002))
        p.append(bottone(f'bott_patta{s}', s * 0.0625, -0.035, z + 0.007, 'bianco_smalto', r=0.004))
        p.append(C.box_da(f'spallina{s}', (s * 0.105, -LY / 2 + 0.012, z), (s * 0.13, -LY / 2 + 0.1, z + 0.007), 'blu_agenti', smussa=0.003))
        p.append(bottone(f'bott_spallina{s}', s * 0.1175, -LY / 2 + 0.03, z + 0.006, 'ottone', r=0.0045))
    # berretto con visiera, appoggiato dietro (+Y) con la visiera verso -Y
    bx, by, bz = 0.0, 0.012, z
    corona = [(0.0, 0.0), (0.098, 0.0), (0.1, 0.04), (0.118, 0.062), (0.126, 0.072), (0.12, 0.08), (0.0, 0.082)]
    p.append(C.tornio('berretto', [(r, h + bz) for r, h in corona], (bx, by, 0), 'blu_agenti', seg=28))
    p.append(C.cil('fascia', 0.1005, 0.03, (bx, by, bz + 0.017), 'plastica_nera', seg=28))
    visiera = [(bx + 0.095 * math.cos(math.radians(a)), by - 0.06 - 0.075 * math.sin(math.radians(a))) for a in range(0, 181, 15)]
    p.append(prisma('visiera', visiera, bz + 0.002, bz + 0.008, 'plastica_nera', smussa=0.0025))
    p.append(C.tubo('soggolo', [(bx - 0.085, by - 0.052, bz + 0.03), (bx, by - 0.105, bz + 0.03), (bx + 0.085, by - 0.052, bz + 0.03)], 0.0025, 'ottone', seg=4))
    p.append(C.sfera('fregio', 0.016, (bx, by - 0.104, bz + 0.05), 'ottone', seg=12, scala=(0.9, 0.45, 1.0)))
    stella = [(0.008 * (1 if i % 2 == 0 else 0.42) * math.cos(math.pi / 2 + math.pi * i / 5),
               0.008 * (1 if i % 2 == 0 else 0.42) * math.sin(math.pi / 2 + math.pi * i / 5)) for i in range(10)]
    st = prisma('stella', stella, 0, 0.002, 'bianco_smalto')
    st.location = (bx, by - 0.1115, bz + 0.05)
    st.rotation_euler = (math.radians(75), 0, 0)
    p.append(st)
    return fondi('L13_DivisaAgente', p)


# ---------------------------------------------------------------- lavorante
def guanto(nome, cx, cy, z, ang, mat):
    """Guanto di gomma disteso: palmo, quattro dita, pollice e polsino."""
    q = []
    ca, sa = math.cos(ang), math.sin(ang)

    def r(x, y):
        return (cx + x * ca - y * sa, cy + x * sa + y * ca)

    def pezzo(n, x0, y0, x1, y1, rr=0.008, alto=0.016):
        bx = [r(x0, y0), r(x1, y0), r(x1, y1), r(x0, y1)]
        return prisma(f'{nome}_{n}', bx, z, z + alto, mat, smussa=rr, seg=3)
    q.append(pezzo('palmo', -0.04, -0.045, 0.04, 0.045, rr=0.01))
    for k, (x, l) in enumerate(((-0.03, 0.05), (-0.01, 0.06), (0.01, 0.058), (0.03, 0.046))):
        q.append(pezzo(f'dito{k}', x - 0.0095, 0.03, x + 0.0095, 0.03 + l, rr=0.0075, alto=0.014))
    pol = prisma(f'{nome}_pollice', [r(0.03, -0.02), r(0.075, 0.0), r(0.082, 0.018), r(0.068, 0.026), r(0.03, 0.012)], z, z + 0.014, mat, smussa=0.0065, seg=3)
    q.append(pol)
    q.append(pezzo('polsino', -0.045, -0.105, 0.045, -0.04, rr=0.009, alto=0.018))
    return q


def _lavorante():
    p = []
    q, z = capo('pantaloni', 0.0, 0.032, 'l13_verde_scuro')
    p += q
    q, z = capo('giubbotto', z, 0.036, 'stoffa_verde', lx=LX - 0.016, ly=LY - 0.012)
    p += q
    p += colletto('collo', z, 'stoffa_verde', larg=0.15, punte=False)
    # cerniera con il tiretto e le due tasche grandi con la patta
    p.append(C.box_da('cerniera', (-0.005, -LY / 2 + 0.03, z), (0.005, LY / 2 - 0.012, z + 0.003), 'acciaio_zincato', smussa=0.001))
    p.append(C.box_da('tiretto', (-0.006, -LY / 2 + 0.03, z + 0.002), (0.006, -LY / 2 + 0.055, z + 0.006), 'ferro_medio', smussa=0.002))
    for s in (1, -1):
        p.append(C.box_da(f'tasca{s}', (s * 0.025, -0.06, z), (s * 0.115, 0.04, z + 0.004), 'stoffa_verde', smussa=0.0015))
        p.append(C.box_da(f'patta{s}', (s * 0.022, -0.07, z + 0.004), (s * 0.118, -0.04, z + 0.009), 'l13_verde_scuro', smussa=0.0025))
        p.append(C.box_da(f'banda{s}', (s * 0.02, 0.068, z), (s * (LX / 2 - 0.012), 0.084, z + 0.003), 'alluminio', smussa=0.0012))
    # guanti di gomma gialli
    p += guanto('guanto1', 0.068, 0.012, z + 0.005, math.radians(-12), 'plastica_gialla')
    p += guanto('guanto2', -0.066, 0.02, z + 0.005, math.radians(14), 'plastica_gialla')
    return fondi('L13_DivisaLavorante', p)


# ---------------------------------------------------------------- cuoco
def cappello_cuoco(nome, cx, cy, z, mat='bianco_smalto'):
    """Cappello da cuoco: fascia dritta e sbuffo a pieghe."""
    q = [C.cil(f'{nome}_fascia', 0.085, 0.045, (cx, cy, z + 0.0225), mat, seg=24, smussa=0.004)]
    bm = bmesh.new()
    n = 28
    prof = [(0.088, 0.04), (0.1, 0.07), (0.11, 0.12), (0.112, 0.15), (0.1, 0.17), (0.06, 0.18)]
    anelli = []
    for r, h in prof:
        anelli.append([bm.verts.new((cx + r * (1.0 if i % 2 == 0 else 0.9) * math.cos(2 * math.pi * i / n),
                                     cy + r * (1.0 if i % 2 == 0 else 0.9) * math.sin(2 * math.pi * i / n), z + h)) for i in range(n)])
    for A, B in zip(anelli, anelli[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((A[i], A[j], B[j], B[i]))
    cima = bm.verts.new((cx, cy, z + 0.183))
    for i in range(n):
        bm.faces.new((anelli[-1][i], anelli[-1][(i + 1) % n], cima))
    bm.faces.new(anelli[0])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    q.append(C._oggetto(f'{nome}_sbuffo', bm, mat, (0, 0, 0), (0, 0, 0), 0, 1))
    return q


def _cuoco():
    p = []
    q, z = capo('pantaloni', 0.0, 0.032, 'bianco_smalto')
    p += q
    # quadretti dei pantaloni (pied-de-poule alla buona) sul davanti e sul fianco destro
    lato = 0.011
    for i in range(int(LX / lato) - 1):
        for j in range(2):
            if (i + j) % 2:
                continue
            p.append(C.box(f'quadretto_f{i}{j}', (lato, 0.002, lato), (-LX / 2 + lato * (i + 0.8), -LY / 2 - 0.0005, 0.008 + lato * j), 'inchiostro', smussa=0))
    for i in range(int(LY / lato) - 1):
        for j in range(2):
            if (i + j) % 2:
                continue
            p.append(C.box(f'quadretto_d{i}{j}', (0.002, lato, lato), (LX / 2 + 0.0005, -LY / 2 + lato * (i + 0.8), 0.008 + lato * j), 'inchiostro', smussa=0))
    q, z = capo('giacca', z, 0.032, 'bianco_smalto', lx=LX - 0.016, ly=LY - 0.012)
    p += q
    p += colletto('collo', z, 'bianco_smalto', larg=0.14, punte=False)
    # doppio petto: il lembo sovrapposto e due file di bottoni neri
    p.append(prisma('lembo', [(-0.02, -LY / 2 + 0.03), (0.07, -LY / 2 + 0.03), (0.07, LY / 2 - 0.012), (-0.02, LY / 2 - 0.012)], z, z + 0.004, 'bianco_smalto', smussa=0.0015))
    for k in range(4):
        for x in (-0.04, 0.045):
            p.append(bottone(f'bottone{k}{x}', x, -LY / 2 + 0.05 + k * 0.045, z + 0.003, 'inchiostro', r=0.0065))
    # cappello da cuoco dietro
    p += cappello_cuoco('cappello', 0.0, 0.025, z + 0.001)
    return fondi('L13_DivisaCuoco', p)


# ---------------------------------------------------------------- medico
def _medico():
    p = []
    q, z = capo('camice', 0.0, 0.05, 'bianco_smalto', strati=3)
    p += q
    # revers a V: due baveri con la tacca, e il collo dietro
    y0 = -LY / 2 + 0.006
    p.append(C.box_da('collo', (-0.08, y0, z - 0.004), (0.08, y0 + 0.022, z + 0.008), 'bianco_smalto', smussa=0.005, seg=3))
    for s in (1, -1):
        pts = [(s * 0.008, y0 + 0.02), (s * 0.07, y0 + 0.018), (s * 0.05, y0 + 0.035), (s * 0.075, y0 + 0.045), (s * 0.01, y0 + 0.13)]
        if s < 0:
            pts = pts[::-1]
        p.append(prisma(f'revers{s}', pts, z, z + 0.006, 'bianco_smalto', smussa=0.002))
    for k in range(3):
        p.append(bottone(f'bottone{k}', 0.0, y0 + 0.14 + k * 0.04, z, 'plastica_grigia', r=0.006))
    # taschino con due penne
    p.append(C.box_da('taschino', (0.055, -0.01, z), (0.12, 0.06, z + 0.003), 'bianco_smalto', smussa=0.0012))
    for k, (x, mat) in enumerate(((0.07, 'plastica_blu'), (0.09, 'plastica_rossa'))):
        p.append(C.cil(f'penna{k}', 0.0045, 0.05, (x, -0.025 + k * 0.006, z + 0.006), 'bianco_smalto', asse='Y', seg=8))
        p.append(C.cil(f'cappuccio{k}', 0.0052, 0.02, (x, -0.028 + k * 0.006, z + 0.006), mat, asse='Y', seg=8, smussa=0.0015))
        p.append(C.box(f'clip{k}', (0.0025, 0.016, 0.002), (x, -0.024 + k * 0.006, z + 0.0115), mat, smussa=0.0006))
    # stetoscopio: campana, tubo nero, biforcazione, archetti di metallo e olivette
    zs = z + 0.006
    p.append(C.cil('campana', 0.022, 0.011, (-0.075, -0.035, zs + 0.0015), 'inox', seg=16, smussa=0.003))
    p.append(C.cil('campana_membrana', 0.017, 0.002, (-0.075, -0.035, zs + 0.0075), 'acciaio_anello', seg=16))
    p.append(C.tubo('tubo', [(-0.06, -0.022, zs), (-0.02, 0.0, zs), (0.01, 0.03, zs), (-0.01, 0.06, zs), (-0.045, 0.06, zs)], 0.0048, 'gomma_nera', seg=6))
    J = Vector((-0.045, 0.06, zs))
    for s, (a, b) in ((1, ((-0.02, 0.085), (-0.05, 0.1))), (-1, ((-0.095, 0.05), (-0.085, 0.095)))):
        p.append(C.tubo(f'ramo{s}', [tuple(J), (J.x + s * 0.012, J.y + 0.01, zs), (a[0], a[1], zs)], 0.0042, 'gomma_nera', seg=6))
        p.append(C.tubo(f'archetto{s}', [(a[0], a[1], zs), ((a[0] + b[0]) / 2 + s * 0.008, (a[1] + b[1]) / 2, zs), (b[0], b[1], zs)], 0.0028, 'inox', seg=6))
        p.append(C.sfera(f'oliva{s}', 0.006, (b[0], b[1], zs + 0.001), 'gomma_nera', seg=10))
    return fondi('L13_CamiceMedico', p)


def costruisci(contorno=True):
    C.collezione('L13 Divise')
    pezzi = [_agente(), _lavorante(), _cuoco(), _medico()]
    radici = [o for o, _ in pezzi]

    def posa():
        for (o, z), r in zip(pezzi, (-5, 4, -3, 6)):
            o.location.z = z
            o.rotation_euler.z = math.radians(r)
        C.in_fila(radici, spazio=0.08)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=10, quota=38, lente=60, posa=posa, inquadra=radici, margine=0.9, lato=(1500, 800))],
    }
