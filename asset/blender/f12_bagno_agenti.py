# F12 · Bagno degli agenti (primo piano, Ala C, in fondo allo spogliatoio): la cabina del WC in pannelli di laminato
# sollevati su piedini inox, con la porta e il nottolino libero/occupato; il WC sospeso in ceramica con la placca di
# scarico a muro; il lavabo sospeso con il miscelatore a leva, il sifone cromato a vista, lo specchio vero e la
# mensolina di vetro; il distributore di salviette di carta con il cestino. Dalla pianta: WC contro il muro est della
# zona bagnata, due lavabi sul muro sud dello spogliatoio a 1,00 m l'uno dall'altro. È il bagno del personale:
# ceramica bianca, più civile dell'acciaio delle celle, ma sempre da edificio pubblico.
#
# Oggetti per il gioco (tutte le radici esportate nell'origine):
#   F12_Cabina       origine a terra al centro dell'ingombro: 0,90 (X) × 1,50 (Y) m, alta 2,00; pannelli da 0,15 m
#                    in su, spessi 3 cm. Il fondo (+Y) va contro il muro del WC, la porta è sul davanti (-Y), il fianco
#                    chiuso è a +X; il lato -X è aperto e va contro un muro (o contro il box doccia di F13)
#   F12_Porta        figlia della cabina, perno sull'asse delle cerniere (a destra guardando da -Y: x = +0,3475,
#                    y = -0,72, sulla faccia interna del fronte); larga 0,60. Si apre verso l'interno (+Y) ruotando
#                    su Z da 0 a -90° (a -90° sta lungo il fianco, senza toccarlo)
#   F12_Nottolino    figlio della porta, perno sull'asse del chiavistello (x = -0,18, z = 1,13, a metà spessore della
#                    porta): ruota su Y da 0 (libero: verde nelle due finestrelle fuori, aletta verticale dentro)
#                    a +90° (occupato: rosso fuori, aletta orizzontale dentro)
#   F12_WC           WC sospeso: origine sul muro (y = 0) a livello del pavimento, sporge verso -Y (0,54 m); orlo a
#                    0,40 m. Fusi: placca di scarico a due tasti (a 1,05 m), portarotolo con il rotolo e scopino a terra
#   F12_Coperchio    figlio del WC, perno sull'asse delle cerniere; si alza ruotando su X da 0 a -98° (si appoggia al muro)
#   F12_Lavabo       lavabo sospeso 0,55 × 0,45 m, bordo a 0,85 m: origine sul muro (y = 0) a livello del pavimento,
#                    sotto l'asse del lavabo; sporge verso -Y. Fusi: specchio (0,50 × 0,63 m, da 1,17 m) con la
#                    mensolina di vetro e il dispenser del sapone a muro (a +0,38 m). I due lavabi sono copie
#   F12_Asciugamani  distributore di salviette di carta: origine sul muro (y = 0) al centro della scatola; va a 1,30 m
#                    da terra. Fuso: il cestino a muro sotto (orlo a 0,80 m da terra, con la scatola a 1,30). La cassa è
#                    aperta davanti e dentro c'è la pila delle salviette
#   F12_SportelloSalviette  figlio del distributore: il coperchio davanti, con la finestrella del livello e la serratura
#                    (si apre con la chiave per ricaricarlo). Perno sulla cerniera in basso, sull'orlo della cassa
#                    (0, -0,098, -0,19 dall'origine del distributore); si apre ruotando su X da 0 a +100° (si abbassa
#                    verso -Y)
import math
import bmesh
import bpy
import comune as C

NOME = 'F12-bagno-agenti'

