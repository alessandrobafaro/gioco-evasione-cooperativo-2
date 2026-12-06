# M6 · Vita nelle celle: le piccole cose che dicono chi ci abita. Le foto di casa e i disegni dei figli attaccati al
#   muro con lo scotch, il calendario con i giorni cancellati e un giorno cerchiato, i poster (la squadra, il mare, la
#   moto), il santino con il rosario, l'asciugamano sul gancio, il filo del bucato con i panni stesi, le tacche e una
#   scritta sul muro dell'isolamento; sul tavolo e sulla mensola la radiolina, il solitario con le carte, la pila di
#   lettere, la tazza, i libri, la scacchiera da viaggio, i barattoli di chi cucina; a terra le ciabatte, i pesi fatti
#   con le bottiglie d'acqua e il tappetino della preghiera. Misure vere (le carte e le lettere un po' più grandi).
#
# Regole per non far sfarfallare (ARCHITETTURA.md, «Superfici che si contendono i pixel»; nel gioco questi oggetti
# sono «uniforme», cioè scalati di K = 0,8446 anche in pianta):
#   - le cose appese hanno il retro a 3 mm dal muro (y = -0,003) e ogni strato davanti a quello sotto di 3 mm
#     (2,5 mm dopo la scala K, sopra i 2 mm della prova): CARTA (il foglio, spesso 1,5 mm), poi Y1, Y2, Y3;
#   - le figure sui fogli sono facce sole che guardano verso -Y (da dietro c'è il muro), un mosaico sullo stesso strato
#     dove non si sovrappongono, uno strato più avanti dove stanno sopra;
#   - sul tavolo i pezzi piatti sono spessi almeno 3 mm, e i segni sopra (semi delle carte, francobollo) sporgono 2,5 mm;
#   - tutti i colori sono opachi e senza luce propria: nel gioco ogni oggetto è una superficie sola (una chiamata).
#
# Oggetti per il gioco (radici separate, esportate nell'origine; nessuna parte mobile):
#   appesi al muro: origine sul muro (y = 0) al centro dell'oggetto, sporgono verso -Y
#     M6_Foto              tre foto di famiglia con lo scotch (la spiaggia, il neonato, le nozze)       0,27 × 0,21
#     M6_DisegnoCasa       disegno a pastello: la casa, il sole, l'albero, la famiglia, «PAPÀ»          0,27 × 0,19
#     M6_DisegnoArcobaleno disegno a pastello: l'arcobaleno, il cuore, tre omini                          0,27 × 0,19
#     M6_Calendario        calendario appeso al chiodo: il paesaggio, i giorni cancellati, uno cerchiato   0,26 × 0,40
#     M6_PosterCalcio      poster della squadra (due file di giocatori sul prato, senza scritte)         0,42 × 0,30
#     M6_PosterMare        poster del tramonto con la palma                                              0,30 × 0,42
#     M6_PosterMoto        poster della moto da corsa                                                    0,42 × 0,30
#     M6_Santino           santino con l'aureola e il rosario appeso al chiodo accanto                   0,15 × 0,17
#     M6_Asciugamano1/2    gancio con l'asciugamano piegato (azzurro, verde); origine all'altezza del gancio
#     M6_Filo1/2           filo del bucato teso a 10 cm dal muro fra due ganci a ±0,6 m, con i panni e le mollette;
#                          origine all'altezza del filo (1: maglietta, calzini, boxer; 2: canottiera, pantaloncini,
#                          asciugamano)
#     M6_Tacche            tacche a gruppi di cinque, a matita                                           0,26 × 0,12
#     M6_Scritta           «RESISTI» scritto a matita sul muro                                           0,32 × 0,06
#   appoggiati (su tavolo, mensola o pavimento): origine al centro della base, il davanti verso -Y
#     M6_Radiolina         radiolina portatile con l'antenna                                             0,20 × 0,07 × 0,12
#     M6_Carte             solitario: il mazzo coperto e tre colonne                                     0,29 × 0,21
#     M6_Lettere           pila di buste, la prima con il francobollo e l'indirizzo
#     M6_Tazza             tazza con il caffè (il manico verso +X)
#     M6_Libri             tre libri impilati
#     M6_Scacchiera        scacchiera da viaggio con la partita a metà                                   0,22 × 0,22
#     M6_Barattoli         barattoli di chi cucina: pelati, pasta, caffè, olio                           0,28 × 0,10
#     M6_CiabatteBlu/Nere  un paio di ciabatte (le punte verso -Y)
#     M6_Pesi              bilanciere fatto con un manico di scopa e quattro bottiglie d'acqua col nastro  0,98 m
#     M6_Tappetino         tappetino della preghiera (lungo Y, la nicchia verso -Y)                      0,62 × 1,05
import math
import bpy, bmesh
from mathutils import Matrix, Vector
import comune as C

NOME = 'M6-vita-celle'

C.colori({
    'm6_cielo':     ('#8CC8EA', 0.80, 0),
    'm6_mare':      ('#3F86C2', 0.80, 0),
    'm6_sabbia':    ('#E9D29A', 0.85, 0),
    'm6_prato':     ('#62AE52', 0.85, 0),
    'm6_pelle':     ('#E8B68E', 0.70, 0),
    'm6_pelle2':    ('#A87452', 0.70, 0),
    'm6_rosa':      ('#F2B5C4', 0.80, 0),
    'm6_crepuscolo': ('#9A6FB0', 0.80, 0),
    'm6_tramonto':  ('#F39A4C', 0.80, 0),
    'm6_sole':      ('#FFD24A', 0.70, 0),
    'm6_palma':     ('#2F7A45', 0.80, 0),
    'm6_folla':     ('#4C5870', 0.85, 0),
    'm6_notte':     ('#2B3550', 0.80, 0),
    'm6_matita':    ('#4A4E57', 0.90, 0),
    'm6_rosso':     ('#E0503C', 0.80, 0),      # pastelli e pennarello
    'm6_blu':       ('#3F6FD1', 0.80, 0),
    'm6_verde':     ('#48A848', 0.80, 0),
    'm6_giallo':    ('#F4C430', 0.80, 0),
    'm6_viola':     ('#8B5CC0', 0.80, 0),
    'm6_marrone':   ('#8A5A3B', 0.80, 0),
    'm6_arancio':   ('#EE8A3C', 0.80, 0),
    'm6_oro':       ('#D9B44A', 0.45, 0),
    'm6_mantello':  ('#4C7BC9', 0.80, 0),
    'm6_azzurrino': ('#CFE6F5', 0.80, 0),
    'm6_casella':   ('#DCD8CC', 0.90, 0),
    'm6_scotch':    ('#E8E2C2', 0.50, 0),
    'm6_maglia':    ('#2A62B8', 0.80, 0),
    'm6_radio':     ('#3E8E8A', 0.45, 0),
    'm6_griglia':   ('#3A3F47', 0.60, 0),
    'm6_busta':     ('#EADFC0', 0.90, 0),
    'm6_busta2':    ('#CFE0EE', 0.90, 0),
    'm6_dorso':     ('#2F5DA8', 0.60, 0),
    'm6_bottiglia': ('#A9D3E8', 0.20, 0),
    'm6_tappo':     ('#2F6FD0', 0.40, 0),
    'm6_nastro':    ('#9AA0A6', 0.60, 0),
    'm6_libro1':    ('#7A2E2E', 0.70, 0),
    'm6_libro2':    ('#2E5A7A', 0.70, 0),
    'm6_libro3':    ('#5E7A2E', 0.70, 0),
    'm6_tappeto':   ('#8E2E3A', 0.95, 0),
    'm6_tappeto2':  ('#E3C27A', 0.95, 0),
    'm6_tappeto3':  ('#2E6B55', 0.95, 0),
    'm6_rosario':   ('#5A3A2A', 0.50, 0),
    'm6_caffe':     ('#4A2C1A', 0.35, 0),
    'm6_spugna1':   ('#6FA8DC', 0.95, 0),
    'm6_spugna2':   ('#7DBF8E', 0.95, 0),
    'm6_calzino':   ('#6B7078', 0.95, 0),
    'm6_boxer':     ('#C9574A', 0.95, 0),
    'm6_shorts':    ('#3B5BA8', 0.95, 0),
    'm6_pelati':    ('#C2412E', 0.50, 0),
    'm6_pasta':     ('#EBCB7A', 0.70, 0),
    'm6_olio':      ('#B9B24A', 0.30, 0),
    'm6_ciabatta':  ('#2F6FD0', 0.60, 0),
    'm6_suola':     ('#E6E2D8', 0.80, 0),
})

