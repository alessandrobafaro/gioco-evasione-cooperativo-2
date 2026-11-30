# L16 · Pranzi al sacco degli agenti: quello che si portano da casa e lasciano nel frigo della sala ristoro (F17).
# Oggetti da raccogliere: ci si nasconde il sonnifero (L6) o si ruba il pranzo, quindi si leggono bene da vicino.
# SCALA: grandezza vera, appena ingrandita (circa 1,1:1).
# Cinque oggetti, in piedi sul piano XY con il davanti verso -Y; origine al centro della base (z = 0 è dove poggiano).
# Nessuna parte mobile (coperchi e cerniere sono fusi).
#   L16_Sacchetto     sacchetto di carta marrone con la cima ripiegata e "ROSSI" scritto a pennarello (16 × 10 × 23 cm)
#   L16_Schiscetta    contenitore di plastica trasparente col coperchio arancio a quattro clip, dentro le penne al sugo;
#                     sul coperchio il post-it giallo con "GALLO" (19 × 13 × 8 cm)
#   L16_BorsaFrigo    borsa termica rossa con la cerniera intorno al coperchio, il cursore, la tasca e il manico (24 × 15 × 26 cm)
#   L16_Panino        panino incartato nella stagnola (materiale metallico lucido nel .glb), aperto da un lato:
#                     si vedono il pane, la mortadella e l'insalata (21 × 9 × 7 cm)
#   L16_Bottiglietta  bottiglietta d'acqua da mezzo litro, trasparente, con l'etichetta blu e il tappo (Ø 7 × 22 cm)
import math, random
import bpy, bmesh
from mathutils import Vector
import comune as C

NOME = 'L16-pranzi-al-sacco'

