# G4 · Lavanderia: scaffale del pulito (divise piegate di colori diversi) e armadio dei detersivi.
# In pianta: scaffale 4,20 × 0,45 m contro il muro nord (sono due campate da 2,10 m), armadio contro il muro est.
# Le divise sono di colori diversi per chi le porta: blu i detenuti, verde e arancio i lavoranti, bianco i cuochi.
#
# Oggetti per il gioco (due radici, a terra, origine al centro dell'ingombro, davanti verso -Y):
#   G4_Scaffale    una campata 2,10 × 0,45 m, h 2,00 m; due affiancate fanno lo scaffale della pianta.
#     le pile di biancheria, figlie dello scaffale: un oggetto per pila (il gioco dà un capo alla volta), origine al
#     centro della base della pila, sul ripiano. Cinque ripiani (piano di appoggio a 0,10 / 0,50 / 0,90 / 1,30 / 1,70 m),
#     tre pile per ripiano da sinistra:
#       G4_Asciugamani_1..3       asciugamani azzurri e bianchi
#       G4_DiviseCuoco_1..3       giacche bianche e grembiuli grigi dei cuochi
#       G4_DiviseLavorante_1..3   divise da lavorante: verdi le prime due, arancio la terza
#       G4_DiviseDetenuto_1..3    divise blu dei detenuti (con qualche grigia)
#       G4_Lenzuola_1, G4_Lenzuola_2, G4_Coperte   lenzuola bianche e coperte marroni
#   G4_Armadio     armadio giallo dei detersivi 1,20 × 0,50 m, h 1,95 m, con flaconi e taniche sui ripiani.
#   G4_AntaS       figlia dell'armadio, anta sinistra: perno sulla cerniera (x = -0,60); ruota su Z da 0° a -110°.
#   G4_AntaD       figlia dell'armadio, anta destra: perno sulla cerniera (x = +0,60); ruota su Z da 0° a +110°.
import math
import bpy, bmesh
import comune as C

NOME = 'G4-scaffale-pulito'
SL, SP, SH = 2.10, 0.45, 2.00          # campata dello scaffale
PIANI = (0.1, 0.5, 0.9, 1.3, 1.7)      # quota dei ripiani (piano di appoggio)
AW, AD, AH = 1.20, 0.50, 1.95          # armadio
# nomi delle pile, ripiano per ripiano dal basso, da sinistra
NOMI_PILE = [
    ('G4_Asciugamani_1', 'G4_Asciugamani_2', 'G4_Asciugamani_3'),
    ('G4_DiviseCuoco_1', 'G4_DiviseCuoco_2', 'G4_DiviseCuoco_3'),
    ('G4_DiviseLavorante_1', 'G4_DiviseLavorante_2', 'G4_DiviseLavorante_3'),
    ('G4_DiviseDetenuto_1', 'G4_DiviseDetenuto_2', 'G4_DiviseDetenuto_3'),
    ('G4_Lenzuola_1', 'G4_Lenzuola_2', 'G4_Coperte'),
]

C.colori({'g4_interno': ('#E5D9A8', 0.60, 0)})


# ---------------------------------------------------------------- attrezzi di questo file
def _prisma(nome, punti, spessore, y, mat):
    """Lastra con il contorno nel piano XZ [(x, z), ...], spessa lungo Y dal piano y verso -Y."""
    bm = bmesh.new()
    a = [bm.verts.new((x, y, z)) for x, z in punti]
    b = [bm.verts.new((x, y - spessore, z)) for x, z in punti]
    bm.faces.new(a)
    bm.faces.new(list(reversed(b)))
    n = len(punti)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _testo_largo(nome, s, alto, spessore, loc, rot, mat, spazio=1.25):
    """Come C.testo, ma con le lettere più distanziate (in DETERSIVI le lettere I V I si attaccano)."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.space_character = spazio
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = 6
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


def _pila(nome, x, y, z, larg, prof, n, colori, alto=0.065):
    """Pila di capi piegati, un po' storta come le pile vere: un oggetto solo, origine al centro della base."""
    p = []
    for k in range(n):
        p.append(C.box(f'{nome}{k}', (larg - 0.01 * (k % 2), prof, alto), (x + 0.01 * ((k * 7) % 3 - 1), y + 0.008 * ((k * 5) % 3 - 1), z + alto / 2 + k * alto * 0.97),
                       colori[k % len(colori)], smussa=alto * 0.4, seg=2, rot=(0, 0, math.radians(((k * 11) % 5 - 2) * 1.3))))
    return C.unisci(nome, p, (x, y, z))


