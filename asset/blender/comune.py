# Attrezzi comuni per gli asset del carcere: palette, pezzi arrotondati, esportazione e anteprime.
# Le misure sono in metri, Z in alto. Ogni oggetto si costruisce in un file a parte (b1_..., a3_..., ...).
# Le regole di stile e le convenzioni sono in STILE.md, qui accanto.
import bpy, bmesh, math, os
import numpy as np
from mathutils import Vector, Matrix, Euler

QUI = os.path.dirname(os.path.abspath(__file__))
RADICE = os.path.dirname(QUI)
DIR_MODELLI = os.path.join(RADICE, 'modelli')
DIR_ANTEPRIME = os.path.join(RADICE, 'anteprime')

# ---------------------------------------------------------------- palette
# nome: (colore sRGB, ruvidità, luce propria[, opacità]). I colori nuovi di un solo oggetto si aggiungono con colori().
PALETTA = {
    'verde_blindo':   ('#5E8F7B', 0.45, 0),
    'ferro_scuro':    ('#3C424B', 0.40, 0),
    'ferro_medio':    ('#8A939D', 0.40, 0),
    'blu_letto':      ('#4C72A8', 0.45, 0),
    'gomma_nera':     ('#25272B', 0.80, 0),
    'materasso':      ('#E6E0CF', 0.90, 0),
    'righe_materasso': ('#9FB3C8', 0.90, 0),
    'lenzuolo':       ('#F5F3EC', 0.90, 0),
    'coperta':        ('#8B6A4F', 0.95, 0),
    'coperta_bordo':  ('#6B4E38', 0.95, 0),
    'plastica_bianca': ('#ECEBE6', 0.35, 0),
    'plastica_grigia': ('#A7AEB5', 0.40, 0),
    'lente':          ('#1A2230', 0.10, 0),
    'vetro_lente':    ('#3A6E9E', 0.05, 0),
    'led_rosso':      ('#FF3B2F', 0.30, 6),
    'ottone':         ('#E3B341', 0.30, 0),
    'acciaio_anello': ('#C3C9CF', 0.25, 0),
    'rosso_etichetta': ('#D8432F', 0.50, 0),
    'targhetta':      ('#F2EFE4', 0.50, 0),
    'inchiostro':     ('#23262B', 0.60, 0),
    # legni
    'legno_chiaro':   ('#C99A62', 0.70, 0),
    'legno_scuro':    ('#8A5A3B', 0.70, 0),
    'compensato':     ('#D8B887', 0.80, 0),
    # metalli e vernici
    'inox':           ('#C4CCD3', 0.30, 0),
    'alluminio':      ('#CDD3D8', 0.35, 0),
    'acciaio_zincato': ('#A9B3B8', 0.45, 0),
    'rame':           ('#C4743F', 0.35, 0),
    'ruggine':        ('#9A5B3A', 0.85, 0),
    'grigio_armadio': ('#B7BEC3', 0.50, 0),
    'verde_istituto': ('#7FA38E', 0.50, 0),
    'blu_agenti':     ('#2F4A6E', 0.60, 0),
    'azzurro':        ('#7FB3D5', 0.50, 0),
    'giallo_sicurezza': ('#F2C230', 0.50, 0),
    'rosso_sicurezza': ('#D9382E', 0.45, 0),
    'arancio':        ('#E8833A', 0.50, 0),
    'bianco_smalto':  ('#F1F0EA', 0.30, 0),
    'ceramica':       ('#F4F3EE', 0.20, 0),
    # muri, pavimenti, esterni
    'cemento':        ('#B5B0A6', 0.90, 0),
    'cemento_scuro':  ('#8F8A82', 0.90, 0),
    'mattone':        ('#B5654A', 0.90, 0),
    'piastrella':     ('#DCE3E1', 0.40, 0),
    'linoleum':       ('#9DAE9A', 0.60, 0),
    'asfalto':        ('#55585C', 0.95, 0),
    'campo_verde':    ('#6FA35A', 0.90, 0),
    'linee_campo':    ('#F4F4F0', 0.90, 0),
    'pannello_solare': ('#2C4A78', 0.25, 0),
    # tessuti
    'tela_grezza':    ('#CDBE9C', 0.95, 0),
    'stoffa_blu':     ('#4F6D9A', 0.95, 0),
    'stoffa_verde':   ('#5F8A5A', 0.95, 0),
    'stoffa_grigia':  ('#8E9399', 0.95, 0),
    'stoffa_arancio': ('#E07A3A', 0.95, 0),
    'stoffa_rossa':   ('#B9483B', 0.95, 0),
    'similpelle':     ('#6B4A3A', 0.60, 0),
    # carta e cartone
    'carta':          ('#F3EEDD', 0.90, 0),
    'cartone':        ('#C49A6C', 0.90, 0),
    'cartella_gialla': ('#E8C35A', 0.80, 0),
    'cartella_azzurra': ('#8DB6D9', 0.80, 0),
    'cartella_rossa': ('#C9574A', 0.80, 0),
    # plastiche
    'plastica_nera':  ('#2E3137', 0.50, 0),
    'plastica_blu':   ('#3F78C0', 0.40, 0),
    'plastica_rossa': ('#D64535', 0.40, 0),
    'plastica_verde': ('#4FA36A', 0.40, 0),
    'plastica_gialla': ('#F0C33C', 0.40, 0),
    'plastica_arancio': ('#EE8A3C', 0.40, 0),
    # vetri (quarto valore: opacità) e schermi, luci
    'vetro':          ('#A8D4E6', 0.05, 0, 0.35),
    'vetro_blindato': ('#8FC1D6', 0.05, 0, 0.5),
    'acqua':          ('#6FB7D6', 0.05, 0, 0.6),
    'schermo':        ('#2B3A4A', 0.20, 0),
    'schermo_acceso': ('#6FD0E8', 0.20, 1.5),
    'schermo_verde':  ('#5FE08A', 0.20, 1.5),
    'led_verde':      ('#46E06A', 0.30, 6),
    'luce_neon':      ('#F4F8FF', 0.30, 3),
    'luce_gialla':    ('#FFE7A0', 0.30, 3),
    # cibo
    'pane':           ('#D9A25B', 0.90, 0),
    'cibo':           ('#E2B45A', 0.80, 0),
    'sugo':           ('#C2412E', 0.60, 0),
    # personaggi
    'pelle_1':        ('#F1C9A5', 0.70, 0),
    'pelle_2':        ('#D9A27A', 0.70, 0),
    'pelle_3':        ('#A8714A', 0.70, 0),
    'pelle_4':        ('#6E4630', 0.70, 0),
    'capelli_neri':   ('#2A2420', 0.80, 0),
    'capelli_castani': ('#6B4429', 0.80, 0),
    'capelli_biondi': ('#D8B25E', 0.80, 0),
    'capelli_grigi':  ('#A9A9A6', 0.80, 0),
    'bianco_occhi':   ('#FAFAF7', 0.40, 0),
    # solo anteprima: pavimento e muri del plastico
    'pavimento':      ('#C9C2B2', 0.90, 0),
    'intonaco':       ('#EEE7D6', 0.90, 0),
    'zoccolo':        ('#8FB0A2', 0.90, 0),
    'manichino':      ('#B8BDC4', 0.70, 0),
}
SFONDO = '#DCE2E6'
LINEA = '#1E2126'