C.colori({
    'f12_hpl': ('#7E9FB8', 0.45, 0),          # laminato delle cabine, uguale a F13
    'f12_specchio': ('#BFD3DE', 0.04, 0),     # vetro dello specchio, grigio-azzurro lucido
    'f12_riflesso': ('#EAF2F6', 0.04, 0),     # i due riflessi chiari sullo specchio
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


def _loft(nome, anelli, mat):
    """Superficie chiusa che passa per gli anelli dati (liste di punti con lo stesso numero di vertici, o un punto
    solo); il primo e l'ultimo anello si chiudono con un tappo. Serve per le ceramiche con la schiena piatta a muro,
    che il tornio non sa fare."""
    bm = bmesh.new()
    vv = [[bm.verts.new(p) for p in a] for a in anelli]
    for A, B in zip(vv, vv[1:]):
        n = max(len(A), len(B))
        for i in range(n):
            j = (i + 1) % n
            if len(A) == 1:
                bm.faces.new((A[0], B[i], B[j]))
            elif len(B) == 1:
                bm.faces.new((A[i], A[j], B[0]))
            else:
                bm.faces.new((A[i], A[j], B[j], B[i]))
    for a in (vv[0], vv[-1]):
        if len(a) > 2:
            bm.faces.new(a)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _anello_u(r, z, yc, sy, seg, e=0.3):
    """Anello a U per le ceramiche a muro: davanti mezzo ovale (r su X, r·sy su Y, centro in yc), dietro i fianchi
    dritti e la schiena piatta sul muro (y = 0), con gli angoli arrotondati."""
    pts = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        c, s = math.cos(a), math.sin(a)
        if s <= 1e-9:
            pts.append((r * c, yc + r * sy * s, z))
        else:
            k = min(1.0, s ** e * 1.04)
            pts.append((r * math.copysign(abs(c) ** e, c), yc * (1 - k), z))
    return pts


def _anello_ovale(r, z, yc, sy, seg):
    return [(r * math.cos(2 * math.pi * i / seg), yc + r * sy * math.sin(2 * math.pi * i / seg), z) for i in range(seg)]


def _ceramica(nome, fuori, dentro, yo, syo, yi, syi, fondo, seg=28):
    """Guscio di ceramica a muro: il profilo di fuori (anelli a U, dal basso fino all'orlo) e quello della conca
    (anelli ovali, dall'orlo in giù fino al punto dello scarico, `fondo` = (y, z))."""
    anelli = [_anello_u(r, z, yo, syo, seg) for r, z in fuori]
    anelli += [_anello_ovale(r, z, yi, syi, seg) for r, z in dentro]
    anelli.append([(0, fondo[0], fondo[1])])
    return _loft(nome, anelli, 'ceramica')


def _lastra(nome, punti, y0, y1, mat):
    """Lastrina: poligono convesso nel piano XZ (punti (x, z)), spessa da y0 a y1."""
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
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _spicchio(nome, r, a0, a1, centro, y0, y1, mat, passo=12):
    """Spicchio di disco nel piano XZ (angoli in gradi: 0 = +X, 90 = in alto), spesso da y0 a y1."""
    xc, zc = centro
    n = max(2, round(abs(a1 - a0) / passo))
    pts = [(xc, zc)] + [(xc + r * math.cos(math.radians(a0 + (a1 - a0) * k / n)), zc + r * math.sin(math.radians(a0 + (a1 - a0) * k / n))) for k in range(n + 1)]
    return _lastra(nome, pts, y0, y1, mat)


def _corona(nome, r0, r1, centro, y0, y1, mat, seg=20):
    """Anello piatto (corona circolare) nel piano XZ, spesso da y0 a y1."""
    xc, zc = centro
    bm = bmesh.new()
    giri = []
    for r, y in ((r1, y0), (r1, y1), (r0, y1), (r0, y0)):
        giri.append([bm.verts.new((xc + r * math.cos(2 * math.pi * i / seg), y, zc + r * math.sin(2 * math.pi * i / seg))) for i in range(seg)])
    for k in range(4):
        A, B = giri[k], giri[(k + 1) % 4]
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def _ritaglia(poli, x0, x1, z0, z1):
    """Taglia un poligono convesso (punti (x, z)) dentro il rettangolo dato."""
    for a, lim, verso in ((0, x0, 1), (0, x1, -1), (1, z0, 1), (1, z1, -1)):
        out = []
        for i in range(len(poli)):
            p, q = poli[i - 1], poli[i]
            dp, dq = (p[a] - lim) * verso >= 0, (q[a] - lim) * verso >= 0
            if dp != dq:
                t = (lim - p[a]) / (q[a] - p[a])
                out.append((p[0] + t * (q[0] - p[0]), p[1] + t * (q[1] - p[1])))
            if dq:
                out.append(q)
        poli = out
    return poli


def _guscio(nome, p0, p1, mat, smussa, seg, aperto, spessore=0.005):
    """Scatola dagli angoli p0 e p1, aperta sul lato `aperto` ('-Y' o '+Y'): gli spigoli attorno all'apertura restano
    vivi, gli altri si arrotondano come con lo smusso di box; poi il guscio prende spessore verso dentro. Serve per le
    scatole che si aprono in due (coperchio e cassa) e da chiuse devono sembrare una scatola sola."""
    bm = C._box(*(abs(p1[i] - p0[i]) for i in range(3)))
    bmesh.ops.translate(bm, verts=bm.verts, vec=tuple((p0[i] + p1[i]) / 2 for i in range(3)))
    verso = -1 if aperto == '-Y' else 1
    bocca = next(f for f in bm.faces if f.normal.y * verso > 0.9)
    vivi = set(bocca.edges)
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e not in vivi], offset=smussa, segments=seg, profile=0.5,
                    affect='EDGES', clamp_overlap=True)
    bm.normal_update()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.y * verso > 0.999], context='FACES_ONLY')
    ob = C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)
    sol = ob.modifiers.new('Spessore', 'SOLIDIFY')
    sol.thickness = spessore
    sol.offset = -1
    sol.use_even_offset = True
    return ob


def _ellisse(nome, r, h, loc, mat, sy, seg=24, smussa=0.0):
    o = C.cil(nome, r, h, loc, mat, smussa=smussa, seg=seg)
    o.scale = (1, sy, 1)
    return o