# strati delle cose appese (y, verso -Y)
CARTA = (-0.0045, -0.003)      # il foglio: da -4,5 a -3 mm
Y1, Y2, Y3 = -0.0075, -0.0105, -0.0135
SU = 0.0025                    # quanto sporgono i segni sopra i pezzi piatti appoggiati


# ---------------------------------------------------------------- attrezzi di questo file
def _poli(nome, punti, y, mat):
    """Figura piatta nel piano XZ: una faccia sola a quota y che guarda verso -Y (punti (x, z) in ordine)."""
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, y, z)) for x, z in punti])
    bm.normal_update()
    if f.normal.y > 0:
        f.normal_flip()
    bmesh.ops.triangulate(bm, faces=[f], quad_method='BEAUTY', ngon_method='EAR_CLIP')
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _rett(nome, x0, z0, x1, z1, y, mat):
    return _poli(nome, [(x0, z0), (x1, z0), (x1, z1), (x0, z1)], y, mat)


def _cerchio(cx, cz, r, n=12, rz=None):
    rz = r if rz is None else rz
    return [(cx + r * math.cos(2 * math.pi * i / n), cz + rz * math.sin(2 * math.pi * i / n)) for i in range(n)]


def _disco(nome, cx, cz, r, y, mat, n=12):
    return _poli(nome, _cerchio(cx, cz, r, n), y, mat)


def _tratto(nome, a, b, w, y, mat):
    """Riga larga w da a a b (punti (x, z))."""
    (ax, az), (bx, bz) = a, b
    d = math.hypot(bx - ax, bz - az) or 1
    nx, nz = -(bz - az) / d * w / 2, (bx - ax) / d * w / 2
    return _poli(nome, [(ax - nx, az - nz), (bx - nx, bz - nz), (bx + nx, bz + nz), (ax + nx, az + nz)], y, mat)


def _polilinea(nome, punti, w, y, mat):
    """Riga spezzata larga w: un quadrilatero per tratto, in una mesh."""
    bm = bmesh.new()
    for (ax, az), (bx, bz) in zip(punti, punti[1:]):
        d = math.hypot(bx - ax, bz - az) or 1
        nx, nz = -(bz - az) / d * w / 2, (bx - ax) / d * w / 2
        bm.faces.new([bm.verts.new((px, y, pz)) for px, pz in
                      ((ax - nx, az - nz), (bx - nx, bz - nz), (bx + nx, bz + nz), (ax + nx, az + nz))])
    bm.normal_update()
    for f in bm.faces:
        if f.normal.y > 0:
            f.normal_flip()
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _arco(nome, cx, cz, r0, r1, a0, a1, y, mat, n=10):
    """Fascia ad arco fra i raggi r0 e r1, dagli angoli a0 ad a1 (gradi)."""
    bm = bmesh.new()
    pts = []
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        pts.append(((cx + r0 * math.cos(a), cz + r0 * math.sin(a)), (cx + r1 * math.cos(a), cz + r1 * math.sin(a))))
    for (p0, p1), (q0, q1) in zip(pts, pts[1:]):
        bm.faces.new([bm.verts.new((x, y, z)) for x, z in (p0, q0, q1, p1)])
    bm.normal_update()
    for f in bm.faces:
        if f.normal.y > 0:
            f.normal_flip()
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _foglio(nome, x0, z0, x1, z1, mat='carta'):
    """Il foglio (o il cartoncino) appeso, spesso 1,5 mm, con il retro a 3 mm dal muro."""
    return C.box_da(nome, (x0, CARTA[0], z0), (x1, CARTA[1], z1), mat, smussa=0)


def _gira(parti, gradi, cx, cz):
    """Ruota le parti nel piano del muro attorno a (cx, cz): le quote y non cambiano."""
    bpy.context.view_layer.update()
    m = Matrix.Translation((cx, 0, cz)) @ Matrix.Rotation(math.radians(-gradi), 4, 'Y') @ Matrix.Translation((-cx, 0, -cz))
    for o in parti:
        o.matrix_world = m @ o.matrix_world
    bpy.context.view_layer.update()


def _sposta(parti, dx, dz):
    for o in parti:
        o.location.x += dx
        o.location.z += dz


def _lastra(nome, punti, y, mat, sp=0.004):
    """Sagoma piatta nel piano XZ con spessore (i panni stesi): la faccia davanti a y, il retro a y + sp."""
    bm = bmesh.new()
    a = [bm.verts.new((x, y, z)) for x, z in punti]
    b = [bm.verts.new((x, y + sp, z)) for x, z in punti]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(punti)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], b[i], b[j], a[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=list(bm.faces), quad_method='BEAUTY', ngon_method='EAR_CLIP')
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _prisma(nome, punti, z0, z1, mat, smussa=0.0):
    """Sagoma nel piano XY estrusa da z0 a z1 (suole, tappetini)."""
    bm = bmesh.new()
    a = [bm.verts.new((x, y, z0)) for x, y in punti]
    b = [bm.verts.new((x, y, z1)) for x, y in punti]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(punti)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], b[i], b[j], a[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, 2)