# ---------------------------------------------------------------- scaffale del pulito
def _scaffale():
    p = []
    yf, yb = -SP / 2, SP / 2
    for x in (-SL / 2 + 0.02, SL / 2 - 0.02):
        for y in (yf + 0.02, yb - 0.02):
            p.append(C.box_da(f'montante{x}{y}', (x - 0.02, y - 0.02, 0), (x + 0.02, y + 0.02, SH), 'acciaio_zincato', smussa=0.006))
            p.append(C.box_da(f'piedino{x}{y}', (x - 0.03, y - 0.03, 0), (x + 0.03, y + 0.03, 0.015), 'gomma_nera', smussa=0.004))
        # traversi di fianco
        for z in (0.3, 1.5):
            p.append(C.box_da(f'traverso{x}{z}', (x - 0.012, yf + 0.04, z), (x + 0.012, yb - 0.04, z + 0.03), 'acciaio_zincato', smussa=0))
    for z in PIANI + (SH - 0.03,):
        p.append(C.box_da(f'ripiano{z}', (-SL / 2 + 0.04, yf + 0.01, z - 0.025), (SL / 2 - 0.04, yb - 0.01, z), 'grigio_armadio', smussa=0.006))
        p.append(C.box_da(f'orlo{z}', (-SL / 2 + 0.04, yf, z - 0.05), (SL / 2 - 0.04, yf + 0.02, z + 0.005), 'grigio_armadio', smussa=0.006))
    # croce di controvento dietro
    for xa, xb in ((-SL / 2 + 0.05, SL / 2 - 0.05), (SL / 2 - 0.05, -SL / 2 + 0.05)):
        p.append(C.tubo(f'croce{xa}', [(xa, yb - 0.02, 0.12), (xb, yb - 0.02, SH - 0.1)], 0.007, 'acciaio_zincato', seg=6))
    # biancheria: dal basso, asciugamani, cuochi, lavoranti, detenuti, lenzuola
    righe = [
        (['azzurro', 'lenzuolo'], 4, 0.07, [('azzurro', 'lenzuolo'), ('lenzuolo',), ('azzurro',)]),
        (['bianco_smalto'], 4, 0.06, [('bianco_smalto',), ('bianco_smalto', 'stoffa_grigia'), ('stoffa_grigia',)]),
        (['stoffa_verde'], 4, 0.06, [('stoffa_verde',), ('stoffa_verde',), ('stoffa_arancio',)]),
        (['stoffa_blu'], 4, 0.06, [('stoffa_blu',), ('stoffa_blu',), ('stoffa_blu', 'stoffa_grigia')]),
        (['lenzuolo'], 4, 0.07, [('lenzuolo',), ('lenzuolo',), ('coperta',)]),
    ]
    larg = 0.56
    pile = []
    for i, (z, (_, n, alto, colonne)) in enumerate(zip(PIANI, righe)):
        for j, col in enumerate(colonne):
            x = -SL / 2 + 0.12 + larg / 2 + j * (larg + 0.12)
            nn = n - ((i + j) % 3 == 2)
            pile.append(_pila(NOMI_PILE[i][j], x, -0.01, z, larg, 0.36, nn, list(col), alto=alto))
        # cartellino sull'orlo del ripiano
        p.append(C.box_da(f'cartellino{i}', (-0.06, yf - 0.004, z - 0.045), (0.06, yf, z - 0.005), 'targhetta', smussa=0))
    scaffale = C.unisci('G4_Scaffale', p, (0, 0, 0))
    for o in pile:
        C.figlio(o, scaffale)
    return scaffale, pile