# ---------------------------------------------------------------- cabina
CW, CD, CH = 0.90, 1.50, 2.00       # larghezza, profondità, altezza
Z0 = 0.15                           # i pannelli partono da qui
T = 0.03                            # spessore dei pannelli (esagerato)
YF, YI = -CD / 2, -CD / 2 + T       # facce esterna e interna del fronte
HF = 1.97                           # i pannelli del fronte entrano nel corrimano
XS, XP = -0.26, 0.35                # fine del pannello fisso (lato serratura) e inizio della lesena (lato cerniere)
G = 0.005                           # luce fra la porta e i pannelli
PX0, PX1 = XS + G, XP - G           # la porta, larga 0,60
PZ0, PZ1 = Z0, 1.95
PERNO = (XP - G / 2, YI)            # asse delle cerniere, sulla faccia interna: la porta gira verso dentro senza urtare
NOT = (-0.18, 1.13)                 # asse del nottolino (x, z)
MAN = (-0.18, 0.98)                 # maniglia (x, z)
CERN = (0.40, 1.70)                 # quote delle cerniere


def _cabina():
    p = []
    # pannello fisso a sinistra (lato serratura), lesena a destra (lato cerniere), fianco destro fino al muro
    p.append(C.box_da('pannello_fisso', (-CW / 2 + 0.004, YF, Z0), (XS, YI, HF), 'f12_hpl', smussa=0.008))
    p.append(C.box_da('lesena', (XP, YF, Z0), (CW / 2, YI, HF), 'f12_hpl', smussa=0.008))
    p.append(C.box_da('fianco', (CW / 2 - T, YI, Z0), (CW / 2, CD / 2 - 0.004, CH - 0.004), 'f12_hpl', smussa=0.008))
    # corrimano inox sul fronte, profili a U contro i muri, angolare sullo spigolo
    p.append(C.box_da('corrimano', (-CW / 2, YF - 0.007, HF - 0.006), (CW / 2 + 0.005, YI + 0.007, CH), 'inox', smussa=0.008))
    p.append(C.box_da('profilo_muro_fronte', (-CW / 2, YF - 0.006, Z0), (-CW / 2 + 0.016, YI + 0.006, HF - 0.006), 'inox', smussa=0.004, seg=1))
    p.append(C.box_da('profilo_muro_fianco', (CW / 2 - T - 0.006, CD / 2 - 0.016, Z0), (CW / 2 + 0.006, CD / 2, CH - 0.004), 'inox', smussa=0.004, seg=1))
    p.append(C.box_da('angolare', (CW / 2 - 0.014, YF - 0.005, Z0), (CW / 2 + 0.005, YF + 0.014, HF - 0.006), 'inox', smussa=0.004, seg=1))
    # piedini regolabili: piattello, colonnina e staffa che stringe il pannello
    for nome, x, y, lungo_x in (('fisso', -0.355, YF + T / 2, True), ('lesena', 0.40, YF + T / 2, True), ('fianco', CW / 2 - T / 2, 0.0, False)):
        p.append(C.cil(f'piattello_{nome}', 0.034, 0.012, (x, y, 0.006), 'inox', smussa=0.004, seg=12))
        p.append(C.cil(f'colonnina_{nome}', 0.014, Z0 - 0.03, (x, y, (Z0 - 0.03) / 2 + 0.01), 'inox', seg=10))
        dx, dy = (0.035, T / 2 + 0.006) if lungo_x else (T / 2 + 0.006, 0.035)
        p.append(C.box_da(f'staffa_{nome}', (x - dx, y - dy, Z0 - 0.03), (x + dx, y + dy, Z0 + 0.05), 'inox', smussa=0.005, seg=1))
    # metà fisse delle cerniere (a bandiera sulla lesena)
    for z in CERN:
        p.append(C.box_da(f'bandella_fissa{z}', (PERNO[0] + 0.006, YF - 0.006, z - 0.05), (PERNO[0] + 0.055, YI + 0.006, z + 0.05), 'inox', smussa=0.004, seg=1))
        p.append(C.cil(f'perno_fisso{z}', 0.011, 0.05, (PERNO[0], PERNO[1], z - 0.025), 'inox', seg=10))
    # gancio per la giacca sul fianco, dentro (sulla porta urterebbe il fianco a porta tutta aperta)
    xg = CW / 2 - T
    p.append(C.cil('gancio_base', 0.02, 0.01, (xg - 0.005, -0.05, 1.72), 'inox', asse='X', seg=12))
    p.append(_tubo('gancio', [(xg - 0.008, -0.05, 1.72), (xg - 0.055, -0.05, 1.69), (xg - 0.08, -0.05, 1.735)], 0.008, 'inox'))
    p.append(C.sfera('gancio_punta', 0.011, (xg - 0.08, -0.05, 1.738), 'inox', seg=8))
    # riscontro del chiavistello sulla faccia interna del pannello fisso
    p.append(C.box_da('riscontro', (XS - 0.05, YI, NOT[1] - 0.04), (XS - 0.002, YI + 0.018, NOT[1] + 0.04), 'inox', smussa=0.005, seg=1))
    return C.unisci('F12_Cabina', p, (0, 0, 0))