def _scritta(nome, s, alto, spessore, loc, rot, mat, ris=2):
    """Come C.testo, con le curve delle lettere più rade (la metà dei triangoli)."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = 0.0004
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


def _scritta_muro(nome, s, alto, cx, cz, y, mat, sp=0.001):
    """Scritta sul piano del muro, con la faccia davanti a y."""
    return _scritta(nome, s, alto, sp, (cx, y + sp / 2, cz), (math.pi / 2, 0, 0), mat)


def _persona(p, pref, cx, zp, alto, corpo, pelle, y, largo=0.42):
    """Figurina di una foto o di un poster: il corpo a trapezio e la testa tonda sopra, sullo stesso strato."""
    w = alto * largo
    zt = zp + 0.74 * alto
    p.append(_poli(pref + '_corpo', [(cx - w * 0.38, zp), (cx + w * 0.38, zp), (cx + w / 2, zt), (cx - w / 2, zt)], y, corpo))
    p.append(_disco(pref + '_testa', cx, zp + 0.87 * alto, 0.12 * alto, y, pelle, n=10))


def _omino(p, pref, cx, zp, alto, mat, testa, y, w=0.004, gonna=None):
    """Omino stilizzato a pastello: la testa tonda, il corpo, le braccia e le gambe a righe."""
    zc = zp + 0.45 * alto          # vita
    zs = zp + 0.72 * alto          # spalle
    if gonna:
        p.append(_poli(pref + '_gonna', [(cx - 0.17 * alto, zp + 0.3 * alto), (cx + 0.17 * alto, zp + 0.3 * alto), (cx, zs)], y, gonna))
    else:
        p.append(_tratto(pref + '_corpo', (cx, zc), (cx, zs), w, y, mat))
    p.append(_tratto(pref + '_gamba1', (cx, zc if not gonna else zp + 0.3 * alto), (cx - 0.12 * alto, zp), w, y, mat))
    p.append(_tratto(pref + '_gamba2', (cx, zc if not gonna else zp + 0.3 * alto), (cx + 0.12 * alto, zp), w, y, mat))
    p.append(_tratto(pref + '_braccio1', (cx, zs - 0.04 * alto), (cx - 0.22 * alto, zs - 0.16 * alto), w, y, mat))
    p.append(_tratto(pref + '_braccio2', (cx, zs - 0.04 * alto), (cx + 0.22 * alto, zs - 0.12 * alto), w, y, mat))
    p.append(_disco(pref + '_testa', cx, zp + 0.85 * alto, 0.13 * alto, y, testa, n=10))


def _scotch(p, pref, x, z, dentro=0.005, fuori=0.011, w=0.012, sopra=True):
    """Pezzo di scotch a cavallo del bordo alto (o basso) di un foglio, a Y1: sul foglio entra solo `dentro`, meno del
    margine bianco, così non tocca le figure che stanno sullo stesso strato."""
    z0, z1 = (z - dentro, z + fuori) if sopra else (z - fuori, z + dentro)
    p.append(_rett(pref, x - w / 2, z0, x + w / 2, z1, Y1, 'm6_scotch'))


# ---------------------------------------------------------------- appesi al muro
def _foto():
    p = []
    # 1. la spiaggia: cielo, mare e sabbia a mosaico, la famiglia e il sole sopra
    q = [_foglio('foto1', -0.075, -0.052, 0.075, 0.052, 'plastica_bianca')]
    x0, x1, z0, z1 = -0.068, 0.068, -0.045, 0.045
    q.append(_rett('cielo1', x0, 0.0, x1, z1, Y1, 'm6_cielo'))
    q.append(_rett('mare1', x0, -0.018, x1, 0.0, Y1, 'm6_mare'))
    q.append(_rett('sabbia1', x0, z0, x1, -0.018, Y1, 'm6_sabbia'))
    _persona(q, 'papa', -0.03, -0.04, 0.07, 'm6_rosso', 'm6_pelle', Y2)
    _persona(q, 'mamma', 0.0, -0.04, 0.064, 'm6_giallo', 'm6_pelle', Y2)
    _persona(q, 'bimbo', 0.027, -0.04, 0.04, 'm6_verde', 'm6_pelle', Y2)
    q.append(_disco('sole1', 0.05, 0.03, 0.009, Y2, 'm6_sole'))
    _scotch(q, 'scotch1a', -0.05, 0.052)
    _scotch(q, 'scotch1b', 0.05, 0.052)
    _gira(q, -3, 0, 0)
    _sposta(q, -0.05, 0.045)
    p += q
    # 2. il neonato, in verticale
    q = [_foglio('foto2', -0.045, -0.062, 0.045, 0.062, 'plastica_bianca')]
    q.append(_rett('fondo2', -0.039, -0.044, 0.039, 0.056, Y1, 'm6_rosa'))
    q.append(_disco('faccia2', 0.0, 0.012, 0.022, Y2, 'm6_pelle', n=14))
    q.append(_poli('copertina2', [(-0.034, -0.044), (0.034, -0.044), (0.03, -0.018), (0.0, -0.01), (-0.03, -0.018)], Y2, 'plastica_bianca'))
    for k, x in enumerate((-0.008, 0.008)):
        q.append(_disco(f'occhio2{k}', x, 0.016, 0.0028, Y3, 'inchiostro', n=8))
    q.append(_tratto('bocca2', (-0.006, 0.002), (0.006, 0.002), 0.002, Y3, 'm6_rosso'))
    _scotch(q, 'scotch2', 0.0, 0.062, dentro=0.004)
    _gira(q, 6, 0, 0)
    _sposta(q, 0.085, 0.02)
    p += q
    # 3. le nozze: lei in bianco, lui in nero, sotto un arco di fiori
    q = [_foglio('foto3', -0.05, -0.036, 0.05, 0.036, 'plastica_bianca')]
    q.append(_rett('fondo3', -0.044, -0.03, 0.044, 0.03, Y1, 'm6_azzurrino'))
    _persona(q, 'sposa', -0.012, -0.03, 0.05, 'plastica_bianca', 'm6_pelle', Y2, largo=0.6)
    _persona(q, 'sposo', 0.014, -0.03, 0.054, 'plastica_nera', 'm6_pelle', Y2)
    q.append(_arco('fiori3', 0.0, -0.03, 0.044, 0.05, 15, 165, Y2, 'm6_rosa', n=8))
    _scotch(q, 'scotch3', 0.0, 0.036, dentro=0.004)
    _gira(q, -5, 0, 0)
    _sposta(q, -0.03, -0.065)
    p += q
    return C.unisci('M6_Foto', p)


def _disegno_casa():
    p = [_foglio('foglio', -0.135, -0.095, 0.135, 0.095)]
    # prato ondulato, la casa con il tetto, la porta e la finestra, il sole con i raggi, l'albero, la famiglia
    onde = [(-0.128 + 0.256 * i / 10, -0.062 + 0.006 * math.sin(i * 1.7)) for i in range(11)]
    p.append(_poli('prato', [(-0.128, -0.088), (0.128, -0.088)] + onde[::-1], Y1, 'm6_verde'))
    p.append(_rett('casa', -0.07, -0.054, 0.0, 0.0, Y1, 'm6_rosso'))
    p.append(_poli('tetto', [(-0.08, 0.0), (0.01, 0.0), (-0.035, 0.042)], Y1, 'm6_marrone'))
    p.append(_rett('porta', -0.045, -0.054, -0.027, -0.025, Y2, 'm6_marrone'))
    p.append(_rett('finestra', -0.018, -0.03, -0.004, -0.014, Y2, 'm6_giallo'))
    p.append(_disco('sole', -0.1, 0.055, 0.016, Y1, 'm6_giallo', n=12))
    for k in range(7):
        a = math.radians(-100 + 30 * k)
        p.append(_tratto(f'raggio{k}', (-0.1 + 0.021 * math.cos(a), 0.055 + 0.021 * math.sin(a)),
                         (-0.1 + 0.03 * math.cos(a), 0.055 + 0.03 * math.sin(a)), 0.003, Y1, 'm6_arancio'))
    p.append(_rett('tronco', 0.1, -0.054, 0.11, -0.03, Y1, 'm6_marrone'))
    p.append(_poli('chioma', _cerchio(0.105, -0.008, 0.024, 12, 0.028), Y2, 'm6_verde'))
    _omino(p, 'papa', 0.035, -0.075, 0.07, 'm6_blu', 'm6_pelle', Y2)
    _omino(p, 'bimba', 0.068, -0.075, 0.045, 'm6_viola', 'm6_pelle', Y2, gonna='m6_viola')
    p.append(_scritta_muro('papa_scritta', 'PAPÀ', 0.026, 0.06, 0.062, Y1, 'm6_blu'))
    _scotch(p, 'scotch1', -0.11, 0.095, dentro=0.006)
    _scotch(p, 'scotch2', 0.11, 0.095, dentro=0.006)
    return C.unisci('M6_DisegnoCasa', p)


def _disegno_arcobaleno():
    p = [_foglio('foglio', -0.135, -0.095, 0.135, 0.095)]
    # l'arcobaleno: fasce affiancate sullo stesso strato, dal rosso fuori al viola dentro
    r = 0.11
    for k, m in enumerate(('m6_rosso', 'm6_arancio', 'm6_giallo', 'm6_verde', 'm6_blu', 'm6_viola')):
        p.append(_arco(f'arco{k}', -0.01, -0.03, r - 0.009, r, 8, 172, Y1, m, n=14))
        r -= 0.009
    # il cuore (stellato rispetto al centro: un ventaglio di triangoli) e tre omini sotto
    cuore = []
    for i in range(24):
        t = 2 * math.pi * i / 24
        cuore.append((0.0014 * 16 * math.sin(t) ** 3, 0.0014 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))))
    p.append(_poli('cuore', [(x - 0.01, z + 0.0) for x, z in cuore], Y1, 'm6_rosso'))
    _omino(p, 'papa', -0.06, -0.088, 0.07, 'm6_blu', 'm6_pelle', Y1)
    _omino(p, 'mamma', 0.03, -0.088, 0.066, 'm6_rosso', 'm6_pelle', Y1, gonna='m6_rosso')
    _omino(p, 'bimbo', 0.075, -0.088, 0.042, 'm6_verde', 'm6_pelle', Y1)
    p.append(_disco('sole', 0.105, 0.07, 0.013, Y1, 'm6_giallo', n=10))
    _scotch(p, 'scotch1', -0.11, 0.095, dentro=0.006)
    _scotch(p, 'scotch2', 0.11, 0.095, dentro=0.006)
    return C.unisci('M6_DisegnoArcobaleno', p)


def _calendario():
    p = []
    # chiodo e foglio
    p.append(C.cil('chiodo', 0.0025, 0.014, (0, -0.007, 0.205), 'ferro_medio', asse='Y', seg=8))
    p.append(C.cil('testa_chiodo', 0.005, 0.002, (0, -0.0145, 0.205), 'ferro_medio', asse='Y', seg=8))
    p.append(_foglio('foglio', -0.13, -0.2, 0.13, 0.195))
    # il paesaggio: cielo a Y1, montagne a Y2, neve a Y3, prato a Y1
    p.append(_rett('cielo', -0.12, 0.05, 0.12, 0.185, Y1, 'm6_cielo'))
    p.append(_rett('valle', -0.12, 0.02, 0.12, 0.05, Y1, 'm6_prato'))
    p.append(_poli('monte1', [(-0.12, 0.05), (-0.01, 0.05), (-0.065, 0.15)], Y2, 'm6_folla'))
    p.append(_poli('monte2', [(-0.005, 0.05), (0.12, 0.05), (0.12, 0.09), (0.05, 0.165)], Y2, 'm6_matita'))
    p.append(_poli('neve1', [(-0.078, 0.126), (-0.052, 0.126), (-0.065, 0.15)], Y3, 'plastica_bianca'))
    p.append(_poli('neve2', [(0.035, 0.148), (0.066, 0.146), (0.05, 0.165)], Y3, 'plastica_bianca'))
    # la fascia del mese, la spirale, le caselle
    p.append(_rett('mese', -0.12, -0.005, 0.12, 0.012, Y1, 'm6_rosso'))
    for k in range(11):
        x = -0.1 + 0.02 * k
        p.append(_rett(f'spirale{k}', x - 0.003, 0.18, x + 0.003, 0.19, Y2, 'm6_matita'))
    cx = [-0.105 + 0.035 * i for i in range(7)]
    cz = [-0.03 - 0.034 * j for j in range(5)]
    g = 0
    for j, z in enumerate(cz):
        for i, x in enumerate(cx):
            g += 1
            if g > 31:
                break
            p.append(_rett(f'giorno{g}', x - 0.014, z - 0.013, x + 0.014, z + 0.013, Y1, 'm6_casella'))
            if g <= 19:        # i giorni passati, cancellati col pennarello
                p.append(_tratto(f'x{g}a', (x - 0.011, z - 0.01), (x + 0.011, z + 0.01), 0.0035, Y2, 'm6_rosso'))
                p.append(_tratto(f'x{g}b', (x - 0.011, z + 0.01), (x + 0.011, z - 0.01), 0.0035, Y2, 'm6_rosso'))
            if g == 26:        # il giorno del colloquio, cerchiato
                p.append(_arco('cerchio', x, z, 0.015, 0.0185, 0, 360, Y2, 'm6_blu', n=16))
    return C.unisci('M6_Calendario', p)


def _poster(nome, lx, lz):
    """Il foglio del poster con lo scotch agli angoli; restituisce le parti e il riquadro dell'immagine."""
    p = [_foglio('foglio', -lx / 2, -lz / 2, lx / 2, lz / 2)]
    for k, (sx, sz) in enumerate(((-1, 1), (1, 1), (1, -1), (-1, -1))):
        _scotch(p, f'scotch{k}', sx * (lx / 2 - 0.03), sz * lz / 2, dentro=0.009, w=0.016, sopra=sz > 0)
    return p, (-lx / 2 + 0.012, -lz / 2 + 0.012, lx / 2 - 0.012, lz / 2 - 0.012)