def lin(h):
    """Colore '#RRGGBB' (sRGB) → RGBA lineare, come lo vuole Blender."""
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c) + (1.0,)


def colori(nuovi):
    """Aggiunge colori alla palette. I nomi nuovi cominciano con il codice dell'oggetto (es. 'c4_sagome')."""
    for k, v in nuovi.items():
        if k in PALETTA and PALETTA[k] != v:
            raise ValueError(f'colore {k} già in palette con un altro valore')
        PALETTA[k] = v


def _voce(nome):
    v = PALETTA[nome]
    return v[0], v[1], v[2], (v[3] if len(v) > 3 else 1.0)


def materiale(nome):
    """Materiale semplice (Principled BSDF): è quello che arriva al motore di gioco."""
    m = bpy.data.materials.get('M_' + nome)
    if m:
        return m
    hexc, rough, luce, alfa = _voce(nome)
    m = bpy.data.materials.new('M_' + nome)
    m.diffuse_color = lin(hexc)
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    b = nt.nodes.new('ShaderNodeBsdfPrincipled')
    b.inputs['Base Color'].default_value = lin(hexc)
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = 0.0
    if luce:
        b.inputs['Emission Color'].default_value = lin(hexc)
        b.inputs['Emission Strength'].default_value = luce
    if alfa < 1:
        b.inputs['Alpha'].default_value = alfa
        try:
            m.surface_render_method = 'BLENDED'
        except Exception:
            pass
    nt.links.new(b.outputs['BSDF'], out.inputs['Surface'])
    return m


