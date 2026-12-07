# Prova di stile: la stessa scena (la cella doppia dell'Ala A con i quattro detenuti e l'agente sulla porta) resa in
# tre stili grafici, per scegliere quello del gioco guardandoli uno accanto all'altro. Non è un asset: il nome non
# comincia con lettera+numero, così genera.py non lo prende.
#
#   1  "Com'è adesso": lo stile delle anteprime di genera.py (C.prepara_render, C.stile_cartoon, contorno Freestyle),
#      con i muri del plastico.
#   2  "Fumetto all'italiana": vignetta da fumetto umoristico anni '70 stampato su carta. Tre render Cycles composti
#      in numpy: (a) colori piatti (materiali a sola emissione), (b) la luce (materiali bianchi, sole, poi a parte la
#      luce d'ambiente, max_bounces = 0), (c) le sole linee Freestyle a spessore variabile su fondo trasparente.
#      Poi: soglie sulla luce per il tratteggio (righe nello spazio dello schermo, incrociate nelle ombre fonde),
#      colori un po' sbiaditi e caldi, linee d'inchiostro sopra, grana della carta. Solo qui le forme sono un po'
#      storte: muri fuori piombo, mobili inclinati e rastremati, sbarre non parallele (i personaggi no). Sopra, a
#      mano libera, la cornice della vignetta e la didascalia gialla "ORE 21: LA CONTA." (disegnate in numpy).
#   3  "Diorama giocattolo": la cella come un plastico fatto a mano su una base di legno, su un tavolo: personaggi di
#      vinile lucido, mobili verniciati, muri di forex con l'anima bianca nel taglio. Luce d'area calda più un
#      riempimento freddo, rimbalzi accesi, profondità di campo da foto macro (effetto miniatura), niente contorni.
#      Il render (lineare, EXR) si "sviluppa" in numpy: luci alte compresse senza sbiadire i colori, vignettatura.
#   I dettagli ingranditi sono lo stesso render con la stessa camera, a risoluzione doppia, solo nel riquadro delle
#   teste dei detenuti (bordo di Cycles): linee, tratteggio e sfocatura scalano con l'ingrandimento.
#
# La scena è uguale nelle tre versioni (stessi oggetti, stesse pose, stessa camera): gli arredi vengono dai loro
# moduli (B1, B2, B3, B4, B15, A3, A9), i personaggi da personaggi.py con i dati di M1 e M2. I personaggi sono mesh in
# T-pose: qui le braccia si abbassano ruotando i vertici attorno alla spalla, con una sfumatura vicino all'attacco.
#
# Come si lancia (serve il modulo bpy, come per genera.py):
#   python asset/blender/prova_stile.py            le tre versioni, i dettagli e il confronto
#   python asset/blender/prova_stile.py 2          solo la versione 2 (con il suo dettaglio); anche "1 3", ecc.
#   python asset/blender/prova_stile.py confronto  solo la tavola di confronto, dalle immagini che ci sono
#   python asset/blender/prova_stile.py 3 --veloce prova piccola (un terzo della risoluzione, pochi campioni)
#   python asset/blender/prova_stile.py glb        la scena per Godot (vedi sotto), niente render
# Le immagini vanno in asset/prove-stile/: 1-attuale.png, 2-fumetto.png, 3-diorama.png (1600 × 1000),
# 2-fumetto-dettaglio.png, 3-diorama-dettaglio.png e confronto.png.
#
# Modalità glb: la stessa scena (la geometria della versione 1: niente storture, niente base, braccia abbassate) con
# la camera, esportata in prove/cella_prova.glb nella radice del repository. La scena di prova di Godot
# (prove/prova_cella.tscn) la carica e rifà la stessa inquadratura, per il confronto diretto con 2-fumetto.png. Il
# glTF non conosce lo spostamento dell'obiettivo (shift) delle camere di Blender: lente, sensore e spostamento vanno
# nelle proprietà della camera ("extras" del glTF), con la risoluzione e la direzione del sole.
import sys, os, math, time, colorsys

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from freestyle.types import StrokeShader
import comune as C
import personaggi as P
import m1_detenuti as M1
import m2_agente as M2
import b1_letto_a_castello as B1
import b2_armadietto_cella as B2
import b3_tavolo_cella as B3
import b4_bagno_cella as B4
import b15_oggetti_cella as B15
import a3_porta_cella as A3
import a9_finestre as A9
import a1_muri as A1

USCITA = os.path.join(C.RADICE, 'prove-stile')
LARGO, ALTO = 1600, 1000

# ---------------------------------------------------------------- misure della cella (metri)
# Cella doppia di gen3.js: 3,50 × 3,80 m da asse ad asse, h 3,20. Qui l'interno netto va da x = 0 a LX e da y = 0
# a LY; la finestra (muro esterno da 40 cm) è nel muro di fondo (+Y), la porta nel muro del corridoio (-Y).
# Lo spaccato toglie i muri davanti (-Y) e a destra (+X) sopra la quota TAGLIO.
LX, LY, HC = 3.3, 3.5, 3.2
S_FONDO, S_INT = 0.40, 0.20             # muro esterno (fondo) e muri interni
TAGLIO = 0.9                            # quota del taglio dei muri davanti e a destra
X_PORTA = 0.75                          # centro del vano della porta (pianta: da x+0,4 a x+1,3)
X_FIN = 1.9                             # centro della finestra (pianta: da x+1,5 a x+2,5)
Y_CORR = -1.3                           # fin dove arriva il pavimento del corridoio davanti alla porta
CAMERA = dict(azimut=18, quota=32, lente=45, margine=0.97)
SOLE = (-0.42, 0.55, -0.72)             # direzione in cui viaggia la luce: da davanti a destra, in alto

# colori della prova (solo per questa scena)
C.colori({
    'ps_anima':       ('#EEE7D6', 0.90, 0),     # anima dei muri: intonaco qui, forex bianco nel diorama
    'ps_matita':      ('#4B4A48', 0.80, 0),
    'ps_scotch':      ('#EFE6C4', 0.40, 0, 0.55),
    'ps_foto_cielo':  ('#8EC5E8', 0.40, 0),
    'ps_foto_mare':   ('#2F7FB8', 0.40, 0),
    'ps_foto_sabbia': ('#E9D29A', 0.40, 0),
    'ps_foto_sfondo': ('#D9A55B', 0.40, 0),
    'ps_foto_fiori':  ('#E2577A', 0.40, 0),
})


# ---------------------------------------------------------------- attrezzi
def _isole(me):
    """Etichetta delle parti staccate di una mesh (le parti fuse con C.unisci non sono saldate fra loro)."""
    n = len(me.vertices)
    ed = np.empty(len(me.edges) * 2, np.int64)
    me.edges.foreach_get('vertices', ed)
    ed = ed.reshape(-1, 2)
    padre = np.arange(n)

    def radice(a):
        while padre[a] != a:
            padre[a] = padre[padre[a]]
            a = padre[a]
        return a
    for a, b in ed:
        ra, rb = radice(a), radice(b)
        if ra != rb:
            padre[ra] = rb
    return np.array([radice(i) for i in range(n)])


def _vertici(me):
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get('co', co)
    return co.reshape(-1, 3)


def _metti_vertici(me, co):
    me.vertices.foreach_set('co', co.ravel())
    me.update()


def _deforma(oggetti, f):
    """Applica alla mesh degli oggetti (e dei loro figli) un campo di deformazione f(punti nel mondo) → punti."""
    bpy.context.view_layer.update()
    visti = set()
    for o in oggetti:
        for q in [o] + list(o.children_recursive):
            if q.type != 'MESH' or q.name in visti:
                continue
            visti.add(q.name)
            M = np.array(q.matrix_world)
            Mi = np.array(q.matrix_world.inverted())
            co = _vertici(q.data)
            w = co @ M[:3, :3].T + M[:3, 3]
            w = f(w)
            _metti_vertici(q.data, w @ Mi[:3, :3].T + Mi[:3, 3])