def _giocatore(p, pref, cx, zp, alto, pelle, y, inginocchiato=False):
    w = alto * 0.36
    zv = zp + (0.25 if inginocchiato else 0.45) * alto     # vita
    zs = zp + 0.78 * alto                                  # spalle
    p.append(_rett(pref + '_gambe', cx - w * 0.36, zp, cx + w * 0.36, zv - 0.12 * alto, y, pelle))
    p.append(_rett(pref + '_pantaloncini', cx - w * 0.42, zv - 0.12 * alto, cx + w * 0.42, zv, y, 'plastica_bianca'))
    p.append(_poli(pref + '_maglia', [(cx - w * 0.42, zv), (cx + w * 0.42, zv), (cx + w * 0.62, zs), (cx - w * 0.62, zs)], y, 'm6_maglia'))
    p.append(_disco(pref + '_testa', cx, zs + 0.11 * alto, 0.1 * alto, y, pelle, n=10))
    # le righe bianche della maglia, uno strato più avanti
    p.append(_rett(pref + '_riga', cx - w * 0.1, zv + 0.01 * alto, cx + w * 0.1, zs - 0.01 * alto, y - 0.003, 'plastica_bianca'))


def _poster_calcio():
    p, (x0, z0, x1, z1) = _poster('PosterCalcio', 0.42, 0.30)
    zc = z0 + 0.62 * (z1 - z0)
    p.append(_rett('folla', x0, zc, x1, z1, Y1, 'm6_folla'))
    p.append(_rett('prato', x0, z0, x1, zc, Y1, 'm6_prato'))
    for k in range(16):      # le teste del pubblico, sopra quelle dei giocatori
        p.append(_disco(f'pubblico{k}', x0 + 0.015 + 0.024 * k, z1 - 0.009 - 0.006 * (k % 2), 0.0042, Y2, 'm6_casella', n=6))
    for k in range(5):       # in piedi
        _giocatore(p, f'g{k}', -0.14 + 0.07 * k, -0.03, 0.15, 'm6_pelle' if k % 2 == 0 else 'm6_pelle2', Y2)
    for k in range(4):       # accosciati davanti, sotto i piedi di quelli in piedi
        _giocatore(p, f'a{k}', -0.105 + 0.07 * k, -0.135, 0.1, 'm6_pelle2' if k % 2 == 0 else 'm6_pelle', Y2, inginocchiato=True)
    return C.unisci('M6_PosterCalcio', p)


def _poster_mare():
    p, (x0, z0, x1, z1) = _poster('PosterMare', 0.30, 0.42)
    zm, zs = -0.02, -0.11          # orizzonte, riva
    bande = [(zm, zm + 0.08, 'm6_sole'), (zm + 0.08, zm + 0.18, 'm6_tramonto'), (zm + 0.18, z1, 'm6_crepuscolo')]
    for k, (a, b, m) in enumerate(bande):
        p.append(_rett(f'cielo{k}', x0, a, x1, b, Y1, m))
    p.append(_poli('mare', [(x0, zs - 0.01), (0.0, zs), (x1, zs + 0.01), (x1, zm), (x0, zm)], Y1, 'm6_mare'))
    p.append(_poli('spiaggia', [(x0, z0), (x1, z0), (x1, zs + 0.01), (0.0, zs), (x0, zs - 0.01)], Y1, 'm6_sabbia'))
    p.append(_poli('sole', [(0.04 + 0.05 * math.cos(math.pi * i / 10), zm + 0.05 * math.sin(math.pi * i / 10)) for i in range(11)], Y2, 'm6_giallo'))
    for k in range(4):
        z = zm - 0.015 - 0.018 * k
        w = 0.04 - 0.007 * k
        p.append(_rett(f'riflesso{k}', 0.04 - w, z - 0.003, 0.04 + w, z + 0.003, Y2, 'm6_sole'))
    # la palma: il tronco curvo e le foglie
    tronco = [(-0.09 + 0.03 * (t / 6) ** 2, z0 + 0.03 + 0.26 * t / 6) for t in range(7)]
    p.append(_polilinea('tronco', tronco, 0.014, Y2, 'm6_marrone'))
    tx, tz = tronco[-1]
    for k, a in enumerate((10, 50, 100, 150, 195)):
        r = math.radians(a)
        ex, ez = tx + 0.09 * math.cos(r), tz + 0.05 * math.sin(r) - 0.02
        mx, mz = (tx + ex) / 2 - 0.012 * math.sin(r), (tz + ez) / 2 + 0.015
        p.append(_poli(f'foglia{k}', [(tx, tz), (mx, mz + 0.008), (ex, ez), (mx, mz - 0.008)], Y3, 'm6_palma'))
    for k, (bx, bz) in enumerate(((0.06, 0.14), (0.1, 0.12))):
        p.append(_polilinea(f'gabbiano{k}', [(bx - 0.012, bz + 0.005), (bx, bz), (bx + 0.012, bz + 0.005)], 0.0025, Y2, 'm6_notte'))
    return C.unisci('M6_PosterMare', p)


