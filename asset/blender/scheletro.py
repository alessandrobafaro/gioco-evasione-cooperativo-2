# Scheletro e pesi dei personaggi · arma i corpi di personaggi.py per il gioco.
# Non è un asset: il nome non comincia con lettera+numero, così genera.py non lo prende per un oggetto dell'elenco.
#
# personaggio_animabile(nome, **dati) costruisce il personaggio con personaggi.personaggio() e gli dà uno scheletro
# umanoide di 22 ossa (i nomi sono quelli di SkeletonProfileHumanoid di Godot, così vale anche il retargeting):
#
#   Hips ─ Spine ─ Chest ─ UpperChest ─ Neck ─ Head
#                               ├─ LeftShoulder ─ LeftUpperArm ─ LeftLowerArm ─ LeftHand
#                               └─ RightShoulder ─ RightUpperArm ─ RightLowerArm ─ RightHand
#   Hips ─ LeftUpperLeg ─ LeftLowerLeg ─ LeftFoot ─ LeftToes   (e lo stesso a destra)
#
# Tutte le ossa puntano in alto (+Z) con rollio 0: nel .glb e in Godot la rotazione di riposo di ogni osso è
# l'identità e le assi dell'osso sono quelle del modello (X sinistra del personaggio, Y in alto, Z davanti). Cambia
# solo la posizione delle giunture, che segue le proporzioni del personaggio. Per questo le animazioni (rotazioni
# locali, più la posizione del bacino moltiplicata per la scala del personaggio) valgono per tutti.
#
# Pesi: il corpo è fatto di pezzi fusi (gusci degli abiti, maniche, gambe, accessori). Prima di fonderli ogni pezzo
# viene riconosciuto dal nome e dalla posizione, tagliato con qualche anello in più vicino alle giunture (gomiti,
# ginocchia, vita, collo, punta del piede) e pesato con regole per zona:
#   - testa, capelli, cappelli, occhiali: tutto sulla testa, rigidi;
#   - tronco e abiti sopra: lungo la colonna per quota, verso le clavicole in cima ai fianchi, verso le cosce sotto
#     il cavallo; camici, giacche e grembiuli sotto il cavallo seguono in parte le cosce;
#   - maniche e braccia: per distanza dalla spalla, con le sfumature al gomito e al polso; la palla della spalla è
#     centrata sul perno del braccio, così quando il braccio gira resta al suo posto e copre la giuntura;
#   - gambe per quota (sfumatura al ginocchio), scarpe fra piede e punta;
#   - accessori rigidi (radio, chiavi, badge, borse, bottoni, orologio): tutti i vertici con lo stesso peso, quello
#     del punto del corpo dove sono appesi, così si spostano con lui senza deformarsi.
import math
import bmesh
import bpy
from mathutils import Vector, Matrix
import comune as C
import personaggi as P

LATI = (('Left', 1), ('Right', -1))      # la sinistra del personaggio è verso +X di Blender

OSSA = [('Hips', None), ('Spine', 'Hips'), ('Chest', 'Spine'), ('UpperChest', 'Chest'), ('Neck', 'UpperChest'),
        ('Head', 'Neck')]
for _l, _s in LATI:
    OSSA += [(_l + 'Shoulder', 'UpperChest'), (_l + 'UpperArm', _l + 'Shoulder'), (_l + 'LowerArm', _l + 'UpperArm'),
             (_l + 'Hand', _l + 'LowerArm')]
for _l, _s in LATI:
    OSSA += [(_l + 'UpperLeg', 'Hips'), (_l + 'LowerLeg', _l + 'UpperLeg'), (_l + 'Foot', _l + 'LowerLeg'),
             (_l + 'Toes', _l + 'Foot')]
NOMI_OSSA = [o for o, _ in OSSA]