def _porta():
    q = []
    q.append(C.box_da('anta', (PX0, YF, PZ0), (PX1, YI, PZ1), 'f12_hpl', smussa=0.008))
    # metà mobili delle cerniere
    for z in CERN:
        q.append(C.box_da(f'bandella{z}', (PERNO[0] - 0.055, YF - 0.006, z - 0.05), (PERNO[0] - 0.006, YI + 0.006, z + 0.05), 'inox', smussa=0.004, seg=1))
        q.append(C.cil(f'perno{z}', 0.011, 0.05, (PERNO[0], PERNO[1], z + 0.025), 'inox', seg=10))
    # maniglia a leva sulle due facce (la leva punta verso le cerniere)
    for lato, yf in ((-1, YF), (1, YI)):
        q.append(C.cil(f'rosetta{lato}', 0.026, 0.01, (MAN[0], yf + lato * 0.005, MAN[1]), 'inox', asse='Y', smussa=0.003, seg=16))
        q.append(C.cil(f'collo{lato}', 0.011, 0.05, (MAN[0], yf + lato * 0.03, MAN[1]), 'inox', asse='Y', seg=10))
        q.append(C.box(f'leva{lato}', (0.135, 0.024, 0.024), (MAN[0] + 0.055, yf + lato * 0.056, MAN[1]), 'inox', smussa=0.01, seg=2))
    # fuori: mostrina del segnale libero/occupato, con due finestrelle (in alto e in basso) sul disco colorato
    c = NOT
    q.append(_corona('mostrina', 0.039, 0.055, c, YF - 0.009, YF, 'inox', seg=24))
    for a0 in (130, 310):
        q.append(_spicchio(f'mostrina_copri{a0}', 0.0395, a0, a0 + 100, c, YF - 0.0065, YF - 0.0035, 'inox'))
    # dentro: scatola del chiavistello (il nottolino ci gira sopra)
    q.append(C.box_da('scatola_chiavistello', (PX0 + 0.01, YI, c[1] - 0.05), (PX0 + 0.15, YI + 0.018, c[1] + 0.05), 'inox', smussa=0.006, seg=2))
    porta = C.unisci('F12_Porta', q, (PERNO[0], PERNO[1], 0))

    # nottolino: aletta dentro, perno passante e disco a quarti verdi e rossi fuori (gira con l'aletta)
    xn, zn = NOT
    r = []
    r.append(C.cil('rosetta_nottolino', 0.022, 0.008, (xn, YI + 0.022, zn), 'inox', asse='Y', smussa=0.003, seg=14))
    r.append(C.box('aletta', (0.022, 0.032, 0.085), (xn, YI + 0.04, zn), 'inox', smussa=0.009, seg=2))
    for k in range(4):
        a0 = 45 + 90 * k
        r.append(_spicchio(f'quarto{k}', 0.039, a0, a0 + 90, NOT, YF - 0.003, YF - 0.0005, 'plastica_verde' if k % 2 == 0 else 'plastica_rossa'))
    nottolino = C.unisci('F12_Nottolino', r, (xn, (YF + YI) / 2, zn))
    C.figlio(nottolino, porta)
    return porta, nottolino


# ---------------------------------------------------------------- WC sospeso
ZR = 0.40                           # orlo della tazza
YO, SYO = -0.30, 1.333              # corpo: centro e allungamento in avanti (il davanti a 0,54 m dal muro)
YB, SYB = -0.32, 1.22               # conca e sedile
CER = (0, -0.09, ZR + 0.04)         # asse delle cerniere del coperchio


