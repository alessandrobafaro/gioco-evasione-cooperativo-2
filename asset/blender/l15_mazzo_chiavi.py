# L15 · Mazzi di chiavi: quelle che le piante nominano. La porta del deposito "si apre con la chiave del magazziniere",
# le caldaie le spegne "un tecnico esterno, con le sue chiavi", nell'armadio blindato del comandante ci sono "le chiavi
# di riserva di tutto l'istituto". Oggetti da raccogliere. SCALA 2:1 come la chiave L1 (devono leggersi da lontano).
# Tre oggetti, adagiati sul piano XY come se fossero caduti a terra; origine al centro dell'ingombro. Nessuna parte mobile.
#   L15_MazzoMagazziniere  anello grosso d'acciaio (Ø 15 cm) con 4 chiavi diverse: a doppia mappa lunga con la testa
#                          verde, a mappa grande da porta vecchia (ferro brunito), piatta da cilindro, piccola da
#                          lucchetto (ottone); targhetta di plastica gialla con scritto DEPOSITO. 44 × 43 cm.
#   L15_MazzoTecnico       moschettone nero da cintura con la leva chiara, 3 chiavi (a croce per i quadri e le caldaie,
#                          piatta da cilindro, piccola da armadietto) e la targhetta arancio C.T. (centrale termica),
#                          dello stesso arancio della tuta del tecnico di M3. 28 × 20 cm.
#   L15_MazzoRiserva       anello (Ø 19 cm) con 5 chiavi, ognuna seguita dalla sua targhetta rossa numerata, infilato
#                          nel foro di una tavoletta di legno con scritto RISERVA, come quelle delle portinerie. 53 × 49 cm.
import math
import bmesh, bpy
from mathutils import Vector, Matrix
import comune as C

NOME = 'L15-mazzo-chiavi'

C.colori({
    'l15_arancio_ct': ('#E3762F', 0.45, 0),       # lo stesso arancio della tuta del tecnico (M3)
})


# ---------------------------------------------------------------- attrezzi di questo file
def toro(nome, R, r, loc, mat, rot=(0, 0, 0), schiaccia=1.0, seg=24, seg_tubo=6):
    """Come C.toro, ma con meno facce attorno al tubo (gli anelli sottili non ne hanno bisogno)."""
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
    return C._oggetto(nome, bm, mat, loc, rot, 0, 1)