def _tratti(nome, tratti, r, mat, schiaccia=0.35):
    """Segni di penna o di matita nel piano XZ (si guardano da -Y): tratti = [[(x, z), ...], ...]."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 1
    cu.use_fill_caps = True
    for t in tratti:
        sp = cu.splines.new('POLY')
        sp.points.add(len(t) - 1)
        for p, (x, z) in zip(sp.points, t):
            p.co = (x, 0, z, 1)
    tmp = bpy.data.objects.new(nome + '_c', cu)
    C._coll.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)
    bpy.data.curves.remove(cu)
    me.transform(Matrix.Diagonal((1, schiaccia, 1, 1)))
    me.materials.clear()
    me.materials.append(C.materiale(mat))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    return ob


# lettere scritte a mano (stampatello col pennarello), alte 1, nel piano XZ
GLIFI = {
    'C': [[(0.74, 0.84), (0.56, 0.99), (0.28, 0.98), (0.07, 0.72), (0.04, 0.38), (0.2, 0.08), (0.5, -0.01), (0.76, 0.14)]],
    'O': [[(0.42, 1.0), (0.13, 0.86), (0.01, 0.5), (0.12, 0.13), (0.42, 0.0), (0.7, 0.14), (0.8, 0.52), (0.69, 0.87), (0.4, 1.0), (0.28, 0.93)]],
    'N': [[(0.04, -0.01), (0.06, 1.0), (0.66, 0.02), (0.7, 1.02)]],
    'T': [[(-0.02, 0.98), (0.8, 1.02)], [(0.4, 1.0), (0.42, -0.01)]],
    'A': [[(0.0, 0.0), (0.37, 1.02), (0.76, -0.01)], [(0.16, 0.42), (0.62, 0.44)]],
    'R': [[(0.05, -0.01), (0.05, 1.0), (0.5, 1.0), (0.68, 0.86), (0.67, 0.64), (0.48, 0.52), (0.06, 0.5)], [(0.34, 0.52), (0.72, -0.01)]],
    'E': [[(0.7, 1.0), (0.05, 0.99), (0.04, 0.0), (0.72, 0.02)], [(0.05, 0.53), (0.54, 0.51)]],
    '2': [[(0.04, 0.76), (0.2, 0.96), (0.45, 1.01), (0.64, 0.86), (0.64, 0.62), (0.0, 0.0), (0.74, 0.03)]],
    '1': [[(0.1, 0.74), (0.38, 1.0), (0.4, -0.01)]],
    'L': [[(0.06, 1.01), (0.05, 0.0), (0.66, 0.02)]],
    ':': [[(0.22, 0.66), (0.24, 0.62)], [(0.22, 0.12), (0.24, 0.08)]],
    '.': [[(0.2, 0.06), (0.22, 0.02)]],
}


def _scritta(righe, alto, x0, z0, passo, seme=3):
    """Tratti di una scritta a mano: righe = ['CONTA', 'ORE 21'], dall'alto; (x0, z0) l'angolo in alto a sinistra."""
    rng = np.random.default_rng(seme)
    out = []
    for i, riga in enumerate(righe):
        x = x0
        zb = z0 - (i + 1) * alto * 1.45
        for ch in riga:
            if ch == ' ':
                x += alto * 0.55
                continue
            a = math.radians(rng.uniform(-6, 6))
            dz = rng.uniform(-0.06, 0.06) * alto
            for t in GLIFI[ch]:
                pts = []
                for px, pz in t:
                    px, pz = px + rng.normal(0, 0.025), pz + rng.normal(0, 0.025)
                    qx = px * math.cos(a) - pz * math.sin(a)
                    qz = px * math.sin(a) + pz * math.cos(a)
                    pts.append((x + qx * alto, zb + dz + qz * alto))
                out.append(pts)
            x += alto * passo
    return out


FOGLIO = (0.28, 0.34)


def _scritta_conta():
    """La scritta a pennarello del foglio della conta (oggetto a parte: i segni non hanno contorno). Lettere da 5 cm
    con il passo stretto: "ORE 21" finisce 2,5 cm prima del bordo (con 5,6 cm l'1 finale usciva dal foglio)."""
    w, h = FOGLIO
    tr = _scritta(['CONTA', 'ORE 21'], 0.05, -w / 2 + 0.035, h / 2 - 0.03, 0.86)
    tr.append([(-w / 2 + 0.03, -0.112), (0.0, -0.118), (w / 2 - 0.035, -0.108)])       # sottolineato
    ob = _tratti('scritta_conta', tr, 0.0042, 'inchiostro')
    ob.location.y = -0.0055
    return ob


def _foglio_conta():
    """Il foglio scritto a mano con il pennarello, attaccato al muro con due pezzi di scotch (sporge verso -Y)."""
    p = []
    w, h = FOGLIO
    p.append(C.box_da('foglio', (-w / 2, -0.004, -h / 2), (w / 2, 0, h / 2), 'carta', smussa=0.0015, seg=1))
    for s in (-1, 1):
        p.append(C.box('scotch', (0.07, 0.002, 0.024), (s * (w / 2 - 0.02), -0.006, h / 2 - 0.005), 'ps_scotch', smussa=0,
                       rot=(0, math.radians(s * 32), 0)))
    return p


def _foto(tipo):
    """Fotografia col bordo bianco (più grande del vero, come tutti i particolari), attaccata con lo scotch."""
    p = []
    w, h = 0.17, 0.23
    p.append(C.box_da('cartoncino', (-w / 2, -0.003, -h / 2), (w / 2, 0, h / 2), 'plastica_bianca', smussa=0.001, seg=1))
    m = 0.012
    x0, x1, z0, z1 = -w / 2 + m, w / 2 - m, -h / 2 + m, h / 2 - m
    y = -0.0035
    if tipo == 'ritratto':
        p.append(B15._lastra('sfondo', [(x0, z0), (x1, z0), (x1, z1), (x0, z1)], y, 'ps_foto_sfondo'))
        k = 1.3
        p.append(B15._lastra('spalle', [(x0 + 0.012, z0), (x1 - 0.012, z0), (x1 - 0.025, z0 + 0.04), (0.0, z0 + 0.065), (x0 + 0.025, z0 + 0.04)], y - 0.001, 'ps_foto_fiori'))
        p.append(B15._lastra('testa', B15._disco(0.0, z0 + 0.085 * k, 0.032 * k, 14), y - 0.001, 'pelle_1'))
        p.append(B15._lastra('capelli', [(x * k, z0 + z * k) for x, z in ((-0.034, 0.09), (-0.03, 0.115), (0.0, 0.124), (0.03, 0.115), (0.036, 0.09),
                                                                         (0.04, 0.05), (0.024, 0.075), (0.0, 0.104), (-0.024, 0.075), (-0.04, 0.05))],
                             y - 0.002, 'capelli_castani'))
    else:
        p.append(B15._lastra('cielo', [(x0, z0), (x1, z0), (x1, z1), (x0, z1)], y, 'ps_foto_cielo'))
        p.append(B15._lastra('mare', [(x0, z0), (x1, z0), (x1, z0 + 0.095), (x0, z0 + 0.095)], y - 0.001, 'ps_foto_mare'))
        p.append(B15._lastra('sabbia', [(x0, z0), (x1, z0), (x1, z0 + 0.03), (0.0, z0 + 0.05), (x0, z0 + 0.04)], y - 0.002, 'ps_foto_sabbia'))
        p.append(B15._lastra('sole', B15._disco(0.025, z1 - 0.045, 0.024, 12), y - 0.001, 'b15_sole'))
    p.append(C.box('scotch', (0.075, 0.002, 0.026), (0.0, -0.005, h / 2 - 0.004), 'ps_scotch', smussa=0, rot=(0, math.radians(-6), 0)))
    return p


def _tacche(gruppi=7, sparse=3):
    """Le tacche dei giorni graffiate a matita sul muro: gruppi da cinque (quattro dritte e una di traverso)."""
    rng = np.random.default_rng(11)
    tr = []
    hh, dx, gx = 0.07, 0.014, 0.085
    for g in range(gruppi + 1):
        r, c = divmod(g, 4)
        xb, zb = c * gx, -r * 0.11
        n = 4 if g < gruppi else sparse
        for k in range(n):
            x = xb + k * dx + rng.normal(0, 0.0015)
            tr.append([(x, zb + rng.normal(0, 0.003)), (x + rng.normal(0, 0.003), zb + hh + rng.normal(0, 0.004))])
        if g < gruppi:
            tr.append([(xb - 0.008, zb + 0.012), (xb + 3 * dx + 0.01, zb + hh - 0.01)])
    return tr


# ---------------------------------------------------------------- braccia abbassate
def abbassa_braccia(ob, nome, corpo, angolo=70, gomito=14):
    """Abbassa le braccia di un personaggio in T-pose: le parti staccate (isole) del braccio ruotano attorno alla
    spalla di circa `angolo` gradi verso il basso, con una sfumatura vicino all'attacco; l'avambraccio si piega un
    poco in avanti al gomito. Se il fagiolo del corpo è largo, il braccio si allarga un poco (angolo un po' minore e
    spalla spostata in fuori di qualche cm) finché non tocca più la pancia."""
    M = P.MISURE[nome]
    k = P.Corpo(corpo['altezza'], corpo.get('corporatura', 'media'), corpo.get('pelle', 'pelle_2'))
    xs, zb, xg, xd = M['spalla'], M['braccia'], M['gomito'], M['dita']
    me = ob.data
    co = _vertici(me)
    lab = _isole(me)
    braccio = np.zeros(len(co), bool)
    for r in np.unique(lab):
        sel = lab == r
        c = co[sel]
        if abs(c[:, 0].mean()) > xs - 0.03 and c[:, 2].min() > zb - 0.16 and c[:, 2].max() < zb + 0.16:
            braccio |= sel

    def sfuma(x, a, b):
        t = np.clip((x - a) / (b - a), 0, 1)
        return t * t * (3 - 2 * t)

    def fianco(z):
        return k.sez(z)[0] + 0.022       # metà larghezza del corpo vestito

    def libero(phi, dx):
        """L'avambraccio e la mano (asse più raggio) stanno fuori dal corpo? Il braccio vicino alla spalla si
        appoggia al fianco: lì un po' di compenetrazione è quella di una spalla vera."""
        L = xd - xs
        for d in np.linspace(0.5 * L, L - 0.03, 8):
            x = xs + d
            r = (k.r_braccio(x) + 0.016) if x < M['polso'] else 0.05
            px = xs + dx + d * math.cos(phi)
            pz = zb - d * math.sin(phi)
            if px - r < fianco(pz) - 0.015:
                return False
        return True
    scelta = None
    for a in list(range(angolo, 57, -2)):
        for dx in (0.0, 0.01, 0.02, 0.03, 0.04, 0.05, 0.06):
            if libero(math.radians(a), dx):
                scelta = (a, dx)
                break
        if scelta:
            break
    if scelta is None:
        scelta = (58, 0.05)
    a, dx = scelta
    phi = math.radians(a)
    out = co.copy()
    for s in (-1, 1):
        sel = braccio & (co[:, 0] * s > 0)
        p = co[sel].copy()
        x = p[:, 0] * s                  # tutto riportato sul lato +X
        # 1) gomito: l'avambraccio va un poco in avanti (verso -Y), ruotando attorno a Z nel gomito
        wg = sfuma(x, xg - 0.03, xg + 0.03)
        bg = -math.radians(gomito) * wg
        rx, ry = x - xg, p[:, 1]
        x = xg + rx * np.cos(bg) - ry * np.sin(bg)
        y = rx * np.sin(bg) + ry * np.cos(bg)
        z = p[:, 2]
        # 2) spalla: rotazione attorno all'asse Y nel perno (xs, zb), sfumata vicino all'attacco
        w = sfuma(x, xs - 0.05, xs + 0.05)
        th = phi * w
        rx, rz = x - xs, z - zb
        x2 = xs + rx * np.cos(th) + rz * np.sin(th) + dx * w
        z2 = zb - rx * np.sin(th) + rz * np.cos(th)
        out[sel] = np.stack([x2 * s, y, z2], 1)
    _metti_vertici(me, out)
    return a, dx


def personaggi():
    """I quattro detenuti in abiti propri e l'agente, con le braccia abbassate (tutti nell'origine)."""
    C.collezione('Personaggi')
    out = {}
    for col, g in M1.GIOCATORI.items():
        abiti, acc = M1._abiti(g, 'Propri')
        nome = f'M1_{col}_Propri'
        ob = P.personaggio(nome, abiti=abiti, accessori=acc, **g['corpo'])
        a, dx = abbassa_braccia(ob, nome, g['corpo'])
        print(f'   braccia di {col}: giù di {a}°, spalla in fuori di {dx * 100:.0f} cm', flush=True)
        out[col] = ob
    dati = dict(M2.AGENTI['M2_Agente'])
    abiti, acc = P.abiti_agente()
    ob = P.personaggio('M2_Agente', abiti=abiti, accessori=acc, **dati)
    a, dx = abbassa_braccia(ob, 'M2_Agente', dati)
    print(f'   braccia dell\'agente: giù di {a}°, spalla in fuori di {dx * 100:.0f} cm', flush=True)
    out['Agente'] = ob
    return out


def _guarda(ob, x, y, verso):
    """Mette il personaggio in (x, y) rivolto verso il punto o la direzione `verso` (x, y)."""
    ob.location = (x, y, 0)
    dx, dy = verso[0] - x, verso[1] - y
    ob.rotation_euler.z = math.atan2(dx, -dy)


# ---------------------------------------------------------------- la cella
def _muro(nome, p0, p1, facce, buchi=()):
    """Muro del plastico: anima (ps_anima) più la pittura sulle facce. facce = {'-y': [(mat, z0, z1)], ...};
    la pittura è una pelle da 5 mm che sporge dalla faccia. buchi = [(dim, centro)] passanti."""
    out = []
    an = C.box_da(nome, p0, p1, 'ps_anima', smussa=0)
    for i, (dim, c) in enumerate(buchi):
        C.buca(an, f'{nome}_buco{i}', dim, c)
    out.append(an)
    e = 0.005
    (x0, y0, z0), (x1, y1, z1) = p0, p1
    for faccia, strati in facce.items():
        for j, (mat, za, zc) in enumerate(strati):
            zc = min(zc, z1)
            if zc <= za:
                continue
            if faccia == '-y':
                q0, q1 = (x0, y0 - e, za), (x1, y0, zc)
            elif faccia == '+y':
                q0, q1 = (x0, y1, za), (x1, y1 + e, zc)
            elif faccia == '-x':
                q0, q1 = (x0 - e, y0, za), (x0, y1, zc)
            else:
                q0, q1 = (x1, y0, za), (x1 + e, y1, zc)
            pe = C.box_da(f'{nome}_{faccia}{j}', q0, q1, mat, smussa=0)
            for i, (dim, c) in enumerate(buchi):
                C.buca(pe, f'{nome}_{faccia}{j}_buco{i}', dim, c)
            out.append(pe)
    return out


def _cella():
    """Pavimento e muri: il fondo (con la finestra) e la sinistra interi, il davanti (con la porta) e la destra
    tagliati a TAGLIO. Restituisce i muri per nome."""
    C.collezione('Cella')
    z, t, T = 1.2, S_INT, S_FONDO
    dentro = [('zoccolo', 0, z), ('intonaco', z, HC)]
    muri = {}
    vano_f = A1.VANI['FinCella100']
    muri['fondo'] = _muro('muro_fondo', (-t, LY, 0), (LX + t, LY + T, HC), {'-y': dentro, '+y': [('cemento', 0, HC)]},
                          buchi=[((vano_f[0], 1.0, vano_f[2] - vano_f[1]), (X_FIN, LY + T / 2, (vano_f[1] + vano_f[2]) / 2))])
    muri['sinistra'] = _muro('muro_sinistra', (-t, 0, 0), (0, LY, HC), {'+x': dentro})
    vano_p = A1.VANI['Porta090']
    buco = ((vano_p[0], 1.0, 2 * vano_p[2]), (X_PORTA, -t / 2, 0))
    muri['davanti'] = _muro('muro_davanti', (-t, -t, 0), (LX + t, 0, TAGLIO), {'+y': dentro, '-y': dentro}, buchi=[buco])
    muri['destra'] = _muro('muro_destra', (LX, 0, 0), (LX + t, LY, TAGLIO), {'-x': dentro})
    pav = C.box_da('pavimento', (-t, Y_CORR, -0.08), (LX + t, LY + T, 0), 'pavimento', smussa=0.02)
    return pav, muri


def scena():
    """Costruisce tutta la scena (uguale per le tre versioni) e restituisce gli oggetti per gruppo."""
    C.nuova_scena()
    G = {}
    pav, muri = _cella()
    G['pavimento'], G['muri'] = pav, muri

    # porta della cella: il blindo verso il corridoio (-Y), il cancello verso la cella; tutte e due aperte
    a3 = A3.costruisci(contorno=False)
    porta = a3['radici'][0]
    porta.location = (X_PORTA, -S_INT / 2, 0)
    porta.rotation_euler.z = math.pi
    a3['pezzi']['blindo'].rotation_euler.z = math.radians(100)
    a3['pezzi']['cancello'].rotation_euler.z = math.radians(-92)
    G['porta'] = porta

    # finestra nel muro di fondo (sull'asse del muro), chiusa, con l'inferriata fuori
    C.collezione('A9 Finestre')
    fin, ante, inf = A9._cella()
    fin.location = (X_FIN, LY + S_FONDO / 2, 0)
    G['finestra'], G['inferriata'] = fin, inf

    # letto a castello contro il muro di sinistra, la testa verso la porta e la scaletta verso la stanza
    b1 = B1.costruisci(contorno=False)
    letto = b1['radici'][0]
    letto.location = (B1.W / 2 + 0.005, 2.27, 0)
    letto.rotation_euler.z = math.pi / 2
    G['letto'] = letto

    # i due armadietti contro il muro di sinistra, fra la porta e il letto; la mensola sul muro di fondo
    b2 = B2.costruisci(contorno=False)
    arm1, mensola = b2['radici']
    arm2, _ = B2._armadietto('_2')
    for o, y in ((arm1, 0.43), (arm2, 0.99)):
        o.location = (B2.D / 2 + 0.01, y, 0)
        o.rotation_euler.z = math.pi / 2
    mensola.location = (0.45, LY, 2.0)
    G['armadietti'] = [arm1, arm2]
    G['mensola'] = mensola

    # tavolo sotto la finestra e i due sgabelli
    b3 = B3.costruisci(contorno=False)
    tavolo, sg1 = b3['radici']
    sg2 = B3._sgabello()
    tavolo.location = (1.825, LY - B3.P / 2 - 0.005, 0)
    sg1.location = (1.825 - 0.325, tavolo.location.y - 0.57, 0)
    sg2.location = (1.825 + 0.375, tavolo.location.y - 0.57, 0)
    G['tavolo'], G['sgabelli'] = tavolo, [sg1, sg2]

    # angolo bagno a destra, verso il corridoio: WC dietro il muretto, lavabo fuori
    b4 = B4.costruisci(contorno=False)
    wc, lavabo, muretto = b4['radici']
    wc.location = (LX - B4.YW, 0.62, 0)
    wc.rotation_euler.z = -math.pi / 2
    lavabo.location = (LX - 0.19, 1.62, 0)
    lavabo.rotation_euler.z = -math.pi / 2
    muretto.location = (2.47, 0.6, 0)
    muretto.rotation_euler.z = -math.pi / 2
    G['bagno'] = [wc, lavabo, muretto]

    # oggetti di cella: fornelletto acceso, moka e bomboletta sul tavolo; la TV in alto sul muro di fondo
    b15 = B15.costruisci(contorno=False)
    forn, bomb, moka, tv, tele = b15['radici']
    zt = B3.HT
    yt = tavolo.location.y
    forn.location = (2.17, yt + 0.02, zt)
    forn.rotation_euler.z = math.radians(-25)
    moka.location = (2.38, yt + 0.1, zt)
    moka.rotation_euler.z = math.radians(205)
    bomb.location = (1.93, yt + 0.12, zt)
    tele.location = (1.45, yt - 0.06, zt)
    tele.rotation_euler.z = math.radians(24)
    tv.location = (2.95, LY, 2.2)
    C.collezione('Dettagli')
    fiamma = C._oggetto('fiamma', C._toro(0.03, 0.007, 16, 6), 'b15_fiamma', (0, 0, 0.157), (0, 0, 0), 0, 1)
    fiamma.scale = (1, 1, 1.6)
    C.figlio(fiamma, forn)
    G['tavola'] = [forn, bomb, moka, tele]
    G['tv'] = tv

    # dettagli da cella: libri e tazza sulla mensola, foto con lo scotch, tacche dei giorni, il foglio della conta
    C.collezione('Dettagli')
    xm, zm = 0.45, 2.0
    sop = [C.box('libro1', (0.035, 0.15, 0.21), (xm - 0.28, LY - 0.1, zm + 0.105), 'cartella_rossa', smussa=0.006),
           C.box('libro2', (0.03, 0.14, 0.19), (xm - 0.24, LY - 0.1, zm + 0.095), 'cartella_azzurra', smussa=0.006, rot=(0, math.radians(-12), 0)),
           C.box('libro3', (0.04, 0.15, 0.17), (xm - 0.315, LY - 0.1, zm + 0.085), 'cartella_gialla', smussa=0.006),
           C.cil('tazza', 0.04, 0.09, (xm + 0.18, LY - 0.11, zm + 0.045), 'plastica_arancio', smussa=0.006, seg=16),
           C._oggetto('manico', C._toro(0.025, 0.007, 12, 6), 'plastica_arancio', (xm + 0.225, LY - 0.11, zm + 0.05), (math.radians(90), 0, 0), 0, 1)]
    mens = C.unisci('mensola_roba', sop, (xm, LY, zm))
    foto1 = C.unisci('foto_ritratto', _foto('ritratto'), (0, 0, 0))
    foto1.location, foto1.rotation_euler = (1.06, LY - 0.006, 1.84), (0, math.radians(4), 0)
    foto2 = C.unisci('foto_mare', _foto('mare'), (0, 0, 0))
    foto2.location, foto2.rotation_euler = (1.2, LY - 0.006, 1.55), (0, math.radians(-6), 0)
    foglio = C.unisci('foglio_conta', _foglio_conta(), (0, 0, 0))
    foglio.location, foglio.rotation_euler = (2.62, LY - 0.006, 1.66), (0, math.radians(-3), 0)
    # i segni (scritta a pennarello e tacche a matita) non hanno contorno: stanno in una collezione a parte
    C.collezione('Segni')
    scritta = _scritta_conta()
    C.figlio(scritta, foglio)
    scritta.matrix_world = foglio.matrix_world @ Matrix.Translation((0, -0.0055, 0))
    tacche = _tratti('tacche', _tacche(), 0.0024, 'ps_matita', schiaccia=0.25)
    tacche.location = (2.93, LY - 0.0065, 1.45)
    G['muro_roba'] = [mens, foto1, foto2, foglio, tacche]
    G['segni'] = [scritta, tacche]

    # i personaggi: Giallo davanti alla finestra, Azzurro al fornelletto, Verde accanto al letto, Rosso al centro
    # rivolto verso l'agente; l'agente sulla soglia che guarda dentro
    pers = personaggi()
    ag = (0.6, -0.42)
    rosso = (1.74, 1.32)
    _guarda(pers['Agente'], *ag, rosso)
    _guarda(pers['Rosso'], *rosso, ag)
    _guarda(pers['Verde'], 1.1, 2.45, (1.6, -0.6))
    _guarda(pers['Giallo'], 2.02, 2.3, (1.0, -0.4))
    _guarda(pers['Azzurro'], 2.8, 2.98, (2.1, 1.9))
    G['personaggi'] = pers
    # le cose a sbarre e a tubi: nel fumetto hanno il tratto sottile
    sottili = bpy.data.collections.new('Linee sottili')
    canc = [c for c in porta.children_recursive if c.name.startswith('A3_Cancello')]
    for o in canc + [inf, letto, sg1, sg2]:
        sottili.objects.link(o)
    bpy.context.view_layer.update()
    return G


def camera():
    """La camera, uguale per le tre versioni: inquadra la scatola della cella con il corridoio e la base."""
    C.collezione('Inquadratura')
    sc = C.box_da('cornice', (-S_INT, -0.8, 0), (LX + S_INT, LY + S_FONDO, HC), 'ps_anima', smussa=0)
    C.inquadra([sc], CAMERA['azimut'], CAMERA['quota'], CAMERA['lente'], CAMERA['margine'])
    bpy.data.objects.remove(sc)
    return bpy.context.scene.camera


def _sole(sc, forza):
    so = bpy.data.objects.get('Sole')
    if so is None:
        ld = bpy.data.lights.new('Sole', 'SUN')
        so = bpy.data.objects.new('Sole', ld)
        sc.collection.objects.link(so)
    so.data.energy = forza
    so.data.angle = math.radians(1.5)
    so.rotation_euler = Vector(SOLE).normalized().to_track_quat('-Z', 'Y').to_euler()
    return so


def riquadro(oggetti):
    """Rettangolo dello schermo (0..1, y dal basso) occupato dagli oggetti."""
    from bpy_extras.object_utils import world_to_camera_view
    sc = bpy.context.scene
    pts = C._punti(oggetti)
    q = [world_to_camera_view(sc, sc.camera, p) for p in pts]
    return min(p.x for p in q), min(p.y for p in q), max(p.x for p in q), max(p.y for p in q)


# ---------------------------------------------------------------- 1: com'è adesso
def versione_1(veloce):
    G = scena()
    w, h = (LARGO // 3, ALTO // 3) if veloce else (LARGO, ALTO)
    C.prepara_render(w, h)
    C.stile_cartoon()
    sc = bpy.context.scene
    _sole(sc, 1.75)
    bpy.data.objects['Terra'].location.z = -0.012        # sotto il pavimento della cella, niente facce sovrapposte
    terra = bpy.data.collections['Terra (anteprima)']   # la collezione che il contorno esclude
    for o in G['segni']:
        terra.objects.link(o)
    camera()
    t = time.time()
    C.rendi(os.path.join(USCITA, '1-attuale.png'))
    print(f'== 1 fatto in {time.time() - t:.0f} s', flush=True)


# ---------------------------------------------------------------- immagini in numpy
def leggi(percorso):
    """Immagine → array (alto, largo, 4) float32, righe dal basso come le tiene Blender."""
    im = bpy.data.images.load(percorso, check_existing=False)
    w, h = im.size
    px = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(px)
    bpy.data.images.remove(im)
    return px.reshape(h, w, 4)


def scrivi(px, percorso):
    h, w = px.shape[:2]
    im = bpy.data.images.new('uscita', w, h, alpha=True)
    im.pixels.foreach_set(np.ascontiguousarray(px, np.float32).ravel())
    im.filepath_raw = percorso
    im.file_format = 'PNG'
    im.save()
    bpy.data.images.remove(im)


def srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.power(x, 1 / 2.4) - 0.055)


def esa(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)], np.float32)