# ---------------------------------------------------------------- armadio dei detersivi
def _flacone(nome, x, y, z, r, h, tappo, etichetta, p):
    prof = [(0, z), (r * 0.9, z), (r, z + 0.01), (r, z + h * 0.68), (r * 0.7, z + h * 0.84), (r * 0.36, z + h * 0.88), (r * 0.36, z + h)]
    p.append(C.tornio(nome, prof, (x, y, 0), 'plastica_bianca', seg=12))
    p.append(C.cil(nome + '_tappo', r * 0.42, h * 0.12, (x, y, z + h + h * 0.05), tappo, seg=10))
    p.append(C.cil(nome + '_etichetta', r * 1.03, h * 0.3, (x, y, z + h * 0.38), etichetta, seg=12))


def _tanica(nome, x, y, z, tappo, etichetta, p):
    w, d, h = 0.2, 0.13, 0.28
    p.append(C.box_da(nome, (x - w / 2, y - d / 2, z), (x + w / 2, y + d / 2, z + h), 'plastica_bianca', smussa=0.025, seg=2))
    p.append(C.box_da(nome + '_etichetta', (x - w / 2 + 0.025, y - d / 2 - 0.004, z + 0.05), (x + w / 2 - 0.025, y - d / 2 + 0.01, z + 0.18), etichetta, smussa=0))
    p.append(C.box_da(nome + '_manico', (x - 0.02, y - 0.022, z + h), (x + w / 2 - 0.02, y + 0.022, z + h + 0.05), 'plastica_bianca', smussa=0.012, seg=1))
    p.append(C.cil(nome + '_tappo', 0.025, 0.04, (x - w / 2 + 0.045, y, z + h + 0.02), tappo, seg=10))


def _pittogramma(nome, x, z, lato, y, p):
    """Etichetta di pericolo generica: quadrato bianco, rombo con il bordo rosso e il punto esclamativo."""
    p.append(C.box_da(nome, (x - lato / 2, y - 0.004, z - lato / 2), (x + lato / 2, y, z + lato / 2), 'bianco_smalto', smussa=0.004))
    r = lato * 0.47
    p.append(_prisma(nome + '_rombo', [(x, z - r), (x + r, z), (x, z + r), (x - r, z)], 0.003, y - 0.004, 'rosso_sicurezza'))
    r2 = r * 0.78
    p.append(_prisma(nome + '_dentro', [(x, z - r2), (x + r2, z), (x, z + r2), (x - r2, z)], 0.003, y - 0.006, 'bianco_smalto'))
    p.append(C.box_da(nome + '_asta', (x - lato * 0.04, y - 0.011, z - lato * 0.06), (x + lato * 0.04, y - 0.008, z + lato * 0.22), 'inchiostro', smussa=0))
    p.append(C.box_da(nome + '_punto', (x - lato * 0.04, y - 0.011, z - lato * 0.2), (x + lato * 0.04, y - 0.008, z - lato * 0.12), 'inchiostro', smussa=0))