def scritta(nome, s, alto, loc, rot, mat, res=2):
    """Scritta piatta (una faccia sola, pochi triangoli), come in F5: va staccata di un millimetro dalla superficie."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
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


def lastra(nome, giri, z0, z1, mat, smussa=0.0, seg=1):
    """Lastra piatta fra z0 e z1 dal contorno giri[0] (piano XY), con i fori giri[1:] (passanti).
    Lo smusso arrotonda solo gli orli di sopra (contorno e fori): la faccia di sotto sta a terra e non si vede."""
    bm = bmesh.new()
    peso = bm.edges.layers.float.new('bevel_weight_edge')
    sotto, sopra, fianchi = [], [], []
    for g in giri:
        vb = [bm.verts.new((x, y, z0)) for x, y in g]
        vt = [bm.verts.new((x, y, z1)) for x, y in g]
        n = len(g)
        for i in range(n):
            j = (i + 1) % n
            sotto.append(bm.edges.new((vb[i], vb[j])))
            e = bm.edges.new((vt[i], vt[j]))
            e[peso] = 1.0
            sopra.append(e)
            fianchi.append((vb[i], vb[j], vt[j], vt[i]))
    for f in fianchi:
        bm.faces.new(f)
    bmesh.ops.triangle_fill(bm, use_beauty=True, use_dissolve=False, edges=sotto)
    bmesh.ops.triangle_fill(bm, use_beauty=True, use_dissolve=False, edges=sopra)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)
    if smussa > 0:
        m = ob.modifiers.new('Smusso', 'BEVEL')
        m.width = smussa
        m.segments = seg
        m.limit_method = 'WEIGHT'
        m.use_clamp_overlap = True
    return ob


def guaina(nome, punti, raggi, mat, lati=8):
    """Tubo a sezione tonda lungo una spezzata, con il suo raggio per ogni punto (come in L14)."""
    bm = bmesh.new()
    P = [Vector(q) for q in punti]
    n = len(P)
    T = [(P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized() for i in range(n)]
    u = T[0].orthogonal().normalized()
    giri = []
    for i in range(n):
        u = (u - T[i] * u.dot(T[i])).normalized()
        v = T[i].cross(u)
        giri.append([bm.verts.new(P[i] + raggi[i] * (math.cos(2 * math.pi * j / lati) * u + math.sin(2 * math.pi * j / lati) * v))
                     for j in range(lati)])
    for i in range(n - 1):
        A, B = giri[i], giri[i + 1]
        for j in range(lati):
            k = (j + 1) % lati
            bm.faces.new((A[j], B[j], B[k], A[k]))
    bm.faces.new(giri[0][::-1])
    bm.faces.new(giri[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def liscia(ctrl, passi):
    """Punti di una curva morbida (Catmull-Rom) per i punti di controllo, passi suddivisioni per tratto."""
    P = [Vector(q) for q in ctrl]
    n = len(P)
    out = [P[0].copy()]
    for i in range(n - 1):
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, n - 1)]
        for s in range(1, passi + 1):
            t = s / passi
            out.append(0.5 * (2 * p1 + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    return out


def tondo(cx, cy, r, n=16, b=None, fase=0.0):
    b = r if b is None else b
    return [(cx + r * math.cos(fase + 2 * math.pi * i / n), cy + b * math.sin(fase + 2 * math.pi * i / n)) for i in range(n)]


def stondato(x0, y0, x1, y1, r, n=3):
    """Rettangolo con gli angoli arrotondati (n punti per angolo)."""
    pts = []
    for cx, cy, a0 in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def superellisse(cx, cy, a, b, e=2.6, n=20):
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        c, s = math.cos(t), math.sin(t)
        pts.append((cx + a * math.copysign(abs(c) ** (2 / e), c), cy + b * math.copysign(abs(s) ** (2 / e), s)))
    return pts


def asta(nome, x0, x1, r, z, mat, seg=8):
    return C.cil(nome, r, x1 - x0, ((x0 + x1) / 2, 0, z), mat, asse='X', seg=seg)


def punta(nome, x, r, z, mat):
    """Punta arrotondata della canna, verso +X (tre anelli, pochi triangoli)."""
    return C.tornio(nome, [(r, 0.0), (r * 0.8, r * 0.75), (r * 0.4, r * 1.1), (0.0, r * 1.2)], (x, 0, z), mat, seg=8,
                    rot=(0, math.radians(90), 0))


def metti(parti, x, y, ang, z=0.0, beccheggio=0.0):
    """Porta una chiave (costruita con il foro nell'origine e la punta verso +X) col foro in (x, y), girata di ang
    gradi; z alza il foro e beccheggio abbassa la punta (gradi) quando la chiave appoggia su un'altra."""
    bpy.context.view_layer.update()
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(ang), 4, 'Z') @ Matrix.Rotation(math.radians(beccheggio), 4, 'Y')
    for o in parti:
        o.matrix_world = M @ o.matrix_world
    return parti


def fondi(nome, parti):
    """Fonde i pezzi con l'origine al centro dell'ingombro e lo riporta nell'origine.
    Restituisce l'oggetto e la quota a cui va messo per stare appoggiato a terra."""
    bpy.context.view_layer.update()
    pts = C._punti(parti)
    lo = [min(p[i] for p in pts) for i in range(3)]
    hi = [max(p[i] for p in pts) for i in range(3)]
    centro = tuple((a + b) / 2 for a, b in zip(lo, hi))
    ob = C.unisci(nome, parti, centro)
    ob.location = (0, 0, 0)
    return ob, centro[2] - lo[2]