def _liscio(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


class Misure:
    """Le giunture e le zone del corpo di un personaggio, ricavate dalle stesse misure di personaggi.Corpo."""

    def __init__(self, k):
        self.k = k
        self.u = u = k.u
        self.sp = k.f['s']
        self.z_spalla = k.z_br
        self.x_spalla = k.x_sp - 0.012 * u      # centro della palla della spalla: il perno del braccio
        self.x_gomito = k.x_go
        self.x_polso = k.x_po
        self.z_anca = 0.77 * u
        self.z_ginocchio = 0.445 * u
        self.z_caviglia = 0.10 * u
        G = {
            'Hips': (0, 0, 0.86 * u), 'Spine': (0, 0, 0.97 * u), 'Chest': (0, 0, 1.09 * u),
            'UpperChest': (0, 0, 1.20 * u), 'Neck': (0, 0.006 * u, 1.335 * u), 'Head': (0, 0.012 * u, k.zc - 0.075 * u),
        }
        for L, s in LATI:
            G[L + 'Shoulder'] = (s * 0.045 * u * self.sp, 0, 1.275 * u)
            G[L + 'UpperArm'] = (s * self.x_spalla, 0, k.z_br + 0.004 * u)
            G[L + 'LowerArm'] = (s * k.x_go, 0, k.z_br)
            G[L + 'Hand'] = (s * k.x_po, 0, k.z_br)
            G[L + 'UpperLeg'] = (s * k.x_gamba(self.z_anca), 0, self.z_anca)
            G[L + 'LowerLeg'] = (s * k.x_gamba(self.z_ginocchio), 0, self.z_ginocchio)
            G[L + 'Foot'] = (s * k.x_cav, 0.015 * u, self.z_caviglia)
            G[L + 'Toes'] = (s * k.x_cav, -0.115 * u, 0.035 * u)
        self.giunture = {n: Vector(p) for n, p in G.items()}

    # ---- campi di pesi per zona (p in coordinate di Blender, T-pose)
    def tronco(self, p, gambe=True):
        u = self.u
        cs = (('Hips', 0.84), ('Spine', 0.98), ('Chest', 1.11), ('UpperChest', 1.23))
        z = p.z / u
        if z <= cs[0][1]:
            w = {'Hips': 1.0}
        elif z >= cs[-1][1]:
            w = {'UpperChest': 1.0}
        else:
            i = 0
            while z > cs[i + 1][1]:
                i += 1
            t = (z - cs[i][1]) / (cs[i + 1][1] - cs[i][1])
            w = {cs[i][0]: 1 - t, cs[i + 1][0]: t}
        # in cima ai fianchi il tronco segue un po' la clavicola
        a = _liscio((abs(p.x) - 0.06 * u * self.sp) / (0.11 * u * self.sp)) * _liscio((p.z - 1.15 * u) / (0.09 * u)) * 0.75
        if a > 0:
            w = {b: v * (1 - a) for b, v in w.items()}
            w[('Left' if p.x > 0 else 'Right') + 'Shoulder'] = a
        # la spalla (il deltoide): la parte del tronco che sta oltre il perno del braccio, in alto, segue in parte
        # l'omero, così quando il braccio scende l'angolo della spalla si arrotonda invece di restare a sbalzo
        # (solo la fascia all'altezza del perno: quello che sta più in alto, girando col braccio, andrebbe in fuori)
        # quello che sta fuori dal perno segue il braccio quasi del tutto: girando finisce dentro la palla della spalla
        d = (_liscio((abs(p.x) - (self.x_spalla - 0.015 * u)) / (0.035 * u)) * _liscio((p.z - (self.z_spalla - 0.10 * u)) / (0.06 * u))
             * (1 - _liscio((p.z - (self.z_spalla + 0.02 * u)) / (0.05 * u))) * 0.95)
        if d > 0:
            w = {b: v * (1 - d) for b, v in w.items()}
            k = ('Left' if p.x > 0 else 'Right') + 'UpperArm'
            w[k] = w.get(k, 0) + d
        # sotto il cavallo il bacino segue le cosce
        if gambe and p.z < 0.81 * u:
            g = _liscio((0.81 * u - p.z) / (0.11 * u)) * 0.85
            sl = _liscio((p.x + 0.035 * u) / (0.07 * u))
            w = {b: v * (1 - g) for b, v in w.items()}
            w['LeftUpperLeg'] = w.get('LeftUpperLeg', 0) + g * sl
            w['RightUpperLeg'] = w.get('RightUpperLeg', 0) + g * (1 - sl)
        return w

    def cappotto(self, p):
        """Camici, giacche lunghe, grembiuli: sopra il cavallo come il tronco, sotto in parte con le cosce."""
        u = self.u
        if p.z >= 0.80 * u:
            return self.tronco(p, gambe=False)
        t = _liscio((0.80 * u - p.z) / (0.22 * u)) * 0.85
        sl = _liscio((p.x + 0.05 * u) / (0.10 * u))
        return {'Hips': 1 - t, 'LeftUpperLeg': t * sl, 'RightUpperLeg': t * (1 - sl)}

    def braccio(self, p):
        u = self.u
        L = 'Left' if p.x > 0 else 'Right'
        ax = abs(p.x)
        t1 = _liscio((ax - (self.x_gomito - 0.035 * u)) / (0.07 * u))
        t2 = _liscio((ax - (self.x_polso - 0.022 * u)) / (0.03 * u))
        return {L + 'UpperArm': 1 - t1, L + 'LowerArm': t1 * (1 - t2), L + 'Hand': t1 * t2}

    def gamba(self, p):
        u = self.u
        L = 'Left' if p.x > 0 else 'Right'
        t1 = _liscio((self.z_ginocchio + 0.035 * u - p.z) / (0.07 * u))
        t2 = _liscio((0.125 * u - p.z) / (0.035 * u)) * 0.5
        return {L + 'UpperLeg': 1 - t1, L + 'LowerLeg': t1 * (1 - t2), L + 'Foot': t1 * t2}

    def piede(self, p):
        u = self.u
        L = 'Left' if p.x > 0 else 'Right'
        t = _liscio((-p.y - 0.095 * u) / (0.05 * u))
        return {L + 'Foot': 1 - t, L + 'Toes': t}

    def collo(self, p):
        u = self.u
        a = _liscio((p.z - 1.30 * u) / (0.06 * u))
        b = _liscio((p.z - 1.44 * u) / (0.06 * u))
        return {'UpperChest': 1 - a, 'Neck': a * (1 - b), 'Head': a * b}

    # ---- tagli: piani lungo cui aggiungere anelli, per zona
    def tagli(self, zona, lato):
        u = self.u
        X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
        if zona == 'braccio':
            xs = [self.x_gomito + d * u for d in (-0.05, -0.035, -0.02, -0.007, 0.007, 0.02, 0.035, 0.05)]
            xs += [self.x_polso + d * u for d in (-0.03, -0.015, 0.0)]
            return [(Vector((lato * x, 0, 0)), X) for x in xs]
        if zona == 'gamba':
            zs = [self.z_ginocchio + d * u for d in (-0.06, -0.045, -0.03, -0.015, 0, 0.015, 0.03, 0.045, 0.06)]
            zs += [0.13 * u, 0.115 * u, 0.74 * u]
            return [(Vector((0, 0, z)), Z) for z in zs]
        if zona in ('tronco', 'cappotto'):
            z0 = 0.66 if zona == 'tronco' else 0.46
            return [(Vector((0, 0, z * u)), Z) for z in [z0 + 0.045 * i for i in range(int((1.34 - z0) / 0.045) + 1)]]
        if zona == 'collo':
            return [(Vector((0, 0, z * u)), Z) for z in (1.30, 1.32, 1.34, 1.36, 1.38, 1.42, 1.44, 1.46, 1.48)]
        if zona == 'piede':
            return [(Vector((0, -y * u, 0)), Y) for y in (0.095, 0.11, 0.125, 0.14)]
        return []


# ---------------------------------------------------------------- riconoscere i pezzi
TESTA = {'cranio', 'orecchio', 'occhio', 'pupilla', 'ciglio', 'palpebra', 'sopracciglio', 'naso', 'barba', 'baffi',
         'bocca', 'capelli', 'ciuffo', 'onda_davanti', 'riccio', 'nuvola', 'chignon', 'frangia', 'lente', 'stanghetta',
         'ponte', 'berretto', 'pompon', 'coppola', 'visiera', 'bottone_coppola', 'cappellino', 'cupola', 'soggolo',
         'bottoncino', 'sbuffo', 'occhialoni', 'elastico_occhialoni', 'orecchino'}
BRACCIO = {'spalla', 'manica', 'orlo_manica', 'polsino', 'braccio', 'mano', 'pollice', 'spalla_giacca',
           'manica_giacca', 'polsino_giacca'}
GAMBA = {'gamba', 'gamba_nuda', 'orlo'}
PIEDE = {'scarpa', 'suola', 'collare_scarpone'}
CAPPOTTO = {'camice', 'giacca', 'cardigan', 'cappotto', 'grembiule'}
# accessori rigidi: tutti i vertici con il peso del punto dove sono attaccati (il loro baricentro)
RIGIDI = {'radio', 'antenna', 'manopola', 'display', 'anello_chiavi', 'moschettone', 'chiave', 'testa_chiave', 'fibbia',
          'borsa', 'bordo_borsa', 'patta_borsa', 'chiusura_borsa', 'manico_martello', 'testa_martello', 'cacciavite',
          'punta_cacciavite', 'chiave_inglese', 'testa_chiave_inglese', 'badge', 'badge_fascia', 'badge_foto',
          'campana', 'auricolare', 'olivetta', 'taschino', 'penna', 'pochette', 'fazzoletto', 'sacco', 'bottone',
          'bottone_spallina', 'puntale', 'tasca_bassa', 'cinturino', 'quadrante', 'nodo'}


def zona_di(base, c, m):
    """La zona di un pezzo (nome senza il numero, baricentro c) e se è rigido."""
    u = m.u
    if base in TESTA or (c.z > 1.40 * u and abs(c.x) < 0.25 * u and base not in ('stetoscopio', 'tracolla')):
        return 'testa', True
    if base == 'collo':
        return 'collo', False
    if base in RIGIDI:
        if base in ('cinturino', 'quadrante'):
            return 'braccio', True
        if base == 'tasca_bassa':
            return 'cappotto', True
        return 'tronco', True
    if base in BRACCIO or (base in ('risvolto', 'banda', 'riga') and abs(c.x) > 0.25 * u):
        return 'braccio', False
    if base in PIEDE or (base == 'laccio' and c.z < 0.3 * u):
        return 'piede', False
    if base in GAMBA or (base in ('elastico', 'banda', 'riga') and c.z < 0.9 * u and abs(c.x) < 0.25 * u):
        return 'gamba', False
    if base in CAPPOTTO:
        return 'cappotto', False
    # quello che resta sta sul tronco (maglia, bacino, cintura, colletti, tasche, cravatta, tracolle...)
    if c.z < 0.15 * u:
        return 'piede', False
    if c.z < 0.62 * u:
        return 'gamba', False
    if abs(c.x) > 0.3 * u:
        return 'braccio', False
    return 'tronco', False


def _campo(m, zona):
    return {'testa': lambda p: {'Head': 1.0}, 'collo': m.collo, 'tronco': m.tronco, 'cappotto': m.cappotto,
            'braccio': m.braccio, 'gamba': m.gamba, 'piede': m.piede}[zona]


def _normalizza(w, quanti=4):
    w = sorted(((b, v) for b, v in w.items() if v > 1e-4), key=lambda bv: -bv[1])[:quanti]
    s = sum(v for _, v in w)
    return {b: v / s for b, v in w}


# ---------------------------------------------------------------- costruzione
def _prepara_pezzi(m, parti, pesi):
    """Applica i modificatori di ogni pezzo, lo porta in coordinate di mondo, gli aggiunge gli anelli vicino alle
    giunture e ne calcola i pesi (aggiunti a `pesi` nell'ordine in cui unisci() mette i vertici)."""
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    nuovi = []
    for p in parti:
        ev = p.evaluated_get(dg)
        me = ev.to_mesh()
        mats = [(x.original if x else p.data.materials[0]) for x in me.materials] or [p.data.materials[0]]
        bm = bmesh.new()
        bm.from_mesh(me)
        ev.to_mesh_clear()
        mw = p.matrix_world.copy()
        bm.transform(mw)
        if mw.determinant() < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
        nuovi.append((p, bm, mats))
    for p, bm, mats in nuovi:
        base = p.name.rsplit('_', 1)[0]
        c = sum((v.co for v in bm.verts), Vector()) / max(1, len(bm.verts))
        zona, rigido = zona_di(base, c, m)
        lato = 1 if c.x > 0 else -1
        for co, no in m.tagli(zona, lato) if not rigido else ():
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-6, plane_co=co, plane_no=no)
        campo = _campo(m, zona)
        if rigido:
            w = _normalizza(campo(c), 2)
            if zona != 'testa' and max(w.values()) > 0.6:   # se un osso prevale, tutto a lui
                w = {max(w, key=w.get): 1.0}
            pesi.extend([w] * len(bm.verts))
        else:
            pesi.extend(_normalizza(campo(v.co)) for v in bm.verts)
        me2 = bpy.data.meshes.new(p.name + '_pesato')
        bm.to_mesh(me2)
        bm.free()
        for x in mats:
            me2.materials.append(x)
        vecchia = p.data
        p.modifiers.clear()
        p.parent = None
        p.data = me2
        p.matrix_world = Matrix.Identity(4)
        if vecchia.users == 0:
            bpy.data.meshes.remove(vecchia)
    bpy.context.view_layer.update()