def _wc():
    p = []
    fuori = [(0.10, 0.205), (0.135, 0.212), (0.16, 0.235), (0.174, 0.27), (0.181, 0.32), (0.182, 0.365), (0.179, 0.392),
             (0.176, ZR + 0.002), (0.17, ZR + 0.005)]
    dentro = [(0.135, ZR + 0.005), (0.128, ZR - 0.01), (0.115, ZR - 0.05), (0.09, ZR - 0.1), (0.06, ZR - 0.13), (0.03, ZR - 0.145)]
    p.append(_ceramica('tazza', fuori, dentro, YO, SYO, YB, SYB, (YB - 0.03, ZR - 0.15)))
    p.append(_ellisse('acqua', 0.065, 0.008, (0, YB - 0.03, ZR - 0.128), 'acqua', SYB, seg=16))
    # sedile bianco sull'orlo e le cerniere cromate dietro
    s = C._oggetto('sedile', C._toro(0.15, 0.024, 24, 6, 0.45), 'plastica_bianca', (0, YB, ZR + 0.016), (0, 0, 0), 0, 1)
    s.scale = (1, 1.2, 1)
    p.append(s)
    for x in (-0.07, 0.07):
        p.append(C.box('cerniera_base' + str(x), (0.034, 0.05, 0.018), (x, CER[1] + 0.006, ZR + 0.014), 'inox', smussa=0.007, seg=1))
        p.append(C.cil('cerniera' + str(x), 0.013, 0.034, (x, CER[1], CER[2]), 'inox', asse='X', seg=10))
    # placca di scarico a muro con i due tasti (grande e piccolo)
    zp = 1.05
    p.append(C.box_da('placca', (-0.125, -0.012, zp - 0.085), (0.125, 0, zp + 0.085), 'inox', smussa=0.008, seg=2))
    p.append(C.box_da('tasto_grande', (-0.1, -0.018, zp - 0.06), (0.02, -0.008, zp + 0.06), 'acciaio_anello', smussa=0.006, seg=2))
    p.append(C.box_da('tasto_piccolo', (0.035, -0.018, zp - 0.06), (0.1, -0.008, zp + 0.06), 'acciaio_anello', smussa=0.006, seg=2))
    # portarotolo a muro con il rotolo e il lembo che pende
    xr, yr, zr = -0.30, -0.075, 0.70
    p.append(C.cil('portarotolo_rosetta', 0.022, 0.01, (xr - 0.06, -0.005, zr), 'inox', asse='Y', seg=12))
    p.append(C.cil('portarotolo_braccio', 0.009, 0.075, (xr - 0.06, -0.04, zr), 'inox', asse='Y', seg=8))
    p.append(C.cil('portarotolo_asta', 0.009, 0.12, (xr, yr, zr), 'inox', asse='X', seg=8))
    p.append(C.cil('rotolo', 0.055, 0.1, (xr + 0.005, yr, zr), 'carta', asse='X', smussa=0.01, seg=16))
    p.append(C.cil('anima', 0.021, 0.104, (xr + 0.005, yr, zr), 'cartone', asse='X', seg=12))
    p.append(C.box_da('lembo', (xr - 0.043, yr - 0.057, zr - 0.075), (xr + 0.053, yr - 0.053, zr - 0.005), 'carta', smussa=0.0015, seg=1))
    # scopino nel suo vaso, a terra sotto il portarotolo
    xs, ys = -0.28, -0.12
    p.append(C.tornio('vaso_scopino', [(0.042, 0.0), (0.05, 0.012), (0.052, 0.11), (0.046, 0.125), (0.02, 0.13), (0.0, 0.13)], (xs, ys, 0), 'plastica_bianca', seg=16))
    p.append(C.cil('manico_scopino', 0.009, 0.27, (xs, ys, 0.26), 'plastica_grigia', seg=8))
    p.append(C.sfera('pomo_scopino', 0.016, (xs, ys, 0.4), 'plastica_grigia', seg=8))
    wc = C.unisci('F12_WC', p, (0, 0, 0))

    # coperchio bianco: ovale piatto che copre il sedile, con il bordo che scende, e la sua cerniera
    q = []
    q.append(_ellisse('coperchio', 0.176, 0.022, (0, YB - 0.004, ZR + 0.049), 'plastica_bianca', 1.2, seg=28, smussa=0.009))
    q.append(_ellisse('coperchio_bordo', 0.17, 0.016, (0, YB - 0.004, ZR + 0.032), 'plastica_bianca', 1.2, seg=28))
    q.append(C.box_da('coperchio_attacco', (-0.035, -0.13, CER[2] - 0.01), (0.035, CER[1], CER[2] + 0.012), 'plastica_bianca', smussa=0.006, seg=1))
    q.append(C.cil('coperchio_cerniera', 0.012, 0.1, CER, 'inox', asse='X', seg=10))
    coperchio = C.unisci('F12_Coperchio', q, CER)
    C.figlio(coperchio, wc)
    return wc, coperchio


# ---------------------------------------------------------------- lavabo con specchio
ZL = 0.85                           # bordo del lavabo
YLO, SYL = -0.215, 0.85             # corpo: centro e allungamento in avanti (il davanti a 0,45 m dal muro)
YLI, SYLI = -0.25, 0.68             # vasca
ZS0, ZS1 = 1.17, 1.80               # specchio
XD = 0.38                           # dispenser del sapone