# ---------------------------------------------------------------- scena e collezioni
_coll = None


def nuova_scena():
    global _coll
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _coll = None


def collezione(nome):
    """Collezione corrente: i pezzi creati dopo finiscono qui."""
    global _coll
    c = bpy.data.collections.get(nome) or bpy.data.collections.new(nome)
    if c.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(c)
    _coll = c
    return c


# ---------------------------------------------------------------- forme base (bmesh)
def _box(sx, sy, sz):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * sx, v.co.y * sy, v.co.z * sz))
    return bm


def _cil(r, h, seg=16, r2=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=h)
    return bm


def _sfera(r, seg=16, anelli=10):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=anelli, radius=r)
    return bm


def _toro(R, r, seg=24, seg_tubo=10, schiaccia=1.0):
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
    return bm


def _oggetto(nome, bm, mat, loc, rot, smussa, seg):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    _coll.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = rot
    if smussa > 0:
        m = ob.modifiers.new('Smusso', 'BEVEL')
        m.width = smussa
        m.segments = seg
        m.limit_method = 'ANGLE'
        m.angle_limit = math.radians(30)
        m.use_clamp_overlap = True
    return ob


def box(nome, dim, loc, mat, smussa=0.01, seg=2, rot=(0, 0, 0)):
    """Parallelepipedo centrato in loc, con gli spigoli arrotondati."""
    return _oggetto(nome, _box(*dim), mat, loc, rot, smussa, seg)


def box_da(nome, p0, p1, mat, smussa=0.01, seg=2):
    """Parallelepipedo dato da due angoli opposti."""
    p0, p1 = Vector(p0), Vector(p1)
    return box(nome, tuple(abs(p1[i] - p0[i]) for i in range(3)), tuple((p0 + p1) / 2), mat, smussa, seg)


def cil(nome, r, h, loc, mat, asse='Z', smussa=0.0, seg=12, r2=None):
    rot = {'Z': (0, 0, 0), 'X': (0, math.pi / 2, 0), 'Y': (math.pi / 2, 0, 0)}[asse]
    return _oggetto(nome, _cil(r, h, seg, r2), mat, loc, rot, smussa, 2)