def _poster_moto():
    p, (x0, z0, x1, z1) = _poster('PosterMoto', 0.42, 0.30)
    p.append(_rett('strada', x0, z0, x1, z0 + 0.05, Y1, 'm6_matita'))
    p.append(_rett('notte', x0, z0 + 0.05, x1, z1, Y1, 'm6_notte'))
    for k in range(6):        # le righe della velocità
        z = z0 + 0.08 + 0.03 * k
        p.append(_rett(f'vento{k}', x0 + 0.008, z, x0 + 0.03 + 0.008 * (k % 3), z + 0.003, Y2, 'm6_azzurrino'))
    zr = z0 + 0.05 + 0.05       # centro delle ruote
    for k, x in enumerate((-0.09, 0.1)):
        p.append(_disco(f'ruota{k}', x, zr, 0.05, Y2, 'plastica_nera', n=16))
        p.append(_disco(f'cerchio{k}', x, zr, 0.028, Y3, 'ferro_medio', n=12))
    # carena rossa fra le ruote e sopra, la sella, il manubrio
    # (fra le ruote e sopra, senza toccarle: stanno sullo stesso strato)
    p.append(_poli('carena', [(-0.035, zr), (0.045, zr), (0.055, zr + 0.03), (0.07, zr + 0.052), (0.11, zr + 0.058), (0.09, zr + 0.1),
                              (-0.05, zr + 0.085), (-0.12, zr + 0.07), (-0.06, zr + 0.055), (-0.04, zr + 0.03)], Y2, 'm6_rosso'))
    p.append(_poli('sella', [(-0.1, zr + 0.065), (-0.03, zr + 0.075), (-0.04, zr + 0.085), (-0.105, zr + 0.078)], Y3, 'plastica_nera'))
    p.append(_poli('cupolino', [(0.06, zr + 0.07), (0.1, zr + 0.06), (0.085, zr + 0.11)], Y3, 'm6_azzurrino'))
    p.append(_disco('faro', 0.112, zr + 0.055, 0.008, Y3, 'm6_giallo', n=8))
    p.append(_rett('numero', -0.02, zr + 0.02, 0.03, zr + 0.05, Y3, 'plastica_bianca'))
    return C.unisci('M6_PosterMoto', p)


def _santino():
    p = []
    # il santino: cartoncino dorato, il fondo celeste, l'aureola, la veste, la testa
    q = [_foglio('santino', -0.04, -0.06, 0.04, 0.06, 'm6_oro')]
    q.append(_rett('fondo', -0.034, -0.054, 0.034, 0.054, Y1, 'm6_azzurrino'))
    q.append(_disco('aureola', 0.0, 0.024, 0.019, Y2, 'm6_oro', n=14))
    q.append(_poli('veste', [(-0.026, -0.05), (0.026, -0.05), (0.012, 0.004), (-0.012, 0.004)], Y2, 'm6_mantello'))
    q.append(_disco('testa', 0.0, 0.018, 0.011, Y3, 'm6_pelle', n=10))
    q.append(_poli('mani', [(-0.004, -0.008), (0.004, -0.008), (0.0, 0.002)], Y3, 'm6_pelle'))
    _scotch(q, 'scotch', 0.0, 0.06, dentro=0.004, w=0.01)
    _sposta(q, -0.035, 0.0)
    p += q
    # il rosario appeso al chiodo: grani lungo un anello a goccia, la coda e la croce
    cx, cz = 0.045, 0.07
    p.append(C.cil('chiodo', 0.002, 0.012, (cx, -0.006, cz), 'ferro_medio', asse='Y', seg=8))
    anello = []
    for i in range(18):
        t = 2 * math.pi * i / 18
        anello.append((cx + 0.024 * math.sin(t), cz - 0.045 * (1 - math.cos(t))))
    p.append(_polilinea('cordino', anello + [anello[0]], 0.0016, -0.0075, 'm6_rosario'))
    for i, (x, z) in enumerate(anello[1:]):
        p.append(C.box(f'grano{i}', (0.0055, 0.0055, 0.0055), (x, -0.0075, z), 'm6_rosario', smussa=0, seg=1, rot=(0, math.radians(45), 0)))
    zb = cz - 0.09
    p.append(_tratto('coda', (cx, zb), (cx, zb - 0.025), 0.0016, -0.0075, 'm6_rosario'))
    for k in range(3):
        p.append(C.box(f'grano_coda{k}', (0.0055, 0.0055, 0.0055), (cx, -0.0075, zb - 0.006 - 0.008 * k), 'm6_rosario', smussa=0, seg=1, rot=(0, math.radians(45), 0)))
    p.append(C.box('croce_v', (0.004, 0.004, 0.026), (cx, -0.0075, zb - 0.04), 'm6_rosario', smussa=0.001, seg=1))
    p.append(C.box('croce_o', (0.016, 0.004, 0.004), (cx, -0.0075, zb - 0.034), 'm6_rosario', smussa=0.001, seg=1))
    return C.unisci('M6_Santino', p)


def _asciugamano(nome, mat):
    p = []
    p.append(C.box_da('piastrina', (-0.014, -0.006, -0.03), (0.014, -0.003, 0.02), 'plastica_bianca', smussa=0.002, seg=1))
    p.append(C.cil('piolo', 0.006, 0.04, (0, -0.026, 0), 'plastica_bianca', asse='Y', seg=10))
    p.append(C.cil('pomolo', 0.009, 0.008, (0, -0.048, 0.002), 'plastica_bianca', asse='Y', seg=10))
    # piegato in due sul piolo, la piega in alto e tonda: il lembo dietro più lungo, quello davanti più corto, ognuno
    # con la sua balza bianca (che sporge 3 mm tutto intorno)
    p.append(C.box_da('dietro', (-0.13, -0.022, -0.42), (0.13, -0.008, 0.014), mat, smussa=0.006, seg=2))
    p.append(C.box_da('balza_dietro', (-0.133, -0.025, -0.39), (0.133, -0.005, -0.365), 'plastica_bianca', smussa=0.004, seg=1))
    p.append(C.box_da('davanti', (-0.128, -0.036, -0.33), (0.128, -0.019, 0.016), mat, smussa=0.008, seg=2))
    p.append(C.box_da('balza_davanti', (-0.134, -0.039, -0.3), (0.134, -0.016, -0.275), 'plastica_bianca', smussa=0.004, seg=1))
    return C.unisci(nome, p)


def _molletta(p, pref, x, z, y=-0.1):
    p.append(C.box(pref, (0.01, 0.016, 0.045), (x, y, z - 0.012), 'plastica_verde', smussa=0.003, seg=1))