def _armadio():
    p = []
    yf, yb = -AD / 2, AD / 2
    t = 0.025
    p.append(C.box_da('zoccolo', (-AW / 2 + 0.03, yf + 0.03, 0), (AW / 2 - 0.03, yb - 0.03, 0.08), 'ferro_scuro', smussa=0.01))
    p.append(C.box_da('fondo', (-AW / 2, yf, 0.08), (AW / 2, yb, 0.08 + t), 'giallo_sicurezza', smussa=0.008))
    p.append(C.box_da('cielo', (-AW / 2, yf, AH - t), (AW / 2, yb, AH), 'giallo_sicurezza', smussa=0.008))
    p.append(C.box_da('schiena', (-AW / 2, yb - t, 0.08), (AW / 2, yb, AH), 'giallo_sicurezza', smussa=0.008))
    p.append(C.box_da('schiena_interna', (-AW / 2 + t, yb - t - 0.004, 0.08 + t), (AW / 2 - t, yb - t, AH - t), 'g4_interno', smussa=0))
    for s in (-1, 1):
        p.append(C.box_da(f'fianco{s}', (s * AW / 2 - (t if s > 0 else 0), yf, 0.08), (s * AW / 2 + (0 if s > 0 else t), yb, AH), 'giallo_sicurezza', smussa=0.008))
    p.append(C.box_da('cornice', (-AW / 2 - 0.01, yf - 0.01, AH - 0.01), (AW / 2 + 0.01, yb + 0.01, AH + 0.03), 'giallo_sicurezza', smussa=0.012))
    # ripiani con il bordo di contenimento, e il loro carico
    ripiani = (0.1, 0.62, 1.1, 1.52)
    for z in ripiani[1:]:
        p.append(C.box_da(f'ripiano{z}', (-AW / 2 + t, yf + 0.04, z - 0.02), (AW / 2 - t, yb - t, z), 'giallo_sicurezza', smussa=0.004))
        p.append(C.box_da(f'bordo{z}', (-AW / 2 + t, yf + 0.04, z), (AW / 2 - t, yf + 0.06, z + 0.04), 'giallo_sicurezza', smussa=0.004))
    zb = 0.08 + t
    _tanica('tanica1', -0.36, -0.02, zb, 'plastica_rossa', 'plastica_rossa', p)
    _tanica('tanica2', -0.1, 0.02, zb, 'plastica_blu', 'plastica_blu', p)
    _tanica('tanica3', 0.18, -0.03, zb, 'plastica_gialla', 'plastica_gialla', p)
    p.append(C.tornio('secchio', [(0, zb), (0.13, zb), (0.155, zb + 0.26), (0.0, zb + 0.26)], (0.42, 0.04, 0), 'plastica_verde', seg=14))
    p.append(C.toro('secchio_manico', 0.14, 0.006, (0.42, 0.04, zb + 0.26), 'ferro_medio', rot=(0, math.radians(-70), 0), seg=16))
    z = ripiani[1]
    for k, (x, tp, et) in enumerate(((-0.42, 'plastica_blu', 'plastica_blu'), (-0.26, 'plastica_blu', 'plastica_blu'), (-0.1, 'plastica_rossa', 'plastica_rossa'),
                                     (0.06, 'plastica_verde', 'plastica_verde'), (0.22, 'plastica_gialla', 'plastica_gialla'), (0.4, 'plastica_arancio', 'plastica_arancio'))):
        _flacone(f'flacone{k}', x, 0.0 + 0.03 * (k % 2), z, 0.06, 0.3, tp, et, p)
    z = ripiani[2]
    for k, (x, tp) in enumerate(((-0.38, 'plastica_rossa'), (-0.12, 'plastica_gialla'), (0.14, 'plastica_blu'))):
        _tanica(f'tanica_m{k}', x, 0.0, z, tp, tp, p)
    p.append(C.box_da('scatola', (0.28, -0.12, z), (0.52, 0.16, z + 0.2), 'cartone', smussa=0.01))
    z = ripiani[3]
    for k in range(5):
        x = -0.42 + k * 0.21
        _flacone(f'spruzzino{k}', x, 0.02, z, 0.045, 0.22, 'plastica_verde' if k % 2 else 'plastica_arancio', 'azzurro' if k % 3 else 'plastica_rossa', p)
    # targa in alto e feritoie sui fianchi
    p.append(C.box_da('targa', (-0.3, yf - 0.035, AH + 0.035), (0.3, yf + 0.03, AH + 0.14), 'giallo_sicurezza', smussa=0.012))
    p.append(_testo_largo('targa_scritta', 'DETERSIVI', 0.07, 0.006, (0, yf - 0.038, AH + 0.088), (math.pi / 2, 0, 0), 'inchiostro'))
    for k in range(4):
        p.append(C.box_da(f'feritoia{k}', (AW / 2 - 0.003, -0.12, 1.6 + k * 0.05), (AW / 2 + 0.004, 0.12, 1.62 + k * 0.05), 'ferro_scuro', smussa=0))
    for z in (0.35, 1.6):
        for s in (-1, 1):
            p.append(C.cil(f'cerniera{s}{z}', 0.014, 0.1, (s * AW / 2, yf - 0.012, z), 'ferro_medio', seg=8))
    armadio = C.unisci('G4_Armadio', p, (0, 0, 0))

    ante = []
    for s, nome in ((-1, 'G4_AntaS'), (1, 'G4_AntaD')):
        q = []
        xc = s * AW / 2              # cerniera
        xi = -s * 0.004              # bordo libero, al centro
        x0, x1 = sorted((xc, xi))
        y0, y1 = yf - 0.025, yf
        q.append(C.box_da('anta', (x0, y0, 0.1), (x1, y1, AH - 0.01), 'giallo_sicurezza', smussa=0.01))
        q.append(C.box_da('rinforzo', (x0 + 0.06, y0 - 0.008, 0.25), (x1 - 0.06, y0, AH - 0.16), 'giallo_sicurezza', smussa=0.008))
        for k in range(4):
            q.append(C.box_da(f'presa_aria{k}', (x0 + 0.12, y0 - 0.012, 0.32 + k * 0.045), (x1 - 0.12, y0 - 0.006, 0.34 + k * 0.045), 'ferro_scuro', smussa=0))
        xm = xi + s * 0.06
        q.append(C.box_da('maniglia', (xm - 0.018, y0 - 0.05, 0.92), (xm + 0.018, y0 - 0.02, 1.16), 'inchiostro', smussa=0.01))
        for z in (0.95, 1.13):
            q.append(C.box_da(f'maniglia_piede{z}', (xm - 0.014, y0 - 0.03, z - 0.012), (xm + 0.014, y0, z + 0.012), 'inchiostro', smussa=0.004))
        if s > 0:
            q.append(C.cil('serratura', 0.022, 0.02, (xm + 0.06, y0 - 0.01, 1.04), 'ferro_medio', asse='Y', seg=12, smussa=0.004))
        _pittogramma('pericolo', (x0 + x1) / 2, 1.45, 0.24, y0 - 0.008, q)
        a = C.unisci(nome, q, (xc, yf - 0.0125, 0))
        C.figlio(a, armadio)
        ante.append(a)
    return armadio, ante


