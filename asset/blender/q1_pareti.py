# Q1 · Quello che sta su muri e pavimenti di corridoi, sale comuni e scale: termosifoni, idrante a cassetta,
# prese e interruttori, manifesti, due bacheche nuove (a vetri e la lavagna bianca degli avvisi), piano
# d'evacuazione, tacche e scritte sui muri, macchie d'umidità e crepe del seminterrato, linee colorate a terra con le
# frecce. Niente si muove: il gioco li fonde in poche mesh per piano (src/arredi/decori.gd).
#
# Misure vere in metri. Regola dei decori (ARCHITETTURA.md, «Superfici che si contendono i pixel»): tutto quello che
# sta davanti a qualcos'altro ne sta almeno 3 mm fuori (2,5 mm dopo la scala C.K del gioco): i fogli sul fondo, le
# scritte sui manifesti, le macchie e le crepe sul muro. Nessun velo trasparente a filo di un fondo (il vetro della
# bacheca sta 18 mm davanti ai fogli).
#
# Origini e orientamento (radici separate, tutte esportate nell'origine; sporgono verso -Y come i cartelli I4):
#   - a muro, origine sul muro (y = 0):
#       Q1_Termosifone, Q1_TermosifoneLungo   ghisa a colonne, 0,80 e 1,20 m (8 e 12 elementi con le fessure scure),
#                                             dal pavimento (z = 0) a 0,74 m: i tubi entrano nel pavimento. Sporge
#                                             14 cm (12 nel gioco).
#       Q1_Idrante                            cassetta rossa 0,55 × 0,70 × 0,17 con il vetro e la manichetta avvolta:
#                                             origine al centro del fondo (alza = quota del fondo)
#       Q1_Presa, Q1_Interruttore             placchette 8 × 8 cm: origine al centro
#       Q1_Manifesto*                         manifesti e avvisi su carta (calcetto, mani pulite, colloqui, corsi,
#                                             silenzio, biblioteca): origine al centro
#       Q1_PianoEvacuazione                   pianta del piano in una cornice, «VOI SIETE QUI»: origine al centro
#       Q1_BachecaVetri                       bacheca d'alluminio con l'anta a vetri e il fondo di panno blu: al centro
#       Q1_LavagnaAvvisi                      lavagna bianca con la scritta AVVISI, fogli e calamite: al centro
#       Q1_Tacche, Q1_ScrittaGiorni, Q1_ScrittaIniziali, Q1_ScrittaMancaPoco   segni a matita e graffiati: al centro
#       Q1_Macchia1, Q1_Macchia2              macchie d'umidità che salgono da terra: origine al centro del piede (z = 0)
#       Q1_Crepa1, Q1_Crepa2                  crepe nell'intonaco: al centro
#   - a terra, origine a terra:
#       Q1_Linea<Colore>   striscia di vernice lunga 1 m (lungo +X dall'origine), larga 8 cm, spessa 5 mm: il gioco la
#                          allunga con la scala X. Colori: Gialla (mensa), Verde (infermeria e biblioteca), Blu
#                          (lavoro: officina, lavanderia), Rossa (visite e colloqui)
#       Q1_Freccia<Colore> punta di freccia lunga 24 cm che guarda +X, origine alla base della punta
import math
import bpy
import comune as C

NOME = 'Q1-pareti'

C.colori({
    'q1_ghisa':       ('#E2DDD1', 0.45, 0),     # termosifone smaltato chiaro, un po' più grigio dell'intonaco
    'q1_ghisa_ombra': ('#7C786F', 0.80, 0),     # fianchi degli elementi nelle fessure, dietro e piedi: l'ombra fra
                                                # un elemento e l'altro, che lo stile non disegna da sé
    'q1_valvola':     ('#AEB5BC', 0.35, 0),
    'q1_umido':       ('#D8CFB6', 0.95, 0),     # alone d'umidità (appena più scuro dell'intonaco)
    'q1_umido_scuro': ('#C2B697', 0.95, 0),
    'q1_muffa':       ('#8F937A', 0.95, 0),
    'q1_crepa':       ('#857C6C', 0.95, 0),
    'q1_matita':      ('#4A4D55', 0.90, 0),
    'q1_panno':       ('#33558A', 0.95, 0),
    'q1_campo':       ('#4E9A4A', 0.80, 0),
    'q1_linea_gialla': ('#F0C43A', 0.70, 0),
    'q1_linea_verde': ('#3FA05C', 0.70, 0),
    'q1_linea_blu':   ('#3C73C4', 0.70, 0),
    'q1_linea_rossa': ('#D2463A', 0.70, 0),
})

# lo spessore di un decoro sopra quello che ha sotto (3 mm veri = 2,5 mm nel gioco, sopra i 2,4 della regola)
D = 0.003


def B(nome, p0, p1, mat, smussa=0.0):
    """Parallelepipedo da due angoli (senza smusso: 12 triangoli)."""
    return C.box_da(nome, p0, p1, mat, smussa=smussa, seg=1 if smussa else 2)


def lastra(nome, x, z, w, h, y0, y1, mat, rot=0.0, smussa=0.0):
    """Lastrina parallela al muro da y0 (dietro) a y1 (davanti, più negativo), centrata in (x, z), girata di rot gradi."""
    b = C.box(nome, (w, abs(y1 - y0), h), (x, (y0 + y1) / 2, z), mat, smussa=smussa, seg=1, rot=(0, math.radians(rot), 0))
    return b