def _filo(nome, panni):
    p = []
    # i due ganci a ±0,6 m e il filo un po' lento fra loro, a 10 cm dal muro
    for s in (-1, 1):
        p.append(C.cil(f'tassello{s}', 0.006, 0.006, (s * 0.6, -0.006, 0), 'plastica_grigia', asse='Y', seg=8))
        p.append(C.cil(f'gancio{s}', 0.0035, 0.095, (s * 0.6, -0.055, 0), 'ferro_medio', asse='Y', seg=8))
        p.append(C.toro(f'occhiello{s}', 0.008, 0.0025, (s * 0.6, -0.104, 0.0), 'ferro_medio', rot=(0, math.pi / 2, 0), seg=10))
    punti = [(x, -0.012 * (1 - (x / 0.6) ** 2)) for x in [-0.6 + 0.15 * i for i in range(9)]]
    for k, ((ax, az), (bx, bz)) in enumerate(zip(punti, punti[1:])):
        a, b = Vector((ax, -0.1, az)), Vector((bx, -0.1, bz))
        d = b - a
        ob = C.cil(f'filo{k}', 0.0018, d.length, tuple((a + b) / 2), 'plastica_bianca', seg=6)
        ob.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
        p.append(ob)
    quota = lambda x: -0.012 * (1 - (x / 0.6) ** 2) - 0.003
    # i panni, spessi 4 mm, uno davanti al filo e uno dietro (il filo ha raggio 1,8 mm a y −0,1): fra due panni vicini
    # che si sovrappongono e fra un panno e il filo le facce restano a più di 2,4 mm (z-fighting); le mollette (16 mm)
    # stringono il panno e il filo
    for k, (forma, x, mat) in enumerate(panni):
        z = quota(x)
        yp = -0.107 if k % 2 == 0 else -0.097
        if forma == 'maglietta':
            pts = [(-0.21, 0), (-0.06, 0), (0, -0.03), (0.06, 0), (0.21, 0), (0.24, -0.15), (0.15, -0.17), (0.15, -0.55),
                   (-0.15, -0.55), (-0.15, -0.17), (-0.24, -0.15)]
            xs = (-0.15, 0.15)
        elif forma == 'canottiera':
            pts = [(-0.15, 0), (-0.09, 0), (-0.06, -0.08), (0.06, -0.08), (0.09, 0), (0.15, 0), (0.14, -0.14), (0.16, -0.5),
                   (-0.16, -0.5), (-0.14, -0.14)]
            xs = (-0.12, 0.12)
        elif forma == 'boxer':
            pts = [(-0.17, 0), (0.17, 0), (0.19, -0.27), (0.03, -0.28), (0.0, -0.2), (-0.03, -0.28), (-0.19, -0.27)]
            xs = (-0.13, 0.13)
        elif forma == 'pantaloncini':
            pts = [(-0.2, 0), (0.2, 0), (0.23, -0.4), (0.04, -0.41), (0.0, -0.26), (-0.04, -0.41), (-0.23, -0.4)]
            xs = (-0.15, 0.15)
        elif forma == 'calzino':
            pts = [(-0.035, 0), (0.035, 0), (0.035, -0.2), (0.1, -0.23), (0.1, -0.28), (0.0, -0.28), (-0.035, -0.25)]
            xs = (0.0,)
        else:   # asciugamano piccolo
            pts = [(-0.18, 0), (0.18, 0), (0.18, -0.32), (-0.18, -0.32)]
            xs = (-0.14, 0.14)
        p.append(_lastra(f'panno{k}', [(x + px, z + pz) for px, pz in pts], yp, mat))
        if forma == 'asciugamano':
            p.append(_lastra(f'balza{k}', [(x - 0.183, z - 0.27), (x + 0.183, z - 0.27), (x + 0.183, z - 0.24), (x - 0.183, z - 0.24)], yp - 0.003, 'plastica_bianca', sp=0.01))
        for j, dx in enumerate(xs):
            _molletta(p, f'molletta{k}_{j}', x + dx, quota(x + dx) + 0.003, yp + 0.002)
    return C.unisci(nome, p)


def _tacche():
    p = []
    k = 0
    righe = [(0.035, 5, 0), (-0.035, 3, 3)]        # (quota, gruppi interi, tacche sole)
    for z, gruppi, sole in righe:
        x = -0.115
        for g in range(gruppi + (1 if sole else 0)):
            n = 4 if g < gruppi else sole
            for t in range(n):
                xt = x + 0.009 * t
                p.append(_tratto(f't{k}', (xt, z - 0.025), (xt + 0.002, z + 0.025), 0.0035, -0.003, 'm6_matita'))
                k += 1
            if g < gruppi:
                p.append(_tratto(f't{k}', (x - 0.006, z - 0.02), (x + 0.034, z + 0.02), 0.0035, -0.0045, 'm6_matita'))
                k += 1
            x += 0.05
    return C.unisci('M6_Tacche', p)


def _scritta_isolamento():
    p = [_scritta_muro('resisti', 'RESISTI', 0.055, 0.0, 0.0, -0.003, 'm6_matita', sp=0.0008)]
    p.append(_tratto('sottolineato', (-0.14, -0.035), (0.14, -0.03), 0.004, -0.003, 'm6_matita'))
    return C.unisci('M6_Scritta', p)


# ---------------------------------------------------------------- appoggiati
def _radiolina():
    p = []
    yf = -0.0325
    p.append(C.box_da('corpo', (-0.1, yf, 0), (0.1, 0.0325, 0.12), 'm6_radio', smussa=0.012, seg=2))
    p.append(C.cil('altoparlante', 0.04, 0.006, (-0.045, yf - 0.001, 0.058), 'm6_griglia', asse='Y', seg=16))
    for k in range(4):
        z = 0.034 + 0.016 * k
        p.append(C.box(f'fessura{k}', (0.052, 0.004, 0.004), (-0.045, yf - 0.0045, z), 'plastica_nera', smussa=0, seg=1))
    p.append(C.box_da('quadrante', (0.018, yf - 0.003, 0.068), (0.088, yf + 0.003, 0.1), 'carta', smussa=0.002, seg=1))
    p.append(C.box_da('lancetta', (0.048, yf - 0.006, 0.071), (0.051, yf - 0.002, 0.097), 'plastica_rossa', smussa=0, seg=1))
    for k, x in enumerate((0.035, 0.072)):
        p.append(C.cil(f'manopola{k}', 0.011, 0.012, (x, yf - 0.004, 0.036), 'plastica_nera', asse='Y', smussa=0.002, seg=12))
    # la maniglia sopra e l'antenna inclinata
    for s in (-1, 1):
        p.append(C.box(f'attacco{s}', (0.012, 0.016, 0.02), (s * 0.07, 0, 0.128), 'plastica_nera', smussa=0.004, seg=1))
    p.append(C.box('maniglia', (0.16, 0.016, 0.012), (0, 0, 0.142), 'plastica_nera', smussa=0.005, seg=2))
    a, b = Vector((0.086, 0.02, 0.118)), Vector((0.086 + 0.17 * math.sin(math.radians(-28)), 0.02, 0.118 + 0.17 * math.cos(math.radians(28))))
    d = b - a
    ant = C.cil('antenna', 0.0028, d.length, tuple((a + b) / 2), 'ferro_medio', seg=6)
    ant.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    p.append(ant)
    p.append(C.sfera('pallino', 0.005, tuple(b), 'ferro_medio', seg=8))
    return C.unisci('M6_Radiolina', p)


def _carta(p, pref, x, y, z, gradi, su, seme='rosso'):
    """Una carta spessa 3 mm (le carte vere sono 6,3 × 8,8 cm): coperta (su=False) o scoperta con il seme in rilievo."""
    W, L, S = 0.065, 0.09, 0.003
    r = (0, 0, math.radians(gradi))
    p.append(C.box(pref, (W, L, S), (x, y, z + S / 2), 'carta' if su else 'm6_dorso', smussa=0.0012, seg=1, rot=r))
    if su:
        m = 'plastica_rossa' if seme == 'rosso' else 'plastica_nera'
        p.append(C.box(pref + '_seme', (0.018, 0.018, 0.004), (x, y, z + S + SU - 0.002), m, smussa=0, seg=1, rot=(0, 0, math.radians(gradi + 45))))
        for k, (dx, dy) in enumerate(((-0.022, 0.033), (0.022, -0.033))):
            c, s = math.cos(r[2]), math.sin(r[2])
            p.append(C.box(pref + f'_angolo{k}', (0.008, 0.012, 0.004), (x + dx * c - dy * s, y + dx * s + dy * c, z + S + SU - 0.002), m, smussa=0, seg=1, rot=r))
    return z + S


def _carte():
    p = []
    # il mazzo coperto: la pila bianca e la carta di sopra blu
    p.append(C.box_da('mazzo', (-0.145, 0.015, 0), (-0.08, 0.105, 0.009), 'carta', smussa=0.0015, seg=1))
    p.append(C.box_da('mazzo_dorso', (-0.145, 0.015, 0.009), (-0.08, 0.105, 0.012), 'm6_dorso', smussa=0.0012, seg=1))
    # tre colonne: le carte coperte in fila, l'ultima scoperta, ognuna 3 mm sopra quella che copre
    semi = ['rosso', 'nero', 'rosso', 'nero']
    for c in range(3):
        x = -0.04 + 0.075 * c
        z = 0.0
        for k in range(c + 1):
            ult = k == c
            z = _carta(p, f'c{c}_{k}', x, 0.06 - 0.022 * k, z, (c - 1) * 1.5, ult, semi[(c + k) % 4])
    # una carta scoperta pescata, accanto al mazzo
    _carta(p, 'pescata', -0.112, -0.055, 0.0, 8, True, 'nero')
    return C.unisci('M6_Carte', p)


