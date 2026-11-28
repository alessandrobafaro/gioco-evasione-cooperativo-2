# Attrezzi comuni per gli asset del carcere: palette, pezzi arrotondati, esportazione e anteprime.
# Le misure sono in metri, Z in alto. Ogni oggetto si costruisce in un file a parte (b1_..., a3_..., ...).
import bpy, bmesh, math, os
import numpy as np
from mathutils import Vector, Matrix, Euler

QUI = os.path.dirname(os.path.abspath(__file__))
RADICE = os.path.dirname(QUI)
DIR_MODELLI = os.path.join(RADICE, 'modelli')
DIR_ANTEPRIME = os.path.join(RADICE, 'anteprime')

# ---------------------------------------------------------------- palette
# nome: (colore sRGB, ruvidità, luce propria)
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


def materiale(nome):
    """Materiale semplice (Principled BSDF): è quello che arriva al motore di gioco."""
    m = bpy.data.materials.get('M_' + nome)
    if m:
        return m
    hexc, rough, luce = PALETTA[nome]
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


# ---------------------------------------------------------------- anteprima cartoon (Cycles)
def stile_cartoon():
    """Converte i materiali in ombreggiatura a bande (Toon BSDF) per le anteprime: imita lo shader del gioco."""
    for m in bpy.data.materials:
        if not m.name.startswith('M_'):
            continue
        hexc, _, luce = PALETTA[m.name[2:]]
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
    k = cd.lens / cd.sensor_width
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