def scritta(nome, s, alto, x, z, y, mat, spessore=0.003, grassetto=0.0008, ris=2):
    """Scritta piatta parallela al muro con la faccia davanti in y - spessore (le lettere stanno da y + 0,5 mm a
    y - spessore: il dorso affonda mezzo millimetro in quello che ha dietro, mai a filo)."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = (spessore + 0.0005) / 2
    cu.offset = grassetto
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
    ob.location = (x, y - spessore / 2 + 0.00025, z)
    ob.rotation_euler = (math.pi / 2, 0, 0)
    return ob


def poligono(nome, punti, y0, y1, mat):
    """Lastra piatta parallela al muro con il contorno dato (x, z), da y0 (dietro) a y1 (davanti)."""
    import bmesh
    bm = bmesh.new()
    giu = [bm.verts.new((x, y0, z)) for x, z in punti]
    su = [bm.verts.new((x, y1, z)) for x, z in punti]
    bm.faces.new(giu)
    bm.faces.new(list(reversed(su)))
    n = len(punti)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((giu[i], giu[j], su[j], su[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def macchia_punti(cx, cz, rx, rz, n, seme, irregolare=0.28, piatta_sotto=False):
    """Contorno morbido di una macchia: un'ellisse deformata da tre onde di fase casuale (niente punte)."""
    import random
    rnd = random.Random(seme)
    onde = [(k, rnd.random() * 2 * math.pi, irregolare / k ** 0.8) for k in (2, 3, 5)]
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        k = 1.0 + sum(amp * math.sin(f * a + fase) for f, fase, amp in onde) * 0.6
        x = cx + rx * k * math.cos(a)
        z = cz + rz * k * math.sin(a)
        if piatta_sotto:
            z = max(z, 0.0)
        pts.append((x, z))
    return pts


# ---------------------------------------------------------------- termosifoni e impianti

def _elemento(nome, x, we, ye0, ye1, z0, z1, chiaro_sx, chiaro_dx, seg_su=6, seg_giu=3):
    """Un elemento (colonna) del termosifone: profilo nel piano x-z con la testa a mezzo tondo e il piede smussato,
    estruso da ye0 (dietro) a ye1 (davanti). Davanti e testa sono di smalto chiaro; i fianchi che guardano gli
    elementi vicini, il dietro e il piede sono del grigio d'ombra (q1_ghisa_ombra): nella vista dall'alto, di sbieco,
    in ogni fessura si vede il fianco dell'elemento accanto, e la fessura è una riga scura. Il fianco di un elemento
    di testa (chiaro_sx/chiaro_dx) resta chiaro, perché guarda fuori."""
    import bmesh
    r = we / 2
    pts, tipo = [], []                  # tipo del lato che parte da quel punto: 'giu', 'dx', 'su', 'sx'
    for k in range(seg_giu + 1):        # piede: da sinistra a destra passando per il basso
        a = math.pi + math.pi * k / seg_giu
        pts.append((x + r * math.cos(a), z0 + r + r * math.sin(a)))
        tipo.append('giu' if k < seg_giu else 'dx')
    for k in range(seg_su + 1):         # testa: da destra a sinistra passando per l'alto
        a = math.pi * k / seg_su
        pts.append((x + r * math.cos(a), z1 - r + r * math.sin(a)))
        tipo.append('su' if k < seg_su else 'sx')
    bm = bmesh.new()
    die = [bm.verts.new((px, ye0, pz)) for px, pz in pts]
    dav = [bm.verts.new((px, ye1, pz)) for px, pz in pts]
    f = bm.faces.new(list(reversed(dav)))
    f.material_index = 0
    f = bm.faces.new(die)
    f.material_index = 1
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        f = bm.faces.new((dav[i], dav[j], die[j], die[i]))
        t = tipo[i]
        f.material_index = 0 if t == 'su' or (t == 'sx' and chiaro_sx) or (t == 'dx' and chiaro_dx) else 1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(C.materiale('q1_ghisa'))
    me.materials.append(C.materiale('q1_ghisa_ombra'))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    return ob


