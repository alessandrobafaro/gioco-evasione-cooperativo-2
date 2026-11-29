# L14 · Corda calata: la corda di lenzuola annodate di L4 (stessi colori, stessi nodi), qui appesa, e il rampino fatto
# a mano a cui la si lega. Serve per calarsi dai lucernari della mensa e della sala comune (3,50 m), dalla finestra
# della degenza e dal muro di cinta del tetto basso (7,00 m: si scende sulla strada).
#
# Oggetti per il gioco (tre radici, tutte esportate nell'origine; nessuna parte mobile):
#   L14_Corda3m   corda che pende dritta: in cima il cappio, poi un nodo grosso ogni 45 cm (gli appigli); lenzuola
#                 bianche e azzurre, giuntate ogni tre nodi con un nodo da cui pendono le due cocche (come in L4);
#                 in fondo il capo si arriccia a terra. Origine al centro del cappio, dove passa la sbarra a cui è
#                 legata (ci sta una sbarra fino a Ø 8 cm; su un filo sottile il cappio pende 3,5 cm più in basso).
#                 Il cappio sta nel piano XZ, la corda scende lungo -Z e tocca terra a z = -3,50 (l'altezza dei
#                 lucernari); il ricciolo a terra va verso +X e -Y.
#   L14_Corda7m   la stessa, lunga: tocca terra a z = -7,00.
#   L14_Rampino   gancio fatto a mano: tre uncini piegati da pezzi di tubo della branda (blu come B1, con i tappi
#                 neri), legati insieme con due legature di fil di ferro e il nastro isolante nero; in cima
#                 l'occhiello di fil di ferro per la corda. Lungo 56 cm, uncini larghi 28 cm. Oggetto da
#                 raccogliere: adagiato a terra su due uncini (il terzo in aria), origine al centro dell'ingombro
#                 (il punto più basso è 11,8 cm sotto l'origine).
# Anteprime: "calata" (il rampino aggrappato alla copertina di un muretto alto 7 m, con la corda lunga che scende sulla
# strada; accanto la corda corta legata a una trave a 3,50 m), "rampino" (da vicino, di fianco: l'uncino che prende
# l'orlo interno, la corda appesa all'occhiello) e "terra" (il rampino da raccogliere).
import math, random
import bmesh, bpy
import numpy as np
from mathutils import Vector, Matrix
import comune as C

NOME = 'L14-corda-calata'

RT = 0.024             # raggio della treccia di lenzuolo (come L4)
RC = 0.065             # raggio del cappio in cima (linea di mezzo)
ZK = -0.16             # nodo che chiude il cappio
PASSO = 0.45           # un nodo ogni 45 cm
COLORI = ('lenzuolo', 'azzurro')

# rampino, misure di costruzione (asse lungo Z, uncini in basso, occhiello in alto)
RTB = 0.014            # raggio del tubo della branda
DTB = 0.0165           # distanza dei tre tubi dall'asse (si toccano)
ZTB = 0.42             # lunghezza del fusto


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