C.colori({
    'l16_kraft':      ('#C99A62', 0.90, 0),
    'l16_kraft_scuro': ('#A97B48', 0.90, 0),
    'l16_trasparente': ('#EEF3F1', 0.20, 0, 0.5),
    'l16_penne':      ('#E9B95C', 0.70, 0),
    'l16_borsa':      ('#C24A3A', 0.90, 0),
    'l16_borsa_scuro': ('#93362B', 0.90, 0),
    'l16_stagnola':   ('#B9C1C9', 0.22, 0),
    'l16_mortadella': ('#E8A3A6', 0.60, 0),
    'l16_acqua':      ('#A9D9EE', 0.08, 0, 0.55),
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


def cavo(nome, punti, r, mat, ris=3):
    """Come C.tubo, ma leggero: otto lati e poche sezioni per tratto (manici e cinghie)."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 1
    cu.use_fill_caps = True
    sp = cu.splines.new('BEZIER')
    sp.bezier_points.add(len(punti) - 1)
    for bp, q in zip(sp.bezier_points, punti):
        bp.co = q
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
    cu.resolution_u = ris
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


def sgualcito(nome, dim, loc, mat, tagli=2, ampiezza=0.003, seme=1, smussa=0.004, ferma=None, rot=(0, 0, 0), seg=2):
    """Scatola suddivisa con i vertici smossi a caso (carta, stagnola, stoffa). ferma(v) → True lascia il vertice dov'è."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=tagli, use_grid_fill=True)
    rnd = random.Random(seme)
    for v in bm.verts:
        v.co = Vector((v.co.x * dim[0], v.co.y * dim[1], v.co.z * dim[2]))
    for v in bm.verts:
        if ferma and ferma(v.co):
            continue
        v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * ampiezza
    return C._oggetto(nome, bm, mat, loc, rot, smussa, seg)


def prisma_x(nome, profilo, x0, x1, mat, smussa=0.003, seg=1):
    """Solido a sezione costante: profilo [(y, z), ...] tirato lungo X da x0 a x1."""
    bm = bmesh.new()
    a = [bm.verts.new((x0, u, v)) for u, v in profilo]
    b = [bm.verts.new((x1, u, v)) for u, v in profilo]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(profilo)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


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


# ---------------------------------------------------------------- sacchetto di carta
def _sacchetto():
    p = []
    w, d, h = 0.16, 0.1, 0.17
    # corpo un po' sgualcito, tranne il davanti dove c'è il nome
    p.append(sgualcito('corpo', (w, d, h), (0, 0, h / 2), 'l16_kraft', tagli=2, ampiezza=0.0035, seme=3, smussa=0.004,
                       ferma=lambda co: co.y < -d / 2 + 0.001 or co.z < -h / 2 + 0.001))
    # in cima la carta si stringe e si ripiega due volte verso il davanti
    p.append(prisma_x('collo', [(-d / 2 + 0.004, h - 0.005), (d / 2 - 0.004, h - 0.005), (0.012, h + 0.03), (-0.012, h + 0.03)], -w / 2 + 0.002, w / 2 - 0.002,
                      'l16_kraft', smussa=0.003))
    p.append(C.box('piega', (w + 0.004, 0.026, 0.045), (0, -0.01, h + 0.035), 'l16_kraft_scuro', smussa=0.008, seg=2, rot=(math.radians(-22), 0, 0)))
    p.append(C.box('piega2', (w + 0.002, 0.012, 0.028), (0, -0.03, h + 0.016), 'l16_kraft', smussa=0.005, seg=1, rot=(math.radians(-8), 0, 0)))
    # soffietti sui fianchi
    for s in (-1, 1):
        p.append(C.box_da(f'soffietto{s}', (s * w / 2 - 0.0015, -0.003, 0.03), (s * w / 2 + 0.0015, 0.003, h - 0.01), 'l16_kraft_scuro', smussa=0, seg=1))
    # il nome a pennarello, un po' storto, sottolineato
    yt = -d / 2 - 0.002
    p.append(scritta('nome', 'ROSSI', 0.042, (0, yt, h * 0.52), (math.pi / 2, math.radians(-6), 0), 'inchiostro', grassetto=0.0022))
    p.append(C.box('sottolineato', (0.1, 0.0015, 0.005), (0.004, yt, h * 0.52 - 0.032), 'inchiostro', smussa=0, rot=(0, math.radians(-4), 0)))
    return fondi('L16_Sacchetto', p)


# ---------------------------------------------------------------- schiscetta
def _schiscetta():
    p = []
    w, d, h = 0.19, 0.13, 0.06
    hc = 0.016                                    # coperchio
    p.append(C.box_da('vaschetta', (-w / 2, -d / 2, 0), (w / 2, d / 2, h), 'l16_trasparente', smussa=0.014, seg=2))
    # dentro: penne al sugo, ammucchiate contro le pareti
    p.append(C.box_da('sugo', (-w / 2 + 0.008, -d / 2 + 0.008, 0.004), (w / 2 - 0.008, d / 2 - 0.008, h - 0.012), 'sugo', smussa=0.01, seg=1))
    rnd = random.Random(7)
    for i in range(9):
        lato = i % 4
        t = (i // 4) * 0.35 - 0.3 + rnd.uniform(-0.05, 0.05)
        if lato < 2:
            x, y = t * w, (-1 if lato == 0 else 1) * (d / 2 - 0.016)
            ang = rnd.uniform(-0.6, 0.6)
        else:
            x, y = (-1 if lato == 2 else 1) * (w / 2 - 0.016), t * d * 0.8
            ang = math.pi / 2 + rnd.uniform(-0.6, 0.6)
        z = 0.016 + (i % 3) * 0.013
        pe = C.cil(f'penna{i}', 0.0075, 0.04, (x, y, z), 'l16_penne', asse='X', seg=6)
        pe.rotation_euler = (rnd.uniform(-0.3, 0.3), math.pi / 2 + rnd.uniform(-0.4, 0.4), ang)
        p.append(pe)
    # coperchio arancio con le quattro clip
    p.append(C.box_da('coperchio', (-w / 2 - 0.003, -d / 2 - 0.003, h - 0.002), (w / 2 + 0.003, d / 2 + 0.003, h + hc - 0.004), 'plastica_arancio', smussa=0.012, seg=2))
    p.append(C.box_da('coperchio_rialzo', (-w / 2 + 0.02, -d / 2 + 0.02, h + hc - 0.006), (w / 2 - 0.02, d / 2 - 0.02, h + hc), 'plastica_arancio', smussa=0.006, seg=1))
    for nome, q0, q1 in (('clip_d', (-0.025, -d / 2 - 0.009, h - 0.025), (0.025, -d / 2 - 0.002, h + 0.004)),
                         ('clip_r', (-0.025, d / 2 + 0.002, h - 0.025), (0.025, d / 2 + 0.009, h + 0.004)),
                         ('clip_s', (-w / 2 - 0.009, -0.022, h - 0.025), (-w / 2 - 0.002, 0.022, h + 0.004)),
                         ('clip_e', (w / 2 + 0.002, -0.022, h - 0.025), (w / 2 + 0.009, 0.022, h + 0.004))):
        p.append(C.box_da(nome, q0, q1, 'plastica_arancio', smussa=0.003, seg=1))
    # post-it col nome
    g = math.radians(-9)
    zp = h + hc + 0.0008
    p.append(C.box('postit', (0.075, 0.075, 0.0016), (0.025, -0.005, zp), 'plastica_gialla', smussa=0, rot=(0, 0, g)))
    p.append(scritta('nome', 'GALLO', 0.019, (0.025, -0.005, zp + 0.0012), (0, 0, g), 'plastica_blu', grassetto=0.0011))
    return fondi('L16_Schiscetta', p)


# ---------------------------------------------------------------- borsa termica
def _borsa_frigo():
    p = []
    w, d, h = 0.24, 0.15, 0.185
    p.append(C.box_da('borsa', (-w / 2, -d / 2, 0), (w / 2, d / 2, h), 'l16_borsa', smussa=0.03, seg=3))
    # coperchio imbottito e cerniera tutt'intorno
    p.append(C.box_da('coperchio', (-w / 2 + 0.004, -d / 2 + 0.004, h - 0.012), (w / 2 - 0.004, d / 2 - 0.004, h + 0.012), 'l16_borsa', smussa=0.012, seg=2))
    p.append(C.box_da('cerniera', (-w / 2 - 0.002, -d / 2 - 0.002, h - 0.044), (w / 2 + 0.002, d / 2 + 0.002, h - 0.032), 'plastica_nera', smussa=0.03, seg=2))
    # cursore della cerniera con la linguetta
    p.append(C.box_da('cursore', (0.05, -d / 2 - 0.009, h - 0.044), (0.072, -d / 2 - 0.001, h - 0.028), 'ferro_medio', smussa=0.003, seg=1))
    p.append(C.box('linguetta', (0.012, 0.004, 0.035), (0.061, -d / 2 - 0.011, h - 0.06), 'ferro_medio', smussa=0, rot=(math.radians(-12), 0, 0)))
    # tasca davanti con la cucitura
    p.append(C.box_da('tasca', (-0.085, -d / 2 - 0.016, 0.03), (0.085, -d / 2 + 0.01, 0.115), 'l16_borsa_scuro', smussa=0.012, seg=2))
    p.append(C.box_da('tasca_bordo', (-0.085, -d / 2 - 0.018, 0.103), (0.085, -d / 2 - 0.004, 0.113), 'plastica_nera', smussa=0.004, seg=1))
    # piedini cuciti e manico
    for s in (-1, 1):
        p.append(C.box_da(f'attacco{s}', (s * 0.07 - 0.016, -0.012, h + 0.008), (s * 0.07 + 0.016, 0.012, h + 0.022), 'plastica_nera', smussa=0.004, seg=1))
    p.append(cavo('manico', [(-0.07, 0, h + 0.016), (-0.055, 0, h + 0.065), (0.0, 0, h + 0.08), (0.055, 0, h + 0.065), (0.07, 0, h + 0.016)], 0.007, 'plastica_nera', ris=3))
    return fondi('L16_BorsaFrigo', p)


# ---------------------------------------------------------------- panino nella stagnola
def _panino():
    p = []
    # pane: rosetta allungata, tagliata a metà con il ripieno che sporge
    xp = 0.045
    p.append(C.sfera('pane_sotto', 0.05, (xp, 0, 0.026), 'pane', seg=12, scala=(1.25, 0.82, 0.48)))
    p.append(C.sfera('pane_sopra', 0.05, (xp, 0, 0.044), 'pane', seg=12, scala=(1.25, 0.82, 0.5)))
    p.append(C.cil('mortadella', 0.047, 0.006, (xp + 0.004, 0, 0.035), 'l16_mortadella', seg=12))
    p[-1].scale = (1.3, 0.9, 1)
    p.append(C.cil('insalata', 0.044, 0.004, (xp + 0.006, 0.002, 0.04), 'plastica_verde', seg=10))
    p[-1].scale = (1.32, 0.93, 1)
    # stagnola sgualcita: avvolge più di metà del panino, con il bordo aperto e arricciato
    fa = 0.12
    p.append(sgualcito('stagnola', (fa, 0.098, 0.068), (-0.035, 0, 0.034), 'l16_stagnola', tagli=3, ampiezza=0.0045, seme=11, smussa=0.012, seg=1))
    p.append(sgualcito('stagnola_bordo', (0.026, 0.108, 0.078), (-0.035 + fa / 2 - 0.004, 0, 0.037), 'l16_stagnola', tagli=2, ampiezza=0.006, seme=5, smussa=0))
    return fondi('L16_Panino', p)


# ---------------------------------------------------------------- bottiglietta d'acqua
def _bottiglietta():
    p = []
    r = 0.034
    prof = [(0.0, 0.0), (0.03, 0.0), (r, 0.006), (r, 0.05), (r - 0.003, 0.056), (r, 0.062), (r, 0.14), (0.03, 0.165), (0.018, 0.19),
            (0.0145, 0.196), (0.0145, 0.2)]
    p.append(C.tornio('bottiglia', prof, (0, 0, 0), 'l16_acqua', seg=14))
    # etichetta blu con l'onda bianca, collarino e tappo
    p.append(C.cil('etichetta', r + 0.0012, 0.06, (0, 0, 0.098), 'plastica_blu', seg=14))
    p.append(C.cil('onda', r + 0.0018, 0.012, (0, 0, 0.096), 'plastica_bianca', seg=14))
    p.append(C.cil('collarino', 0.018, 0.004, (0, 0, 0.198), 'plastica_blu', seg=12))
    p.append(C.cil('tappo', 0.0165, 0.02, (0, 0, 0.21), 'plastica_blu', smussa=0.003, seg=12))
    return fondi('L16_Bottiglietta', p)


def pezzi():
    """Costruisce i cinque oggetti (nell'origine) e li restituisce per nome: servono anche all'anteprima di F17."""
    return {o.name: o for o in (_sacchetto(), _schiscetta(), _borsa_frigo(), _panino(), _bottiglietta())}


def _lucida(nome, metallo=1.0):
    """Il materiale della stagnola esce metallico nel .glb (l'anteprima a bande non ne tiene conto)."""
    m = C.materiale(nome)
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Metallic'].default_value = metallo


def costruisci(contorno=True):
    C.collezione('L16 Pranzi al sacco')
    _lucida('l16_stagnola')
    tutti = pezzi()
    radici = list(tutti.values())

    def posa():
        for o, r in zip(radici, (-8, 10, -14, 18, 0)):
            o.rotation_euler.z = math.radians(r)
        C.in_fila(radici, spazio=0.06)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=14, quota=24, lente=60, posa=posa, inquadra=radici, margine=0.88, lato=(1400, 800))],
    }