def _termosifone(nome, w):
    """Ghisa a colonne larghe 0,8 o 1,2 m. Dall'alto e di sbieco (la vista isometrica) gli elementi devono leggersi uno
    per uno anche da lontano, e lo stile non ha ombre fra pezzi vicini: pochi elementi grossi (un passo di 10 cm, il
    doppio del vero) con fessure larghe 4 cm, i fianchi che guardano nelle fessure del grigio d'ombra, le teste
    tonde; lo smalto un po' più grigio dell'intonaco. Valvola in alto a sinistra con la manopola nera e il suo tubo
    che sale lungo il fianco, detentore in basso a destra; i due tubi entrano nel pavimento."""
    p = []
    H0, H1 = 0.14, 0.74
    ye0, ye1 = -0.035, -0.14         # dal muro: le colonne cominciano a 3,5 cm
    n = int(round(w / 0.10))
    passo = w / n
    we = passo * 0.62                # larghezza di un elemento; la fessura è il resto
    yc = (ye0 + ye1) / 2
    for i in range(n):
        x = -w / 2 + passo * (i + 0.5)
        p.append(_elemento(f'elemento{i}', x, we, ye0, ye1, H0, H1, i == 0, i == n - 1))
    bordo = w / 2 - (passo - we) / 2     # il fianco di fuori degli elementi di testa
    # i due tubi; l'ingombro resta quello di prima (da -w/2 - 0,059 a w/2 + 0,046: manopola e detentore), così i
    # posti dei termosifoni in pareti.js non cambiano
    xt = w / 2 + 0.030
    # valvola (a sinistra, in alto): il tubo sale dal pavimento lungo il fianco, il corpo della valvola, il raccordo
    # che entra nel primo elemento e la manopola nera sopra
    zv = H1 - 0.08
    p.append(C.cil('tubo_valvola', 0.013, zv + 0.01, (-xt, yc, (zv + 0.01) / 2 - 0.01), 'q1_valvola', seg=8))
    zb0, zb1 = zv - 0.02, H1 - 0.035     # il corpo della valvola entra 5 mm nella manopola
    p.append(C.cil('valvola', 0.019, zb1 - zb0, (-xt, yc, (zb0 + zb1) / 2), 'q1_valvola', seg=10))
    p.append(C.cil('raccordo_valvola', 0.014, xt - bordo + 0.006, (-(xt + bordo - 0.006) / 2, yc, zv), 'q1_valvola', asse='X', seg=8))
    p.append(C.cil('manopola', 0.029, 0.04, (-xt, yc, H1 - 0.02), 'plastica_nera', seg=12, smussa=0.005))
    # detentore (a destra, in basso)
    zd = H0 + 0.05
    p.append(C.cil('tubo_detentore', 0.013, zd + 0.01, (xt, yc, (zd + 0.01) / 2 - 0.01), 'q1_valvola', seg=8))
    p.append(C.cil('detentore', 0.017, 0.045, (xt, yc, zd + 0.008), 'q1_valvola', seg=10))
    p.append(C.cil('raccordo_detentore', 0.014, xt - bordo + 0.006, ((xt + bordo - 0.006) / 2, yc, zd), 'q1_valvola', asse='X', seg=8))
    # mensole che lo tengono al muro, dietro il secondo elemento da ogni parte (dentro l'elemento, non in una fessura)
    for lato in (-1, 1):
        x = lato * (w / 2 - passo * 1.5)
        p.append(B(f'mensola{lato}', (x - 0.018, -0.04, H1 - 0.14), (x + 0.018, 0.0, H1 - 0.11), 'ferro_medio'))
    return C.unisci(nome, p, (0, 0, 0))


def _cassa_aperta(p, nome, W, H, P, z0, fondo, bordo, mat):
    """Cassa aperta davanti: il fondo contro il muro (spesso `fondo`) e i quattro bordi (larghi `bordo`), da z0 a z0 + H."""
    p.append(B(nome + '_fondo', (-W / 2, -fondo, z0), (W / 2, 0.0, z0 + H), mat))
    for n, a, b in (('sx', (-W / 2, z0), (-W / 2 + bordo, z0 + H)), ('dx', (W / 2 - bordo, z0), (W / 2, z0 + H)),
                    ('giu', (-W / 2 + bordo, z0), (W / 2 - bordo, z0 + bordo)), ('su', (-W / 2 + bordo, z0 + H - bordo), (W / 2 - bordo, z0 + H))):
        p.append(C.box_da(nome + '_' + n, (a[0], -P, a[1]), (b[0], -fondo + 0.002, b[1]), mat, smussa=0.004, seg=1))


def _idrante():
    p = []
    W, H, P = 0.55, 0.70, 0.17
    HV = H - 0.13                                   # sopra l'anta a vetri c'è la fascia con la scritta
    _cassa_aperta(p, 'cassetta', W, HV, P, 0.0, 0.012, 0.03, 'rosso_sicurezza')
    p.append(C.box_da('fascia', (-W / 2, -P, HV), (W / 2, 0.0, H), 'rosso_sicurezza', smussa=0.008, seg=1))
    # dentro: il naspo con la manichetta di tela avvolta, il mozzo, la lancia appesa
    p.append(C._oggetto('manichetta', C._toro(0.155, 0.04, 20, 7, 1.0), 'tela_grezza', (0.0, -0.07, 0.30), (math.pi / 2, 0, 0), 0, 1))
    p.append(C._oggetto('manichetta2', C._toro(0.09, 0.03, 16, 6, 1.0), 'tela_grezza', (0.0, -0.07, 0.30), (math.pi / 2, 0, 0), 0, 1))
    p.append(C.cil('mozzo', 0.05, 0.11, (0.0, -0.066, 0.30), 'ferro_medio', asse='Y', seg=12))
    p.append(C.cil('lancia', 0.018, 0.2, (0.215, -0.1, 0.15), 'ottone', seg=8, r2=0.01))
    p.append(C.cil('rubinetto', 0.025, 0.05, (-0.2, -0.04, 0.08), 'ottone', asse='Y', seg=10))
    # anta a vetri: il telaio sul davanti; il vetro è un vetro da cartone, niente lastra trasparente (sarebbe una
    # superficie a parte, da disegnare dopo): due riflessi bianchi sul piano del vetro
    yv = -P - 0.004
    for n, a, b in (('sx', (-W / 2, 0.0), (-W / 2 + 0.03, HV)), ('dx', (W / 2 - 0.03, 0.0), (W / 2, HV)),
                    ('giu', (-W / 2 + 0.03, 0.0), (W / 2 - 0.03, 0.03)), ('su', (-W / 2 + 0.03, HV - 0.03), (W / 2 - 0.03, HV))):
        p.append(B('telaio_' + n, (a[0], yv - 0.008, a[1]), (b[0], -P + 0.002, b[1]), 'ferro_scuro'))
    for k, (x, l) in enumerate(((-0.13, 0.26), (-0.03, 0.15))):
        p.append(lastra(f'riflesso{k}', x, 0.36, 0.016, l, yv - 0.003, yv - 0.003 - D, 'bianco_smalto', rot=35))
    # targa con la scritta sulla fascia
    p.append(B('targa', (-W / 2 + 0.03, -P - D, HV + 0.02), (W / 2 - 0.03, -P + 0.002, H - 0.02), 'bianco_smalto'))
    p.append(scritta('scritta', 'IDRANTE', 0.055, 0.0, HV + 0.065, -P - D, 'rosso_sicurezza', spessore=D))
    return C.unisci('Q1_Idrante', p, (0, 0, 0))