# ---------------------------------------------------------------- le chiavi (2:1, foro nell'origine, punta verso +X)
def chiave_doppia_mappa(k, mat='acciaio_anello', testa='plastica_nera', lunga=0.18):
    """Chiave a doppia mappa da porta blindata: testa di plastica, canna tonda, due mappe a gradini in punta."""
    p = []
    zc = 0.0058
    p.append(lastra(f'dm_testa{k}', [stondato(-0.02, -0.029, 0.046, 0.029, 0.017, 3), tondo(0, 0, 0.009, 10)], zc - 0.0058, zc + 0.0058,
                    testa, smussa=0.0035, seg=1))
    p.append(asta(f'dm_collare{k}', 0.044, 0.058, 0.0105, zc, mat, seg=10))
    xa, xb = 0.05, 0.05 + lunga
    p.append(asta(f'dm_canna{k}', xa, xb, 0.0055, zc, mat))
    p.append(punta(f'dm_punta{k}', xb, 0.0055, zc, mat))
    # le due mappe uguali, una per parte, con i gradini
    x0 = xb - 0.058
    g = [(0.0, 0.004), (0.054, 0.004), (0.054, 0.02), (0.046, 0.02), (0.046, 0.029), (0.033, 0.029), (0.033, 0.016),
         (0.022, 0.016), (0.022, 0.026), (0.0, 0.026)]
    for s in (1, -1):
        pts = [(x0 + x, s * y) for x, y in g]
        p.append(lastra(f'dm_mappa{k}{s}', [pts], zc - 0.0042, zc + 0.0042, mat, smussa=0.0015, seg=1))
    return p


def chiave_porta_vecchia(k, mat='ferro_scuro'):
    """Chiave a mappa grande da porta vecchia: anello ovale, collarini, canna tonda e mappa larga con due tacche."""
    p = []
    zc = 0.0075
    p.append(lastra(f'pv_anello{k}', [tondo(0, 0, 0.034, 16, 0.03), tondo(0, 0, 0.02, 12, 0.017)], zc - 0.005, zc + 0.005, mat,
                    smussa=0.003, seg=1))
    for x, r in ((0.038, 0.0115), (0.05, 0.0098)):
        p.append(C.cil(f'pv_collare{k}{x}', r, 0.008, (x, 0, zc), mat, asse='X', seg=10))
    p.append(asta(f'pv_canna{k}', 0.032, 0.196, 0.0075, zc, mat))
    p.append(punta(f'pv_punta{k}', 0.196, 0.0075, zc, mat))
    m = [(0.158, -0.004), (0.196, -0.004), (0.196, -0.043), (0.187, -0.043), (0.187, -0.031), (0.178, -0.031),
         (0.178, -0.043), (0.167, -0.043), (0.167, -0.023), (0.158, -0.023)]
    p.append(lastra(f'pv_mappa{k}', [m], zc - 0.0055, zc + 0.0055, mat, smussa=0.002, seg=1))
    return p


def chiave_cilindro(k, mat='acciaio_anello', tagli=(0.004, 0.0095, 0.005, 0.0095, 0.003, 0.0095, 0.006)):
    """Chiave piatta da cilindro: testa tonda col foro, lama con i tagli a dente di sega e la scanalatura."""
    p = []
    s = 0.006
    p.append(lastra(f'ci_testa{k}', [superellisse(0.014, 0, 0.027, 0.025, 2.4, 16), tondo(0, 0, 0.0075, 10)], 0, s, mat,
                    smussa=0.0022, seg=1))
    lama = [(0.034, 0.013), (0.034, -0.0095), (0.106, -0.0095), (0.118, -0.002), (0.118, 0.004), (0.111, 0.0095)]
    x = 0.111
    for y in tagli:
        x -= 0.0075
        lama.append((x, y))
    lama += [(0.046, 0.0095), (0.046, 0.013)]
    p.append(lastra(f'ci_lama{k}', [lama], 0, s, mat, smussa=0.0012, seg=1))
    p.append(C.box_da(f'ci_solco{k}', (0.05, -0.0045, s - 0.0005), (0.108, -0.0015, s + 0.0008), 'ferro_medio', smussa=0))
    return p


def chiave_lucchetto(k, mat='ottone'):
    """Chiave piccola da lucchetto: testa tonda e lama corta con tre tagli."""
    p = []
    s = 0.005
    p.append(lastra(f'lu_testa{k}', [tondo(0.007, 0, 0.0165, 14), tondo(0, 0, 0.0068, 8)], 0, s, mat, smussa=0.002, seg=1))
    lama = [(0.02, -0.0065), (0.062, -0.0065), (0.07, 0.0), (0.066, 0.0065), (0.06, 0.0065), (0.056, 0.002), (0.051, 0.0065),
            (0.045, 0.0065), (0.041, 0.0025), (0.036, 0.0065), (0.02, 0.0065)]
    p.append(lastra(f'lu_lama{k}', [lama], 0, s, mat, smussa=0.001, seg=1))
    return p