def _lettere():
    p = []
    mats = ['m6_busta', 'carta', 'm6_busta2', 'm6_busta', 'carta']
    z = 0.0
    for k, (g, m) in enumerate(zip((-7, 4, -2, 9, -4), mats)):
        p.append(C.box(f'busta{k}', (0.162, 0.114, 0.003), (0.003 * k, -0.002 * k, z + 0.0015), m, smussa=0.0012, seg=1, rot=(0, 0, math.radians(g))))
        z += 0.003
    # sulla prima: il francobollo e l'indirizzo, in rilievo
    g = math.radians(-4)
    c, s = math.cos(g), math.sin(g)
    ox, oy = 0.012, -0.008
    def su(dx, dy):
        return (ox + dx * c - dy * s, oy + dx * s + dy * c, z + SU - 0.002)
    p.append(C.box('francobollo', (0.022, 0.026, 0.004), su(0.06, 0.035), 'm6_rosso', smussa=0, seg=1, rot=(0, 0, g)))
    for k in range(3):
        p.append(C.box(f'riga{k}', (0.065 - 0.012 * (k == 2), 0.004, 0.004), su(0.01, -0.01 - 0.012 * k), 'inchiostro', smussa=0, seg=1, rot=(0, 0, g)))
    return C.unisci('M6_Lettere', p)


def _tazza():
    p = []
    p.append(C.tornio('tazza', [(0.0, 0.0), (0.034, 0.0), (0.038, 0.004), (0.041, 0.09), (0.0365, 0.09), (0.034, 0.012), (0.0, 0.012)],
                      (0, 0, 0), 'ceramica', seg=16))
    p.append(C.cil('caffe', 0.0352, 0.004, (0, 0, 0.066), 'm6_caffe', seg=16))
    p.append(C.tornio('fascia', [(0.0, 0.03), (0.0425, 0.03), (0.0425, 0.046), (0.0, 0.046)], (0, 0, 0), 'plastica_rossa', seg=16))
    p.append(C._oggetto('manico', C._toro(0.022, 0.0055, 12, 6), 'ceramica', (0.044, 0, 0.05), (math.pi / 2, 0, 0), 0, 1))
    return C.unisci('M6_Tazza', p)


def _libro(p, pref, L, W, H, mat, x, y, z, gradi):
    """Libro steso: due copertine, il dorso verso -Y e le pagine rientrate di 3 mm."""
    parti = [C.box_da(pref + '_sotto', (-L / 2, -W / 2, 0), (L / 2, W / 2, 0.003), mat, smussa=0.001, seg=1),
             C.box_da(pref + '_sopra', (-L / 2, -W / 2, H - 0.003), (L / 2, W / 2, H), mat, smussa=0.001, seg=1),
             C.box_da(pref + '_dorso', (-L / 2, -W / 2, 0), (L / 2, -W / 2 + 0.004, H), mat, smussa=0.002, seg=1),
             C.box_da(pref + '_pagine', (-L / 2 + 0.003, -W / 2 + 0.003, 0.002), (L / 2 - 0.003, W / 2 - 0.003, H - 0.002), 'carta', smussa=0, seg=1)]
    for o in parti:
        o.location = (o.location.x, o.location.y, o.location.z)
    bpy.context.view_layer.update()
    m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(gradi), 4, 'Z')
    for o in parti:
        o.matrix_world = m @ o.matrix_world
    p += parti
    return z + H


def _libri():
    p = []
    z = _libro(p, 'l1', 0.24, 0.165, 0.036, 'm6_libro1', 0, 0, 0.0, 0)
    z = _libro(p, 'l2', 0.21, 0.145, 0.028, 'm6_libro2', 0.008, -0.004, z, 6)
    _libro(p, 'l3', 0.18, 0.125, 0.022, 'm6_libro3', -0.006, 0.004, z, -5)
    return C.unisci('M6_Libri', p)


def _scacchiera():
    p = []
    L = 0.22
    p.append(C.box_da('base', (-L / 2, -L / 2, 0), (L / 2, L / 2, 0.012), 'legno_scuro', smussa=0.003, seg=1))
    # il campo chiaro 2 mm più largo delle case per lato: i fianchi delle case di bordo non stanno sul suo fianco
    p.append(C.box_da('campo', (-0.098, -0.098, 0.012), (0.098, 0.098, 0.015), 'legno_chiaro', smussa=0, seg=1))
    c = 0.192 / 8
    for i in range(8):
        for j in range(8):
            if (i + j) % 2 == 0:
                x, y = -0.096 + c * (i + 0.5), -0.096 + c * (j + 0.5)
                p.append(C.box(f'casa{i}{j}', (c, c, 0.004), (x, y, 0.015 + SU - 0.002), 'legno_scuro', smussa=0, seg=1))
    # i pezzi rimasti: pedoni, torri, il re
    def pezzo(nome, i, j, mat, tipo):
        x, y = -0.096 + c * (i + 0.5), -0.096 + c * (j + 0.5)
        z = 0.015
        if tipo == 'pedone':
            prof = [(0.0, z), (0.0085, z), (0.0085, z + 0.004), (0.004, z + 0.012), (0.0035, z + 0.018), (0.006, z + 0.022), (0.0, z + 0.03)]
        elif tipo == 'torre':
            prof = [(0.0, z), (0.009, z), (0.009, z + 0.004), (0.0055, z + 0.01), (0.0055, z + 0.026), (0.0085, z + 0.03), (0.0085, z + 0.036), (0.0, z + 0.036)]
        else:
            prof = [(0.0, z), (0.0095, z), (0.0095, z + 0.005), (0.0055, z + 0.014), (0.005, z + 0.034), (0.008, z + 0.04), (0.003, z + 0.046), (0.0, z + 0.05)]
        p.append(C.tornio(nome, prof, (x, y, 0), mat, seg=8))
    bianchi = [(1, 1, 'pedone'), (2, 2, 'pedone'), (5, 1, 'pedone'), (6, 1, 'pedone'), (0, 0, 'torre'), (4, 0, 're'), (3, 3, 'pedone')]
    neri = [(1, 6, 'pedone'), (3, 4, 'pedone'), (5, 5, 'pedone'), (6, 6, 'pedone'), (7, 7, 'torre'), (4, 7, 're'), (2, 5, 'torre')]
    for k, (i, j, t) in enumerate(bianchi):
        pezzo(f'b{k}', i, j, 'plastica_bianca', t)
    for k, (i, j, t) in enumerate(neri):
        pezzo(f'n{k}', i, j, 'plastica_nera', t)
    return C.unisci('M6_Scacchiera', p)


def _barattoli():
    p = []
    # pelati in latta, barattolo di pasta, barattolo del caffè, bottiglia d'olio
    p.append(C.cil('latta', 0.037, 0.11, (-0.1, 0, 0.055), 'alluminio', seg=14))
    p.append(C.cil('etichetta_latta', 0.0395, 0.07, (-0.1, 0, 0.055), 'm6_pelati', seg=14))
    p.append(C.tornio('pasta', [(0.0, 0.0), (0.04, 0.0), (0.042, 0.004), (0.042, 0.13), (0.03, 0.142), (0.0, 0.142)], (-0.02, 0.005, 0), 'm6_pasta', seg=14))
    p.append(C.cil('tappo_pasta', 0.032, 0.016, (-0.02, 0.005, 0.146), 'm6_rosso', smussa=0.003, seg=14))
    p.append(C.cil('caffe', 0.034, 0.1, (0.055, -0.01, 0.05), 'm6_marrone', seg=14))
    p.append(C.cil('fascia_caffe', 0.0365, 0.03, (0.055, -0.01, 0.06), 'm6_oro', seg=14))
    p.append(C.cil('coperchio_caffe', 0.036, 0.01, (0.055, -0.01, 0.105), 'm6_oro', smussa=0.002, seg=14))
    p.append(C.tornio('olio', [(0.0, 0.0), (0.03, 0.0), (0.032, 0.006), (0.032, 0.17), (0.014, 0.21), (0.012, 0.24), (0.0, 0.24)], (0.11, 0.012, 0), 'm6_olio', seg=12))
    p.append(C.cil('tappo_olio', 0.0135, 0.018, (0.11, 0.012, 0.246), 'm6_verde', seg=10))
    return C.unisci('M6_Barattoli', p)