def _presa():
    p = []
    p.append(C.box_da('placca', (-0.04, -0.01, -0.04), (0.04, 0.0, 0.04), 'plastica_bianca', smussa=0.004))
    # frutto e fori affondano mezzo millimetro in quello che hanno dietro (la faccia di dietro mai a filo)
    p.append(C.cil('frutto', 0.022, D + 0.0005, (0, -0.01 - D / 2 + 0.00025, 0), 'plastica_grigia', asse='Y', seg=12))
    for x in (-0.009, 0.009):
        p.append(C.cil(f'foro{x}', 0.0032, D + 0.0005, (x, -0.01 - D * 1.5 + 0.00025, 0), 'plastica_nera', asse='Y', seg=6))
    return C.unisci('Q1_Presa', p, (0, 0, 0))


def _interruttore():
    p = []
    p.append(C.box_da('placca', (-0.04, -0.01, -0.04), (0.04, 0.0, 0.04), 'plastica_bianca', smussa=0.004))
    p.append(C.box('tasto', (0.026, 0.008, 0.04), (0, -0.014, 0), 'plastica_bianca', smussa=0.004, seg=1, rot=(math.radians(8), 0, 0)))
    p.append(B('segno', (-0.002, -0.0185 - D, 0.008), (0.002, -0.0175, 0.016), 'plastica_verde'))
    return C.unisci('Q1_Interruttore', p, (0, 0, 0))


# ---------------------------------------------------------------- manifesti e bacheche

def _foglio(p, nome, w, h, fondo, y0=0.0):
    """Il foglio del manifesto (2 mm), con quattro pezzetti di nastro agli angoli. Restituisce la y della faccia davanti."""
    p.append(B(nome, (-w / 2, y0 - D, -h / 2), (w / 2, y0, h / 2), fondo))
    yf = y0 - D
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.append(C.box(f'{nome}_nastro{sx}{sz}', (0.05, D, 0.02), (sx * (w / 2 - 0.012), yf - D / 2, sz * (h / 2 - 0.006)), 'carta', smussa=0,
                           rot=(0, math.radians(35 * sx * sz), 0)))
    return yf


def _manifesto_calcio():
    p = []
    w, h = 0.42, 0.59
    yf = _foglio(p, 'foglio', w, h, 'bianco_smalto')
    p.append(B('banda', (-w / 2 + 0.02, yf - D, 0.12), (w / 2 - 0.02, yf + 0.0005, h / 2 - 0.02), 'plastica_blu'))
    p.append(scritta('torneo', 'TORNEO', 0.07, 0, 0.21, yf - D, 'bianco_smalto', spessore=D))
    p.append(scritta('calcetto', 'DI CALCETTO', 0.04, 0, 0.15, yf - D, 'giallo_sicurezza', spessore=D))
    # campo con la palla
    p.append(B('campo', (-0.16, yf - D, -0.17), (0.16, yf + 0.0005, 0.08), 'q1_campo'))
    yc = yf - D
    p.append(B('meta', (-0.002, yc - D, -0.165), (0.002, yc + 0.0005, 0.075), 'bianco_smalto'))
    p.append(C._oggetto('cerchio', C._toro(0.04, 0.003, 16, 4, 0.5), 'bianco_smalto', (0, yc - D / 2, -0.045), (math.pi / 2, 0, 0), 0, 1))
    p.append(C.sfera('palla', 0.022, (0.07, yc - 0.006, -0.08), 'bianco_smalto', seg=10, scala=(1, 0.3, 1)))
    p.append(scritta('iscrizioni', 'ISCRIZIONI IN SEZIONE', 0.022, 0, -0.23, yf - D, 'inchiostro', spessore=D))
    return C.unisci('Q1_ManifestoCalcio', p, (0, 0, 0))


def _manifesto_mani():
    p = []
    w, h = 0.30, 0.42
    yf = _foglio(p, 'foglio', w, h, 'azzurro')
    p.append(scritta('lavati', 'LAVATI', 0.05, 0, 0.15, yf - D, 'bianco_smalto', spessore=D))
    p.append(scritta('mani', 'LE MANI', 0.05, 0, 0.09, yf - D, 'bianco_smalto', spessore=D))
    # mano aperta (palmo e cinque dita) con tre gocce
    p.append(C.box('palmo', (0.09, D, 0.1), (0, yf - D / 2, -0.07), 'pelle_1', smussa=0))
    for i, (x, l, a) in enumerate(((-0.036, 0.06, 8), (-0.012, 0.075, 3), (0.012, 0.075, -3), (0.034, 0.065, -8), (-0.062, 0.05, 40))):
        z0 = -0.02 if i < 4 else -0.07
        p.append(C.box(f'dito{i}', (0.018, D, l), (x, yf - D / 2, z0 + l / 2 - 0.005), 'pelle_1', smussa=0, rot=(0, math.radians(a), 0)))
    for i, (x, z) in enumerate(((0.08, 0.0), (0.095, -0.06), (0.075, -0.12))):
        p.append(C.sfera(f'goccia{i}', 0.012, (x, yf - 0.004, z), 'plastica_blu', seg=8, scala=(1, 0.3, 1.3)))
    return C.unisci('Q1_ManifestoMani', p, (0, 0, 0))


