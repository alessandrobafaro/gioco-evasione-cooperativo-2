# B12 · Asciugamani e pulizie del locale docce (testata ovest dell'Ala A, la stessa stanza di B8).
# In pianta (strumenti/gen3.js, 'Docce, biancheria e scala S1'): lo scaffale libero degli asciugamani 1,70 × 0,45 m
# accanto alla panca, e lo stanzino delle pulizie (striscia x 10,6–13) con lo scaffale 1,80 × 0,40 m contro il muro,
# il secchio tondo Ø 0,40 m e il carrello 0,50 × 0,75 m.
#
# Oggetti per il gioco (a terra, origine a terra al centro dell'ingombro, davanti verso -Y; esportati nell'origine):
#   B12_Asciugamani      scaffale metallico aperto 1,70 × 0,45 m, h 1,61 m con il cartellino ASCIUGAMANI in cima:
#                        pile di asciugamani piegati bianchi (con la balza azzurra) e arancio, una fila di arrotolati
#   B12_ScaffalePulizie  scaffale metallico 1,80 × 0,40 m, h 1,80 m (1,95 con gli scatoloni in cima): pacchi di carta
#                        igienica, scatola di saponette, spugne, rotoli di sacchi neri, flaconi e due taniche. Nessun marchio
#   B12_Carrello         carrello delle pulizie lungo 0,75 m su X e largo 0,50 m su Y (in pianta sta girato di 90°, con
#                        il lato lungo perpendicolare al muro): base grigia su quattro ruote piroettanti, secchio giallo
#                        con l'acqua e lo strizzatore a pressa dalla parte +X, telaio con il sacco nero dalla parte -X,
#                        vaschetta gialla in alto con tre spruzzini. Alto 1,24 m con gli spruzzini (1,63 m con il mocio)
#   B12_Leva             figlia del carrello: la leva dello strizzatore con la paletta che schiaccia. Perno sull'asse
#                        della cerniera (x = 0,19, y = 0,17, z = 0,61); ruota su X da 0° (alzata, posizione esportata)
#                        a +100° (abbassata: la maniglia va verso -Y, cioè verso chi sta davanti, e la paletta scende
#                        nel cestello)
#   B12_Mocio            figlio del carrello: mocio a frange con il manico d'alluminio lungo 1,25 m. Origine al centro
#                        del manico, manico lungo lo Z locale; nel carrello le frange sono nel secchio e il manico è
#                        inclinato di -21° su Y (la cima verso -X), appoggiato al risvolto del sacco.
#                        COME SI STACCA: si sgancia dal carrello tenendo la posizione nel mondo, si fa scorrere di
#                        +0,35 m lungo il suo Z locale (esce dal secchio) e poi si porta in mano; il manico è l'oggetto utile
#   B12_Secchio          secchio tondo blu Ø 0,40 m, h 0,35 m (0,40 con il manico), con il manico di filo d'acciaio
#                        abbassato all'indietro
#                        (fuso, non si muove)
#   B12_Cartello         cartello giallo a cavalletto "PAVIMENTO BAGNATO", 0,31 × 0,31 m, h 0,61 m: due pannelli con la
#                        maniglia forata in cima, il triangolo con l'omino che scivola su tutte e due le facce, la scritta
#                        solo davanti (-Y)
#   Biancheria e sacchi che si prendono (origine al centro della faccia di sotto; il gioco dà un pezzo alla volta):
#   B12_PilaTeli_1…3     figlie dello scaffale degli asciugamani: le tre pile di teli doccia sul ripiano in basso
#   B12_PilaAsciugamani_1…10  le pile di asciugamani: 1–4 sul secondo ripiano, 5–6 sul terzo (a destra), 7–10 sul quarto
#   B12_Arrotolati       gli asciugamani arrotolati a piramide sul terzo ripiano, a sinistra
#   B12_Sacchi_1, _2     figli dello scaffale delle pulizie: i rotoli di sacchi neri (1 sul secondo ripiano, 2 sul quarto)
#   B12_Sacco            figlio del carrello: il sacco nero appeso all'anello giallo. Origine nel punto d'aggancio, al
#                        centro dell'anello; si sgancia e si porta via
import math
import bpy, bmesh
from mathutils import Matrix, Vector
import comune as C

NOME = 'B12-asciugamani-pulizie'