def personaggio_animabile(nome, altezza=1.75, corporatura='media', pelle='pelle_2', **dati):
    """Costruisce il personaggio (stessi argomenti di personaggi.personaggio) con lo scheletro e i pesi.
    Restituisce (armatura, mesh, misure). L'armatura si chiama 'Armatura' (la scena dev'essere vuota)."""
    k = P.Corpo(altezza, corporatura, pelle)       # le stesse misure che userà personaggi.personaggio
    m = Misure(k)
    pesi = []
    unisci = C.unisci

    def unisci_pesando(nome_, parti, *a, **kw):
        _prepara_pezzi(m, parti, pesi)
        return unisci(nome_, parti, *a, **kw)

    C.unisci = unisci_pesando
    try:
        ob = P.personaggio(nome, altezza=altezza, corporatura=corporatura, pelle=pelle, **dati)
    finally:
        C.unisci = unisci
    if len(ob.data.vertices) != len(pesi):
        raise RuntimeError(f'{nome}: {len(ob.data.vertices)} vertici ma {len(pesi)} pesi')
    # armatura
    arm = bpy.data.armatures.new('Armatura')
    ao = bpy.data.objects.new('Armatura', arm)
    bpy.context.scene.collection.objects.link(ao)
    bpy.context.view_layer.update()
    for o in bpy.context.scene.objects:
        o.select_set(False)
    bpy.context.view_layer.objects.active = ao
    bpy.ops.object.mode_set(mode='EDIT')
    eb = {}
    for n, padre in OSSA:
        b = arm.edit_bones.new(n)
        b.head = m.giunture[n]
        b.tail = m.giunture[n] + Vector((0, 0, 0.06 * m.u))
        b.roll = 0.0
        b.use_deform = True
        if padre:
            b.parent = eb[padre]
        eb[n] = b
    bpy.ops.object.mode_set(mode='OBJECT')
    # pesi: un gruppo per osso, i vertici raggruppati per valore (molto più svelto che uno per uno)
    gruppi = {n: ob.vertex_groups.new(name=n) for n in NOMI_OSSA}
    per_osso = {n: {} for n in NOMI_OSSA}
    for i, w in enumerate(pesi):
        for b, v in w.items():
            per_osso[b].setdefault(round(v * 255), []).append(i)
    for b, valori in per_osso.items():
        for q, idx in valori.items():
            if q > 0:
                gruppi[b].add(idx, q / 255, 'REPLACE')
    ob.parent = ao
    mod = ob.modifiers.new('Armatura', 'ARMATURE')
    mod.object = ao
    return ao, ob, m


def esporta_glb(percorso, armatura, mesh):
    """GLB con la mesh pesata e lo scheletro in posa di riposo, senza animazioni."""
    bpy.context.view_layer.update()
    for o in bpy.context.scene.objects:
        o.select_set(o in (armatura, mesh))
    bpy.context.view_layer.objects.active = armatura
    bpy.ops.export_scene.gltf(filepath=percorso, export_format='GLB', use_selection=True, export_yup=True,
                              export_apply=False, export_animations=False, export_skins=True,
                              export_all_influences=False, export_morph=False, export_texcoords=False)