def chiave_croce(k, mat='alluminio'):
    """Chiave a croce per quadri elettrici e caldaie: quattro bracci con quattro punte diverse (triangolo, quadro,
    aletta, occhio per appenderla)."""
    p = []
    s = 0.012
    c = 0.062
    p.append(lastra(f'cr_occhio{k}', [tondo(0, 0, 0.014, 12), tondo(0, 0, 0.0072, 8)], 0, s, mat, smussa=0.003, seg=1))
    p.append(C.box_da(f'cr_braccio_x{k}', (0.012, -0.0065, 0), (c + 0.046, 0.0065, s), mat, smussa=0.003, seg=1))
    p.append(C.box_da(f'cr_braccio_y{k}', (c - 0.0065, -0.05, 0), (c + 0.0065, 0.05, s), mat, smussa=0.003, seg=1))
    p.append(lastra(f'cr_mozzo{k}', [tondo(c, 0, 0.0145, 12)], 0, s + 0.001, mat, smussa=0.003, seg=1))
    # punte: triangolo, quadro, aletta con il taglio
    p.append(lastra(f'cr_triangolo{k}', [[(c + 0.042, -0.012), (c + 0.068, 0.0), (c + 0.042, 0.012)]], 0.0005, s - 0.0005, mat, smussa=0.002, seg=1))
    p.append(C.box_da(f'cr_quadro{k}', (c - 0.009, 0.048, 0.0005), (c + 0.009, 0.066, s - 0.0005), mat, smussa=0.002, seg=1))
    p.append(C.box_da(f'cr_aletta{k}', (c - 0.011, -0.068, 0.002), (c + 0.011, -0.048, s - 0.002), mat, smussa=0.002, seg=1))
    p.append(C.box_da(f'cr_fessura{k}', (c - 0.0015, -0.069, s - 0.0025), (c + 0.0015, -0.054, s - 0.0016), 'ferro_scuro', smussa=0))
    return p


def targhetta(k, testo, lungo, largo, mat, mat_testo, alto, s=0.007, n=3, nf=8, capovolta=False):
    """Targhetta di plastica col foro a un capo (nell'origine) e la scritta lungo +X (capovolta: girata di 180°,
    per le targhette che puntano verso sinistra)."""
    p = []
    p.append(lastra(f'tg{k}', [stondato(-0.012, -largo / 2, lungo - 0.012, largo / 2, min(0.012, largo / 2 - 0.002), n), tondo(0, 0, 0.0075, nf)],
                    0, s, mat, smussa=0.0022, seg=1))
    p.append(scritta(f'tg_scritta{k}', testo, alto, ((lungo - 0.012) / 2 + 0.006, 0, s + 0.0008), (0, 0, math.pi if capovolta else 0), mat_testo))
    return p


# ---------------------------------------------------------------- i tre mazzi
def _magazziniere():
    p = []
    R, rw = 0.07, 0.0055
    p.append(toro('anello', R, rw, (0, 0, 0.0062), 'acciaio_anello', seg=28))
    # chiavi a ventaglio attorno all'anello, ognuna col foro infilato nell'anello
    for parti, a, dev in ((chiave_doppia_mappa(1, testa='plastica_verde'), -75, 4),
                          (chiave_porta_vecchia(2), -14, -3),
                          (chiave_cilindro(3), 44, 6),
                          (chiave_lucchetto(4), 94, 10),
                          (targhetta(5, 'DEPOSITO', 0.125, 0.04, 'plastica_gialla', 'inchiostro', 0.0165, capovolta=True), 152, 8)):
        x, y = R * math.cos(math.radians(a)), R * math.sin(math.radians(a))
        p += metti(parti, x, y, a + dev)
    return fondi('L15_MazzoMagazziniere', p)