C.colori({
    'b12_sapone': ('#F2B7AE', 0.50, 0),
    'b12_spugna': ('#F5D658', 0.95, 0),
    'b12_rosa':   ('#EC9DB6', 0.40, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva: per tubetti, ganci e cavi piccoli (un terzo dei triangoli)."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 2
    cu.use_fill_caps = True
    sp = cu.splines.new('BEZIER')
    sp.bezier_points.add(len(punti) - 1)
    for bp, p in zip(sp.bezier_points, punti):
        bp.co = p
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
    cu.resolution_u = passi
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


def _scritta(nome, s, alto, spessore, loc, rot, mat, grassetto=0.0012, ris=3, spazio=1.0):
    """Come C.testo, ma con le curve delle lettere più rade (circa la metà dei triangoli) e la spaziatura regolabile."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.space_character = spazio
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


def _oggetto(nome, bm, mats, loc=(0, 0, 0), rot=(0, 0, 0), smussa=0.0, seg=1):
    """Come C._oggetto, ma con più materiali (le facce hanno già il loro material_index)."""
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(C.materiale(m))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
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


def _lastra(nome, punti, y0, y1, mat, smussa=0.0, seg=1):
    """Lastra con il contorno nel piano XZ [(x, z), ...], spessa da y0 a y1."""
    bm = bmesh.new()
    a = [bm.verts.new((x, y0, z)) for x, z in punti]
    b = [bm.verts.new((x, y1, z)) for x, z in punti]
    bm.faces.new(a)
    bm.faces.new(list(reversed(b)))
    n = len(punti)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


def _anello(bm, hx, hy, rc, z, n):
    """Rettangolo con gli angoli arrotondati alla quota z (come in B9)."""
    pts = []
    for k, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        cx, cy = sx * (hx - rc), sy * (hy - rc)
        for i in range(n + 1):
            a = math.pi / 2 * (k + i / n)
            pts.append(bm.verts.new((cx + rc * math.cos(a), cy + rc * math.sin(a), z)))
    return pts


def _guscio(nome, hx, hy, rc, profilo, mat, loc=(0, 0, 0), n=3, smussa=0.0):
    """Guscio rettangolare con gli angoli tondi (secchi, vaschette, sacchi): profilo = [(rientro, z), ...] dal fondo
    esterno, su per il fuori, l'orlo e giù per il dentro. Il primo e l'ultimo anello si chiudono con un fondo piatto."""
    bm = bmesh.new()
    anelli = [_anello(bm, hx - d, hy - d, max(0.004, rc - d), z, n) for d, z in profilo]
    for A, B in zip(anelli, anelli[1:]):
        for i in range(len(A)):
            j = (i + 1) % len(A)
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bm.faces.new(anelli[0])
    bm.faces.new(anelli[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, loc, (0, 0, 0), smussa, 1)


def _toro(nome, R, r, loc, mat, rot=(0, 0, 0), seg=20, seg_tubo=4):
    """Come C.toro, ma con meno facce attorno al tubo (anelli sottili)."""
    bm = bmesh.new()
    anelli = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        anelli.append([bm.verts.new(((R + r * math.cos(2 * math.pi * j / seg_tubo)) * math.cos(a), (R + r * math.cos(2 * math.pi * j / seg_tubo)) * math.sin(a),
                                     r * math.sin(2 * math.pi * j / seg_tubo))) for j in range(seg_tubo)])
    for i in range(seg):
        A, B = anelli[i], anelli[(i + 1) % seg]
        for j in range(seg_tubo):
            bm.faces.new((A[j], B[j], B[(j + 1) % seg_tubo], A[(j + 1) % seg_tubo]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, loc, rot, 0, 1)


def _sposta(pezzi, M):
    """Applica la matrice M ai pezzi già costruiti (per montare un gruppo inclinato o girato)."""
    bpy.context.view_layer.update()
    for o in pezzi:
        o.matrix_world = M @ o.matrix_world


def _ruota(nome, x, y, r, p, zt):
    """Ruota piroettante (come in E4): perno, forcella, ruota che gira su Y e mozzo."""
    p.append(C.cil(nome + '_perno', 0.012, zt - 2 * r + 0.01, (x, y, 2 * r + (zt - 2 * r) / 2), 'ferro_medio', seg=8))
    p.append(C.box(nome + '_forcella', (0.024, 2 * r * 0.9, 0.03), (x - r * 0.35, y, 2 * r + 0.005), 'ferro_medio', smussa=0.006, seg=1))
    p.append(C.cil(nome, r, 0.03, (x - r * 0.35, y, r), 'gomma_nera', asse='Y', smussa=0.008, seg=12))
    p.append(C.cil(nome + '_mozzo', r * 0.45, 0.034, (x - r * 0.35, y, r), 'plastica_grigia', asse='Y', seg=8))


# ---------------------------------------------------------------- scaffali (lo stesso montaggio di G4)
def _struttura(L, P, H, piani, p):
    """Montanti di angolare zincato, ripiani grigi con l'orlo davanti, traversi sui fianchi e due piatti a croce dietro."""
    yf, yb = -P / 2, P / 2
    for x in (-L / 2 + 0.02, L / 2 - 0.02):
        for y in (yf + 0.02, yb - 0.02):
            p.append(C.box_da(f'montante{x}{y}', (x - 0.02, y - 0.02, 0.012), (x + 0.02, y + 0.02, H), 'acciaio_zincato', smussa=0.006, seg=1))
            p.append(C.box_da(f'piedino{x}{y}', (x - 0.028, y - 0.028, 0), (x + 0.028, y + 0.028, 0.015), 'gomma_nera', smussa=0.004, seg=1))
        for z in (0.28, H - 0.3):
            p.append(C.box_da(f'traverso{x}{z}', (x - 0.012, yf + 0.04, z), (x + 0.012, yb - 0.04, z + 0.03), 'acciaio_zincato', smussa=0))
    for z in piani:
        p.append(C.box_da(f'ripiano{z}', (-L / 2 + 0.04, yf + 0.01, z - 0.025), (L / 2 - 0.04, yb - 0.01, z), 'grigio_armadio', smussa=0.006, seg=1))
        p.append(C.box_da(f'orlo{z}', (-L / 2 + 0.04, yf, z - 0.05), (L / 2 - 0.04, yf + 0.02, z + 0.005), 'grigio_armadio', smussa=0.006, seg=1))
    # croce di controvento: due piatti dietro
    dx, dz = L - 0.12, H - 0.3
    lung, ang = math.hypot(dx, dz), math.atan2(dz, dx)
    for k, s in enumerate((-1, 1)):
        p.append(C.box(f'croce{k}', (lung, 0.005, 0.03), (0, yb - 0.016 - 0.006 * k, 0.15 + dz / 2), 'acciaio_zincato', smussa=0, rot=(0, s * ang, 0)))


# ---------------------------------------------------------------- asciugamani
def _asciugamano(nome, larg, prof, alto, stoffa, balza, loc, rz=0.0):
    """Asciugamano piegato: lastra lunga X con la piega davanti (-Y) tonda e le due estremità smussate (morbido,
    non un libro); sulla piega la balza colorata."""
    r = alto / 2
    n = 5
    pts = []
    for i in range(n + 1):                      # piega davanti: mezzo cerchio da sopra a sotto
        a = math.pi / 2 + math.pi * i / n
        pts.append((-prof / 2 + r + r * math.cos(a), r * math.sin(a)))
    pts += [(prof / 2, -r * 0.85), (prof / 2, r * 0.85)]      # dietro, i bordi
    e = min(0.032, larg * 0.1)                  # smusso delle estremità
    ky = 1 - 1.4 * e / prof
    bm = bmesh.new()
    anelli = []
    for x, ky_, kz in ((-larg / 2, ky, 0.5), (-larg / 2 + e, 1, 1), (larg / 2 - e, 1, 1), (larg / 2, ky, 0.5)):
        anelli.append([bm.verts.new((x, y * ky_, z * kz)) for y, z in pts])
    m = len(pts)
    for A, B in zip(anelli, anelli[1:]):
        for i in range(m):
            j = (i + 1) % m
            f = bm.faces.new((A[i], A[j], B[j], B[i]))
            f.material_index = 1 if i == n // 2 else 0
    bm.faces.new(anelli[0])
    bm.faces.new(list(reversed(anelli[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _oggetto(nome, bm, [stoffa, balza], loc, (0, 0, rz))


def _pila(nome, x, y, z, larg, prof, alto, n, colori, p):
    """Pila di asciugamani piegati, un po' storta come le pile vere; colori = [(stoffa, balza), ...] dal basso."""
    for k in range(n):
        stoffa, balza = colori[k % len(colori)]
        dx = 0.009 * ((k * 7) % 3 - 1)
        dy = 0.007 * ((k * 5) % 3 - 1)
        rz = math.radians(((k * 11) % 5 - 2) * 1.4)
        p.append(_asciugamano(f'{nome}{k}', larg - 0.01 * (k % 2), prof, alto, stoffa, balza,
                              (x + dx, y + dy, z + alto / 2 + k * alto * 0.96), rz))


def _arrotolato(nome, r, lung, loc, stoffa, p):
    """Asciugamano arrotolato, con la spirale che si vede davanti (-Y)."""
    x, y, z = loc
    prof = [(0, -lung / 2), (r * 0.7, -lung / 2), (r, -lung / 2 + r * 0.35), (r, lung / 2 - r * 0.35), (r * 0.7, lung / 2), (0, lung / 2)]
    p.append(C.tornio(nome, prof, (x, y, z), stoffa, seg=10, rot=(math.pi / 2, 0, 0)))
    p.append(C.cil(nome + '_spirale', r * 0.62, 0.008, (x + r * 0.06, y - lung / 2 + 0.002, z + r * 0.05), stoffa, asse='Y', seg=10))


AL, AP = 1.70, 0.45                    # scaffale degli asciugamani
APIANI = (0.10, 0.45, 0.80, 1.15, 1.50)
BIANCO = ('lenzuolo', 'azzurro')
ARANCIO = ('stoffa_arancio', 'lenzuolo')


def _asciugamani():
    p = []
    _struttura(AL, AP, APIANI[-1], APIANI, p)
    yf = -AP / 2
    pile = []

    def pila(nome, x, z, *arg):
        """Una pila = un oggetto a parte, con l'origine al centro della sua base."""
        q = []
        _pila('pezzo_' + nome, x, 0.0, z, *arg, q)
        pile.append(C.unisci(nome, q, (x, 0.0, z)))
    # in basso: teli doccia grandi
    for j, col in enumerate(([BIANCO], [BIANCO], [ARANCIO])):
        pila(f'B12_PilaTeli_{j + 1}', -0.54 + j * 0.54, APIANI[0], 0.46, 0.34, 0.066, 4 - (j == 1), col)
    # secondo: asciugamani da mano
    for j, col in enumerate(([BIANCO], [BIANCO], [ARANCIO, ARANCIO, BIANCO], [BIANCO])):
        pila(f'B12_PilaAsciugamani_{j + 1}', -0.6 + j * 0.4, APIANI[1], 0.33, 0.3, 0.056, 5 - (j == 3) * 2, col)
    # terzo: arrotolati a piramide a sinistra, due pile a destra
    r, z = 0.062, APIANI[2]
    q = []
    for k in range(4):
        _arrotolato(f'rotolo{k}', r, 0.3, (-0.74 + r + k * 2 * r, -0.02, z + r), ARANCIO[0] if k == 2 else BIANCO[0], q)
    for k in range(3):
        _arrotolato(f'rotolo_su{k}', r, 0.3, (-0.74 + 2 * r + k * 2 * r, -0.02, z + 3 * r * 0.95), BIANCO[0], q)
    pile.append(C.unisci('B12_Arrotolati', q, (-0.74 + 4 * r, -0.02, z)))
    for j, col in enumerate(([BIANCO], [BIANCO, ARANCIO])):
        pila(f'B12_PilaAsciugamani_{j + 5}', 0.2 + j * 0.42, z, 0.36, 0.3, 0.058, 5 - j, col)
    # quarto: ancora pile, una quasi finita
    for j, (col, n) in enumerate((([BIANCO], 4), ([ARANCIO], 4), ([BIANCO], 2), ([BIANCO], 5))):
        pila(f'B12_PilaAsciugamani_{j + 7}', -0.6 + j * 0.4, APIANI[3], 0.33, 0.3, 0.056, n, col)
    # cartellino in cima, sull'orlo dell'ultimo ripiano
    zc = APIANI[-1]
    p.append(C.box_da('cartellino', (-0.34, yf - 0.014, zc - 0.035), (0.34, yf - 0.002, zc + 0.11), 'blu_agenti', smussa=0.006, seg=1))
    p.append(_scritta('cartellino_scritta', 'ASCIUGAMANI', 0.072, 0.004, (0, yf - 0.016, zc + 0.037), (math.pi / 2, 0, 0), 'bianco_smalto', grassetto=0.0018, spazio=1.12))
    scaffale = C.unisci('B12_Asciugamani', p, (0, 0, 0))
    for o in pile:
        C.figlio(o, scaffale)
    return scaffale, pile


# ---------------------------------------------------------------- scaffale delle pulizie
PL, PP, PH = 1.80, 0.40, 1.80
PPIANI = (0.10, 0.52, 0.94, 1.36, 1.78)


def _flacone(nome, x, y, z, r, h, tappo, etichetta, p, corpo='plastica_bianca'):
    """Flacone di detersivo generico (come in G4): corpo bianco, tappo ed etichetta colorati."""
    prof = [(0, z), (r * 0.9, z), (r, z + 0.01), (r, z + h * 0.68), (r * 0.7, z + h * 0.84), (r * 0.36, z + h * 0.88), (r * 0.36, z + h)]
    p.append(C.tornio(nome, prof, (x, y, 0), corpo, seg=10))
    p.append(C.cil(nome + '_tappo', r * 0.42, h * 0.12, (x, y, z + h + h * 0.05), tappo, seg=10))
    p.append(C.cil(nome + '_etichetta', r * 1.03, h * 0.3, (x, y, z + h * 0.38), etichetta, seg=10))


def _tanica(nome, x, y, z, tappo, etichetta, p):
    """Tanica bianca con il manico (come in G4)."""
    w, d, h = 0.2, 0.13, 0.28
    p.append(C.box_da(nome, (x - w / 2, y - d / 2, z), (x + w / 2, y + d / 2, z + h), 'plastica_bianca', smussa=0.025, seg=2))
    p.append(C.box_da(nome + '_etichetta', (x - w / 2 + 0.025, y - d / 2 - 0.004, z + 0.05), (x + w / 2 - 0.025, y - d / 2 + 0.01, z + 0.18), etichetta, smussa=0))
    p.append(C.box_da(nome + '_manico', (x - 0.02, y - 0.022, z + h), (x + w / 2 - 0.02, y + 0.022, z + h + 0.05), 'plastica_bianca', smussa=0.012, seg=1))
    p.append(C.cil(nome + '_tappo', 0.025, 0.04, (x - w / 2 + 0.045, y, z + h + 0.02), tappo, seg=10))


def _pacco_carta(nome, x, y, z, p, colonne=3, righe=2, r=0.055, prof=0.22):
    """Pacco di rotoli di carta igienica coricati, con il buco dell'anima davanti e la fascia stampata."""
    for i in range(colonne):
        for j in range(righe):
            cx, cz = x + (i - (colonne - 1) / 2) * 2 * r, z + r + j * 2 * r
            p.append(C.cil(f'{nome}_rotolo{i}{j}', r, prof, (cx, y, cz), 'carta', asse='Y', seg=10))
            p.append(C.cil(f'{nome}_anima{i}{j}', 0.022, 0.004, (cx, y - prof / 2 - 0.001, cz), 'cartone', asse='Y', seg=8))
            p.append(C.cil(f'{nome}_buco{i}{j}', 0.014, 0.004, (cx, y - prof / 2 - 0.0025, cz), 'ferro_scuro', asse='Y', seg=8))
    w = colonne * 2 * r
    if righe > 1:
        p.append(C.box_da(f'{nome}_fascia', (x - w / 2 - 0.003, y - prof / 2 - 0.004, z + 2 * r - 0.024), (x + w / 2 + 0.003, y + prof / 2 + 0.003, z + 2 * r + 0.024), 'plastica_blu', smussa=0))
    # maniglia di film sopra il pacco
    p.append(C.box_da(f'{nome}_maniglia', (x - 0.05, y - 0.012, z + righe * 2 * r), (x + 0.05, y + 0.012, z + righe * 2 * r + 0.05), 'plastica_blu', smussa=0.01, seg=1))


def _scatola_saponi(nome, x, y, z, p):
    """Scatola di cartone aperta, piena di saponette rosa."""
    w, d, h = 0.36, 0.26, 0.13
    p.append(_guscio(nome, w / 2, d / 2, 0.006, [(0, 0), (0, h), (0.006, h), (0.006, 0.006)], 'cartone', (x, y, z), n=1))
    # alette aperte: quella dietro dritta, quella davanti ribaltata in avanti
    p.append(C.box(f'{nome}_aletta_d', (w - 0.01, 0.004, 0.11), (x, y + d / 2 + 0.019, z + h + 0.052), 'cartone', smussa=0, rot=(math.radians(-20), 0, 0)))
    p.append(C.box(f'{nome}_aletta_a', (w - 0.01, 0.004, 0.11), (x, y - d / 2 - 0.048, z + h + 0.028), 'cartone', smussa=0, rot=(math.radians(60), 0, 0)))
    for i in range(4):
        for j in range(2):
            p.append(C.box(f'{nome}_sapone{i}{j}', (0.078, 0.108, 0.034), (x - 0.13 + i * 0.087, y - 0.058 + j * 0.116, z + h - 0.022), 'b12_sapone', smussa=0.012, seg=1, rot=(0, 0, math.radians(((i + j) % 3 - 1) * 4))))


def _spugne(nome, x, y, z, n, p):
    """Pila di spugne gialle con lo strato verde abrasivo."""
    for k in range(n):
        rz = math.radians(((k * 7) % 5 - 2) * 5)
        zz = z + k * 0.042
        dx = 0.006 * ((k * 3) % 3 - 1)
        p.append(C.box(f'{nome}{k}', (0.12, 0.08, 0.032), (x + dx, y, zz + 0.016), 'b12_spugna', smussa=0.008, seg=1, rot=(0, 0, rz)))
        p.append(C.box(f'{nome}_verde{k}', (0.12, 0.08, 0.009), (x + dx, y, zz + 0.0365), 'stoffa_verde', smussa=0, rot=(0, 0, rz)))


def _sacchi(nome, x, y, z, p):
    """Tre rotoli di sacchi neri coricati, con la fascetta di carta."""
    r = 0.046
    for k, (dy, dz) in enumerate(((-0.05, 0), (0.05, 0), (0.0, 0.086))):
        p.append(C.cil(f'{nome}{k}', r, 0.27, (x, y + dy, z + r + dz), 'plastica_nera', asse='X', seg=10))
        p.append(C.cil(f'{nome}_fascetta{k}', r + 0.002, 0.07, (x, y + dy, z + r + dz), 'carta', asse='X', seg=10))


def _pulizie():
    p = []
    sacchi = []
    _struttura(PL, PP, PH, PPIANI, p)
    z = PPIANI[0]
    _pacco_carta('pacco0', -0.6, 0.0, z, p)
    _pacco_carta('pacco1', -0.22, 0.02, z, p)
    p.append(C.box_da('scatolone', (0.12, -0.15, z), (0.66, 0.16, z + 0.27), 'cartone', smussa=0.01, seg=1))
    p.append(C.box_da('scatolone_nastro', (0.36, -0.155, z + 0.2), (0.42, 0.165, z + 0.275), 'plastica_bianca', smussa=0))
    z = PPIANI[1]
    _scatola_saponi('saponi', -0.52, 0.01, z, p)
    _spugne('spugna', -0.06, -0.02, z, 6, p)
    _spugne('spugna_b', 0.1, 0.03, z, 4, p)
    q = []
    _sacchi('sacchi', 0.52, 0.0, z, q)
    sacchi.append(C.unisci('B12_Sacchi_1', q, (0.52, 0.0, z)))
    z = PPIANI[2]
    flaconi = (('plastica_blu', 'plastica_blu'), ('plastica_rossa', 'plastica_rossa'), ('plastica_verde', 'plastica_verde'),
               ('plastica_gialla', 'plastica_gialla'), ('plastica_blu', 'azzurro'))
    for k, (tp, et) in enumerate(flaconi):
        _flacone(f'flacone{k}', -0.72 + k * 0.15, 0.0 + 0.03 * (k % 2), z, 0.058, 0.29, tp, et, p)
    _tanica('tanica', 0.15, 0.0, z, 'plastica_rossa', 'plastica_rossa', p)
    _tanica('tanica_b', 0.42, 0.03, z, 'plastica_gialla', 'plastica_gialla', p)
    z = PPIANI[3]
    _pacco_carta('pacco2', -0.55, 0.0, z, p, colonne=4, righe=2)
    q = []
    _sacchi('sacchi_b', 0.12, 0.0, z, q)
    sacchi.append(C.unisci('B12_Sacchi_2', q, (0.12, 0.0, z)))
    z = PPIANI[4]
    p.append(C.box_da('scatola_alta0', (-0.75, -0.14, z), (-0.25, 0.15, z + 0.17), 'cartone', smussa=0.01, seg=1))
    p.append(C.box_da('scatola_alta1', (0.2, -0.12, z), (0.62, 0.14, z + 0.13), 'cartone', smussa=0.01, seg=1))
    scaffale = C.unisci('B12_ScaffalePulizie', p, (0, 0, 0))
    for o in sacchi:
        C.figlio(o, scaffale)
    return scaffale, sacchi


# ---------------------------------------------------------------- carrello delle pulizie
RX, RY = 0.375, 0.25           # metà dell'ingombro
ZB = 0.175                     # orlo della base
XS, YS, ZS = 0.19, -0.03, 0.455   # centro e orlo del secchio
PERNO = (0.19, 0.17, 0.61)     # cerniera della leva dello strizzatore
XB0, XB1, YB, ZH = -0.345, -0.035, 0.215, 0.80   # telaio del sacco: tubi e quota dell'anello
RISV = 0.026                   # il risvolto del sacco sporge così dai tubi
BM = Vector((0.15, -0.11, 0.425))    # fondo del manico del mocio, sopra la pinza


def _spruzzino(nome, x, y, z, corpo, testa, rz, p):
    """Flacone spray: corpo tondo, ghiera, testa con l'ugello e il grilletto (l'ugello guarda verso -Y prima di girarlo)."""
    q = []
    r = 0.034
    q.append(C.tornio(nome, [(0, 0), (r * 0.9, 0), (r, 0.01), (r, 0.13), (r * 0.78, 0.16), (0.015, 0.172), (0.015, 0.185)], (0, 0, 0), corpo, seg=10))
    q.append(C.cil(nome + '_ghiera', 0.019, 0.024, (0, 0, 0.195), testa, seg=10))
    q.append(C.box(nome + '_testa', (0.03, 0.075, 0.036), (0, -0.016, 0.224), testa, smussa=0.009, seg=1))
    q.append(C.cil(nome + '_ugello', 0.008, 0.016, (0, -0.058, 0.228), 'plastica_nera', asse='Y', seg=8))
    q.append(C.box(nome + '_grilletto', (0.016, 0.014, 0.05), (0, -0.042, 0.19), testa, smussa=0.005, seg=1, rot=(math.radians(14), 0, 0)))
    _sposta(q, Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, 'Z'))
    p += q


def _carrello():
    p = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            _ruota(f'ruota{sx}{sy}', sx * 0.3, sy * 0.18, 0.045, p, zt=0.125)
    # base: vasca grigia con il bordo rialzato
    p.append(_guscio('base', RX, RY, 0.06, [(0.014, 0.122), (0.0, 0.135), (0.0, ZB), (0.014, ZB), (0.018, 0.15)], 'plastica_grigia'))
    p.append(C.box_da('paracolpi', (-RX - 0.006, -RY - 0.006, 0.135), (RX + 0.006, RY + 0.006, 0.16), 'gomma_nera', smussa=0.012, seg=1))
    # secchio giallo con l'acqua
    p.append(_guscio('secchio', 0.17, 0.19, 0.045, [(0.022, 0.15), (0.0, ZS - 0.022), (-0.012, ZS - 0.016), (-0.012, ZS), (0.01, ZS), (0.032, 0.165)], 'plastica_gialla', (XS, YS, 0)))
    # l'acqua ha i fianchi 4 mm dentro la plastica del secchio (spessa un centimetro): a 0,6 mm dalla parete di dentro
    # il velo d'acqua e il giallo si contendevano i pixel
    p.append(_guscio('acqua', 0.17, 0.19, 0.045, [(0.0253, 0.2), (0.0125, 0.37)], 'acqua', (XS, YS, 0)))
    # strizzatore: cestello grigio sulla metà dietro del secchio, staffe sull'orlo, orecchie e perno della leva
    p.append(_guscio('cestello', 0.11, 0.09, 0.03, [(0.045, 0.40), (0.0, 0.60), (0.012, 0.60), (0.05, 0.415)], 'plastica_grigia', (XS, 0.08, 0)))
    for s in (-1, 1):
        xa, xb = sorted((XS + s * 0.17, XS + s * 0.075))
        p.append(C.box_da(f'staffa{s}', (xa - 0.012 * (s < 0), 0.03, ZS), (xb + 0.012 * (s > 0), 0.13, ZS + 0.02), 'plastica_grigia', smussa=0.006, seg=1))
        xg = XS + s * 0.188
        p.append(C.box_da(f'gancio{s}', (xg - 0.007, 0.03, ZS - 0.05), (xg + 0.007, 0.13, ZS + 0.02), 'plastica_grigia', smussa=0.004, seg=1))
        xo = PERNO[0] + s * 0.1
        p.append(C.box_da(f'orecchia{s}', (xo - 0.012, PERNO[1] - 0.03, 0.55), (xo + 0.012, PERNO[1] + 0.025, PERNO[2] + 0.025), 'plastica_grigia', smussa=0.008, seg=1))
    p.append(C.cil('perno', 0.009, 0.23, PERNO, 'ferro_medio', asse='X', seg=8))
    # telaio del sacco: quattro tubi (quelli dietro salgono a reggere la vaschetta) e l'anello
    for x in (XB0, XB1):
        for sy in (-1, 1):
            zt = 0.985 if sy > 0 else ZH
            p.append(C.cil(f'montante{x}{sy}', 0.012, zt - ZB, (x, sy * YB, (zt + ZB) / 2), 'ferro_medio', seg=10))
    for sy in (-1, 1):
        p.append(C.cil(f'anello_lungo{sy}', 0.012, XB1 - XB0, ((XB0 + XB1) / 2, sy * YB, ZH), 'plastica_gialla', asse='X', seg=10))
    for x in (XB0, XB1):
        p.append(C.cil(f'anello_corto{x}', 0.012, 2 * YB, (x, 0, ZH), 'plastica_gialla', asse='Y', seg=10))
    # sacco nero: pancia sotto l'anello, risvolto sopra i tubi, dentro aperto (a parte: si sgancia)
    hx, hy = (XB1 - XB0) / 2, YB
    sacco = _guscio('sacco', hx, hy, 0.05, [(0.075, 0.19), (0.032, 0.235), (0.021, 0.42), (0.018, 0.6), (0.016, 0.70), (-RISV, 0.70), (-RISV, ZH),
                                           (-0.014, ZH + 0.022), (0.014, ZH + 0.022), (0.016, ZH - 0.03), (0.03, 0.6)], 'plastica_nera', ((XB0 + XB1) / 2, 0, 0))
    sacco = C.unisci('B12_Sacco', [sacco], ((XB0 + XB1) / 2, 0, ZH))
    # vaschetta gialla in alto, dietro, con tre spruzzini
    xv, yv, hvx, hvy = (XB0 + XB1) / 2, 0.13, 0.18, 0.105
    p.append(_guscio('vaschetta', hvx, hvy, 0.03, [(0.01, 0.985), (0.0, 1.065), (0.009, 1.065), (0.016, 0.995)], 'plastica_gialla', (xv, yv, 0)))
    for k, (corpo, testa, rz) in enumerate((('azzurro', 'plastica_bianca', 20), ('plastica_verde', 'plastica_bianca', -10), ('b12_rosa', 'plastica_rossa', 35))):
        _spruzzino(f'spruzzino{k}', xv - 0.11 + k * 0.11, yv + 0.005 * (k % 2), 0.996, corpo, testa, math.radians(rz), p)
    carrello = C.unisci('B12_Carrello', p, (0, 0, 0))
    C.figlio(sacco, carrello)
    return carrello, sacco


def _leva():
    q = []
    px, py, pz = PERNO
    q.append(C.cil('boccola', 0.016, 0.17, PERNO, 'plastica_grigia', asse='X', seg=10))
    # paletta: alzata sta in piedi dietro il cestello; abbassata schiaccia il mocio
    q.append(C.box_da('paletta', (px - 0.08, py - 0.013, pz + 0.008), (px + 0.08, py + 0.005, pz + 0.165), 'plastica_grigia', smussa=0.008, seg=1))
    for k in range(3):
        x = px - 0.05 + k * 0.05
        q.append(C.box_da(f'nervatura{k}', (x - 0.006, py - 0.02, pz + 0.02), (x + 0.006, py - 0.012, pz + 0.155), 'plastica_grigia', smussa=0.003, seg=1))
    # braccio e impugnatura nera
    z0, z1 = pz + 0.15, pz + 0.43
    q.append(C.cil('braccio', 0.013, z1 - z0, (px, py - 0.004, (z0 + z1) / 2), 'ferro_medio', seg=10))
    q.append(C.cil('impugnatura', 0.02, 0.15, (px, py - 0.004, z1), 'plastica_nera', asse='X', smussa=0.008, seg=10))
    return C.unisci('B12_Leva', q, PERNO)


LM = 1.25                      # manico del mocio


def _mocio():
    """Mocio costruito dritto lungo Z con l'origine al centro del manico."""
    q = []
    q.append(C.cil('manico', 0.012, LM, (0, 0, 0), 'alluminio', seg=10))
    q.append(C.cil('impugnatura', 0.016, 0.17, (0, 0, LM / 2 - 0.085), 'plastica_blu', smussa=0.006, seg=10))
    q.append(C.toro('occhiello', 0.018, 0.005, (0, 0, LM / 2 + 0.016), 'plastica_blu', rot=(math.pi / 2, 0, 0), seg=10))
    zb = -LM / 2
    q.append(C.cil('ghiera', 0.019, 0.05, (0, 0, zb + 0.015), 'plastica_blu', seg=10))
    q.append(C.box('pinza', (0.15, 0.05, 0.04), (0, 0, zb - 0.025), 'plastica_blu', smussa=0.012, seg=1))
    q.append(C.cil('vite', 0.012, 0.03, (0.0, -0.035, zb - 0.025), 'plastica_gialla', asse='Y', seg=8))
    # frange: otto cordoni di cotone appesi sotto la pinza, un po' aperti
    lf = 0.2
    for i, x0 in enumerate((-0.06, -0.02, 0.02, 0.06)):
        for j, y0 in enumerate((-0.014, 0.014)):
            v = Vector((x0 * 1.3, y0 * 3.5, -1)).normalized()
            top = Vector((x0, y0, zb - 0.04))
            o = C.cil(f'frangia{i}{j}', 0.016, lf, tuple(top + v * lf / 2), 'lenzuolo', seg=8)
            o.rotation_mode = 'QUATERNION'
            o.rotation_quaternion = Vector((0, 0, -1)).rotation_difference(v)
            q.append(o)
    return C.unisci('B12_Mocio', q, (0, 0, 0))


# ---------------------------------------------------------------- secchio tondo
def _secchio():
    p = []
    prof = [(0.166, 0.0), (0.194, 0.315), (0.203, 0.315), (0.203, 0.345), (0.189, 0.345), (0.185, 0.33), (0.157, 0.022)]
    p.append(C.tornio('secchio', prof, (0, 0, 0), 'plastica_blu', seg=20))
    p.append(_toro('rinforzo', 0.1885, 0.0045, (0, 0, 0.245), 'plastica_blu', seg=20, seg_tubo=4))
    # orecchie del manico e manico di filo, abbassato all'indietro sull'orlo
    zp = 0.295
    for s in (-1, 1):
        p.append(C.box(f'orecchia{s}', (0.024, 0.05, 0.05), (s * 0.198, 0, zp), 'plastica_blu', smussa=0.008, seg=1))
        p.append(C.cil(f'ribattino{s}', 0.009, 0.012, (s * 0.212, 0, zp), 'acciaio_anello', asse='X', seg=8))
    R, phi = 0.212, math.radians(64)
    arco = [(R * math.cos(t), R * math.sin(t) * math.sin(phi), zp + R * math.sin(t) * math.cos(phi)) for t in [math.radians(a) for a in range(0, 181, 30)]]
    p.append(_tubo('manico', arco, 0.0055, 'acciaio_anello', passi=2))
    o = C.cil('presa', 0.015, 0.11, (0, R * math.sin(phi), zp + R * math.cos(phi)), 'plastica_nera', asse='X', smussa=0.005, seg=10)
    p.append(o)
    return C.unisci('B12_Secchio', p, (0, 0, 0))


# ---------------------------------------------------------------- cartello "pavimento bagnato"
CL, CW0, CW1, CT = 0.62, 0.30, 0.27, 0.014     # pannello: lungo, largo giù e su, spessore
CA = math.radians(13)                            # apertura di ciascun pannello dalla verticale


def _sagoma(rc=0.05, n=3):
    """Contorno del pannello nel suo piano (u, v): v = 0 in cima alla cerniera, v = -CL in fondo."""
    pts = [(-CW0 / 2, -CL), (CW0 / 2, -CL)]
    for cx, a0 in ((CW1 / 2 - rc, 0.0), (-CW1 / 2 + rc, math.pi / 2)):
        for i in range(n + 1):
            t = a0 + math.pi / 2 * i / n
            pts.append((cx + rc * math.cos(t), -rc - 0.004 + rc * math.sin(t)))
    return pts


def _triangolo(s, cu, cv, rc, n=2):
    """Triangolo equilatero con la punta in su e gli angoli tondi: lato s, baricentro (cu, cv)."""
    d = s / math.sqrt(3) - 2 * rc
    pts = []
    for ang in (90, 210, 330):
        a = math.radians(ang)
        ccx, ccz = cu + d * math.cos(a), cv + d * math.sin(a)
        for i in range(n + 1):
            t = a - math.radians(60) + math.radians(120) * i / n
            pts.append((ccx + rc * math.cos(t), ccz + rc * math.sin(t)))
    return pts


def _pittogramma(nome, verso, vc):
    """Triangolo di pericolo con l'omino che scivola, sulla faccia del pannello (verso -1: davanti, +1: dietro)."""
    q = []
    y = verso * CT                                  # faccia del pannello
    s = 0.27
    q.append(_lastra(nome + '_bordo', _triangolo(s, 0, vc, 0.018), y, y + verso * 0.003, 'inchiostro'))
    q.append(_lastra(nome + '_dentro', _triangolo(s - 0.06, 0, vc, 0.008), y + verso * 0.003, y + verso * 0.005, 'plastica_gialla'))
    yo = y + verso * 0.006
    m = -verso                                      # dietro l'omino si guarda allo specchio: così si legge uguale

    def P(u, v):
        return (m * u, yo, vc + v)
    # omino che cade all'indietro: un piede scivola in avanti, l'altra gamba piegata, le braccia per aria
    q.append(C.cil(nome + '_testa', 0.0145, 0.008, P(-0.03, 0.037), 'inchiostro', asse='Y', seg=12))
    q.append(_tubo(nome + '_busto', [P(0.01, -0.01), P(-0.017, 0.019)], 0.0105, 'inchiostro', passi=1))
    q.append(_tubo(nome + '_gamba_scivola', [P(0.01, -0.01), P(0.037, -0.004), P(0.061, -0.002)], 0.0078, 'inchiostro', passi=1))
    q.append(_tubo(nome + '_gamba_piegata', [P(0.01, -0.01), P(0.026, -0.029), P(0.001, -0.036)], 0.0078, 'inchiostro', passi=1))
    q.append(_tubo(nome + '_braccio_su', [P(-0.013, 0.017), P(0.004, 0.034), P(0.015, 0.053)], 0.0065, 'inchiostro', passi=1))
    q.append(_tubo(nome + '_braccio_giu', [P(-0.016, 0.016), P(-0.04, 0.013), P(-0.052, 0.001)], 0.0065, 'inchiostro', passi=1))
    # pavimento e due schizzi sotto il piede che scivola
    q.append(_lastra(nome + '_suolo', [(-0.075, vc - 0.05), (0.075, vc - 0.05), (0.075, vc - 0.042), (-0.075, vc - 0.042)], yo - verso * 0.001, yo + verso * 0.004, 'inchiostro'))
    for k, (u, v) in enumerate(((0.072, -0.027), (0.05, -0.031))):
        q.append(C.cil(f'{nome}_goccia{k}', 0.005, 0.006, P(u, v), 'inchiostro', asse='Y', seg=8))
    return q


def _pannello(nome, verso, scritta):
    """Un pannello del cavalletto, costruito dritto nel piano XZ (cerniera in z = 0) e poi inclinato."""
    q = []
    y0, y1 = (0.0, verso * CT)
    pan = _lastra(nome, _sagoma(), min(y0, y1), max(y0, y1), 'plastica_gialla', smussa=0.004, seg=1)
    foro = C.buca(pan, nome + '_foro', (0.11, 0.1, 0.032), (0, 0, -0.062))
    q.append(pan)
    q += _pittogramma(nome + '_segnale', verso, -0.25)
    if scritta:
        yt = verso * (CT + 0.0015)
        q.append(_scritta(nome + '_scritta1', 'PAVIMENTO', 0.044, 0.003, (0, yt, -0.43), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0016, ris=2))
        q.append(_scritta(nome + '_scritta2', 'BAGNATO', 0.044, 0.003, (0, yt, -0.49), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0016, ris=2))
    # piedini di gomma agli angoli in basso
    ya, yb = sorted((0.0, verso * (CT + 0.004)))
    for s in (-1, 1):
        xa, xb = sorted((s * (CW0 / 2 + 0.003), s * (CW0 / 2 - 0.05)))
        q.append(C.box_da(f'{nome}_piede{s}', (xa, ya, -CL + 0.0005), (xb, yb, -CL + 0.03), 'gomma_nera', smussa=0))
    H = CL * math.cos(CA)
    _sposta(q + [foro], Matrix.Translation((0, 0, H)) @ Matrix.Rotation(verso * CA, 4, 'X'))
    return q


def _cartello():
    p = []
    p += _pannello('davanti', -1, True)
    p += _pannello('dietro', 1, False)
    H = CL * math.cos(CA)
    p.append(C.cil('cerniera', 0.009, CW1 - 0.06, (0, 0, H - 0.004), 'plastica_gialla', asse='X', seg=10))
    return C.unisci('B12_Cartello', p, (0, 0, 0))


# ---------------------------------------------------------------- anteprime
def _piastrelle(x0, x1, alto=2.2):
    """Parete piastrellata come in B8, davanti al muro nord (y = 0)."""
    out = [C.box_da('piastrelle', (x0, -0.012, 0), (x1, 0, alto), 'piastrella', smussa=0)]
    for k in range(1, int(alto / 0.2)):
        z = 0.2 * k
        out.append(C.box_da(f'fuga_o{k}', (x0, -0.014, z - 0.003), (x1, -0.011, z + 0.003), 'cemento', smussa=0))
    x = x0 + 0.2
    k = 0
    while x < x1 - 0.01:
        out.append(C.box_da(f'fuga_v{k}', (x - 0.003, -0.014, 0), (x + 0.003, -0.011, alto), 'cemento', smussa=0))
        x += 0.2
        k += 1
    out.append(C.box_da('coprifilo', (x0, -0.03, alto), (x1, 0, alto + 0.03), 'piastrella', smussa=0.008))
    return out


def costruisci(contorno=True):
    C.collezione('B12 Asciugamani e pulizie')
    asciugamani, pile = _asciugamani()
    pulizie, sacchi = _pulizie()
    carrello, sacco = _carrello()
    leva = _leva()
    C.figlio(leva, carrello)
    mocio = _mocio()
    # il mocio nel secchio: il manico si appoggia allo spigolo del risvolto del sacco
    angoli = []
    for K in (Vector((XB1 + RISV, BM.y, ZH)), Vector((XB1 + 0.014, BM.y, ZH + 0.022))):
        d = K - BM
        angoli.append(math.atan2(-d.x, d.z) - math.asin(0.014 / d.length))
    ang = min(angoli)
    u = Vector((-math.sin(ang), 0, math.cos(ang)))
    mocio.location = BM + u * (LM / 2)
    mocio.rotation_euler = (0, -ang, 0)
    C.figlio(mocio, carrello)
    secchio = _secchio()
    cartello = _cartello()

    cont1, cont2 = [], []
    if contorno:
        # vista 1: angolo delle docce con la parete piastrellata, una doccia di B8, lo scaffale e il cartello
        cont1 = C.plastico(-1.25, -1.75, 2.05, 0, muri=('N', 'W'), alto=2.5)
        C.collezione('Anteprima (non si esporta)')
        cont1 += _piastrelle(-1.25, 2.05)
        import b8_docce
        d1 = b8_docce._doccia()
        d1.name = 'doccia_B8'
        d1.location = (1.55, -0.014, 0)
        cont1.append(d1)
        # vista 2: lo stanzino delle pulizie
        cont2 = C.plastico(-1.35, -1.5, 1.5, 0, muri=('N', 'W'), alto=2.4)
        C.collezione('B12 Asciugamani e pulizie')
    scena1 = [asciugamani, cartello] + pile + cont1
    scena2 = [pulizie, carrello, leva, mocio, secchio, sacco] + sacchi + cont2

    def posa(vista):
        def f():
            asciugamani.location = (-0.2, -0.6, 0)
            cartello.location = (1.2, -1.3, 0)
            cartello.rotation_euler.z = math.radians(20)
            pulizie.location = (-0.4, -PP / 2 - 0.02, 0)
            carrello.location = (0.95, -0.8, 0)
            carrello.rotation_euler.z = math.radians(-12)
            secchio.location = (-0.75, -1.05, 0)
            for o in scena1:
                o.hide_render = vista not in (1, 'aperto')
            for o in scena2:
                o.hide_render = vista != 2
            if vista == 'aperto':
                # una pila di asciugamani presa (non c'è più) e una pila di teli posata per terra davanti allo scaffale
                bpy.context.view_layer.update()
                pile[4].hide_render = True
                pile[2].matrix_world = Matrix.Translation((0.55, -1.25, 0.0)) @ Matrix.Rotation(math.radians(-15), 4, 'Z')
        return f

    return {
        'nome': NOME, 'radici': [asciugamani, pulizie, carrello, secchio, cartello], 'contorno': cont1 + cont2,
        'pezzi': {'leva': leva, 'mocio': mocio, 'sacco': sacco, **{o.name: o for o in pile + sacchi}},
        'viste': [
            dict(nome='', azimut=28, quota=16, lente=50, posa=posa(1), inquadra=scena1, margine=0.96, lato=(1200, 1100)),
            dict(nome='pulizie', azimut=30, quota=16, lente=50, posa=posa(2), inquadra=scena2, margine=0.96, lato=(1200, 1100)),
            dict(nome='aperto', azimut=28, quota=16, lente=50, posa=posa('aperto'), inquadra=scena1, margine=0.96, lato=(1200, 1100)),
        ],
    }