def _manifesto_testo(nome, w, h, fondo, titolo, colore_titolo, righe, colore_banda=None):
    """Avviso stampato: titolo grande in una banda colorata, poi righe di testo vero e righe finte."""
    p = []
    yf = _foglio(p, 'foglio', w, h, fondo)
    zt = h / 2 - 0.06
    if colore_banda:
        p.append(B('banda', (-w / 2 + 0.015, yf - D, zt - 0.04), (w / 2 - 0.015, yf + 0.0005, zt + 0.04), colore_banda))
        p.append(scritta('titolo', titolo, 0.045, 0, zt, yf - D, colore_titolo, spessore=D))
    else:
        p.append(scritta('titolo', titolo, 0.045, 0, zt, yf, colore_titolo, spessore=D))
    z = zt - 0.085
    for i, r in enumerate(righe):
        if r.startswith('~'):
            lung = float(r[1:]) * (w - 0.08)
            p.append(B(f'riga{i}', (-w / 2 + 0.04, yf - D, z - 0.006), (-w / 2 + 0.04 + lung, yf + 0.0005, z + 0.006), 'inchiostro'))
            z -= 0.03
        else:
            p.append(scritta(f'testo{i}', r, 0.026, 0, z, yf, 'inchiostro', spessore=D))
            z -= 0.045
    return C.unisci(nome, p, (0, 0, 0))


def _piano_evacuazione():
    p = []
    w, h = 0.42, 0.30
    # cornice e foglio
    p.append(C.box_da('cornice', (-w / 2 - 0.02, -0.012, -h / 2 - 0.02), (w / 2 + 0.02, 0.0, h / 2 + 0.02), 'alluminio', smussa=0.004))
    yf = -0.012
    p.append(B('foglio', (-w / 2, yf - D, -h / 2), (w / 2, yf + 0.0005, h / 2), 'bianco_smalto'))
    y = yf - D
    # (1,5 mm dentro i bordi del foglio: dove ci affonda, le facce di sopra e dei lati non sono a filo né a mezzo
    # millimetro, che il depth buffer non regge)
    p.append(B('testata', (-w / 2 + 0.0015, y - D, h / 2 - 0.05), (w / 2 - 0.0015, y + 0.0005, h / 2 - 0.0015), 'plastica_verde'))
    p.append(scritta('titolo', 'PIANO DI EVACUAZIONE', 0.026, 0, h / 2 - 0.025, y - D, 'bianco_smalto', spessore=D))
    # la pianta: corridoio a U e stanze azzurre, la scala, il punto «voi siete qui» e le frecce verdi
    stanze = [(-0.19, -0.13, -0.08, 0.05), (-0.06, 0.0, 0.06, 0.07), (0.08, -0.13, 0.19, 0.05), (-0.06, -0.13, 0.06, -0.06)]
    for i, (x0, z0, x1, z1) in enumerate(stanze):
        p.append(B(f'stanza{i}', (x0, y - D, z0), (x1, y + 0.0005, z1), 'cartella_azzurra'))
    p.append(B('scala', (0.13, y - D, 0.06), (0.19, y + 0.0005, 0.09), 'cartella_gialla'))
    # i dischi e la punta affondano mezzo millimetro in quello che hanno dietro (la faccia di dietro mai a filo)
    p.append(C.cil('qui', 0.012, D * 2 + 0.0005, (-0.02, y - D + 0.00025, -0.03), 'rosso_sicurezza', asse='Y', seg=10))
    # frecce e scritta uno strato davanti alle stanze, che attraversano (prima stavano sullo stesso piano delle stanze)
    ys = y - D
    p.append(B('freccia1', (-0.005, ys - D, -0.037), (0.09, ys + 0.0005, -0.023), 'plastica_verde'))
    p.append(B('freccia2', (0.09, ys - D, -0.037), (0.104, ys + 0.0005, 0.05), 'plastica_verde'))
    p.append(C.cil('punta', 0.018, D + 0.0005, (0.097, ys - D / 2 + 0.00025, 0.055), 'plastica_verde', asse='Y', seg=3))
    p.append(scritta('qui_scritta', 'VOI SIETE QUI', 0.016, -0.02, -0.065, ys, 'rosso_sicurezza', spessore=D))
    return C.unisci('Q1_PianoEvacuazione', p, (0, 0, 0))