def liscia(ctrl, passi):
    """Punti di una curva morbida (Catmull-Rom) che passa per i punti di controllo; passi: suddivisioni per tratto
    (un numero, o uno per tratto)."""
    P = [Vector(q) for q in ctrl]
    n = len(P)
    if isinstance(passi, int):
        passi = [passi] * (n - 1)
    out = [P[0].copy()]
    for i in range(n - 1):
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, n - 1)]
        for s in range(1, passi[i] + 1):
            t = s / passi[i]
            t2, t3 = t * t, t * t * t
            out.append(0.5 * (2 * p1 + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    return out


def guaina(nome, punti, raggi, mat, lati=8):
    """Tubo a sezione tonda lungo una spezzata, con il suo raggio per ogni punto: poche facce, tappi alle estremità."""
    bm = bmesh.new()
    P = [Vector(q) for q in punti]
    n = len(P)
    T = [(P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized() for i in range(n)]
    u = T[0].orthogonal().normalized()
    giri = []
    for i in range(n):
        u = (u - T[i] * u.dot(T[i])).normalized()          # il riferimento scorre lungo il tubo senza torcersi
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


def cocca(nome, base, d, n, lungo, largo, mat, piega=0.0):
    """Cocca di lenzuolo (la stessa sagoma di L4) che esce da un nodo verso d; n è la normale della linguetta.
    piega: di quanto la punta si sposta lungo n (la stoffa che si affloscia)."""
    d = Vector(d).normalized()
    n = Vector(n)
    n = (n - d * n.dot(d)).normalized()
    w = n.cross(d)
    base = Vector(base)
    pts = [base + w * largo / 2, base + d * lungo * 0.7 + w * largo * 0.42, base + d * lungo + w * largo * 0.12,
           base + d * lungo - w * largo * 0.12, base + d * lungo * 0.7 - w * largo * 0.42, base - w * largo / 2]
    sp = 0.009
    bm = bmesh.new()
    su = [n * piega * (max(0.0, (q - base).dot(d)) / lungo) ** 2 for q in pts]
    vb = [bm.verts.new(q + k - n * sp / 2) for q, k in zip(pts, su)]
    vt = [bm.verts.new(q + k + n * sp / 2) for q, k in zip(pts, su)]
    bm.faces.new(vb)
    bm.faces.new(vt)
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((vb[i], vb[j], vt[j], vt[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0.004, 1)


def groppo(nome, q, giu, mat_nodo, mat_giro, ang, inclina):
    """Nodo della corda appesa (come in L4: un groppo e il giro di stoffa che lo stringe). giu: verso della corda."""
    giu = Vector(giu).normalized()
    nodo = C.sfera(nome, RT * 1.7, tuple(q), mat_nodo, seg=8, scala=(1.0, 0.9, 1.3))
    nodo.rotation_euler = (math.radians(inclina * 0.4), 0, ang)
    giro = toro(nome + '_giro', RT * 1.25, RT * 0.55, tuple(q - giu * RT * 1.15), mat_giro,
                rot=(math.radians(inclina), 0, ang), seg=8, seg_tubo=4)
    return [nodo, giro]


# ---------------------------------------------------------------- corda di lenzuola appesa
def _corda(nome, H, seme):
    rnd = random.Random(seme)
    p = []
    zt = -H + RT                                   # quota della corda stesa a terra
    # nodi lungo la corda che pende: ogni tre il nodo che giunta due lenzuola (cambia colore)
    zs = []
    z = ZK - PASSO
    while z > -H + 0.55:
        zs.append(z)
        z -= PASSO
    nodi = [Vector((rnd.uniform(-0.008, 0.008), rnd.uniform(-0.006, 0.006), z)) for z in zs]
    giunte = [k for k in range(len(nodi)) if k % 3 == 2]

    # la linea della corda: cappio, discesa con i nodi, piega a terra e ricciolo
    cappio = [(0.014, 0, ZK + 0.03), (0.042, 0, -0.13), (RC, 0, -0.045), (RC * 0.72, 0, RC * 0.66), (0, 0, RC),
              (-RC * 0.72, 0, RC * 0.66), (-RC, 0, -0.045), (-0.042, 0, -0.13), (-0.01, 0, ZK + 0.02), (0, 0, ZK - 0.04)]
    linea = liscia(cappio, [1, 2, 2, 2, 2, 2, 2, 2, 1])
    raggi = [1.0] * len(linea)
    tagli = []                                      # indice dei punti nei nodi di giunta
    alto = Vector((0, 0, ZK - 0.04))
    for k, q in enumerate(nodi):
        # tratto dritto fino al nodo, con la stoffa attorcigliata che ingrossa e si stringe
        n = max(2, round((alto.z - q.z) / 0.2))
        for s in range(1, n + 1):
            t = s / n
            linea.append(alto.lerp(q, t))
            raggi.append(1.0 if s == n else (0.9 if s % 2 else 1.07))
        if k in giunte:
            tagli.append(len(linea) - 1)
        alto = q
    # ultimo tratto, la piega e il ricciolo a terra (verso +X, poi gira verso -Y)
    fondo = alto
    ctrl = [fondo, Vector((fondo.x, fondo.y, -H + 0.32)), Vector((fondo.x + 0.01, fondo.y, -H + 0.12)),
            Vector((fondo.x + 0.07, fondo.y - 0.005, zt + 0.004)), Vector((fondo.x + 0.18, fondo.y - 0.02, zt))]
    c = Vector((fondo.x + 0.2, fondo.y - 0.2, zt))
    for i in range(1, 9):
        t = i / 8
        a = math.radians(80 - 400 * t)
        r = 0.19 * (1 - 0.42 * t)
        ctrl.append(c + Vector((r * math.cos(a), r * math.sin(a), 0)))
    pezzo = liscia(ctrl, [1, 2, 2, 2] + [2] * 8)[1:]
    for i, q in enumerate(pezzo):
        linea.append(q)
        raggi.append(1.0 if i % 3 else 0.94)
    # un tratto di lenzuolo per colore, fra un nodo di giunta e l'altro (i capi stanno dentro i nodi)
    estremi = [0] + tagli + [len(linea) - 1]
    for s in range(len(estremi) - 1):
        a, b = estremi[s], estremi[s + 1]
        p.append(guaina(f'{nome}_tratto{s}', linea[a:b + 1], [RT * k for k in raggi[a:b + 1]], COLORI[s % 2]))

    # nodo che chiude il cappio, con la coda del lenzuolo che pende
    q = Vector((0, 0, ZK))
    p += groppo(f'{nome}_nodo_cappio', q, (0, 0, -1), COLORI[0], COLORI[0], 0.3, 18)
    p.append(cocca(f'{nome}_coda', q + Vector((0.02, -0.006, -0.03)), (0.45, -0.15, -1), (0, 1, 0), 0.13, 0.05, COLORI[0], piega=-0.02))
    # i nodi: gli appigli sono groppi semplici, le giunte hanno le due cocche che pendono ai lati
    s = 0
    for k, q in enumerate(nodi):
        prima, dopo = COLORI[s % 2], COLORI[(s + 1) % 2]
        ang = rnd.uniform(-0.6, 0.6)
        inc = rnd.choice((-1, 1)) * rnd.uniform(14, 24)
        if k in giunte:
            p += groppo(f'{nome}_nodo{k}', q, (0, 0, -1), dopo, prima, ang, inc)
            fuori = 1 if s % 2 == 0 else -1
            for j, (dx, dy, lu, la, col) in enumerate(((fuori * 0.75, -0.3, 0.115, 0.048, prima), (fuori * 0.6, 0.35, 0.1, 0.044, dopo))):
                b = q + Vector((fuori * RT * 0.9, dy * 0.03, -0.012 * j))
                p.append(cocca(f'{nome}_cocca{k}{j}', b, (dx, dy, -1.0), (-dy, dx, 0), lu, la, col, piega=0.015 * (1 if j else -1)))
            s += 1
        else:
            col = COLORI[s % 2]
            p += groppo(f'{nome}_nodo{k}', q, (0, 0, -1), col, col, ang, inc)
    # il capo a terra: il lenzuolo finisce con il suo angolo, schiacciato
    fine = linea[-1]
    d = (linea[-1] - linea[-3])
    d.z = 0
    p.append(cocca(f'{nome}_capo', fine - d.normalized() * 0.01 + Vector((0, 0, -0.01)), d, (0, 0, 1), 0.09, 0.052,
                   COLORI[(len(estremi) - 2) % 2], piega=-0.004))
    ob = C.unisci(nome, p, (0, 0, 0))
    return ob


# ---------------------------------------------------------------- rampino
def _rampino_costruito():
    """Il rampino in piedi: fusto lungo Z da 0 a ZTB, uncini in basso (il primo verso -Y), occhiello in alto
    nel piano XZ."""
    p = []
    sagoma = [(DTB, ZTB), (DTB, 0.03), (DTB + 0.008, -0.03), (0.05, -0.064), (0.092, -0.068), (0.122, -0.04),
              (0.138, 0.008), (0.138, 0.06), (0.127, 0.102)]
    pr = liscia(sagoma, [1, 1, 2, 2, 2, 2, 1, 1])
    raggi = [RTB] * (len(pr) - 3) + [RTB * 0.95, RTB * 0.8, RTB * 0.62]       # la punta schiacciata e affilata
    for k, fi in enumerate((270, 30, 150)):
        a = math.radians(fi)
        u = Vector((math.cos(a), math.sin(a), 0))
        p.append(guaina(f'uncino{k}', [u * r + Vector((0, 0, z)) for r, z in pr], raggi, 'blu_letto', lati=8))
        # in cima il tappo nero del tubo della branda
        p.append(C.tornio(f'tappo{k}', [(RTB + 0.0015, -0.004), (RTB + 0.0015, 0.006), (RTB - 0.002, 0.013)],
                          tuple(u * DTB + Vector((0, 0, ZTB))), 'plastica_nera', seg=10))
    # occhiello di fil di ferro grosso, infilato fra i tubi e stretto dalla legatura in alto
    p.append(toro('occhiello', 0.04, 0.0055, (0, 0, ZTB + 0.012), 'acciaio_zincato', rot=(math.radians(90), 0, 0), seg=16, seg_tubo=5))
    # legature di fil di ferro: in basso sopra le pieghe e in alto sotto i tappi
    Rf = DTB + RTB + 0.0026
    for z in (0.052, 0.062, 0.355, 0.365):
        p.append(toro(f'filo{z}', Rf, 0.003, (0, 0, z), 'acciaio_zincato', rot=(math.radians(4), 0, 0), seg=10, seg_tubo=4))
    # il ritorto del fil di ferro che sporge
    p.append(guaina('ritorto', [(Rf * 0.7, Rf * 0.75, 0.36), (Rf * 0.95, Rf * 1.25, 0.365), (Rf * 1.1, Rf * 1.75, 0.375)],
                    [0.0035, 0.003, 0.0025], 'acciaio_zincato', lati=5))
    # nastro isolante nero nel mezzo, con il lembo che si stacca
    p.append(C.cil('nastro', Rf + 0.001, 0.15, (0, 0, 0.2), 'gomma_nera', seg=12))
    p.append(C.box('lembo', (0.03, 0.003, 0.024), (0.012, Rf + 0.004, 0.132), 'gomma_nera', smussa=0,
                   rot=(math.radians(-14), 0, math.radians(-18))))
    return C.unisci('L14_Rampino', p, (0, 0, 0))


def posa_a_terra(ob):
    """Cerca l'orientamento in cui il rampino sta fermo a terra (baricentro più basso possibile, fusto coricato),
    lo applica alla mesh e mette l'origine al centro dell'ingombro.
    Restituisce la matrice applicata (costruzione → oggetto) e la quota a cui va messo per stare a terra."""
    V = np.array([v.co[:] for v in ob.data.vertices])
    R0 = Matrix.Rotation(math.radians(90), 3, 'Y')           # il fusto da Z a X
    meglio = None
    for rollio in range(0, 360, 3):
        R1 = Matrix.Rotation(math.radians(rollio), 3, 'X') @ R0
        for beccheggio in np.arange(-30, 30.5, 0.5):
            R = Matrix.Rotation(math.radians(beccheggio), 3, 'Y') @ R1
            z = V @ np.array(R.row[2])
            h = z.mean() - z.min()
            if meglio is None or h < meglio[0]:
                meglio = (h, R)
    R = meglio[1].to_4x4()
    ob.data.transform(R)
    vs = [v.co for v in ob.data.vertices]
    lo = Vector([min(v[i] for v in vs) for i in range(3)])
    hi = Vector([max(v[i] for v in vs) for i in range(3)])
    c = (lo + hi) / 2
    T = Matrix.Translation(-c)
    ob.data.transform(T)
    ob.location = (0, 0, 0)
    return T @ R, c.z - lo.z


# ---------------------------------------------------------------- anteprima
def _scena():
    """Muretto alto 7 m con la copertina, strada e trave su due pilastri (non si esporta)."""
    C.collezione('Anteprima (non si esporta)')
    S, ZM = 0.24, 6.94                 # spessore del muretto, quota sotto la copertina (in cima a +7,00)
    out = []
    out.append(C.box_da('muretto', (-1.6, 0, 0), (0.17, S, ZM), 'cemento', smussa=0.012))
    out.append(C.box_da('copertina', (-1.64, -0.02, ZM), (0.19, S + 0.02, ZM + 0.06), 'cemento_scuro', smussa=0.012))
    out.append(C.box_da('zoccolo', (-1.6, -0.004, 0), (0.17, S + 0.004, 0.5), 'cemento_scuro', smussa=0.005))
    out.append(C.box_da('strada', (-1.8, -1.6, -0.08), (0.9, -0.5, 0), 'asfalto', smussa=0.02))
    out.append(C.box_da('marciapiede', (-1.8, -0.5, -0.08), (0.9, S + 0.3, 0), 'pavimento', smussa=0.02))
    # la trave del lucernario, su due pilastri, con il pavimento della mensa
    xt, yt, zt = -3.0, -0.7, 3.5
    out.append(C.box_da('pavimento', (xt - 0.75, yt - 0.95, -0.08), (xt + 0.75, yt + 0.95, 0), 'pavimento', smussa=0.02))
    for s in (-1, 1):
        out.append(C.box_da(f'pilastro{s}', (xt - 0.11, yt + s * 0.75 - 0.11, 0), (xt + 0.11, yt + s * 0.75 + 0.11, zt + 0.2), 'cemento', smussa=0.012))
    out.append(C.cil('trave', 0.04, 1.72, (xt, yt, zt), 'ferro_scuro', asse='Y', seg=16, smussa=0.006))
    for s in (-1, 1):
        out.append(C.box_da(f'piastra{s}', (xt - 0.08, yt + s * 0.64 - 0.012, zt - 0.08), (xt + 0.08, yt + s * 0.64 + 0.012, zt + 0.08), 'ferro_scuro', smussa=0.004))
    return out, S, ZM + 0.06, (xt, yt, zt)


def costruisci(contorno=True):
    C.collezione('L14 Corda calata')
    corta = _corda('L14_Corda3m', 3.5, 3)
    lunga = _corda('L14_Corda7m', 7.0, 7)
    rampino = _rampino_costruito()
    M_terra, z_terra = posa_a_terra(rampino)
    C.collezione('L14 Corda calata')

    cont, S, ztop, trave = ([], 0.24, 7.0, (-3.0, -0.7, 3.5))
    finto = []
    if contorno:
        cont, S, ztop, trave = _scena()
        # riquadro invisibile per la vista ravvicinata del rampino
        finto = [C.box_da('inquadra_rampino', (-0.3, -0.3, ztop - 0.75), (0.2, S + 0.2, ztop + 0.1), 'pavimento', smussa=0)]
        finto[0].hide_render = True
        C.collezione('L14 Corda calata')

    def posa(vista):
        def f():
            for o in cont + [corta, lunga]:
                o.hide_render = vista == 'terra'
            if vista == 'terra':
                rampino.matrix_world = Matrix.Translation((0, 0, z_terra))
                return
            # il rampino aggrappato alla copertina dal lato interno (+Y), il fusto verso la strada (-Y)
            y_in = S + 0.02                                       # faccia interna della copertina
            asse = ztop + 0.034
            M = Matrix.Translation((0.0, y_in - 0.02 + 0.108, asse)) @ Matrix.Rotation(math.radians(90), 4, 'X')
            rampino.matrix_world = M @ M_terra.inverted()
            # la corda lunga pende dall'occhiello: il cappio appoggia sul filo
            filo = M @ Vector((0, 0, ZTB + 0.012 + 0.04))
            lunga.location = (filo.x, filo.y, filo.z - 0.0355)
            lunga.rotation_euler.z = math.radians(-90)        # il cappio di traverso al filo, il ricciolo via dal muro
            corta.location = trave
        return f

    radici = [corta, lunga, rampino]
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont + finto,
        'viste': [
            dict(nome='calata', azimut=24, quota=14, lente=50, posa=posa('calata'), inquadra=radici + cont, margine=0.94, lato=(1000, 1400)),
            dict(nome='rampino', azimut=74, quota=18, lente=60, posa=posa('rampino'), inquadra=finto or [rampino], margine=0.9, lato=(1200, 1000)),
            dict(nome='terra', azimut=20, quota=40, lente=60, posa=posa('terra'), inquadra=[rampino], margine=0.8, lato=(1100, 900)),
        ],
    }