def _lavabo():
    p = []
    fuori = [(0.17, ZL - 0.165), (0.215, ZL - 0.155), (0.25, ZL - 0.125), (0.268, ZL - 0.08), (0.275, ZL - 0.03),
             (0.274, ZL - 0.008), (0.27, ZL + 0.003), (0.264, ZL + 0.008)]
    dentro = [(0.215, ZL + 0.008), (0.207, ZL - 0.002), (0.19, ZL - 0.035), (0.155, ZL - 0.085), (0.1, ZL - 0.115), (0.04, ZL - 0.128)]
    p.append(_ceramica('vasca', fuori, dentro, YLO, SYL, YLI, SYLI, (YLI, ZL - 0.13), seg=24))
    p.append(C.cil('piletta', 0.024, 0.006, (0, YLI, ZL - 0.127), 'inox', seg=14))
    p.append(C.cil('piletta_foro', 0.011, 0.008, (0, YLI, ZL - 0.126), 'inchiostro', seg=10))
    # miscelatore a leva sulla mensola dietro la vasca
    ym = -0.055
    p.append(C.cil('rosone', 0.03, 0.01, (0, ym, ZL + 0.012), 'inox', seg=16))
    p.append(C.cil('corpo_miscelatore', 0.024, 0.12, (0, ym, ZL + 0.075), 'inox', smussa=0.006, seg=16))
    p.append(_tubo('bocca', [(0, ym - 0.01, ZL + 0.115), (0, ym - 0.07, ZL + 0.125), (0, ym - 0.105, ZL + 0.1)], 0.012, 'inox'))
    p.append(C.cil('rompigetto', 0.014, 0.018, (0, ym - 0.108, ZL + 0.088), 'acciaio_anello', seg=12))
    p.append(C.cil('testa_leva', 0.022, 0.03, (0, ym, ZL + 0.15), 'inox', smussa=0.007, seg=14))
    p.append(C.box('leva', (0.022, 0.11, 0.016), (0, ym - 0.05, ZL + 0.168), 'inox', smussa=0.007, rot=(math.radians(10), 0, 0)))
    p.append(C.cil('caldo', 0.006, 0.005, (-0.016, ym - 0.012, ZL + 0.166), 'rosso_etichetta', seg=8))
    p.append(C.cil('freddo', 0.006, 0.005, (0.016, ym - 0.012, ZL + 0.166), 'plastica_blu', seg=8))
    # sifone a bottiglia cromato a vista e i due rubinetti d'arresto con i flessibili
    zf = ZL - 0.165
    p.append(C.cil('codolo', 0.016, zf - 0.58, (0, YLI, (zf + 0.58) / 2), 'inox', seg=12))
    p.append(C.cil('ghiera_sifone', 0.038, 0.022, (0, YLI, 0.585), 'inox', seg=16))
    p.append(C.cil('bottiglia', 0.034, 0.13, (0, YLI, 0.51), 'inox', smussa=0.014, seg=16))
    p.append(C.cil('scarico_muro', 0.016, -YLI - 0.04, (0, (YLI + 0.03 - 0.01) / 2, 0.55), 'inox', asse='Y', seg=12))
    p.append(C.cil('rosone_scarico', 0.036, 0.012, (0, -0.006, 0.55), 'inox', asse='Y', seg=16))
    for s in (-1, 1):
        x = s * 0.13
        p.append(C.cil(f'rosone_arresto{s}', 0.024, 0.01, (x, -0.005, 0.62), 'inox', asse='Y', seg=12))
        p.append(C.cil(f'arresto{s}', 0.014, 0.05, (x, -0.03, 0.62), 'inox', asse='Y', seg=10))
        p.append(C.cil(f'manopola{s}', 0.016, 0.016, (x, -0.06, 0.62), 'rosso_etichetta' if s < 0 else 'plastica_blu', asse='Y', seg=10))
        p.append(_tubo(f'flessibile{s}', [(x, -0.03, 0.632), (x * 0.6, -0.04, 0.66), (s * 0.02, -0.05, zf + 0.01)], 0.006, 'inox', passi=2))
    # mensolina di vetro su due reggimensola
    zm = ZS0 - 0.05
    p.append(C.box_da('mensolina', (-0.24, -0.125, zm), (0.24, -0.012, zm + 0.01), 'vetro', smussa=0.004, seg=1))
    for x in (-0.19, 0.19):
        p.append(C.cil(f'reggimensola_rosetta{x}', 0.02, 0.008, (x, -0.004, zm + 0.005), 'inox', asse='Y', seg=12))
        p.append(C.box_da(f'reggimensola{x}', (x - 0.02, -0.075, zm - 0.012), (x + 0.02, -0.006, zm + 0.022), 'inox', smussa=0.006, seg=2))
    # specchio vero, fissato con quattro borchie cromate, e due riflessi chiari in diagonale
    ys0, ys1 = -0.013, -0.006
    p.append(C.box_da('specchio', (-0.25, ys0, ZS0), (0.25, ys1, ZS1), 'f12_specchio', smussa=0.003, seg=1))
    for x in (-0.225, 0.225):
        for z in (ZS0 + 0.025, ZS1 - 0.025):
            p.append(C.cil(f'borchia{x}{z}', 0.013, 0.008, (x, ys0 - 0.003, z), 'inox', asse='Y', seg=12))
    zc = (ZS0 + ZS1) / 2
    for k, (b0, b1) in enumerate(((0.02, 0.09), (0.14, 0.165))):
        m = 1.35
        poli = [(-1, zc + b0 - m), (1, zc + b0 + m), (1, zc + b1 + m), (-1, zc + b1 - m)]
        poli = _ritaglia(poli, -0.21, 0.21, ZS0 + 0.05, ZS1 - 0.05)
        if len(poli) >= 3:
            # 2,4 mm davanti allo specchio: con 1,5 mm i due grigi si contendevano i pixel da lontano
            p.append(_lastra(f'riflesso{k}', poli, ys0 - 0.0024, ys0 + 0.0005, 'f12_riflesso'))
    # dispenser del sapone a muro: corpo bianco, finestrella del sapone, pulsante grigio e beccuccio
    zd = 1.13
    p.append(C.box_da('dispenser', (XD - 0.055, -0.095, zd - 0.1), (XD + 0.055, 0, zd + 0.1), 'plastica_bianca', smussa=0.022, seg=3))
    p.append(C.box_da('dispenser_finestrella', (XD - 0.028, -0.099, zd + 0.01), (XD + 0.028, -0.09, zd + 0.07), 'azzurro', smussa=0.006, seg=1))
    p.append(C.box_da('dispenser_pulsante', (XD - 0.042, -0.104, zd - 0.09), (XD + 0.042, -0.085, zd - 0.035), 'plastica_grigia', smussa=0.008, seg=2))
    p.append(C.cil('dispenser_beccuccio', 0.008, 0.016, (XD, -0.07, zd - 0.105), 'plastica_grigia', seg=8))
    return C.unisci('F12_Lavabo', p, (0, 0, 0))