def _tecnico():
    p = []
    # moschettone a D: il dorso dritto in basso (ci stanno le chiavi), la leva chiara sul lato lungo in alto
    rw, zc = 0.0058, 0.0058
    H, N = Vector((-0.02, 0.041, zc)), Vector((0.062, 0.022, zc))
    ctrl = [H, (-0.05, 0.034, zc), (-0.068, 0.012, zc), (-0.066, -0.016, zc), (-0.048, -0.031, zc), (0.0, -0.034, zc),
            (0.045, -0.031, zc), (0.066, -0.014, zc), (0.07, 0.006, zc), N]
    pts = liscia(ctrl, 2)
    p.append(guaina('moschettone', pts, [rw] * len(pts), 'ferro_scuro', lati=8))
    p.append(guaina('leva', [N + Vector((-0.004, 0.003, 0)), H + Vector((0.004, -0.001, 0))], [rw * 0.8] * 2, 'acciaio_anello', lati=8))
    p.append(C.sfera('naso', rw * 1.3, tuple(N), 'ferro_scuro', seg=8))
    p.append(C.sfera('cerniera', rw * 1.3, tuple(H), 'ferro_scuro', seg=8))
    # le chiavi e la targhetta appese al dorso, a ventaglio verso -Y
    for parti, x, ang in ((chiave_croce(1), -0.05, -150),
                          (chiave_cilindro(2, 'ottone', (0.003, 0.009, 0.0045, 0.0095, 0.0035, 0.0095, 0.0055)), -0.018, -100),
                          (chiave_lucchetto(3, 'acciaio_anello'), 0.016, -62),
                          (targhetta(4, 'C.T.', 0.085, 0.038, 'l15_arancio_ct', 'inchiostro', 0.022), 0.048, -22)):
        p += metti(parti, x, -0.034 + 1.48 * x * x, ang)           # sul dorso del moschettone
    return fondi('L15_MazzoTecnico', p)


def _riserva(G=-35):
    """G: di quanto è girato tutto il mazzo (la tavoletta va in alto a sinistra e la scritta si legge)."""
    p = []
    R, rw = 0.09, 0.005
    p.append(toro('anello', R, rw, (0, 0, 0.0065), 'acciaio_anello', seg=24, seg_tubo=5))
    # la tavoletta di legno, infilata nell'anello dal suo foro
    sp = 0.016
    tav = [lastra('tavoletta', [stondato(-0.29, -0.04, 0.024, 0.04, 0.018, 2), tondo(0, 0, 0.0115, 8)], 0, sp, 'legno_chiaro', smussa=0.004),
           scritta('riserva', 'RISERVA', 0.036, (-0.14, 0.002, sp + 0.0008), (0, 0, 0), 'inchiostro')]
    p += metti(tav, R * math.cos(math.radians(180 + G)), R * math.sin(math.radians(180 + G)), G)
    # cinque chiavi, ognuna seguita sull'anello dalla sua targhetta rossa numerata
    chiavi = [(chiave_cilindro(1, tagli=(0.005, 0.0095, 0.003, 0.008, 0.0095, 0.004, 0.0095)), -128, '12'),
              (chiave_doppia_mappa(2, testa='plastica_blu', lunga=0.12), -76, '27'),
              (chiave_lucchetto(3, 'ottone'), -24, '3'),
              (chiave_cilindro(4, 'ottone', (0.0095, 0.004, 0.0095, 0.006, 0.003, 0.0095, 0.005)), 28, '41'),
              (chiave_lucchetto(5, 'acciaio_anello'), 80, '8')]
    for k, (parti, a, num) in enumerate(chiavi):
        a += G
        p += metti(parti, R * math.cos(math.radians(a)), R * math.sin(math.radians(a)), a - 4)
        b = a + 26
        giu = abs((b + 8 + 180) % 360 - 180) > 95          # le targhette che puntano a sinistra hanno il numero girato
        tg = targhetta(f'n{k}', num, 0.066, 0.032, 'rosso_etichetta', 'targhetta', 0.022, s=0.006, n=2, nf=6, capovolta=giu)
        p += metti(tg, R * math.cos(math.radians(b)), R * math.sin(math.radians(b)), b + 8)
    return fondi('L15_MazzoRiserva', p)


def costruisci(contorno=True):
    C.collezione('L15 Mazzi di chiavi')
    pezzi = [_magazziniere(), _tecnico(), _riserva()]
    radici = [o for o, _ in pezzi]

    def posa():
        for (o, z), r in zip(pezzi, (0, 0, 0)):
            o.location.z = z
            o.rotation_euler.z = math.radians(r)
        C.in_fila(radici, spazio=0.08)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=10, quota=48, lente=60, posa=posa, inquadra=radici, margine=0.86, lato=(1400, 900))],
    }