def _copia(o, padre=None):
    """Copia di un oggetto con tutti i figli (stessa mesh), solo per l'anteprima: [radice, figli...]."""
    c = o.copy()
    C.collezione('Anteprima (non si esporta)').objects.link(c)
    if padre is not None:
        c.parent = padre
        c.matrix_parent_inverse = o.matrix_parent_inverse.copy()     # assegnare il padre la azzera
    out = [c]
    for f in o.children:
        out += _copia(f, c)
    return out


def costruisci(contorno=True):
    C.collezione('G4 Scaffale del pulito')
    scaffale, pile = _scaffale()
    armadio, ante = _armadio()

    cont, copie = [], []
    if contorno:
        cont = C.plastico(-3.2, -1.6, 2.85, 0.0, muri=('N', 'W'), alto=2.6)
        copie = _copia(scaffale)
    riposo = {o.name: o.matrix_local.copy() for o in pile}

    def posa(apri=0, prese=False):
        def f():
            scaffale.location = (-2.08, -SP / 2 - 0.02, 0)
            if copie:
                copie[0].location = (0.05, -SP / 2 - 0.02, 0)
            armadio.location = (1.98, -AD / 2 - 0.02, 0)
            ante[0].rotation_euler.z = math.radians(-apri)
            ante[1].rotation_euler.z = math.radians(apri)
            for o in pile:
                o.matrix_local = riposo[o.name].copy()
                o.hide_render = False
            if prese:
                # una pila di divise da lavorante è a terra davanti allo scaffale, una di lenzuola non c'è più
                o = next(o for o in pile if o.name == 'G4_DiviseLavorante_3')
                o.location = (0.55, -0.75, 0.0)
                o.rotation_euler.z = math.radians(-12)
                next(o for o in pile if o.name == 'G4_Lenzuola_2').hide_render = True
        return f

    tutti = [scaffale, armadio] + ante + pile + copie
    return {
        'nome': NOME, 'radici': [scaffale, armadio], 'contorno': cont + copie, 'pezzi': {'anta_s': ante[0], 'anta_d': ante[1]},
        'viste': [
            dict(nome='', azimut=24, quota=16, lente=45, posa=posa(105), inquadra=tutti + cont, margine=0.95, lato=(1400, 1000)),
            dict(nome='armadio-chiuso', azimut=30, quota=14, lente=50, posa=posa(0), inquadra=[armadio] + ante, margine=0.86, lato=(1000, 1000)),
            dict(nome='aperto', azimut=20, quota=18, lente=50, posa=posa(105, True), inquadra=[scaffale] + pile, margine=0.9, lato=(1200, 1000)),
        ],
    }