# ---------------------------------------------------------------- distributore di salviette e cestino
def _asciugamani():
    p = []
    L, P, H = 0.28, 0.13, 0.38
    DC = 0.032                          # profondità del coperchio: quanto lo smusso, così da chiuso non si vede il taglio
    # cassa aperta davanti (spigoli dietro arrotondati) con la pila delle salviette piegate
    p.append(_guscio('cassa', (-L / 2, -P + DC, -H / 2), (L / 2, 0, H / 2), 'plastica_bianca', 0.03, 3, '-Y'))
    p.append(C.box_da('pila', (-L / 2 + 0.025, -P + DC + 0.012, -H / 2 + 0.006), (L / 2 - 0.025, -0.012, H / 2 - 0.1), 'carta', smussa=0.006, seg=1))
    for k in range(3):
        z = -H / 2 + 0.06 + k * 0.065
        p.append(C.box_da(f'pila_piega{k}', (-L / 2 + 0.03, -P + DC + 0.009, z), (L / 2 - 0.03, -P + DC + 0.013, z + 0.004), 'plastica_grigia', smussa=0, seg=1))
    # fessura sotto con la salvietta che spunta
    p.append(C.box_da('fessura', (-0.11, -P + 0.035, -H / 2 - 0.004), (0.11, -P + 0.06, -H / 2 + 0.004), 'inchiostro', smussa=0.003, seg=1))
    p.append(C.box('salvietta', (0.2, 0.004, 0.1), (0, -P + 0.04, -H / 2 - 0.045), 'carta', smussa=0.0015, seg=1, rot=(math.radians(-16), 0, 0)))
    # cestino a muro, aperto in alto, con la carta usata dentro
    zb0, zb1 = -0.92, -0.50
    lb, pb, t = 0.32, 0.22, 0.012
    p.append(C.box_da('cestino_retro', (-lb / 2, -t, zb0), (lb / 2, 0, zb1 + 0.03), 'inox', smussa=0.004, seg=1))
    p.append(C.box_da('cestino_davanti', (-lb / 2, -pb, zb0), (lb / 2, -pb + t, zb1), 'inox', smussa=0.004, seg=1))
    for s in (-1, 1):
        xa, xb = sorted((s * lb / 2, s * (lb / 2 - t)))
        p.append(C.box_da(f'cestino_fianco{s}', (xa, -pb, zb0), (xb, 0, zb1), 'inox', smussa=0.004, seg=1))
    p.append(C.box_da('cestino_fondo', (-lb / 2, -pb, zb0), (lb / 2, 0, zb0 + t), 'inox', smussa=0.004, seg=1))
    p.append(C.box_da('carta_usata', (-lb / 2 + t, -pb + t, zb0 + t), (lb / 2 - t, -t, zb1 - 0.04), 'carta', smussa=0.01, seg=1))
    for k, (x, y, z, d, r) in enumerate(((-0.07, -0.1, zb1 - 0.03, 0.08, 20), (0.06, -0.13, zb1 - 0.02, 0.09, -35), (0.0, -0.06, zb1 - 0.04, 0.07, 60))):
        p.append(C.box(f'pallina{k}', (d, d * 0.9, d * 0.85), (x, y, z), 'carta', smussa=d * 0.38, seg=1, rot=(math.radians(r), math.radians(r * 0.7), math.radians(r * 1.3))))
    asc = C.unisci('F12_Asciugamani', p, (0, 0, 0))

    # coperchio davanti (aperto dietro, spigoli davanti arrotondati), con la finestrella del livello e la serratura in alto
    q = [_guscio('coperchio', (-L / 2, -P, -H / 2), (L / 2, -P + DC, H / 2), 'plastica_bianca', 0.03, 3, '+Y'),
         C.box_da('finestrella', (-0.014, -P - 0.004, -0.07), (0.014, -P + 0.006, 0.1), 'plastica_grigia', smussa=0.006, seg=1),
         C.box_da('serratura', (-0.03, -P - 0.004, 0.13), (0.03, -P + 0.006, 0.16), 'plastica_grigia', smussa=0.006, seg=1),
         C.box_da('toppa', (-0.004, -P - 0.006, 0.137), (0.004, -P - 0.002, 0.153), 'inchiostro', smussa=0, seg=1)]
    sportello = C.unisci('F12_SportelloSalviette', q, (0, -P + DC, -H / 2))
    C.figlio(sportello, asc)
    return asc, sportello


