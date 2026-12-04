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
# solo la posizione delle giunture. Le animazioni (animazioni.py) sono rotazioni locali, più la posizione del bacino
# moltiplicata per la scala del personaggio (Skeleton3D.motion_scale): valgono per tutti.
#
# Figurine-giocattolo (personaggi.py): testa grande e uguale per tutti, braccia lunghe 0,52 m per tutti, gambe corte
# che cambiano poco (inguine fra 0,34 e 0,40 m). La scala di un personaggio è quella delle sue gambe: scala =
# anca / anca del riferimento (corporatura media, 1,60 m). Bacino, ginocchio, caviglia e punta del piede stanno a
# scala volte le quote del riferimento (l'anca è quella vera, ginocchio e caviglia si scostano di pochi millimetri
# da quelli del corpo), così in ogni posa i piedi arrivano a terra come quelli del riferimento. Spalle, gomiti e
# polsi sono quelli veri del corpo; la colonna segue il fagiolo.
#
# Pesi: il corpo è fatto di pezzi fusi (gusci degli abiti, maniche, gambe, accessori). Prima di fonderli ogni pezzo
# viene riconosciuto dal nome e dalla posizione, tagliato con qualche anello in più vicino alle giunture (gomiti,
# ginocchia, vita, collo, punta del piede) e pesato con regole per zona:
#   - testa, capelli, cappelli, occhiali, orecchini: tutto sulla testa, rigidi;
#   - tronco e abiti sopra: lungo la colonna per quota, verso le clavicole in cima ai fianchi, verso le cosce sotto
#     il cavallo; la cima del fagiolo, dentro la testa, segue il collo; camici, giacche e grembiuli sotto il cavallo
#     seguono in parte le cosce;
#   - colletti, cappucci e girocolli: col petto, la parte alta un po' col collo;
#   - maniche e braccia: per distanza dalla spalla, con le sfumature al gomito e al polso; la palla della spalla è
#     centrata sul perno del braccio, così quando il braccio gira resta al suo posto e copre la giuntura (le spalline
#     della divisa vanno col braccio dalla palla della spalla in fuori);
#   - gambe per quota (sfumatura al ginocchio e un poco alla caviglia), scarpe fra piede e punta;
#   - accessori rigidi (radio, chiavi, badge, borse, bottoni, orologio): tutti i vertici con lo stesso peso, quello
#     del punto del corpo dove sono appesi, così si spostano con lui senza deformarsi.
import re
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

# il corpo di riferimento delle animazioni e le quote delle sue gambe (gli altri le hanno per la loro scala)
RIFERIMENTO = dict(altezza=1.60, corporatura='media')
_RIF = P.Corpo(RIFERIMENTO['altezza'], RIFERIMENTO['corporatura'], 'pelle_2')
ANCA_RIF = _RIF.z_anca
BACINO_RIF = _RIF.z_anca + 0.05          # la giuntura del bacino, 5 cm sopra le anche
GINOCCHIO_RIF = _RIF.z_gin
CAVIGLIA_RIF = _RIF.z_cav
PIEDE_Y_RIF = 0.01                       # la caviglia sta un dito dietro l'asse della gamba
DITA_RIF = (-0.10, 0.055)                # la piega della scarpa sotto le dita: (y, z)
# e di lato: anca, ginocchio e caviglia del riferimento. Le gambe di tutti sono quelle del riferimento in scala anche
# di lato: con il bacino che gira camminando, un piede più largo o più stretto di quello delle animazioni scivolerebbe
# (le gambe vere stanno a pochi centimetri da lì; i perni delle pieghe avanti e indietro non cambiano)
X_ANCA_RIF = _RIF.x_anca
X_GINOCCHIO_RIF = _RIF.x_gamba(GINOCCHIO_RIF)
X_CAVIGLIA_RIF = _RIF.x_cav