def _bacheca_vetri():
    p = []
    W, H, P = 1.00, 0.70, 0.06
    # cassa d'alluminio aperta davanti, con il fondo di panno blu
    _cassa_aperta(p, 'cassa', W, H, P, -H / 2, 0.01, 0.025, 'alluminio')
    yp = -0.022                                     # faccia del panno
    p.append(B('panno', (-W / 2 + 0.024, yp, -H / 2 + 0.024), (W / 2 - 0.024, -0.008, H / 2 - 0.024), 'q1_panno'))
    fogli = [(-0.33, 0.08, 0.2, 0.28, 'carta', 2), (-0.1, 0.1, 0.2, 0.28, 'carta', -1), (0.13, 0.06, 0.2, 0.28, 'cartella_gialla', 1),
             (0.35, 0.12, 0.16, 0.22, 'carta', -2), (-0.25, -0.2, 0.26, 0.16, 'cartella_azzurra', 0), (0.18, -0.2, 0.2, 0.14, 'carta', 2)]
    yf = yp - D
    for i, (x, z, w, h, mat, r) in enumerate(fogli):
        p.append(lastra(f'foglio{i}', x, z, w, h, yp, yf, mat, rot=r))
        if mat == 'carta':
            for k in range(4):
                lx = w * (0.75 if k < 3 else 0.45)
                p.append(lastra(f'riga{i}{k}', x - (w - lx) / 2 + 0.01, z + h / 2 - 0.05 - k * 0.035, lx - 0.03, 0.01, yf, yf - D, 'inchiostro', rot=r))
        p.append(C.sfera(f'puntina{i}', 0.008, (x, yf - 0.006, z + h / 2 - 0.015), 'plastica_rossa' if i % 2 else 'plastica_verde', seg=8))
    # anta a vetri: il telaio sul davanti della cassa e i riflessi sul piano del vetro (niente lastra trasparente)
    yv = -P - 0.004
    for n, a, b in (('sx', (-W / 2, -H / 2), (-W / 2 + 0.03, H / 2)), ('dx', (W / 2 - 0.03, -H / 2), (W / 2, H / 2)),
                    ('giu', (-W / 2 + 0.03, -H / 2), (W / 2 - 0.03, -H / 2 + 0.03)), ('su', (-W / 2 + 0.03, H / 2 - 0.03), (W / 2 - 0.03, H / 2))):
        p.append(B('anta_' + n, (a[0], yv - 0.008, a[1]), (b[0], -P + 0.002, b[1]), 'alluminio'))
    for k, (x, z, l) in enumerate(((-0.36, 0.12, 0.34), (-0.27, 0.16, 0.2), (0.33, -0.12, 0.22))):
        p.append(lastra(f'riflesso{k}', x, z, 0.02, l, yv - 0.003, yv - 0.003 - D, 'bianco_smalto', rot=35))
    p.append(C.cil('serratura', 0.009, 0.006, (W / 2 - 0.015, yv - 0.011, 0.0), 'ottone', asse='Y', seg=10))
    return C.unisci('Q1_BachecaVetri', p, (0, 0, 0))


def _lavagna_avvisi():
    p = []
    W, H = 0.90, 0.60
    # (il dorso a 1 mm dal muro: la cornice ci si sovrappone ai bordi e il suo dorso sta sul muro)
    p.append(C.box_da('lavagna', (-W / 2, -0.015, -H / 2), (W / 2, -0.001, H / 2), 'bianco_smalto', smussa=0.003))
    for n, a, b in (('sx', (-W / 2 - 0.015, -H / 2 - 0.015), (-W / 2 + 0.005, H / 2 + 0.015)), ('dx', (W / 2 - 0.005, -H / 2 - 0.015), (W / 2 + 0.015, H / 2 + 0.015)),
                    ('su', (-W / 2 + 0.005, H / 2 - 0.005), (W / 2 - 0.005, H / 2 + 0.015)), ('giu', (-W / 2 + 0.005, -H / 2 - 0.015), (W / 2 - 0.005, -H / 2 + 0.005))):
        p.append(B('cornice_' + n, (a[0], -0.025, a[1]), (b[0], 0.0, b[1]), 'plastica_grigia'))
    yf = -0.015
    p.append(scritta('avvisi', 'AVVISI', 0.06, -0.2, H / 2 - 0.07, yf, 'plastica_rossa', spessore=D))
    # scritte a pennarello (righe) e fogli tenuti dalle calamite
    for k in range(3):
        p.append(B(f'pennarello{k}', (-0.4, yf - D, 0.1 - k * 0.06), (-0.4 + (0.3 if k != 1 else 0.22), yf + 0.0005, 0.108 - k * 0.06), 'plastica_blu'))
    fogli = [(0.15, 0.07, 0.19, 0.26, 'carta', 3), (0.34, 0.02, 0.15, 0.2, 'cartella_gialla', -4), (-0.18, -0.16, 0.24, 0.17, 'carta', -2)]
    for i, (x, z, w, h, mat, r) in enumerate(fogli):
        p.append(lastra(f'foglio{i}', x, z, w, h, yf, yf - D, mat, rot=r))
        if mat == 'carta':
            for k in range(3):
                p.append(lastra(f'riga{i}{k}', x - 0.01, z + h / 2 - 0.05 - k * 0.035, w * 0.7, 0.01, yf - D, yf - 2 * D, 'inchiostro', rot=r))
        p.append(C.cil(f'calamita{i}', 0.014, 0.01, (x, yf - 0.007, z + h / 2 - 0.02), ('plastica_rossa', 'plastica_verde', 'plastica_blu')[i], asse='Y', seg=10))
    # vaschetta dei pennarelli
    p.append(B('vaschetta', (-0.2, -0.05, -H / 2 - 0.035), (0.2, -0.015, -H / 2 - 0.015), 'plastica_grigia'))
    p.append(C.cil('pennarello', 0.008, 0.12, (-0.05, -0.035, -H / 2 - 0.01), 'plastica_nera', asse='X', seg=8))
    return C.unisci('Q1_LavagnaAvvisi', p, (0, 0, 0))