def costruisci(contorno=True):
    C.collezione('F12 Bagno degli agenti')
    cabina = _cabina()
    porta, nottolino = _porta()
    C.figlio(porta, cabina)
    wc, coperchio = _wc()
    lavabo = _lavabo()
    asc, sportello = _asciugamani()

    # anteprima: a sinistra il distributore e i due lavabi, poi il muro della zona bagnata (come in pianta) e la
    # cabina a destra, con il lato aperto contro quel muro
    YM = -0.014                    # faccia delle piastrelle nell'anteprima
    XA, XL1, XL2 = 0.36, 1.0, 1.95
    XM = 2.95                      # muro della zona bagnata, spesso 8 cm
    XC = XM + 0.08 + CW / 2        # centro della cabina
    cont = []
    if contorno:
        x0, x1 = 0.0, XC + CW / 2 + 0.2
        cont += C.plastico(x0, -1.95, x1, 0, muri=('N', 'W'), alto=2.5)
        C.collezione('Anteprima (non si esporta)')
        # parete piastrellata 20 × 20 come B8
        cont.append(C.box_da('piastrelle', (x0, -0.012, 0), (x1, 0, 2.2), 'piastrella', smussa=0))
        for k in range(1, 11):
            z = 0.2 * k
            cont.append(C.box_da(f'fuga_o{k}', (x0, -0.014, z - 0.003), (x1, -0.011, z + 0.003), 'cemento', smussa=0))
        for k in range(1, 25):
            x = x0 + 0.2 * k
            if x < x1 - 0.05:
                cont.append(C.box_da(f'fuga_v{k}', (x - 0.003, -0.014, 0), (x + 0.003, -0.011, 2.2), 'cemento', smussa=0))
        cont.append(C.box_da('coprifilo', (x0, -0.03, 2.2), (x1, 0, 2.23), 'piastrella', smussa=0.008))
        # muro della zona bagnata, profondo quanto la cabina
        cont.append(C.box_da('muro_bagno', (XM, YM - CD - 0.02, 0), (XM + 0.08, -0.012, 2.5), 'intonaco', smussa=0.01))
        cont.append(C.box_da('muro_bagno_zoccolo', (XM - 0.006, YM - CD - 0.026, 0), (XM + 0.08, -0.012, 1.2), 'zoccolo', smussa=0))
        # il secondo lavabo è la copia del primo
        l2 = _lavabo()
        l2.name = 'lavabo_2'
        l2.location = (XL2, YM, 0)
        cont.append(l2)

    def posa(aperta):
        def f():
            cabina.location = (XC, YM - CD / 2, 0)
            wc.location = (XC, YM, 0)
            lavabo.location = (XL1, YM, 0)
            asc.location = (XA, YM, 1.30)
            porta.rotation_euler.z = math.radians(-90 if aperta else 0)
            coperchio.rotation_euler.x = math.radians(-98 if aperta else 0)
            nottolino.rotation_euler.y = math.radians(0 if aperta else 90)   # chiusa: occupato
            sportello.rotation_euler.x = math.radians(100 if aperta else 0)
        return f

    tutti = [cabina, porta, nottolino, wc, coperchio, lavabo, asc, sportello] + cont
    return {
        'nome': NOME, 'radici': [cabina, wc, lavabo, asc], 'contorno': cont,
        'pezzi': {'porta': porta, 'nottolino': nottolino, 'coperchio': coperchio, 'sportello_salviette': sportello},
        'viste': [
            dict(nome='chiusa', azimut=30, quota=20, lente=50, posa=posa(False), inquadra=tutti, margine=0.95, lato=(1200, 1000)),
            dict(nome='aperta', azimut=18, quota=18, lente=50, posa=posa(True), inquadra=tutti, margine=0.95, lato=(1200, 1000)),
        ],
    }