def _liscio(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


class Misure:
    """Le giunture e le zone del corpo di un personaggio, ricavate dalle stesse misure di personaggi.Corpo."""

    def __init__(self, k):
        self.k = k
        self.scala = s = k.z_anca / ANCA_RIF
        self.sp = k.cp['s']
        self.z_spalla = k.z_br
        self.x_spalla = k.x_sp - 0.012       # centro della palla della spalla: il perno del braccio
        self.x_gomito = k.x_go
        self.x_polso = k.x_po
        self.z_ing = k.z_ing
        self.z_anca = k.z_anca
        self.z_ginocchio = s * GINOCCHIO_RIF
        self.z_caviglia = s * CAVIGLIA_RIF
        self.z_mento = k.z_mento
        self.z_bacino = s * BACINO_RIF
        # vertebre: frazioni del fagiolo (0 inguine, 1 attaccatura del collo dentro la testa)
        self.t_ossa = {'Spine': 0.30, 'Chest': 0.48, 'UpperChest': 0.66}
        # dove ogni vertebra pesa di più (un poco sopra la sua giuntura)
        self.t_pesi = (('Hips', 0.20), ('Spine', 0.37), ('Chest', 0.55), ('UpperChest', 0.73))
        G = {
            'Hips': (0, 0, self.z_bacino),
            'Spine': (0, 0, k.zt(self.t_ossa['Spine'])),
            'Chest': (0, 0, k.zt(self.t_ossa['Chest'])),
            'UpperChest': (0, 0, k.zt(self.t_ossa['UpperChest'])),
            'Neck': (0, 0.006, k.z_mento - 0.02),
            'Head': (0, 0.012, k.z_mento + 0.05),
        }
        for L, sg in LATI:
            G[L + 'Shoulder'] = (sg * 0.045 * self.sp, 0, k.z_br + 0.01)
            G[L + 'UpperArm'] = (sg * self.x_spalla, 0, k.z_br + 0.004)
            G[L + 'LowerArm'] = (sg * k.x_go, 0, k.z_br)
            G[L + 'Hand'] = (sg * k.x_po, 0, k.z_br)
            G[L + 'UpperLeg'] = (sg * s * X_ANCA_RIF, 0, k.z_anca)
            G[L + 'LowerLeg'] = (sg * s * X_GINOCCHIO_RIF, 0, self.z_ginocchio)
            G[L + 'Foot'] = (sg * s * X_CAVIGLIA_RIF, s * PIEDE_Y_RIF, self.z_caviglia)
            G[L + 'Toes'] = (sg * s * X_CAVIGLIA_RIF, s * DITA_RIF[0], s * DITA_RIF[1])
        self.giunture = {n: Vector(p) for n, p in G.items()}

    def zt(self, t):
        return self.k.zt(t)

    # ---- campi di pesi per zona (p in coordinate di Blender, T-pose)
    def tronco(self, p, gambe=True):
        k = self.k
        cs = [(b, k.zt(t)) for b, t in self.t_pesi]
        z = p.z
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
        # la cima del fagiolo (dentro la testa) fa da collo
        n = _liscio((z - (self.z_mento - 0.035)) / 0.07)
        if n > 0:
            w = {b: v * (1 - n) for b, v in w.items()}
            w['Neck'] = w.get('Neck', 0) + n
        # in cima ai fianchi il tronco segue un po' la clavicola
        a = (_liscio((abs(p.x) - 0.06 * self.sp) / (0.08 * self.sp)) * _liscio((z - (k.z_br - 0.10)) / 0.08) * 0.75
             * (1 - n))
        if a > 0:
            w = {b: v * (1 - a) for b, v in w.items()}
            c = ('Left' if p.x > 0 else 'Right') + 'Shoulder'
            w[c] = w.get(c, 0) + a
        # la spalla (il deltoide): la parte del tronco che sta oltre il perno del braccio, in alto, segue in parte
        # l'omero, così quando il braccio scende l'angolo della spalla si arrotonda invece di restare a sbalzo
        # (solo la fascia all'altezza del perno: quello che sta più in alto, girando col braccio, andrebbe in fuori)
        d = (_liscio((abs(p.x) - (self.x_spalla - 0.015)) / 0.035) * _liscio((z - (self.z_spalla - 0.10)) / 0.06)
             * (1 - _liscio((z - (self.z_spalla + 0.02)) / 0.05)) * 0.95)
        if d > 0:
            w = {b: v * (1 - d) for b, v in w.items()}
            c = ('Left' if p.x > 0 else 'Right') + 'UpperArm'
            w[c] = w.get(c, 0) + d
        # sotto il cavallo il bacino segue le cosce
        if gambe and z < self.z_anca + 0.02:
            g = _liscio((self.z_anca + 0.02 - z) / 0.10) * 0.85
            sl = _liscio((p.x + 0.035) / 0.07)
            w = {b: v * (1 - g) for b, v in w.items()}
            w['LeftUpperLeg'] = w.get('LeftUpperLeg', 0) + g * sl
            w['RightUpperLeg'] = w.get('RightUpperLeg', 0) + g * (1 - sl)
        return w

    def cappotto(self, p):
        """Camici, giacche lunghe, grembiuli: sopra il cavallo come il tronco, sotto in parte con le cosce."""
        z0 = self.z_ing + 0.04
        if p.z >= z0:
            return self.tronco(p, gambe=False)
        t = _liscio((z0 - p.z) / 0.16) * 0.85
        sl = _liscio((p.x + 0.05) / 0.10)
        return {'Hips': 1 - t, 'LeftUpperLeg': t * sl, 'RightUpperLeg': t * (1 - sl)}

    def collo(self, p):
        """Colletti, cappucci, girocolli: col petto, la parte alta un po' col collo (la testa ci gira dentro)."""
        a = _liscio((p.z - (self.z_mento - 0.03)) / 0.07) * 0.6
        return {'UpperChest': 1 - a, 'Neck': a}

    def spallina(self, p):
        """Spalline della divisa: dal collo stanno col petto, dalla palla della spalla in fuori col braccio."""
        w = self.tronco(p, gambe=False)
        b = _liscio((abs(p.x) - (self.x_spalla - 0.05)) / 0.06)
        if b > 0:
            w = {o: v * (1 - b) for o, v in w.items()}
            c = ('Left' if p.x > 0 else 'Right') + 'UpperArm'
            w[c] = w.get(c, 0) + b
        return w

    def braccio(self, p):
        L = 'Left' if p.x > 0 else 'Right'
        ax = abs(p.x)
        t1 = _liscio((ax - (self.x_gomito - 0.035)) / 0.07)
        t2 = _liscio((ax - (self.x_polso - 0.022)) / 0.03)
        return {L + 'UpperArm': 1 - t1, L + 'LowerArm': t1 * (1 - t2), L + 'Hand': t1 * t2}

    def gamba(self, p):
        L = 'Left' if p.x > 0 else 'Right'
        t1 = _liscio((self.z_ginocchio + 0.03 - p.z) / 0.06)
        t2 = _liscio((self.z_caviglia - 0.005 - p.z) / 0.035) * 0.5
        return {L + 'UpperLeg': 1 - t1, L + 'LowerLeg': t1 * (1 - t2), L + 'Foot': t1 * t2}

    def piede(self, p):
        L = 'Left' if p.x > 0 else 'Right'
        yd = -self.scala * DITA_RIF[0]
        t = _liscio((-p.y - (yd - 0.025)) / 0.05)
        return {L + 'Foot': 1 - t, L + 'Toes': t}

    # ---- tagli: piani lungo cui aggiungere anelli, per zona
    def tagli(self, zona, lato):
        """Pochi anelli in più dove le pieghe sono forti e i pezzi non ne hanno già (gomiti, ginocchia, cavallo,
        punta del piede): i gusci del tronco hanno già le sezioni del fagiolo, fitte quanto basta."""
        X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
        if zona == 'braccio':
            xs = [self.x_gomito + d for d in (-0.04, -0.015, 0.015, 0.04)] + [self.x_polso - 0.02]
            return [(Vector((lato * x, 0, 0)), X) for x in xs]
        if zona == 'gamba':
            zs = [self.z_ginocchio + d for d in (-0.04, -0.015, 0.015, 0.04)] + [self.z_anca - 0.03]
            return [(Vector((0, 0, z)), Z) for z in zs]
        if zona == 'tronco':
            return [(Vector((0, 0, z)), Z) for z in (self.z_ing + 0.015, self.z_ing + 0.035, self.z_anca + 0.01)]
        if zona == 'cappotto':
            zs = (self.z_ginocchio + 0.06, self.z_ing - 0.06, self.z_ing - 0.02, self.z_ing + 0.02)
            return [(Vector((0, 0, z)), Z) for z in zs]
        if zona == 'collo':
            return [(Vector((0, 0, self.z_mento + d)), Z) for d in (-0.02, 0.02)]
        if zona == 'piede':
            yd = -self.scala * DITA_RIF[0]
            return [(Vector((0, -y, 0)), Y) for y in (yd - 0.012, yd + 0.012)]
        return []


# ---------------------------------------------------------------- riconoscere i pezzi
# i nomi dei pezzi di personaggi.py (senza il numero): quelli che stanno sempre sulla testa
TESTA = {'cranio', 'orecchio', 'occhio', 'pupilla', 'ciglio', 'palpebra', 'sopracciglio', 'naso', 'barba', 'baffi',
         'bocca', 'capelli', 'frangia', 'ciocca', 'riccio', 'nuvola', 'coda', 'chignon', 'lente', 'stanghetta', 'ponte',
         'berretto', 'pompon', 'coppola', 'visiera', 'bottone_coppola', 'cappellino', 'cupola', 'soggolo', 'bottoncino',
         'sbuffo', 'occhialoni', 'elastico_occhialoni', 'orecchino'}
BRACCIO = {'spalla', 'manica', 'orlo_manica', 'polsino', 'braccio', 'mano', 'pollice', 'spalla_giacca',
           'manica_giacca', 'polsino_giacca'}
GAMBA = {'gamba', 'gamba_nuda', 'orlo'}
PIEDE = {'scarpa', 'suola', 'collare_scarpone'}
CAPPOTTO = {'camice', 'giacca', 'cardigan', 'cappotto', 'grembiule'}
COLLO = {'girocollo', 'colletto', 'collo_alto', 'rotolo', 'collo_giacca'}
SPALLINE = {'spallina', 'bottone_spallina'}
# accessori rigidi: tutti i vertici con il peso del punto dove sono attaccati (il loro baricentro)
RIGIDI = {'radio', 'antenna', 'punta_antenna', 'manopola', 'display', 'anello_chiavi', 'moschettone', 'chiave',
          'testa_chiave', 'fibbia', 'borsa', 'bordo_borsa', 'patta_borsa', 'chiusura_borsa', 'manico_martello',
          'testa_martello', 'cacciavite', 'punta_cacciavite', 'chiave_inglese', 'testa_chiave_inglese', 'badge',
          'badge_fascia', 'badge_foto', 'campana', 'auricolare', 'olivetta', 'taschino', 'penna', 'pochette',
          'fazzoletto', 'sacco', 'bottone', 'puntale', 'tasca_bassa', 'cinturino', 'quadrante', 'nodo', 'cursore'}
# nomi usati in più posti: si distinguono dalla posizione (elastico dei capelli o della tuta, risvolto del berretto o
# della manica, bottone del berretto o della maglia, fascia del cappello o della felpa, banda e riga della manica o
# dei pantaloni, laccio delle scarpe o del grembiule)


def zona_di(base, c, m):
    """La zona di un pezzo (nome senza il numero, baricentro c) e se è rigido."""
    sopra_mento = c.z > m.z_mento + 0.03 and abs(c.x) < 0.32
    if base in TESTA or (sopra_mento and base not in ('stetoscopio', 'tracolla', 'spallaccio', 'cordino_badge')):
        return 'testa', True
    if base in SPALLINE:
        return 'spallina', base == 'bottone_spallina'
    if base in COLLO:
        return 'collo', False
    if base in RIGIDI:
        if base in ('cinturino', 'quadrante'):
            return 'braccio', True
        if base == 'tasca_bassa':
            return 'cappotto', True
        return 'tronco', True
    lontano = abs(c.x) > m.x_spalla + 0.06 and c.z > m.z_ing + 0.1      # oltre la spalla, non sulle gambe
    if base in BRACCIO or (base in ('risvolto', 'banda', 'riga') and lontano):
        return 'braccio', False
    if base in PIEDE or (base == 'laccio' and c.z < 0.3):
        return 'piede', False
    if base in GAMBA or (base in ('elastico', 'banda', 'riga') and c.z < m.z_ing):
        return 'gamba', False
    if base in CAPPOTTO:
        return 'cappotto', False
    # quello che resta sta sul tronco (maglia, bacino, cintura, tasche, cravatta, tracolle, pettorine...)
    if c.z < 0.10:
        return 'piede', False
    if c.z < m.z_ing - 0.06:
        return 'gamba', False
    if lontano:
        return 'braccio', False
    return 'tronco', False


def _campo(m, zona):
    return {'testa': lambda p: {'Head': 1.0}, 'collo': m.collo, 'tronco': m.tronco, 'cappotto': m.cappotto,
            'spallina': m.spallina, 'braccio': m.braccio, 'gamba': m.gamba, 'piede': m.piede}[zona]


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
        base = re.sub(r'(_\d+)+$', '', p.name.split('.')[0])     # 'barba_13_14' → 'barba'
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


def personaggio_animabile(nome, altezza=1.65, corporatura='media', pelle='pelle_2', **dati):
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
        b.tail = m.giunture[n] + Vector((0, 0, 0.05))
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