# ---------------------------------------------------------------- segni sui muri

def _tacche():
    p = []
    for g in range(4):
        x0 = -0.21 + g * 0.11
        for k in range(4):
            p.append(lastra(f't{g}{k}', x0 + k * 0.016, 0.0, 0.004, 0.07, 0.0, -D, 'q1_matita', rot=(k - 1.5) * 2))
        if g < 3:
            p.append(lastra(f'barra{g}', x0 + 0.024, 0.0, 0.004, 0.09, -D, -2 * D, 'q1_matita', rot=62))
    return C.unisci('Q1_Tacche', p, (0, 0, 0))


def _scritta_giorni():
    p = []
    # un calendario disegnato a matita: griglia di 5 × 4 con le crocette sui giorni passati
    W, H = 0.30, 0.22
    for i in range(6):
        p.append(lastra(f'v{i}', -W / 2 + i * W / 5, -0.02, 0.003, H - 0.04, 0.0, -D, 'q1_matita'))
    for k in range(5):
        p.append(lastra(f'o{k}', 0, -0.02 - (H - 0.04) / 2 + k * (H - 0.04) / 4, W, 0.003, 0.0, -D, 'q1_matita'))
    for n in range(13):
        c, r = n % 5, n // 5
        x = -W / 2 + (c + 0.5) * W / 5
        z = -0.02 + (H - 0.04) / 2 - (r + 0.5) * (H - 0.04) / 4
        for a in (45, -45):
            p.append(lastra(f'x{n}{a}', x, z, 0.003, 0.04, -D, -2 * D, 'q1_matita', rot=a))
    p.append(scritta('mese', 'MARZO', 0.035, 0, H / 2 + 0.005, 0.0, 'q1_matita', spessore=D))
    return C.unisci('Q1_ScrittaGiorni', p, (0, 0, 0))