def _ciabatta(p, pref, x, y, gradi, mat):
    """Una ciabatta: la suola sagomata e la fascia gonfia sul davanti (la punta verso -Y)."""
    pts = []
    for i in range(16):
        t = 2 * math.pi * i / 16
        yy = 0.135 * math.sin(t)
        w = 0.046 + 0.008 * (-math.sin(t))          # più larga davanti (y < 0)
        pts.append((w * math.cos(t), yy))
    parti = [_prisma(pref + '_suola', pts, 0.0, 0.022, 'm6_suola', smussa=0.006),
             C.box(pref + '_fascia', (0.1, 0.075, 0.038), (0, -0.055, 0.03), mat, smussa=0.017, seg=3)]
    bpy.context.view_layer.update()
    m = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(gradi), 4, 'Z')
    for o in parti:
        o.matrix_world = m @ o.matrix_world
    p += parti


def _ciabatte(nome, mat):
    p = []
    _ciabatta(p, 's', -0.065, 0.01, 6, mat)
    _ciabatta(p, 'd', 0.065, -0.02, -10, mat)
    return C.unisci(nome, p)


def _bottiglia(p, pref, x, y, z, verso):
    """Bottiglia da un litro coricata lungo X, il collo verso `verso` (+1 / -1)."""
    prof = [(0.0, 0.0), (0.036, 0.0), (0.04, 0.008), (0.04, 0.19), (0.03, 0.225), (0.014, 0.245), (0.014, 0.25),
            (0.016, 0.25), (0.016, 0.268), (0.0, 0.268)]
    b = C.tornio(pref, prof[:7] + [(0.0, 0.25)], (0, 0, 0), 'm6_bottiglia', seg=10)
    t = C.tornio(pref + '_tappo', [(0.0, 0.248), (0.016, 0.248), (0.016, 0.268), (0.0, 0.268)], (0, 0, 0), 'm6_tappo', seg=10)
    for o in (b, t):
        o.rotation_euler = (0, math.radians(90 * verso), 0)
        o.location = (x, y, z)
    p += [b, t]


def _pesi():
    p = []
    for s in (-1, 1):
        x0 = s * 0.22
        for k, y in enumerate((-0.041, 0.041)):
            _bottiglia(p, f'bottiglia{s}{k}', x0, y, 0.04, s)
        for k, dx in enumerate((0.05, 0.17)):
            p.append(C.box(f'nastro{s}{k}', (0.035, 0.172, 0.11), (x0 + s * dx, 0, 0.055), 'm6_nastro', smussa=0.03, seg=3))
    p.append(C.cil('manico', 0.0125, 0.84, (0, 0, 0.0745), 'legno_chiaro', asse='X', seg=10))
    return C.unisci('M6_Pesi', p)


def _tappetino():
    p = []
    W, L = 0.62, 1.05
    p.append(C.box_da('tappeto', (-W / 2, -L / 2, 0), (W / 2, L / 2, 0.005), 'm6_tappeto', smussa=0.002, seg=1))
    z1 = 0.005 + 0.003
    # la cornice chiara, il campo verde con la nicchia ad arco verso -Y, le frange
    def fascia(nome, x0, y0, x1, y1, mat):
        p.append(C.box_da(nome, (x0, y0, 0.004), (x1, y1, z1), mat, smussa=0, seg=1))
    b, w = 0.05, 0.022
    fascia('bordo_n', -W / 2 + b, L / 2 - b - w, W / 2 - b, L / 2 - b, 'm6_tappeto2')
    fascia('bordo_s', -W / 2 + b, -L / 2 + b, W / 2 - b, -L / 2 + b + w, 'm6_tappeto2')
    fascia('bordo_o', -W / 2 + b, -L / 2 + b + w, -W / 2 + b + w, L / 2 - b - w, 'm6_tappeto2')
    fascia('bordo_e', W / 2 - b - w, -L / 2 + b + w, W / 2 - b, L / 2 - b - w, 'm6_tappeto2')
    yb = -L / 2 + b + w + 0.04 + 0.17 * 1.3      # base dell'arco della nicchia (la punta 4 cm dentro la cornice)
    arco = [(0.17 * math.cos(math.pi * i / 10), yb - 0.17 * math.sin(math.pi * i / 10) * 1.3) for i in range(11)]
    nicchia = [(-0.17, L / 2 - b - w - 0.05), (-0.17, yb)] + arco[::-1][1:-1] + [(0.17, yb), (0.17, L / 2 - b - w - 0.05)]
    p.append(_prisma('nicchia', nicchia, 0.004, z1, 'm6_tappeto3'))
    for k in range(9):
        for s in (-1, 1):
            x = -W / 2 + 0.05 + (W - 0.1) * k / 8
            p.append(C.box(f'frangia{s}{k}', (0.008, 0.04, 0.003), (x, s * (L / 2 + 0.018), 0.0015), 'm6_tappeto2', smussa=0, seg=1))
    return C.unisci('M6_Tappetino', p)


# ---------------------------------------------------------------- costruzione
def costruisci(contorno=True):
    C.collezione('M6 Vita nelle celle')
    muro = [_foto(), _disegno_casa(), _disegno_arcobaleno(), _calendario(), _poster_calcio(), _poster_mare(), _poster_moto(),
            _santino(), _asciugamano('M6_Asciugamano1', 'm6_spugna1'), _asciugamano('M6_Asciugamano2', 'm6_spugna2'),
            _tacche(), _scritta_isolamento()]
    fili = [_filo('M6_Filo1', [('maglietta', -0.3, 'lenzuolo'), ('calzino', 0.05, 'm6_calzino'), ('calzino', 0.17, 'm6_calzino'), ('boxer', 0.4, 'm6_boxer')]),
            _filo('M6_Filo2', [('canottiera', -0.33, 'lenzuolo'), ('pantaloncini', 0.04, 'm6_shorts'), ('asciugamano', 0.37, 'm6_spugna1')])]
    sopra = [_radiolina(), _carte(), _lettere(), _tazza(), _libri(), _scacchiera(), _barattoli()]
    terra = [_ciabatte('M6_CiabatteBlu', 'm6_ciabatta'), _ciabatte('M6_CiabatteNere', 'plastica_nera'), _pesi(), _tappetino()]
    radici = muro + fili + sopra + terra

    cont = []
    if contorno:
        cont += C.parete(-1.6, 1.6, 0, 2.2, y=0.0)
        cont += C.plastico(-1.6, -1.6, 1.6, 0.0, muri=(), alto=0.1)

    def posa():
        # sul muro: in alto i poster e il calendario, in mezzo foto, disegni e santino, sotto asciugamani e scritte
        pos = {'M6_PosterCalcio': (-1.15, 1.85), 'M6_PosterMare': (-0.6, 1.85), 'M6_PosterMoto': (-0.05, 1.85), 'M6_Calendario': (0.5, 1.85),
               'M6_Foto': (-1.2, 1.35), 'M6_DisegnoCasa': (-0.8, 1.35), 'M6_DisegnoArcobaleno': (-0.45, 1.35), 'M6_Santino': (-0.1, 1.35),
               'M6_Tacche': (0.2, 1.4), 'M6_Scritta': (0.6, 1.4), 'M6_Asciugamano1': (1.0, 1.55), 'M6_Asciugamano2': (1.35, 1.55)}
        for o in muro:
            x, z = pos[o.name]
            o.location = (x, 0, z)
        fili[0].location = (-0.7, 0, 0.95)
        fili[1].location = (0.75, 0, 0.95)
        for k, o in enumerate(sopra):
            o.location = (-1.2 + 0.36 * k, -0.6, 0)
        terra[0].location = (-1.2, -1.15, 0)
        terra[1].location = (-0.8, -1.15, 0)
        terra[2].location = (-0.05, -1.15, 0)
        terra[3].location = (0.95, -1.1, 0)
        terra[3].rotation_euler.z = math.radians(90)

    def posa_vicino():
        posa()

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=12, quota=18, lente=50, posa=posa, inquadra=radici, margine=0.96, lato=(1600, 1100)),
                  dict(nome='muro', azimut=0, quota=4, lente=50, posa=posa_vicino, inquadra=muro, margine=0.96, lato=(1600, 900)),
                  dict(nome='tavolo', azimut=20, quota=35, lente=50, posa=posa_vicino, inquadra=sopra, margine=0.94, lato=(1600, 800))],
    }