def sfera(nome, r, loc, mat, seg=16, scala=(1, 1, 1)):
    ob = _oggetto(nome, _sfera(r, seg, max(6, seg // 2 + 2)), mat, loc, (0, 0, 0), 0, 1)
    ob.scale = scala
    return ob


def toro(nome, R, r, loc, mat, rot=(0, 0, 0), schiaccia=1.0, seg=24):
    return _oggetto(nome, _toro(R, r, seg, 10, schiaccia), mat, loc, rot, 0, 1)


def tornio(nome, profilo, loc, mat, seg=16, rot=(0, 0, 0), smussa=0.0):
    """Solido di rotazione attorno a Z: profilo = [(raggio, quota), ...] dal basso in alto.
    Un raggio 0 chiude a punta; altrimenti le estremità si chiudono con un tappo piatto."""
    bm = bmesh.new()
    anelli = []
    for r, z in profilo:
        if r <= 1e-6:
            anelli.append([bm.verts.new((0, 0, z))])
        else:
            anelli.append([bm.verts.new((r * math.cos(2 * math.pi * i / seg), r * math.sin(2 * math.pi * i / seg), z)) for i in range(seg)])
    for A, B in zip(anelli, anelli[1:]):
        if len(A) == 1 and len(B) == 1:
            continue
        for i in range(seg):
            j = (i + 1) % seg
            if len(A) == 1:
                bm.faces.new((A[0], B[i], B[j]))
            elif len(B) == 1:
                bm.faces.new((A[i], A[j], B[0]))
            else:
                bm.faces.new((A[i], A[j], B[j], B[i]))
    for anello in (anelli[0], anelli[-1]):
        if len(anello) > 2:
            bm.faces.new(anello)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _oggetto(nome, bm, mat, loc, rot, smussa, 2)


def tubo(nome, punti, r, mat, seg=10):
    """Tubo che segue una linea morbida (cavi, maniglie curve)."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = max(1, seg // 4)
    cu.use_fill_caps = True
    sp = cu.splines.new('BEZIER')
    sp.bezier_points.add(len(punti) - 1)
    for bp, p in zip(sp.bezier_points, punti):
        bp.co = p
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
    cu.resolution_u = 8
    tmp = bpy.data.objects.new(nome + '_curva', cu)
    _coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    me.materials.clear()
    me.materials.append(materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    _coll.objects.link(ob)
    return ob


def testo(nome, s, alto, spessore, loc, rot, mat, grassetto=0.006):
    """Scritta in rilievo (numeri di cella, etichette)."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = 6
    tmp = bpy.data.objects.new(nome + '_t', cu)
    _coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    me.materials.clear()
    me.materials.append(materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    _coll.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def buca(ob, nome, dim, loc):
    """Fora ob con un parallelepipedo (prima dello smusso, così anche gli orli del foro si arrotondano)."""
    t = bpy.data.objects.new(nome, bpy.data.meshes.new(nome))
    bm = _box(*dim)
    bm.to_mesh(t.data)
    bm.free()
    _coll.objects.link(t)
    t.location = loc
    t.hide_render = True
    t.display_type = 'WIRE'
    m = ob.modifiers.new('Foro', 'BOOLEAN')
    m.operation = 'DIFFERENCE'
    m.object = t
    ob.modifiers.move(len(ob.modifiers) - 1, 0)
    return t


# ---------------------------------------------------------------- montaggio
def unisci(nome, parti, perno=(0, 0, 0), angolo_liscio=40):
    """Fonde i pezzi in un'unica mesh (modificatori applicati); l'origine va nel perno, in coordinate di mondo."""
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    mats = []
    sposta = Matrix.Translation(-Vector(perno))
    for p in parti:
        ev = p.evaluated_get(dg)
        me = ev.to_mesh()
        me.transform(sposta @ p.matrix_world)
        if p.matrix_world.determinant() < 0:
            me.flip_normals()
        mappa = []
        for m in me.materials:
            # la mesh valutata punta a copie temporanee dei materiali; i fori ne lasciano uno vuoto
            m = m.original if m else p.data.materials[0]
            if m not in mats:
                mats.append(m)
            mappa.append(mats.index(m))
        n0 = len(bm.faces)
        bm.from_mesh(me)
        bm.faces.ensure_lookup_table()
        for f in bm.faces[n0:]:
            f.material_index = mappa[f.material_index] if mappa else 0
        ev.to_mesh_clear()
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(angolo_liscio))
    attrezzi = [m.object for p in parti for m in p.modifiers if m.type == 'BOOLEAN' and m.object]
    for p in parti + attrezzi:
        dati = p.data
        bpy.data.objects.remove(p)
        if dati.users == 0:
            bpy.data.meshes.remove(dati)
    ob = bpy.data.objects.new(nome, me)
    _coll.objects.link(ob)
    ob.location = perno
    # le facce grandi restano piatte, gli smussi si ammorbidiscono
    wn = ob.modifiers.new('Normali', 'WEIGHTED_NORMAL')
    wn.keep_sharp = True
    wn.weight = 100
    return ob


def figlio(f, padre):
    """Aggancia f a padre senza spostarlo."""
    bpy.context.view_layer.update()      # gli oggetti appena creati hanno ancora la matrice vecchia
    mw = f.matrix_world.copy()
    f.parent = padre
    f.matrix_parent_inverse = padre.matrix_world.inverted()
    f.matrix_world = mw


# ---------------------------------------------------------------- oggetti di contorno per le anteprime
def plastico(x0, y0, x1, y1, muri=('N', 'W'), alto=2.3, spessore=0.12, zoccolo=1.2):
    """Pavimento a lastra con i muri dipinti a due colori, come un plastico (non si esporta).
    muri: 'N' lungo il lato +Y, 'S' lungo -Y, 'E' lungo +X, 'W' lungo -X; stanno fuori dal rettangolo."""
    global _coll
    prima = _coll
    collezione('Anteprima (non si esporta)')
    t, z = spessore, 0.006
    zoccolo = min(zoccolo, alto)
    X0, X1 = x0 - (t if 'W' in muri else 0), x1 + (t if 'E' in muri else 0)
    Y0, Y1 = y0 - (t if 'S' in muri else 0), y1 + (t if 'N' in muri else 0)
    out = [box_da('pavimento', (X0, Y0, -0.08), (X1, Y1, 0), 'pavimento', smussa=0.02)]
    for m in muri:
        if m == 'N':
            out += [box_da('muro_N', (X0, y1, 0), (X1, y1 + t, alto), 'intonaco'), box_da('zoccolo_N', (x0, y1 - z, 0), (x1, y1, zoccolo), 'zoccolo', smussa=0)]
        if m == 'S':
            out += [box_da('muro_S', (X0, y0 - t, 0), (X1, y0, alto), 'intonaco'), box_da('zoccolo_S', (x0, y0, 0), (x1, y0 + z, zoccolo), 'zoccolo', smussa=0)]
        if m == 'W':
            out += [box_da('muro_W', (x0 - t, Y0, 0), (x0, Y1, alto), 'intonaco'), box_da('zoccolo_W', (x0, y0, 0), (x0 + z, y1, zoccolo), 'zoccolo', smussa=0)]
        if m == 'E':
            out += [box_da('muro_E', (x1, Y0, 0), (x1 + t, Y1, alto), 'intonaco'), box_da('zoccolo_E', (x1 - z, y0, 0), (x1, y1, zoccolo), 'zoccolo', smussa=0)]
    _coll = prima
    return out


def parete(x0, x1, z0, z1, y=0.0, verso=-1, spessore=0.15):
    """Pezzo di muro verticale nel piano y, con la faccia a vista verso `verso` (-1 = verso -Y). Non si esporta."""
    global _coll
    prima = _coll
    collezione('Anteprima (non si esporta)')
    ya, yb = (y, y + spessore) if verso < 0 else (y - spessore, y)
    out = [box_da('parete', (x0, ya, z0), (x1, yb, z1), 'intonaco')]
    _coll = prima
    return out


def in_fila(oggetti, spazio=0.25, y=None):
    """Mette gli oggetti in fila lungo X, centrati sull'origine (per le anteprime di kit e serie)."""
    bpy.context.view_layer.update()
    larghi = []
    for o in oggetti:
        pts = _punti([o] + [c for c in o.children_recursive if c.type == 'MESH'])
        larghi.append((min(p.x for p in pts) - o.location.x, max(p.x for p in pts) - o.location.x))
    tot = sum(b - a for a, b in larghi) + spazio * (len(oggetti) - 1)
    x = -tot / 2
    for o, (a, b) in zip(oggetti, larghi):
        o.location.x = x - a
        if y is not None:
            o.location.y = y
        x += (b - a) + spazio
    bpy.context.view_layer.update()


def manichino(loc, alto=1.75):
    """Sagoma umana per dare la scala (non si esporta)."""
    x, y, z = loc
    k = alto / 1.75
    parti = [
        cil('gamba_s', 0.075 * k, 0.86 * k, (x - 0.1 * k, y, z + 0.43 * k), 'manichino', smussa=0.03),
        cil('gamba_d', 0.075 * k, 0.86 * k, (x + 0.1 * k, y, z + 0.43 * k), 'manichino', smussa=0.03),
        box('busto', (0.42 * k, 0.24 * k, 0.62 * k), (x, y, z + 1.17 * k), 'manichino', smussa=0.09 * k, seg=4),
        cil('braccio_s', 0.055 * k, 0.66 * k, (x - 0.27 * k, y, z + 1.12 * k), 'manichino', smussa=0.025),
        cil('braccio_d', 0.055 * k, 0.66 * k, (x + 0.27 * k, y, z + 1.12 * k), 'manichino', smussa=0.025),
        sfera('testa', 0.12 * k, (x, y, z + 1.6 * k), 'manichino', seg=20),
    ]
    return unisci('Manichino_1_75m', parti, (x, y, z))


# ---------------------------------------------------------------- esportazione
def salva_blend(nome):
    os.makedirs(DIR_MODELLI, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0     # niente copie .blend1
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(DIR_MODELLI, nome + '.blend'), compress=True)


def esporta_glb(nome, radici):
    """GLB (glTF 2.0) con i soli oggetti del gioco: radici e figli, in posa di riposo."""
    os.makedirs(DIR_MODELLI, exist_ok=True)
    for o in bpy.context.scene.objects:
        o.select_set(False)
    def sel(o):
        o.select_set(True)
        for c in o.children:
            sel(c)
    for r in radici:
        sel(r)
    bpy.context.view_layer.objects.active = radici[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(DIR_MODELLI, nome + '.glb'), export_format='GLB',
                              use_selection=True, export_apply=True, export_yup=True)
    for o in bpy.context.scene.objects:
        o.select_set(False)


def esporta_fbx(nome, radici):
    """FBX con gli stessi oggetti del GLB (serve per i personaggi da dare all'auto-rig di Mixamo)."""
    for o in bpy.context.scene.objects:
        o.select_set(False)
    for r in radici:
        r.select_set(True)
        for c in r.children_recursive:
            c.select_set(True)
    bpy.context.view_layer.objects.active = radici[0]
    bpy.ops.export_scene.fbx(filepath=os.path.join(DIR_MODELLI, nome + '.fbx'), use_selection=True,
                             use_mesh_modifiers=True, apply_scale_options='FBX_SCALE_ALL', object_types={'MESH', 'EMPTY'})
    for o in bpy.context.scene.objects:
        o.select_set(False)


# ---------------------------------------------------------------- anteprima cartoon (Cycles)
def stile_cartoon():
    """Converte i materiali in ombreggiatura a bande (Toon BSDF) per le anteprime: imita lo shader del gioco."""
    for m in bpy.data.materials:
        if not m.name.startswith('M_'):
            continue
        hexc, _, luce, alfa = _voce(m.name[2:])
        col = lin(hexc)
        nt = m.node_tree
        nt.nodes.clear()
        out = nt.nodes.new('ShaderNodeOutputMaterial')
        t = nt.nodes.new('ShaderNodeBsdfToon')
        t.component = 'DIFFUSE'
        t.inputs['Color'].default_value = col
        t.inputs['Size'].default_value = 0.75
        t.inputs['Smooth'].default_value = 0.02
        e = nt.nodes.new('ShaderNodeEmission')
        e.inputs['Color'].default_value = col
        e.inputs['Strength'].default_value = 0.56 + (luce or 0)
        if luce:
            m.cycles.emission_sampling = 'NONE'     # il LED si vede acceso ma non illumina il resto
        s = nt.nodes.new('ShaderNodeAddShader')
        nt.links.new(t.outputs[0], s.inputs[0])
        nt.links.new(e.outputs[0], s.inputs[1])
        fin = s
        if alfa < 1:
            tr = nt.nodes.new('ShaderNodeBsdfTransparent')
            mx = nt.nodes.new('ShaderNodeMixShader')
            mx.inputs[0].default_value = alfa
            nt.links.new(tr.outputs[0], mx.inputs[1])
            nt.links.new(s.outputs[0], mx.inputs[2])
            fin = mx
        nt.links.new(fin.outputs[0], out.inputs['Surface'])


def prepara_render(lato=1200, alto=None):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 48
    try:
        sc.cycles.use_denoising = True
        sc.cycles.denoiser = 'OPENIMAGEDENOISE'
    except Exception:
        sc.cycles.samples = 128
    sc.cycles.max_bounces = 0          # solo luce diretta: bande piatte, niente riflessi
    sc.render.resolution_x = lato
    sc.render.resolution_y = alto or lato
    sc.render.film_transparent = True
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.look = 'None'
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    # mondo: non illumina, la luce la fa il sole
    w = bpy.data.worlds.new('Mondo')
    w.color = (0, 0, 0)
    sc.world = w
    # sole con ombre nette
    if 'Sole' not in bpy.data.objects:
        ld = bpy.data.lights.new('Sole', 'SUN')
        ld.energy = 1.75
        ld.angle = math.radians(1.5)
        so = bpy.data.objects.new('Sole', ld)
        sc.collection.objects.link(so)
        so.rotation_euler = Euler((math.radians(42), 0, math.radians(-38)))
    # terra che raccoglie solo le ombre
    c = collezione('Terra (anteprima)')
    if 'Terra' not in bpy.data.objects:
        t = box('Terra', (60, 60, 0.02), (0, 0, -0.01), 'pavimento', smussa=0)
        t.is_shadow_catcher = True
    # contorni neri (Freestyle), esclusa la terra
    sc.render.use_freestyle = True
    sc.render.line_thickness_mode = 'ABSOLUTE'
    fs = sc.view_layers[0].freestyle_settings
    fs.crease_angle = math.radians(128)
    ls = fs.linesets[0] if len(fs.linesets) else fs.linesets.new('Contorni')
    ls.select_by_visibility = True
    ls.select_silhouette = ls.select_border = ls.select_crease = ls.select_external_contour = True
    ls.select_by_collection = True
    ls.collection = c
    ls.collection_negation = 'EXCLUSIVE'
    if ls.linestyle is None:
        ls.linestyle = bpy.data.linestyles.new('Contorno')
    ls.linestyle.color = lin(LINEA)[:3]
    ls.linestyle.thickness = max(1.5, 2.4 * max(sc.render.resolution_x, sc.render.resolution_y) / 1200)


def _punti(oggetti):
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in oggetti:
        if o.type != 'MESH':
            continue
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        mw = o.matrix_world
        pts += [mw @ v.co for v in me.vertices]
        ev.to_mesh_clear()
    return pts


def inquadra(oggetti, azimut, quota, lente=60, margine=0.86):
    """Camera puntata sugli oggetti: azimut in gradi (0 = da -Y, cresce verso +X), quota in gradi sopra l'orizzonte."""
    sc = bpy.context.scene
    bpy.context.view_layer.update()      # la posa appena data deve arrivare alle matrici
    cam = bpy.data.objects.get('Camera')
    if cam is None:
        cd = bpy.data.cameras.new('Camera')
        cam = bpy.data.objects.new('Camera', cd)
        sc.collection.objects.link(cam)
    sc.camera = cam
    cd = cam.data
    cd.lens = lente
    rx, ry = sc.render.resolution_x, sc.render.resolution_y
    cd.sensor_fit = 'HORIZONTAL' if rx >= ry else 'VERTICAL'
    cd.shift_x = cd.shift_y = 0
    pts = _punti(oggetti)
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    centro = (lo + hi) / 2
    a, q = math.radians(azimut), math.radians(quota)
    dirz = Vector((math.sin(a) * math.cos(q), -math.cos(a) * math.cos(q), math.sin(q)))
    rot = dirz.to_track_quat('Z', 'Y').to_matrix()
    cam.rotation_euler = rot.to_euler()
    # Blender misura il campo sul lato scelto da sensor_fit: in verticale usa sensor_height (24 mm), non sensor_width
    k = cd.lens / (cd.sensor_width if cd.sensor_fit == 'HORIZONTAL' else cd.sensor_height)
    mezzo_x, mezzo_y = (0.5, 0.5 * ry / rx) if rx >= ry else (0.5 * rx / ry, 0.5)
    d = (hi - lo).length * 1.5
    for _ in range(8):
        pos = centro + dirz * d
        rt = rot.transposed()
        pr = []
        for p in pts:
            v = rt @ (p - pos)
            pr.append((v.x / -v.z * k, v.y / -v.z * k))
        x0, x1 = min(p[0] for p in pr), max(p[0] for p in pr)
        y0, y1 = min(p[1] for p in pr), max(p[1] for p in pr)
        r = max((x1 - x0) / (2 * mezzo_x), (y1 - y0) / (2 * mezzo_y)) / margine
        d *= r ** 0.9
    cam.location = centro + dirz * d
    cd.shift_x, cd.shift_y = (x0 + x1) / 2, (y0 + y1) / 2
    cd.clip_start, cd.clip_end = 0.01, d * 10


def rendi(percorso):
    """Render con fondo trasparente, poi lo stende sul colore di sfondo."""
    os.makedirs(os.path.dirname(percorso), exist_ok=True)
    sc = bpy.context.scene
    sc.render.filepath = percorso
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(percorso, check_existing=False)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    sf = np.array([int(SFONDO[i:i + 2], 16) / 255 for i in (1, 3, 5)], dtype=np.float32)
    a = px[..., 3:4]
    a[a < 0.04] = 0          # via gli aloni lasciati dal filtro antirumore sulle ombre
    px[..., :3] = px[..., :3] * a + sf * (1 - a)
    px[..., 3] = 1
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = percorso
    img.file_format = 'PNG'
    img.save()
    bpy.data.images.remove(img)


def tavola(percorsi, uscita, colonne=2, lato=900):
    """Mette insieme le anteprime in un'unica immagine a griglia."""
    imgs = []
    for p in percorsi:
        im = bpy.data.images.load(p, check_existing=False)
        w, h = im.size
        s = lato / max(w, h)
        im.scale(max(1, round(w * s)), max(1, round(h * s)))
        w, h = im.size
        a = np.empty(w * h * 4, dtype=np.float32)
        im.pixels.foreach_get(a)
        imgs.append(a.reshape(h, w, 4))
        bpy.data.images.remove(im)
    righe = math.ceil(len(imgs) / colonne)
    sf = np.array([int(SFONDO[i:i + 2], 16) / 255 for i in (1, 3, 5)] + [1], dtype=np.float32)
    out = np.tile(sf, (righe * lato, colonne * lato, 1))
    for i, a in enumerate(imgs):
        r, c = divmod(i, colonne)
        h, w = a.shape[:2]
        y0 = (righe - 1 - r) * lato + (lato - h) // 2   # le righe dei pixel partono dal basso
        x0 = c * lato + (lato - w) // 2
        out[y0:y0 + h, x0:x0 + w] = a
    im = bpy.data.images.new('tavola', colonne * lato, righe * lato)
    im.pixels.foreach_set(out.ravel())
    im.filepath_raw = uscita
    im.file_format = 'PNG'
    im.save()
    bpy.data.images.remove(im)