def _rumore(h, w, cy, cx, rng):
    """Rumore morbido (valori 0..1) con celle di cy × cx pixel, interpolato."""
    gh, gw = int(h / cy) + 3, int(w / cx) + 3
    g = rng.random((gh, gw)).astype(np.float32)
    y = np.arange(h, dtype=np.float32) / cy
    x = np.arange(w, dtype=np.float32) / cx
    y0, x0 = y.astype(int), x.astype(int)
    fy, fx = (y - y0)[:, None], (x - x0)[None, :]
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    a, b = g[y0][:, x0], g[y0][:, x0 + 1]
    c, d = g[y0 + 1][:, x0], g[y0 + 1][:, x0 + 1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


# ---------------------------------------------------------------- materiali per i passaggi
def _albero(m):
    if m.node_tree is None:            # nelle versioni vecchie di Blender i nodi vanno accesi
        m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    return nt, nt.nodes.new('ShaderNodeOutputMaterial')


def _voce(m):
    """Colore (sRGB), luce propria e opacità di un materiale della palette (M_nome)."""
    hexc, rough, luce, alfa = C._voce(m.name[2:])
    return hexc, rough, luce, alfa


def materiali_piatti():
    """(a) Colori piatti: solo emissione del colore della palette; i vetri restano trasparenti."""
    for m in bpy.data.materials:
        if not m.name.startswith('M_'):
            continue
        hexc, _, luce, alfa = _voce(m)
        nt, out = _albero(m)
        e = nt.nodes.new('ShaderNodeEmission')
        e.inputs['Color'].default_value = C.lin(hexc)
        e.inputs['Strength'].default_value = 1.0
        fin = e
        if alfa < 1:
            tr = nt.nodes.new('ShaderNodeBsdfTransparent')
            mx = nt.nodes.new('ShaderNodeMixShader')
            mx.inputs[0].default_value = alfa
            nt.links.new(tr.outputs[0], mx.inputs[1])
            nt.links.new(e.outputs[0], mx.inputs[2])
            fin = mx
        nt.links.new(fin.outputs[0], out.inputs['Surface'])
        m.cycles.emission_sampling = 'NONE'


def materiali_bianchi():
    """(b) Luce: tutto bianco diffuso; schermi, fiamme e vetri restano accesi (non si tratteggiano)."""
    for m in bpy.data.materials:
        if not m.name.startswith('M_'):
            continue
        _, _, luce, alfa = _voce(m)
        nt, out = _albero(m)
        if luce or alfa < 1:      # schermi, fiamme e vetri: chiari, niente tratteggio
            e = nt.nodes.new('ShaderNodeEmission')
            e.inputs['Strength'].default_value = 1.0
            nt.links.new(e.outputs[0], out.inputs['Surface'])
            m.cycles.emission_sampling = 'NONE'
            continue
        d = nt.nodes.new('ShaderNodeBsdfDiffuse')
        d.inputs['Color'].default_value = (1, 1, 1, 1)
        nt.links.new(d.outputs[0], out.inputs['Surface'])


def _cycles(sc, w, h, campioni, rimbalzi=0, rumore=True):
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = campioni
    sc.cycles.use_adaptive_sampling = False
    sc.cycles.use_denoising = rumore
    if rumore:
        sc.cycles.denoiser = 'OPENIMAGEDENOISE'
    sc.cycles.max_bounces = rimbalzi
    sc.cycles.transparent_max_bounces = 8
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.look = 'None'
    sc.render.use_freestyle = False


def _mondo(sc, colore, forza):
    w = sc.world or bpy.data.worlds.new('Mondo')
    sc.world = w
    if w.node_tree is None:
        w.use_nodes = True
    nt = w.node_tree
    nt.nodes.clear()
    bg = nt.nodes.new('ShaderNodeBackground')
    bg.inputs['Color'].default_value = colore
    bg.inputs['Strength'].default_value = forza
    out = nt.nodes.new('ShaderNodeOutputWorld')
    nt.links.new(bg.outputs[0], out.inputs[0])


def _rendi_exr(sc, percorso):
    sc.render.image_settings.file_format = 'OPEN_EXR'
    sc.render.image_settings.color_depth = '16'
    sc.render.image_settings.color_mode = 'RGBA'
    sc.render.filepath = percorso
    bpy.ops.render.render(write_still=True)
    return leggi(percorso)


def _bordo(sc, bordo, k):
    """Dettaglio: stessa camera, risoluzione k volte, solo il riquadro bordo = (x0, y0, x1, y1) in 0..1."""
    if bordo is None:
        sc.render.use_border = False
        return
    sc.render.resolution_x, sc.render.resolution_y = LARGO * k, ALTO * k
    sc.render.use_border = True
    sc.render.use_crop_to_border = True
    sc.render.border_min_x, sc.render.border_min_y, sc.render.border_max_x, sc.render.border_max_y = bordo


# ---------------------------------------------------------------- 2: fumetto all'italiana
INCHIOSTRO = '#2B211B'
CARTA = '#F2E8D0'


def _curva(m, punti):
    """Curva di un modificatore Freestyle: punti [(x, y), ...] fra 0 e 1."""
    cu = m.curve.curves[0]
    while len(cu.points) > len(punti):
        cu.points.remove(cu.points[-1])
    while len(cu.points) < len(punti):
        cu.points.new(0.5, 0.5)
    for p, (x, y) in zip(cu.points, punti):
        p.location = (x, y)
    m.curve.update()


def _stile_linea(nome, spessore, k, rumore, tremolio):
    """Tratto di pennino: spessore che cresce e cala lungo il tratto, rumore sullo spessore e un tremolio della
    linea. (Niente "Backbone Stretcher" per far sbordare le punte: sui tratti cortissimi dà spessori NaN.)"""
    ls = bpy.data.linestyles.new(nome)
    ls.color = C.lin(INCHIOSTRO)[:3]
    ls.thickness = spessore * k
    ls.thickness_position = 'CENTER'
    ls.caps = 'ROUND'
    ls.chaining = 'PLAIN'
    ls.use_same_object = True
    a = ls.thickness_modifiers.new('assottiglia', 'ALONG_STROKE')
    a.mapping = 'CURVE'
    a.blend = 'MULTIPLY'
    a.value_min, a.value_max = 0.0, 1.0
    _curva(a, [(0.0, 0.18), (0.18, 0.95), (0.55, 1.0), (0.85, 0.85), (1.0, 0.15)])
    r = ls.thickness_modifiers.new('rumore', 'NOISE')
    r.amplitude = spessore * k * rumore
    r.period = 28 * k
    r.seed = 7
    r.blend = 'ADD'
    if tremolio:
        g = ls.geometry_modifiers.new('tremolio', 'PERLIN_NOISE_1D')
        g.frequency = 9.0
        g.amplitude = tremolio * k
        g.octaves = 2
        g.seed = 3
    return ls


class _PerLunghezza(StrokeShader):
    """Shader Freestyle: scala lo spessore con la lunghezza del tratto sullo schermo. Le sagome lunghe (corpi,
    mobili, muri) restano grosse, i tratti corti (occhi, bottoni, viti) diventano sottili: come col pennino, che
    calca sui contorni e alleggerisce i particolari."""

    def __init__(self, lref, minimo):
        StrokeShader.__init__(self)
        self.lref, self.minimo = lref, minimo

    def shade(self, stroke):
        L = stroke.length_2d
        f = max(self.minimo, min(1.0, (L / self.lref) ** 0.6)) if L > 0 else self.minimo
        for sv in stroke:
            a, b = sv.attribute.thickness
            sv.attribute.thickness = (a * f, b * f)


_LREF = [140.0]


def _dopo_modificatori(scene, layer, lineset):
    """Richiamo del parameter_editor di Freestyle (lo stesso aggancio che usa l'esportatore SVG di Blender)."""
    if lineset.name == 'sagome':
        return [_PerLunghezza(_LREF[0], 0.35)]
    return []


def linee_fumetto(sc, k, segni, sottili):
    """Quattro gruppi di linee: il contorno esterno della scena (il più grosso); le sagome (silhouette e bordi)
    grosse, scalate con la lunghezza del tratto; le pieghe (spigoli vivi) sottili; le cose a sbarre e a tubi
    (cancello, inferriata, letto, sgabelli) tutte sottili, se no diventano una macchia nera. I segni sul muro non
    hanno contorno."""
    import parameter_editor
    if _dopo_modificatori not in parameter_editor.callbacks_modifiers_post:
        parameter_editor.callbacks_modifiers_post.append(_dopo_modificatori)
    _LREF[0] = 120.0 * k
    sc.render.use_freestyle = True
    sc.render.line_thickness_mode = 'ABSOLUTE'
    vl = sc.view_layers[0]
    vl.use_freestyle = True
    fs = vl.freestyle_settings
    fs.mode = 'EDITOR'
    fs.crease_angle = math.radians(128)
    fs.use_smoothness = True
    for ls in list(fs.linesets):
        fs.linesets.remove(ls)
    no_grosso = bpy.data.collections.get('Tratto non grosso') or bpy.data.collections.new('Tratto non grosso')
    for o in list(segni.all_objects) + list(sottili.all_objects):
        if o.name not in no_grosso.objects:
            no_grosso.objects.link(o)
    gruppi = (('contorno', ('external_contour',), 4.6, 0.25, 1.0, segni, 'EXCLUSIVE'),
              ('sagome', ('silhouette', 'border'), 3.1, 0.18, 0.9, no_grosso, 'EXCLUSIVE'),
              ('pieghe', ('crease',), 1.35, 0.15, 0.6, no_grosso, 'EXCLUSIVE'),
              ('sottili', ('silhouette', 'border', 'crease'), 1.5, 0.15, 0.5, sottili, 'INCLUSIVE'))
    for nome, sel, sp, rum, tre, coll, neg in gruppi:
        ls = fs.linesets.new(nome)
        ls.select_by_visibility = True
        ls.visibility = 'VISIBLE'
        ls.select_by_edge_types = True
        for t in ('silhouette', 'border', 'crease', 'external_contour', 'material_boundary', 'contour', 'suggestive_contour', 'ridge_valley'):
            setattr(ls, 'select_' + t, t in sel)
        ls.select_by_collection = True
        ls.collection = coll
        ls.collection_negation = neg
        ls.linestyle = _stile_linea('L_' + nome, sp, k, rum, tre)


def storto(G):
    """Solo per il fumetto: muri un po' fuori piombo, mobili inclinati e rastremati, sbarre non parallele.
    Deformazioni nel mondo (campi sui vertici), coerenti per ogni pezzo e per quello che ci sta attaccato."""
    tg = lambda g: math.tan(math.radians(g))
    rng = np.random.default_rng(5)

    def pendenza(z0, ax, ay, ondax=0.0, onday=0.0):
        def f(p):
            z = np.maximum(p[:, 2] - z0, 0)
            q = p.copy()
            q[:, 0] += z * ax + ondax * np.sin(p[:, 1] * 1.9) * z / 3
            q[:, 1] += z * ay + onday * np.sin(p[:, 0] * 1.7 + 0.4) * z / 3
            return q
        return f

    def rastrema(cx, cy, h, kk, ax=0.0, ay=0.0):
        def f(p):
            z = np.clip(p[:, 2] / h, 0, 1.2)
            q = p.copy()
            q[:, 0] = cx + (p[:, 0] - cx) * (1 - kk * z) + p[:, 2] * ax
            q[:, 1] = cy + (p[:, 1] - cy) * (1 - kk * z) + p[:, 2] * ay
            return q
        return f

    def taglio_mosso(zt, amp):
        def f(p):
            q = p.copy()
            w = np.clip(p[:, 2] / zt, 0, 1) ** 2
            q[:, 2] += w * amp * (np.sin(p[:, 0] * 3.1 + 0.7) + np.sin(p[:, 1] * 2.3 + 1.9))
            return q
        return f

    def sbarre(ob, gradi, assi='Y'):
        """Ogni sbarra (isola alta e stretta) ruota di poco attorno al suo centro, nel suo piano."""
        me = ob.data
        co = _vertici(me)
        lab = _isole(me)
        for r in np.unique(lab):
            sel = lab == r
            c = co[sel]
            ext = c.max(0) - c.min(0)
            if ext[2] < 4 * max(ext[0], ext[1]) or ext[2] < 0.25:
                continue
            a = math.radians(float(np.clip(rng.normal(0, gradi), -2 * gradi, 2 * gradi)))
            ce = (c.max(0) + c.min(0)) / 2
            d = c - ce
            asse = assi[rng.integers(len(assi))]
            if asse == 'Y':
                d = np.stack([d[:, 0] * math.cos(a) + d[:, 2] * math.sin(a), d[:, 1], -d[:, 0] * math.sin(a) + d[:, 2] * math.cos(a)], 1)
            else:
                d = np.stack([d[:, 0], d[:, 1] * math.cos(a) - d[:, 2] * math.sin(a), d[:, 1] * math.sin(a) + d[:, 2] * math.cos(a)], 1)
            co[sel] = ce + d
        _metti_vertici(me, co)

    def fitto(ob, tagli=14):
        """I muri sono scatole di 8 vertici: per seguire una deformazione curva (e restare dietro a quello che ci
        è appeso, che la segue esatta) vanno prima suddivisi in una griglia."""
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=tagli, use_grid_fill=True)
        bm.to_mesh(ob.data)
        bm.free()
    for muro in G['muri'].values():
        for o in muro:
            fitto(o)
    # sbarre: inferriata, cancello, testiere e montanti del letto
    sbarre(G['inferriata'], 1.6)
    canc = [c for c in G['porta'].children_recursive if c.name.startswith('A3_Cancello')][0]
    sbarre(canc, 1.3)
    sbarre(G['letto'], 1.1, 'XY')
    # muri: il fondo pende all'indietro (di più a destra) e si imbarca un poco; la sinistra pende in fuori
    fondo = G['muri']['fondo'] + [G['finestra'], G['tv'], G['mensola']] + G['muro_roba'] + G['segni']
    _deforma(fondo, lambda p: pendenza(0, 0, 0)(p) + np.stack([0 * p[:, 0], p[:, 2] * (tg(0.7) + tg(1.1) * p[:, 0] / LX)
                                                                + 0.03 * np.sin(math.pi * p[:, 0] / LX) * p[:, 2] / HC, 0 * p[:, 0]], 1))
    _deforma(G['muri']['sinistra'], pendenza(0, -tg(1.5), 0, onday=0.0))
    _deforma(G['muri']['davanti'], lambda p: taglio_mosso(TAGLIO, 0.012)(pendenza(0, 0, -tg(2.0))(p)))
    _deforma(G['muri']['destra'], lambda p: taglio_mosso(TAGLIO, 0.012)(pendenza(0, tg(1.8), 0)(p)))
    # porta: il telaio un po' storto (le ante lo seguono)
    _deforma([G['porta']], pendenza(0, tg(1.1), -tg(1.0)))
    # mobili
    _deforma([G['letto']], pendenza(0, -tg(0.9), tg(1.3)))
    a1, a2 = G['armadietti']
    _deforma([a1], rastrema(a1.location.x, a1.location.y, 1.8, 0.05, -tg(1.2), -tg(0.8)))
    _deforma([a2], rastrema(a2.location.x, a2.location.y, 1.8, 0.04, -tg(0.4), tg(1.4)))
    t = G['tavolo']
    _deforma([t], lambda p: np.stack([p[:, 0] + p[:, 2] * tg(1.3), p[:, 1],
                                      p[:, 2] + (p[:, 0] - t.location.x) * tg(1.2) * (p[:, 2] > 0.6)], 1))
    for o, (ax, ay) in zip(G['sgabelli'], ((tg(2.4), tg(-1.2)), (tg(-1.6), tg(2.0)))):
        _deforma([o], rastrema(o.location.x, o.location.y, 0.46, -0.06, ax, ay))
    wc, lav, mur = G['bagno']
    _deforma([wc], pendenza(0, -tg(1.5), tg(1.0)))
    _deforma([lav], pendenza(0, -tg(1.8), -tg(1.0)))
    _deforma([mur], lambda p: taglio_mosso(1.5, 0.01)(pendenza(0, tg(1.6), 0)(p)))
    # la TV e la mensola un po' di sghimbescio
    _deforma([G['tv']], lambda p: np.stack([p[:, 0], p[:, 1], p[:, 2] + (p[:, 0] - 2.95) * tg(3.0)], 1))
    _deforma([G['mensola'], G['muro_roba'][0]], lambda p: np.stack([p[:, 0], p[:, 1], p[:, 2] - (p[:, 0] - 0.45) * tg(2.5)], 1))
    _deforma(G['tavola'], pendenza(0.75, tg(2.0), 0))