def _scritta_iniziali():
    p = []
    p.append(scritta('lettere', 'R + S', 0.07, 0, 0.0, 0.0, 'q1_matita', spessore=D, grassetto=0.001))
    # cuore attorno
    pts = []
    for i in range(24):
        t = 2 * math.pi * i / 24
        x = 16 * math.sin(t) ** 3
        z = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((x * 0.0105, z * 0.0105 + 0.005))
    for i in range(24):
        a, b = pts[i], pts[(i + 1) % 24]
        l = math.hypot(b[0] - a[0], b[1] - a[1])
        ang = math.degrees(math.atan2(b[0] - a[0], b[1] - a[1]))
        p.append(lastra(f'cuore{i}', (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 0.005, l + 0.004, 0.0, -D, 'q1_matita', rot=ang))
    return C.unisci('Q1_ScrittaIniziali', p, (0, 0, 0))


def _scritta_manca_poco():
    p = []
    p.append(scritta('manca', 'MANCA POCO', 0.06, 0, 0.03, 0.0, 'q1_matita', spessore=D, grassetto=0.001))
    p.append(lastra('sottolineato', 0.0, -0.025, 0.36, 0.006, 0.0, -D, 'q1_matita', rot=2))
    return C.unisci('Q1_ScrittaMancaPoco', p, (0, 0, 0))


def _macchia(nome, seme, rx, rz):
    p = []
    # alone esterno appena più scuro dell'intonaco, poi il cuore umido e due puntini di muffa vicino a terra: ognuno
    # 3 mm davanti all'altro, tagliati in basso dal pavimento
    p.append(poligono('alone', macchia_punti(0, rz * 0.5, rx, rz, 30, seme, 0.35, piatta_sotto=True), 0.0, -D, 'q1_umido'))
    p.append(poligono('scuro', macchia_punti(0.03, rz * 0.22, rx * 0.62, rz * 0.5, 24, seme + 1, 0.4, piatta_sotto=True), -D, -2 * D, 'q1_umido_scuro'))
    import random
    rnd = random.Random(seme)
    for i in range(3):
        x = (rnd.random() - 0.5) * rx * 0.8
        z = 0.03 + rnd.random() * rz * 0.25
        r = 0.012 + rnd.random() * 0.018
        p.append(poligono(f'muffa{i}', macchia_punti(x, z, r, r * 0.8, 10, seme + 7 + i, 0.3), -2 * D, -3 * D, 'q1_muffa'))
    return C.unisci(nome, p, (0, 0, 0))


def _crepa(nome, seme, lung, rami):
    import random
    rnd = random.Random(seme)
    p = []
    k = 0

    def ramo(x, z, ang, l, spess, prof):
        nonlocal k
        passi = max(3, int(l / 0.035))
        for i in range(passi):
            a = ang + (rnd.random() - 0.5) * 70
            spess = max(0.0018, spess * 0.96)
            sl = l / passi
            dx, dz = math.sin(math.radians(a)) * sl, math.cos(math.radians(a)) * sl
            p.append(lastra(f'c{k}', x + dx / 2, z + dz / 2, spess, sl + spess, 0.0, -D, 'q1_crepa', rot=a))
            k += 1
            x, z = x + dx, z + dz
            if prof > 0 and rnd.random() < 0.12:
                ramo(x, z, a + rnd.choice((-1, 1)) * (35 + rnd.random() * 30), l * 0.3, spess * 0.7, prof - 1)
    ramo(0, -lung / 2, (rnd.random() - 0.5) * 30, lung, 0.0035, rami)
    return C.unisci(nome, p, (0, 0, 0))


# ---------------------------------------------------------------- a terra

def _linea(colore):
    # la striscia sta 1 mm sotto l'origine e arriva 4 mm sopra: la faccia di sopra resta 4 mm sopra il pavimento
    b = C.box_da('striscia', (0.0, -0.04, -0.001), (1.0, 0.04, 0.004), 'q1_linea_' + colore, smussa=0)
    return C.unisci('Q1_Linea' + colore.capitalize(), [b], (0, 0, 0))


def _freccia(colore):
    import bmesh
    bm = bmesh.new()
    pts = [(0.0, -0.09), (0.24, 0.0), (0.0, 0.09)]
    giu = [bm.verts.new((x, y, -0.001)) for x, y in pts]
    su = [bm.verts.new((x, y, 0.004)) for x, y in pts]
    bm.faces.new(list(reversed(giu)))
    bm.faces.new(su)
    for i in range(3):
        j = (i + 1) % 3
        bm.faces.new((giu[i], giu[j], su[j], su[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = C._oggetto('punta', bm, 'q1_linea_' + colore, (0, 0, 0), (0, 0, 0), 0, 1)
    return C.unisci('Q1_Freccia' + colore.capitalize(), [ob], (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('Q1 Pareti e pavimenti')
    radici = [
        _termosifone('Q1_Termosifone', 0.80), _termosifone('Q1_TermosifoneLungo', 1.20), _idrante(),
        _presa(), _interruttore(),
        _manifesto_calcio(), _manifesto_mani(),
        _manifesto_testo('Q1_ManifestoColloqui', 0.32, 0.45, 'carta', 'COLLOQUI', 'bianco_smalto',
                         ['LUN - SAB', 'ORE 9 - 12', '~0.8', '~0.6', 'PRENOTARE', 'IN MATRICOLA', '~0.7'], 'cartella_rossa'),
        _manifesto_testo('Q1_ManifestoCorsi', 0.32, 0.45, 'bianco_smalto', 'CORSI', 'bianco_smalto',
                         ['ITALIANO', 'INFORMATICA', 'CUCINA', '~0.8', '~0.5', 'ISCRIZIONI', 'DALL\'EDUCATORE'], 'arancio'),
        _manifesto_testo('Q1_ManifestoSilenzio', 0.30, 0.22, 'cartella_gialla', 'SILENZIO', 'inchiostro',
                         ['DOPO LE 22', '~0.6']),
        _manifesto_testo('Q1_ManifestoBiblioteca', 0.32, 0.45, 'carta', 'BIBLIOTECA', 'bianco_smalto',
                         ['APERTA', 'MAR GIO SAB', 'ORE 14 - 17', '~0.8', '~0.7', 'UN LIBRO', 'ALLA VOLTA'], 'plastica_verde'),
        _piano_evacuazione(), _bacheca_vetri(), _lavagna_avvisi(),
        _tacche(), _scritta_giorni(), _scritta_iniziali(), _scritta_manca_poco(),
        _macchia('Q1_Macchia1', 3, 0.5, 0.4), _macchia('Q1_Macchia2', 11, 0.32, 0.55),
        _crepa('Q1_Crepa1', 5, 0.7, 2), _crepa('Q1_Crepa2', 9, 0.45, 1),
    ]
    for col in ('gialla', 'verde', 'blu', 'rossa'):
        radici.append(_linea(col))
        radici.append(_freccia(col))

    cont = []
    if contorno:
        cont += C.parete(-3.4, 3.4, 0, 2.5)

    def posa():
        per_nome = {r.name: r for r in radici}

        def fila(nomi, z, x0=-3.2, spazio=0.12, terra=False):
            x = x0
            for n in nomi:
                r = per_nome[n]
                bpy.context.view_layer.update()
                pts = C._punti([r])
                a, b = min(q.x for q in pts) - r.location.x, max(q.x for q in pts) - r.location.x
                r.location = (x - a, r.location.y, z)
                x += (b - a) + spazio
        fila(['Q1_ManifestoCalcio', 'Q1_ManifestoMani', 'Q1_ManifestoColloqui', 'Q1_ManifestoCorsi', 'Q1_ManifestoSilenzio',
              'Q1_ManifestoBiblioteca', 'Q1_PianoEvacuazione', 'Q1_BachecaVetri', 'Q1_LavagnaAvvisi'], 1.75)
        fila(['Q1_Tacche', 'Q1_ScrittaGiorni', 'Q1_ScrittaIniziali', 'Q1_ScrittaMancaPoco', 'Q1_Presa', 'Q1_Interruttore',
              'Q1_Crepa1', 'Q1_Crepa2'], 1.05)
        fila(['Q1_Termosifone', 'Q1_TermosifoneLungo', 'Q1_Idrante', 'Q1_Macchia1', 'Q1_Macchia2'], 0.0, spazio=0.3)
        per_nome['Q1_Idrante'].location.z = 0.0
        a_terra = [r for r in radici if r.name.startswith(('Q1_Linea', 'Q1_Freccia'))]
        for i, r in enumerate(a_terra):
            r.location = (-1.0 if r.name.startswith('Q1_Linea') else 0.02, -0.4 - (i // 2) * 0.25, 0)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=8, quota=8, lente=45, posa=posa, inquadra=radici, margine=0.95, lato=(2000, 1000))],
    }