def passaggi_fumetto(G, cartella, k=1, bordo=None, veloce=False):
    """I quattro render del fumetto: colori piatti, sole, luce d'ambiente, linee. Restituisce gli array."""
    sc = bpy.context.scene
    w, h = (LARGO // 3, ALTO // 3) if veloce else (LARGO, ALTO)
    esito = {}
    segni = bpy.data.collections['Segni']
    # (a) colori piatti
    materiali_piatti()
    _cycles(sc, w, h, 8 if veloce else 24, rumore=False)
    _bordo(sc, bordo, k)
    _mondo(sc, (0, 0, 0, 1), 0)
    for o in bpy.data.objects:
        if o.type == 'LIGHT':
            o.hide_render = True
    esito['colori'] = _rendi_exr(sc, os.path.join(cartella, 'a_colori.exr'))
    # (b) sole: tutto bianco, il sole con la forza pi greco dà 1 su una faccia perpendicolare
    materiali_bianchi()
    _cycles(sc, w, h, 8 if veloce else 24, rumore=False)
    _bordo(sc, bordo, k)
    so = _sole(sc, math.pi)
    so.hide_render = False
    esito['sole'] = _rendi_exr(sc, os.path.join(cartella, 'b_sole.exr'))
    # (b') luce d'ambiente: cielo bianco uniforme, niente sole: quanto ogni punto è chiuso dagli altri
    so.hide_render = True
    _mondo(sc, (1, 1, 1, 1), 1.0)
    _cycles(sc, w, h, 16 if veloce else 64, rumore=True)
    _bordo(sc, bordo, k)
    esito['ambiente'] = _rendi_exr(sc, os.path.join(cartella, 'c_ambiente.exr'))
    _mondo(sc, (0, 0, 0, 1), 0)
    # (c) linee: le superfici diventano buchi (holdout), restano solo i tratti di Freestyle
    tappo = bpy.data.materials.new('buco')
    nt, out = _albero(tappo)
    nt.links.new(nt.nodes.new('ShaderNodeHoldout').outputs[0], out.inputs['Surface'])
    vl = sc.view_layers[0]
    vl.material_override = tappo
    _cycles(sc, w, h, 8 if veloce else 32, rumore=False)
    _bordo(sc, bordo, k)
    linee_fumetto(sc, k * (1 / 3 if veloce else 1), segni, bpy.data.collections['Linee sottili'])
    esito['linee'] = _rendi_exr(sc, os.path.join(cartella, 'd_linee.exr'))
    vl.material_override = None
    sc.render.use_freestyle = False
    return esito


def componi_fumetto(E, k=1, seme=1):
    """Compone la vignetta: colori sbiaditi e caldi, tratteggio nelle ombre, inchiostro, grana della carta."""
    rng = np.random.default_rng(seme)
    col = srgb(E['colori'][..., :3])
    a = E['colori'][..., 3:4]
    sole = E['sole'][..., 0]
    amb = E['ambiente'][..., 0]
    lin = E['linee'][..., 3]
    h, w = sole.shape
    carta, ink = esa(CARTA), esa(INCHIOSTRO)
    # colori da stampa: un po' sbiaditi verso la carta, un filo meno saturi e più caldi
    g = col.mean(-1, keepdims=True)
    col = g + (col - g) * 0.86
    col = col * 0.88 + carta * 0.12
    col = col * np.array([1.02, 1.0, 0.95], np.float32)
    # registro di stampa: i colori scivolano di un pixel rispetto al nero
    sp = max(1, round(k))
    col = np.roll(col, (sp, -sp), axis=(0, 1))
    a_col = np.roll(a, (sp, -sp), axis=(0, 1))
    # zone d'ombra con l'orlo irregolare
    mosso = (_rumore(h, w, 9 * k, 9 * k, rng) - 0.5) * 0.12
    ombra = np.clip((0.20 + mosso - sole) / 0.05, 0, 1)
    fonda = np.clip((0.20 + mosso - amb) / 0.05, 0, 1) * ombra
    # righe del tratteggio nello spazio dello schermo, un po' tremolanti e di spessore vario, ogni tanto interrotte
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

    def righe(gradi, passo, spessore, s):
        r = np.random.default_rng(s)
        an = math.radians(gradi)
        u = xx * math.cos(an) + yy * math.sin(an)
        v = -xx * math.sin(an) + yy * math.cos(an)
        v = v + (_rumore(h, w, 50 * k, 50 * k, r) - 0.5) * 3.0 * k
        t = v / (passo * k)
        i = np.floor(t)
        f = np.abs(t - i - 0.5) * passo * k
        fase = np.sin(i * 12.9898) * 43758.5453
        fase = fase - np.floor(fase)
        mod = 0.65 + 0.5 * (0.5 + 0.5 * np.sin(u / (19 * k) + fase * 6.283))
        lin_r = np.clip(spessore * k * mod / 2 + 0.5 - f, 0, 1)
        buchi = _rumore(h, w, 7 * k, 7 * k, r)
        return lin_r * np.clip((buchi - 0.16) / 0.08, 0, 1)
    t1 = righe(52, 6.5, 1.45, seme + 1) * ombra
    t2 = righe(-38, 7.5, 1.25, seme + 2) * fonda
    # nelle ombre il colore cala appena, poi il tratteggio d'inchiostro
    col = col * (1 - 0.10 * ombra[..., None])
    for t in (t1, t2):
        col = col * (1 - 0.82 * t[..., None]) + ink * (0.82 * t[..., None])
    # fuori dalla scena: carta
    col = col * a_col + carta * (1 - a_col)
    # le linee d'inchiostro
    col = col * (1 - lin[..., None]) + ink * lin[..., None]
    # grana della carta: puntini fini e fibre allungate, più una macchia larghissima
    grana = (_rumore(h, w, 1.3 * k, 1.3 * k, rng) - 0.5) * 0.055 + (_rumore(h, w, 2 * k, 14 * k, rng) - 0.5) * 0.05 \
        + (_rumore(h, w, 160 * k, 160 * k, rng) - 0.5) * 0.04
    col = col * (1 + grana[..., None])
    out = np.concatenate([np.clip(col, 0, 1), np.ones((h, w, 1), np.float32)], -1)
    return out


def _traccia(h, w, tratti, spessore):
    """Linee d'inchiostro disegnate direttamente sull'immagine (con l'antialias): tratti = [[(x, y), ...], ...]
    in pixel dall'alto a sinistra; spessore uno per tratto o uno solo. Restituisce la copertura (righe dal basso)."""
    a = np.zeros((h, w), np.float32)
    for i, t in enumerate(tratti):
        sp = spessore[i] if isinstance(spessore, (list, tuple)) else spessore
        for (x0, y0), (x1, y1) in zip(t, t[1:]):
            y0, y1 = h - 1 - y0, h - 1 - y1
            r = sp / 2 + 1
            xa, xb = int(max(0, min(x0, x1) - r)), int(min(w, max(x0, x1) + r + 1))
            ya, yb = int(max(0, min(y0, y1) - r)), int(min(h, max(y0, y1) + r + 1))
            if xa >= xb or ya >= yb:
                continue
            yy, xx = np.mgrid[ya:yb, xa:xb].astype(np.float32)
            dx, dy = x1 - x0, y1 - y0
            l2 = dx * dx + dy * dy
            u = np.clip(((xx - x0) * dx + (yy - y0) * dy) / l2, 0, 1) if l2 > 0 else 0
            d = np.hypot(xx - (x0 + u * dx), yy - (y0 + u * dy))
            a[ya:yb, xa:xb] = np.maximum(a[ya:yb, xa:xb], np.clip(sp / 2 + 0.5 - d, 0, 1))
    return a


def _tremola(punti, passo, amp, rng):
    """Spezzata un po' tremolante fra i punti dati (come tirata a mano libera)."""
    out = []
    for (x0, y0), (x1, y1) in zip(punti, punti[1:]):
        n = max(2, int(math.hypot(x1 - x0, y1 - y0) / passo))
        nx, ny = -(y1 - y0), x1 - x0
        l = math.hypot(nx, ny) or 1
        for i in range(n):
            t = i / n
            e = rng.normal(0, amp) if 0 < i else 0
            out.append((x0 + (x1 - x0) * t + nx / l * e, y0 + (y1 - y0) * t + ny / l * e))
    out.append(punti[-1])
    return out


def vignetta_fumetto(px, testo='ORE 21: LA CONTA.'):
    """La cornice della vignetta tirata a mano e la didascalia gialla in alto a sinistra, scritta in stampatello."""
    rng = np.random.default_rng(21)
    h, w = px.shape[:2]
    ink, carta = esa(INCHIOSTRO), esa(CARTA)
    m = 12
    bordo = _tremola([(m, m), (w - m, m + 1), (w - m - 1, h - m), (m + 1, h - m - 1), (m, m)], 40, 0.7, rng)
    cop = _traccia(h, w, [bordo], 5.0)
    # didascalia: riquadro giallo con il suo bordo e la scritta
    alto, passo = 25, 0.86
    larg = sum(alto * (0.55 if c == ' ' else 0.45 if c in ':.' else passo) for c in testo)
    x0, y0, x1, y1 = m + 22, m + 20, m + 22 + larg + 40, m + 20 + alto + 34
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dentro = ((xx >= x0) & (xx <= x1) & ((h - 1 - yy) >= y0) & ((h - 1 - yy) <= y1)).astype(np.float32)
    giallo = esa('#EFCB5A') * 0.85 + carta * 0.15
    px[..., :3] = px[..., :3] * (1 - dentro[..., None]) + giallo * dentro[..., None]
    cornice = _tremola([(x0, y0), (x1, y0), (x1, y1), (x0, y1), (x0, y0)], 25, 0.5, rng)
    cop = np.maximum(cop, _traccia(h, w, [cornice], 2.6))
    lettere = []
    x = x0 + 20
    for c in testo:
        if c == ' ':
            x += alto * 0.55
            continue
        a = math.radians(rng.uniform(-4, 4))
        dy = rng.uniform(-0.05, 0.05) * alto
        for t in GLIFI[c]:
            pts = []
            for gx, gz in t:
                gx, gz = gx + rng.normal(0, 0.02), gz + rng.normal(0, 0.02)
                qx, qz = gx * math.cos(a) - gz * math.sin(a), gx * math.sin(a) + gz * math.cos(a)
                pts.append((x + qx * alto, y1 - 17 - dy - qz * alto))
            lettere.append(pts)
        x += alto * (0.45 if c in ':.' else passo)
    cop = np.maximum(cop, _traccia(h, w, lettere, 3.3))
    px[..., :3] = px[..., :3] * (1 - cop[..., None]) + ink * cop[..., None]
    # la grana della carta anche sopra la cornice e la didascalia
    grana = (_rumore(h, w, 1.3, 1.3, rng) - 0.5) * 0.05
    px[..., :3] = np.clip(px[..., :3] * (1 + grana[..., None]), 0, 1)
    return px


def versione_2(veloce):
    import tempfile
    G = scena()
    storto(G)
    sc = bpy.context.scene
    _cycles(sc, LARGO, ALTO, 16)
    camera()
    t = time.time()
    cartella = tempfile.mkdtemp(prefix='fumetto_')
    E = passaggi_fumetto(G, cartella, 1, None, veloce)
    px = componi_fumetto(E, 1 / 3 if veloce else 1)
    if not veloce:
        px = vignetta_fumetto(px)
    scrivi(px, os.path.join(USCITA, '2-fumetto.png'))
    print(f'== 2 fatto in {time.time() - t:.0f} s', flush=True)
    if not veloce:
        t = time.time()
        bordo = riquadro_dettaglio(G)
        E = passaggi_fumetto(G, cartella, 2, bordo)
        scrivi(componi_fumetto(E, 2), os.path.join(USCITA, '2-fumetto-dettaglio.png'))
        print(f'== 2 dettaglio fatto in {time.time() - t:.0f} s', flush=True)


def riquadro_dettaglio(G):
    """Riquadro del dettaglio (0..1 sullo schermo): le teste di Rosso, Verde, Giallo e Azzurro, in 3:2."""
    bpy.context.view_layer.update()
    P_ = G['personaggi']
    x0, y0, x1, y1 = riquadro([P_['Rosso'], P_['Verde'], P_['Giallo'], P_['Azzurro']])
    cx = (x0 + x1) / 2
    larg = 0.3
    alt = larg * LARGO / ALTO * 2 / 3
    cy = y1 - alt / 2 + 0.01
    return (cx - larg / 2, cy - alt / 2, cx + larg / 2, cy + alt / 2)


# ---------------------------------------------------------------- 3: diorama giocattolo
METALLI = {'inox', 'alluminio', 'acciaio_anello', 'acciaio_zincato', 'ottone', 'rame', 'ferro_medio'}
STOFFE = {'lenzuolo', 'coperta', 'coperta_bordo', 'materasso', 'righe_materasso', 'tela_grezza', 'stoffa_blu', 'stoffa_verde',
          'stoffa_grigia', 'stoffa_arancio', 'stoffa_rossa'}
CARTONCINI = {'intonaco', 'zoccolo', 'cemento', 'cemento_scuro', 'carta', 'cartone', 'cartella_gialla', 'cartella_azzurra',
              'cartella_rossa', 'ps_matita'}


def satura(hexc, k=1.2):
    """Colore della palette con la saturazione aumentata (sRGB), restituito lineare per Blender."""
    r, g, b = esa(hexc)
    h, l, sa = colorsys.rgb_to_hls(r, g, b)
    r, g, b = colorsys.hls_to_rgb(h, l, min(1.0, sa * k))
    return C.lin('#%02X%02X%02X' % tuple(round(x * 255) for x in (r, g, b)))


def _principled(m, col, rough, **k):
    nt, out = _albero(m)
    b = nt.nodes.new('ShaderNodeBsdfPrincipled')
    b.inputs['Base Color'].default_value = col
    b.inputs['Roughness'].default_value = rough
    for nome, v in k.items():
        b.inputs[nome].default_value = v
    nt.links.new(b.outputs[0], out.inputs['Surface'])
    return nt, b


def _piastrelle(m):
    """Pavimento del plastico: piastrelle da 30 cm stampate sul cartoncino, appena diverse fra loro."""
    nt, b = _principled(m, (1, 1, 1, 1), 0.75, **{'Specular IOR Level': 0.25})
    tc = nt.nodes.new('ShaderNodeTexCoord')
    br = nt.nodes.new('ShaderNodeTexBrick')
    br.offset = 0.0
    br.squash = 1.0
    br.inputs['Scale'].default_value = 1.0
    br.inputs['Brick Width'].default_value = 0.3
    br.inputs['Row Height'].default_value = 0.3
    br.inputs['Mortar Size'].default_value = 0.008
    br.inputs['Mortar Smooth'].default_value = 0.3
    br.inputs['Bias'].default_value = 0.0
    br.inputs['Color1'].default_value = C.lin('#CBC6BA')
    br.inputs['Color2'].default_value = C.lin('#C1BBAE')
    br.inputs['Mortar'].default_value = C.lin('#9C9484')
    nt.links.new(tc.outputs['Object'], br.inputs['Vector'])
    nt.links.new(br.outputs['Color'], b.inputs['Base Color'])


def _legno(m):
    """Base del diorama: tavola di legno verniciata, venatura lungo X."""
    nt, b = _principled(m, (1, 1, 1, 1), 0.32, **{'Coat Weight': 0.5, 'Coat Roughness': 0.15})
    tc = nt.nodes.new('ShaderNodeTexCoord')
    wv = nt.nodes.new('ShaderNodeTexWave')
    wv.wave_type = 'BANDS'
    wv.bands_direction = 'Z'
    wv.inputs['Scale'].default_value = 9.0
    wv.inputs['Distortion'].default_value = 4.0
    wv.inputs['Detail'].default_value = 4.0
    wv.inputs['Detail Scale'].default_value = 0.6
    cr = nt.nodes.new('ShaderNodeValToRGB')
    cr.color_ramp.elements[0].color = C.lin('#5E3A22')
    cr.color_ramp.elements[1].color = C.lin('#946440')
    nt.links.new(tc.outputs['Object'], wv.inputs['Vector'])
    nt.links.new(wv.outputs['Fac'], cr.inputs['Fac'])
    nt.links.new(cr.outputs['Color'], b.inputs['Base Color'])


def materiali_diorama(G):
    """Muri di forex e cartoncino opachi, mobili verniciati semilucidi, metalli, stoffe di feltro, vetri veri;
    i personaggi di vinile lucido (copie dei materiali solo per loro). Colori un po' più saturi."""
    for m in list(bpy.data.materials):
        if not m.name.startswith('M_'):
            continue
        nome = m.name[2:]
        hexc, rough, luce, alfa = C._voce(nome)
        col = satura(hexc, 1.0 if nome in CARTONCINI | STOFFE else 1.2)   # muri, carte e stoffe tenui, oggetti più vivi
        if nome == 'ps_anima':
            _principled(m, C.lin('#F4F2EC'), 0.6, **{'Specular IOR Level': 0.3})
        elif nome == 'pavimento':
            _piastrelle(m)
        elif luce:
            nt, b = _principled(m, col, 0.3, **{'Emission Color': col, 'Emission Strength': luce * 1.5})
        elif alfa < 1:
            if nome == 'ps_scotch':
                _principled(m, col, 0.35, **{'Transmission Weight': 0.6, 'Alpha': 0.75})
            else:
                _principled(m, col, 0.03, **{'Transmission Weight': 1.0, 'IOR': 1.45})
        elif nome in METALLI:
            _principled(m, col, 0.28, **{'Metallic': 0.85})
        elif nome in STOFFE:
            _principled(m, col, 0.95, **{'Sheen Weight': 0.5, 'Specular IOR Level': 0.2})
        elif nome in CARTONCINI:
            _principled(m, col, 0.85, **{'Specular IOR Level': 0.25})
        else:
            _principled(m, col, 0.36, **{'Coat Weight': 0.2, 'Coat Roughness': 0.25})
    # personaggi: vinile lucido con un filo di luce che passa sotto la superficie
    copie = {}
    for o in G['personaggi'].values():
        me = o.data
        for i, m in enumerate(me.materials):
            if m is None or not m.name.startswith('M_'):
                continue
            if m.name not in copie:
                v = bpy.data.materials.new('V_' + m.name[2:])
                hexc = C._voce(m.name[2:])[0]
                lucido = m.name[2:] in ('bianco_occhi', 'm_pupilla', 'lente', 'vetro_lente')
                k = 1.0 if m.name[2:].startswith('pelle') else 1.22      # la pelle non si satura: viene arancione
                _principled(v, satura(hexc, k), 0.12 if lucido else 0.3,
                            **{'Subsurface Weight': 0.12, 'Subsurface Scale': 0.012, 'Specular IOR Level': 0.55,
                               'Metallic': 0.6 if m.name[2:] in METALLI else 0.0})
                copie[m.name] = v
            me.materials[i] = copie[m.name]


def _luce_area(nome, forza, lato, colore, azimut, quota, dist, bersaglio):
    ld = bpy.data.lights.new(nome, 'AREA')
    ld.energy = forza
    ld.shape = 'DISK'
    ld.size = lato
    ld.color = colore
    ob = bpy.data.objects.new(nome, ld)
    bpy.context.scene.collection.objects.link(ob)
    a, q = math.radians(azimut), math.radians(quota)
    d = Vector((math.sin(a) * math.cos(q), -math.cos(a) * math.cos(q), math.sin(q)))
    ob.location = Vector(bersaglio) + d * dist
    ob.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    return ob


def diorama(G):
    """Base di legno sotto la cella, il tavolo, il cartoncino del cielo dietro la finestra, le luci."""
    C.collezione('Diorama')
    m = bpy.data.materials.new('D_legno')
    _legno(m)
    base = C.box_da('base_legno', (-S_INT - 0.12, Y_CORR - 0.12, -0.34), (LX + S_INT + 0.12, LY + S_FONDO + 0.12, -0.08), 'ps_anima', smussa=0.025, seg=3)
    base.data.materials[0] = m
    t = bpy.data.materials.new('D_tavolo')
    _principled(t, C.lin('#A8A49C'), 0.7)
    tavolo = C.box_da('tavolo', (-30, -30, -0.36), (30, 30, -0.34), 'ps_anima', smussa=0)
    tavolo.data.materials[0] = t
    # cielo dipinto su un cartoncino dietro la finestra
    c = bpy.data.materials.new('D_cielo')
    nt, b = _principled(c, (1, 1, 1, 1), 0.8, **{'Emission Strength': 1.2})
    tc = nt.nodes.new('ShaderNodeTexCoord')
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    cr = nt.nodes.new('ShaderNodeValToRGB')
    cr.color_ramp.elements[0].position = 0.35
    cr.color_ramp.elements[0].color = satura('#BFE3F5', 1.1)
    cr.color_ramp.elements[1].color = satura('#5FA3DB', 1.1)
    nt.links.new(tc.outputs['Generated'], sep.inputs[0])
    nt.links.new(sep.outputs['Z'], cr.inputs['Fac'])
    nt.links.new(cr.outputs['Color'], b.inputs['Base Color'])
    nt.links.new(cr.outputs['Color'], b.inputs['Emission Color'])
    cielo = C.box_da('cielo', (X_FIN - 0.9, LY + S_FONDO + 0.25, 0.6), (X_FIN + 0.9, LY + S_FONDO + 0.27, 2.9), 'ps_anima', smussa=0)
    cielo.data.materials[0] = c
    centro = (LX / 2, LY / 2, 0.9)
    _luce_area('Chiave', LUCI[0], 4.0, (1.0, 0.91, 0.80), 38, 52, 10, centro)
    _luce_area('Riempimento', LUCI[1], 6.0, (0.72, 0.83, 1.0), -55, 30, 11, centro)
    _luce_area('Controluce', 1500, 3.0, (1.0, 0.92, 0.8), 160, 45, 10, centro)
    return base


def versione_3(veloce):
    G = scena()
    materiali_diorama(G)
    diorama(G)
    sc = bpy.context.scene
    w, h = (LARGO // 3, ALTO // 3) if veloce else (LARGO, ALTO)
    _cycles(sc, w, h, 64 if veloce else 384, rimbalzi=6, rumore=True)
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.02
    sc.cycles.diffuse_bounces, sc.cycles.glossy_bounces, sc.cycles.transmission_bounces = 4, 4, 6
    sc.cycles.caustics_reflective = sc.cycles.caustics_refractive = False
    sc.cycles.blur_glossy = 1.0
    sc.render.film_transparent = False
    sc.cycles.film_exposure = 2 ** ESPOSIZIONE
    _mondo(sc, C.lin('#B9C4CF'), 0.35)
    cam = camera()
    # effetto miniatura: fuoco sul centro della cella, diaframma apertissimo
    fuoco = bpy.data.objects.new('Fuoco', None)
    sc.collection.objects.link(fuoco)
    fuoco.location = (1.7, 1.55, 0.9)
    cam.data.dof.use_dof = True
    cam.data.dof.focus_object = fuoco
    cam.data.dof.aperture_fstop = FSTOP
    cam.data.dof.aperture_blades = 7
    import tempfile
    cartella = tempfile.mkdtemp(prefix='diorama_')
    t = time.time()
    px = _rendi_exr(sc, os.path.join(cartella, 'diorama.exr'))
    scrivi(sviluppa(px), os.path.join(USCITA, '3-diorama.png'))
    print(f'== 3 fatto in {time.time() - t:.0f} s', flush=True)
    if not veloce:
        t = time.time()
        _bordo(sc, riquadro_dettaglio(G), 2)
        px = _rendi_exr(sc, os.path.join(cartella, 'dettaglio.exr'))
        scrivi(sviluppa(px, vignetta=False), os.path.join(USCITA, '3-diorama-dettaglio.png'))
        print(f'== 3 dettaglio fatto in {time.time() - t:.0f} s', flush=True)


FSTOP = 0.13                # diaframma: più è piccolo, più è sfocato davanti e dietro
LUCI = [6500, 2000]         # watt della luce chiave (calda) e del riempimento (freddo)
ESPOSIZIONE = -0.8          # stop
SPALLA = 0.68               # sopra questo valore le luci alte si comprimono dolcemente


def sviluppa(px, vignetta=True, saturazione=1.06):
    """Dal render lineare all'immagine finita, come una foto: le luci alte si comprimono scalando tutto il colore
    insieme (così i colori pieni restano pieni, invece di sbiadire verso il bianco), poi sRGB, un filo di
    saturazione e di stacco, e una vignettatura leggera (gli angoli scuriscono un poco)."""
    c = np.maximum(px[..., :3], 0)
    M = c.max(-1, keepdims=True)
    a = SPALLA
    Mt = np.where(M > a, a + (1 - a) * np.tanh((M - a) / (1 - a)), M)
    c = c * np.where(M > 1e-6, Mt / np.maximum(M, 1e-6), 1)
    c = srgb(c)
    g = (c * np.array([0.2126, 0.7152, 0.0722], np.float32)).sum(-1, keepdims=True)
    c = np.clip(g + (c - g) * saturazione, 0, 1)
    c = np.clip(0.5 + (c - 0.5) * 1.05, 0, 1)
    if vignetta:
        h, w = c.shape[:2]
        y, x = np.mgrid[0:h, 0:w].astype(np.float32)
        r = np.sqrt(((x - w / 2) / (w / 2)) ** 2 + ((y - h / 2) / (h / 2)) ** 2) / math.sqrt(2)
        c = c * (1 - 0.28 * np.clip((r - 0.35) / 0.65, 0, 1) ** 1.6)[..., None]
    return np.concatenate([c, np.ones(c.shape[:2] + (1,), np.float32)], -1)


# ---------------------------------------------------------------- confronto
DIDASCALIE = (('1-attuale.png', "Com'è adesso"), ('2-fumetto.png', "Fumetto all'italiana"), ('3-diorama.png', 'Diorama giocattolo'))


def _scritte(testi, larghezza, alto, xs, corpo=34):
    """Rende le scritte (testo Blender, carattere di serie) su una striscia trasparente larga `larghezza` pixel."""
    C.nuova_scena()
    sc = bpy.context.scene
    C.collezione('Scritte')
    mat = bpy.data.materials.new('scritta')
    nt, out = _albero(mat)
    e = nt.nodes.new('ShaderNodeEmission')
    e.inputs['Color'].default_value = C.lin('#2E3238')
    nt.links.new(e.outputs[0], out.inputs['Surface'])
    for t, x in zip(testi, xs):
        cu = bpy.data.curves.new('scritta', 'FONT')
        cu.body = t
        cu.size = corpo
        cu.align_x, cu.align_y = 'CENTER', 'CENTER'
        cu.offset = 0.6
        ob = bpy.data.objects.new('scritta', cu)
        C._coll.objects.link(ob)
        ob.data.materials.append(mat)
        ob.location = (x - larghezza / 2, 0, 0)
    cd = bpy.data.cameras.new('Camera')
    cd.type = 'ORTHO'
    cd.ortho_scale = larghezza
    cam = bpy.data.objects.new('Camera', cd)
    sc.collection.objects.link(cam)
    cam.location = (0, 0, 10)
    sc.camera = cam
    _cycles(sc, larghezza, alto, 16, rumore=False)
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    import tempfile
    f = os.path.join(tempfile.mkdtemp(prefix='scritte_'), 'scritte.png')
    sc.render.filepath = f
    bpy.ops.render.render(write_still=True)
    return leggi(f)


def confronto():
    """Le tre versioni in fila, con il nome sotto."""
    lw, lh, m, hc = 800, 500, 40, 92
    W, H = 3 * lw + 4 * m, m + lh + hc
    fondo = esa('#E9E6DF')
    out = np.ones((H, W, 4), np.float32)
    out[..., :3] = fondo
    xs = []
    for i, (f, _) in enumerate(DIDASCALIE):
        im = bpy.data.images.load(os.path.join(USCITA, f), check_existing=False)
        im.scale(lw, lh)
        a = np.empty(lw * lh * 4, np.float32)
        im.pixels.foreach_get(a)
        bpy.data.images.remove(im)
        x0 = m + i * (lw + m)
        y0 = hc                                     # righe dal basso: sotto resta la striscia delle scritte
        out[y0:y0 + lh, x0:x0 + lw] = a.reshape(lh, lw, 4)
        # filo scuro attorno
        out[y0 - 1:y0 + lh + 1, [x0 - 1, x0 + lw]] = (0.55, 0.55, 0.55, 1)
        out[[y0 - 1, y0 + lh], x0 - 1:x0 + lw + 1] = (0.55, 0.55, 0.55, 1)
        xs.append(x0 + lw / 2)
    s = _scritte([d for _, d in DIDASCALIE], W, hc, xs)
    a = s[..., 3:4]
    out[:hc, :, :3] = out[:hc, :, :3] * (1 - a[:hc]) + s[:hc, :, :3] * a[:hc]
    scrivi(out, os.path.join(USCITA, 'confronto.png'))
    print('== confronto fatto', flush=True)


# ---------------------------------------------------------------- la scena per Godot
def esporta_glb():
    """La scena della prova con la camera in prove/cella_prova.glb (vedi in testa). Nei dati della camera: lente e
    larghezza del sensore in mm, spostamento dell'obiettivo (frazioni della larghezza dell'immagine), risoluzione e
    la direzione del sole nel sistema di Godot (Y in alto: x, z, -y)."""
    G = scena()
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = LARGO, ALTO
    cam = camera()
    cd = cam.data
    cd['fumetto_lente'] = cd.lens
    cd['fumetto_sensore'] = cd.sensor_width
    cd['fumetto_spostamento'] = [cd.shift_x, cd.shift_y]
    cd['fumetto_risoluzione'] = [LARGO, ALTO]
    s = Vector(SOLE).normalized()
    cd['fumetto_sole'] = [s.x, s.z, -s.y]
    for o in sc.objects:
        o.select_set(o.type == 'CAMERA' or (o.type == 'MESH' and not o.hide_render))
    bpy.context.view_layer.objects.active = cam
    uscita = os.path.join(os.path.dirname(C.RADICE), 'prove', 'cella_prova.glb')
    os.makedirs(os.path.dirname(uscita), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=uscita, export_format='GLB', use_selection=True, export_apply=True,
                              export_yup=True, export_cameras=True, export_extras=True)
    n = sum(1 for o in sc.objects if o.select_get() and o.type == 'MESH')
    print(f'== glb: {n} oggetti e la camera in {uscita}', flush=True)


# ---------------------------------------------------------------- main
if __name__ == '__main__':
    arg = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    veloce = '--veloce' in arg
    scelte = [a for a in arg if not a.startswith('--')] or ['1', '2', '3', 'confronto']
    os.makedirs(USCITA, exist_ok=True)
    for s in scelte:
        if s == '1':
            versione_1(veloce)
        elif s == '2':
            versione_2(veloce)
        elif s == '3':
            versione_3(veloce)
        elif s == 'confronto':
            confronto()
        elif s == 'glb':
            esporta_glb()
