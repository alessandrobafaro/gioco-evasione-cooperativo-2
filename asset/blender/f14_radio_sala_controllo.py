# F14 · Radio della sala controllo (primo piano, angolo nord-est della sala, accanto alla bacheca delle chiavi).
# Dalla pianta: mobile basso 1,20 × 0,45 m contro il muro (qui alto 0,80 m). Sopra, da sinistra: l'altoparlante,
# la stazione radio fissa con il display e il microfono a pugno appeso al gancio sul fianco, e la rastrelliera di
# ricarica con sei posti, ognuno con la sua radio portatile e la lucina di carica.
# Le radio sono quelle di L7 (stessa forma, stesse misure, stessi colori, scala 1,5:1), ridotte nei triangoli:
# sei radio L7 da 2.486 triangoli non starebbero nel peso.
#
# Oggetti per il gioco:
#   F14_StazioneRadio   mobile con la stazione, l'altoparlante, il microfono e la rastrelliera (fusi):
#                       origine a terra al centro, il davanti verso -Y, il retro contro il muro (+Y)
#   F14_Radio_1…6       figlie della stazione, numerate da sinistra: si tolgono dal posto di ricarica.
#                       La mesh è la stessa di L7_Radio: coricata sulla schiena (davanti verso +Z, antenna verso +X),
#                       origine al centro dell'ingombro. Nel posto di ricarica stanno in piedi (davanti verso -Y) grazie
#                       alla rotazione dell'oggetto: tolte e rimessa la rotazione a zero, sono coricate sul piano XY
#                       come L7_Radio (appoggiate vanno a z = 0,027).
#   F14_Spia_1…6        figlie della stazione: la lucina di carica sul davanti di ogni posto, origine al centro.
#                       Verde = carica, rossa = in carica (qui la 4 e la 6); il gioco cambia il materiale
#                       (led_verde / led_rosso) o la spegne quando il posto è vuoto.
#   F14_AntaSx, F14_AntaDx  figlie della stazione: le due ante del mobile, perno sull'asse delle cerniere (spigoli
#                       esterni dell'anta, a metà spessore, x = ∓0,585, y = -0,231); si aprono su Z: sinistra 0 → -110°,
#                       destra 0 → +110°. Dentro, il vano a pannelli con un ripiano: un faldone e la scatola delle
#                       batterie di ricambio sul ripiano, la valigetta delle radio e uno scatolone sul fondo (fusi)
import math
import bpy, bmesh
from mathutils import Matrix, Vector
import comune as C

NOME = 'F14-radio-sala-controllo'
MW, MD, MH = 1.20, 0.45, 0.80          # mobile
RW, RD, RH = 0.087, 0.05, 0.18         # corpo della radio (come L7)
PASSO = 0.098                          # posti della rastrelliera
XR = 0.285                             # centro della rastrelliera
YR = 0.015                             # centro del corpo delle radio nei posti
ZB = MH + 0.03                         # fondo dei posti
SPIE = ['led_verde', 'led_verde', 'led_verde', 'led_rosso', 'led_verde', 'led_rosso']
# la radio coricata come L7: davanti in alto (+Z), antenna verso +X
CORICA = Matrix.Rotation(math.radians(-90), 4, 'Z') @ Matrix.Rotation(math.radians(-90), 4, 'X')


# ---------------------------------------------------------------- attrezzi di questo file
def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva: per cavi e cordoni."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 1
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


def prisma(nome, profilo, x0, x1, mat, smussa=0.01, seg=2):
    """Solido a sezione costante: profilo [(y, z), ...] tirato lungo X da x0 a x1."""
    bm = bmesh.new()
    a = [bm.verts.new((x0, u, v)) for u, v in profilo]
    b = [bm.verts.new((x1, u, v)) for u, v in profilo]
    bm.faces.new(a)
    bm.faces.new(b[::-1])
    n = len(profilo)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


def scritta(nome, s, alto, loc, rot, mat, res=2):
    """Scritta piatta (una faccia sola, pochi triangoli): va staccata di un paio di millimetri dalla superficie."""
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


DAVANTI = (math.pi / 2, 0, 0)


# ---------------------------------------------------------------- la radio portatile (forma di L7, versione leggera)
def parti_radio(x, y, z, n=''):
    """Pezzi della radio L7 in piedi, davanti verso -Y: (x, y, z) è il centro del fondo del corpo.
    Serve anche a B13 (la radio sul pensile dell'isolamento)."""
    p = []
    w, d, h = RW, RD, RH
    def P(u, v, t):
        return (x + u, y + v, z + t)
    p.append(C.box(n + 'corpo', (w, d, h), P(0, 0, h / 2), 'plastica_nera', smussa=0.012, seg=2))
    p.append(C.box(n + 'cornice', (w - 0.01, 0.006, h - 0.016), P(0, -d / 2, h / 2 + 0.002), 'ferro_scuro', smussa=0))
    yf = -d / 2 - 0.003
    for k in range(5):
        p.append(C.box(n + f'feritoia{k}', (0.05, 0.004, 0.0062), P(0, yf - 0.0005, h - 0.033 - k * 0.0118), 'plastica_nera', smussa=0))
    p.append(C.box(n + 'display', (0.05, 0.004, 0.026), P(0, yf - 0.0005, 0.084), 'schermo_verde', smussa=0))
    p.append(C.box(n + 'display_cornice', (0.058, 0.003, 0.034), P(0, yf + 0.0005, 0.084), 'plastica_nera', smussa=0))
    for i in range(3):
        for j in range(3):
            p.append(C.box(n + f'tasto{i}{j}', (0.016, 0.006, 0.009), P((i - 1) * 0.021, yf - 0.001, 0.055 - j * 0.0145), 'plastica_grigia', smussa=0))
    p.append(C.box(n + 'ptt', (0.008, 0.024, 0.04), P(-w / 2 - 0.002, 0.0, 0.112), 'plastica_gialla', smussa=0))
    p.append(C.box(n + 'batteria', (w - 0.006, 0.01, 0.07), P(0, d / 2 + 0.002, 0.04), 'ferro_scuro', smussa=0))
    p.append(C.box(n + 'clip', (0.04, 0.008, 0.085), P(0, d / 2 + 0.008, 0.11), 'plastica_grigia', smussa=0))
    p.append(C.cil(n + 'antenna_base', 0.011, 0.02, P(-0.022, 0.004, h + 0.008), 'gomma_nera', seg=8))
    p.append(C.tornio(n + 'antenna', [(0.0085, 0.0), (0.0085, 0.085), (0.0075, 0.1), (0.0, 0.106)], P(-0.022, 0.004, h + 0.016), 'gomma_nera', seg=8))
    p.append(C.cil(n + 'manopola_canali', 0.011, 0.02, P(0.012, 0.004, h + 0.01), 'ferro_medio', seg=8))
    p.append(C.cil(n + 'manopola_volume', 0.009, 0.014, P(0.032, 0.004, h + 0.006), 'ferro_medio', seg=8))
    p.append(C.cil(n + 'led', 0.0045, 0.006, P(0.012, -0.016, h + 0.002), 'led_rosso', seg=8))
    return p


def radio(nome, piede):
    """Radio da togliere: mesh coricata come L7_Radio, con l'origine al centro dell'ingombro; l'oggetto è girato
    in piedi con il centro del fondo del corpo in piede (coordinate di mondo)."""
    ob = C.unisci(nome, parti_radio(0, 0, 0), (0, 0, 0))
    ob.data.transform(CORICA)
    vs = [v.co for v in ob.data.vertices]
    lo = Vector([min(v[i] for v in vs) for i in range(3)])
    hi = Vector([max(v[i] for v in vs) for i in range(3)])
    c = (lo + hi) / 2
    ob.data.transform(Matrix.Translation(-c))
    inv = CORICA.inverted()
    ob.rotation_euler = inv.to_euler()
    ob.location = Vector(piede) + inv.to_3x3() @ c
    return ob, c.z - lo.z


# ---------------------------------------------------------------- mobile, stazione e rastrelliera
def _mobile(p):
    """Mobile basso: vano a pannelli con un ripiano e quello che ci sta dentro (in p); restituisce le due ante."""
    a, b = MW / 2, MD / 2
    t = 0.018
    zf, zc = 0.1, MH - 0.03                   # sopra il fondo, sotto il piano
    p.append(C.box_da('zoccolo', (-a + 0.03, -b + 0.03, 0), (a - 0.03, b, 0.07), 'gomma_nera', smussa=0.01, seg=1))
    for nome, q0, q1 in (('fianco_sx', (-a, -b, 0.07), (-a + t, b, zc)), ('fianco_dx', (a - t, -b, 0.07), (a, b, zc)),
                         ('fondo', (-a, -b, 0.07), (a, b, zf)), ('retro', (-a, b - t, 0.07), (a, b, zc)),
                         ('traverso', (-a, -b, MH - 0.06), (a, -b + 0.03, zc))):
        p.append(C.box_da(nome, q0, q1, 'grigio_armadio', smussa=0.006, seg=1))
    p.append(C.box_da('piano', (-a - 0.01, -b - 0.012, MH - 0.03), (a + 0.01, b, MH), 'plastica_grigia', smussa=0.012, seg=2))
    zr = 0.43
    p.append(C.box_da('ripiano', (-a + t, -b + 0.03, zr - 0.016), (a - t, b - t, zr), 'grigio_armadio', smussa=0.004, seg=1))
    # sul ripiano: faldone coricato e scatola delle batterie; sul fondo: valigetta delle radio e scatolone
    p.append(C.box_da('faldone', (-0.5, -0.12, zr), (-0.18, 0.13, zr + 0.07), 'cartella_rossa', smussa=0.006, seg=1))
    p.append(C.box_da('faldone_etichetta', (-0.4, -0.123, zr + 0.015), (-0.28, -0.12, zr + 0.055), 'carta', smussa=0, seg=1))
    p.append(C.box_da('batterie', (0.12, -0.1, zr), (0.42, 0.1, zr + 0.11), 'ferro_scuro', smussa=0.008, seg=1))
    p.append(C.box_da('batterie_etichetta', (0.2, -0.103, zr + 0.035), (0.34, -0.1, zr + 0.075), 'plastica_gialla', smussa=0, seg=1))
    p.append(C.box_da('valigetta', (-0.52, -0.14, zf), (-0.06, 0.16, zf + 0.13), 'plastica_nera', smussa=0.02, seg=2))
    p.append(C.box_da('valigetta_maniglia', (-0.35, -0.155, zf + 0.05), (-0.23, -0.14, zf + 0.075), 'ferro_medio', smussa=0.005, seg=1))
    for x in (-0.46, -0.12):
        p.append(C.box_da(f'valigetta_chiusura{x}', (x - 0.02, -0.146, zf + 0.085), (x + 0.02, -0.14, zf + 0.11), 'ferro_medio', smussa=0, seg=1))
    p.append(C.box_da('scatolone', (0.06, -0.12, zf), (0.5, 0.17, zf + 0.24), 'cartone', smussa=0.008, seg=1))
    p.append(C.box_da('scatolone_nastro', (0.06, 0.01, zf + 0.236), (0.5, 0.04, zf + 0.242), 'cartella_gialla', smussa=0))
    ante = []
    for s in (-1, 1):
        x0, x1 = sorted((s * 0.006, s * (a - 0.015)))
        q = [C.box_da('anta', (x0, -b - 0.012, 0.1), (x1, -b, MH - 0.06), 'plastica_grigia', smussa=0.006, seg=1),
             C.box_da('maniglia', (s * 0.045 - 0.01, -b - 0.03, 0.52), (s * 0.045 + 0.01, -b - 0.012, 0.66), 'ferro_scuro', smussa=0.006, seg=1)]
        ante.append(C.unisci('F14_AntaSx' if s < 0 else 'F14_AntaDx', q, (s * (a - 0.015), -b - 0.006, 0)))
    return ante


def _altoparlante(p, x, y):
    """Altoparlante esterno: cassetta con il cono rotondo verso -Y."""
    w, d, h = 0.13, 0.12, 0.15
    z = MH
    p.append(C.box('alt_cassa', (w, d, h), (x, y, z + h / 2), 'ferro_scuro', smussa=0.012, seg=2))
    p.append(C.cil('alt_griglia', 0.05, 0.008, (x, y - d / 2 - 0.002, z + h / 2 + 0.005), 'plastica_nera', asse='Y', seg=16))
    p.append(C.cil('alt_cono', 0.02, 0.008, (x, y - d / 2 - 0.006, z + h / 2 + 0.005), 'ferro_medio', asse='Y', seg=12))
    p.append(C.box('alt_piede', (w - 0.02, d - 0.02, 0.012), (x, y, z + 0.006), 'gomma_nera', smussa=0))


def _stazione(p, x, y):
    """Stazione radio fissa: corpo con il davanti inclinato, display, manopole, tasti e spie; microfono a pugno appeso
    al gancio sul fianco destro, con il cordone."""
    w, d = 0.30, 0.22
    y0, y1 = y - d / 2, y + d / 2
    h0, h1 = 0.1, 0.15                        # alto davanti e dietro
    z = MH
    yi = y0 + 0.06                            # dove comincia il piano inclinato
    p.append(prisma('staz_corpo', [(y0, z), (y1, z), (y1, z + h1), (yi, z + h1), (y0, z + h0)], x - w / 2, x + w / 2, 'ferro_scuro', smussa=0.012))
    alfa = math.atan2(h1 - h0, yi - y0)
    def q(u, s, t=0.0):
        """punto sul davanti inclinato: u lungo X, s dal bordo basso in salita, t sulla normale"""
        return (x + u, y0 + s * math.cos(alfa) - t * math.sin(alfa), z + h0 + s * math.sin(alfa) + t * math.cos(alfa))
    rot = (alfa, 0, 0)
    lp = math.hypot(yi - y0, h1 - h0)
    p.append(C.box('staz_pannello', (w - 0.03, lp - 0.012, 0.004), q(0, lp / 2, 0.001), 'plastica_nera', smussa=0, rot=rot))
    p.append(C.box('staz_display', (0.13, lp - 0.03, 0.004), q(-0.05, lp / 2, 0.003), 'schermo_verde', smussa=0, rot=rot))
    p.append(scritta('staz_canale', 'CH 01', 0.022, q(-0.05, lp / 2, 0.0055), rot, 'inchiostro'))
    for u, nome in ((0.06, 'volume'), (0.11, 'canale')):
        k = C.cil('staz_' + nome, 0.016, 0.02, q(u, lp / 2, 0.01), 'ferro_medio', seg=12)
        k.rotation_euler = rot
        p.append(k)
    # sul davanti verticale: tasti e due spie (TX rossa, RX verde)
    for k in range(4):
        p.append(C.box(f'staz_tasto{k}', (0.03, 0.008, 0.016), (x - 0.1 + k * 0.04, y0 - 0.003, z + 0.05), 'plastica_grigia', smussa=0))
    p.append(C.cil('staz_tx', 0.006, 0.006, (x + 0.07, y0 - 0.002, z + 0.05), 'led_rosso', asse='Y', seg=8))
    p.append(C.cil('staz_rx', 0.006, 0.006, (x + 0.1, y0 - 0.002, z + 0.05), 'led_verde', asse='Y', seg=8))
    p.append(C.cil('staz_presa', 0.009, 0.008, (x + 0.1, y0 - 0.003, z + 0.022), 'ferro_medio', asse='Y', seg=8))
    p.append(C.box('staz_piedini', (w - 0.03, d - 0.03, 0.01), (x, y, z + 0.005), 'gomma_nera', smussa=0))
    # gancio sul fianco destro e microfono a pugno appeso
    xg = x + w / 2
    zg = z + 0.135
    p.append(C.box('gancio_piastra', (0.006, 0.04, 0.05), (xg + 0.003, y0 + 0.05, zg - 0.01), 'ferro_medio', smussa=0))
    p.append(C.box('gancio', (0.03, 0.012, 0.01), (xg + 0.018, y0 + 0.05, zg), 'ferro_medio', smussa=0))
    xm, ym = xg + 0.033, y0 + 0.05
    p.append(C.box('mic_clip', (0.024, 0.006, 0.03), (xm, ym + 0.022, zg - 0.008), 'ferro_medio', smussa=0))
    p.append(C.box('mic_corpo', (0.06, 0.036, 0.095), (xm, ym, zg - 0.058), 'plastica_nera', smussa=0.014, seg=2))
    p.append(C.box('mic_griglia', (0.04, 0.004, 0.045), (xm, ym - 0.019, zg - 0.045), 'ferro_medio', smussa=0))
    p.append(C.box('mic_ptt', (0.006, 0.02, 0.04), (xm - 0.032, ym, zg - 0.06), 'plastica_gialla', smussa=0))
    # cordone dal fondo del microfono alla presa davanti alla stazione
    zm = zg - 0.106
    p.append(_tubo('mic_cordone', [(xm, ym, zm), (xm - 0.005, ym - 0.03, z + 0.012), (x + 0.11, y0 - 0.05, z + 0.01), (x + 0.1, y0 - 0.01, z + 0.022)],
                   0.0055, 'plastica_nera', passi=3))


def _rastrelliera(p):
    """Rastrelliera di ricarica: base grigia con sei posti (labbro davanti con la spia, schienale con i contatti)."""
    n = 6
    W = n * PASSO + 0.02
    ya, yb = YR - RD / 2 - 0.022, YR + RD / 2 + 0.03
    p.append(C.box_da('ricarica_base', (XR - W / 2, ya, MH), (XR + W / 2, yb, ZB), 'plastica_grigia', smussa=0.008, seg=1))
    p.append(C.box_da('ricarica_schiena', (XR - W / 2, yb - 0.018, ZB), (XR + W / 2, yb, ZB + 0.07), 'plastica_grigia', smussa=0.006, seg=1))
    p.append(C.box_da('ricarica_cavo', (XR + W / 2 - 0.06, yb - 0.005, MH), (XR + W / 2 - 0.045, MD / 2, MH + 0.012), 'plastica_nera', smussa=0))
    for i in range(n):
        x = XR + (i - (n - 1) / 2) * PASSO
        p.append(C.box_da(f'labbro{i}', (x - PASSO / 2 + 0.006, ya, ZB), (x + PASSO / 2 - 0.006, ya + 0.012, ZB + 0.035), 'plastica_grigia', smussa=0))
        p.append(C.box_da(f'contatti{i}', (x - 0.02, yb - 0.022, ZB), (x + 0.02, yb - 0.018, ZB + 0.03), 'ottone', smussa=0))
    for i in range(n + 1):
        x = XR + (i - n / 2) * PASSO
        p.append(C.box_da(f'divisorio{i}', (x - 0.004, ya, ZB), (x + 0.004, yb - 0.018, ZB + 0.05), 'plastica_grigia', smussa=0))
    return ya


def costruisci(contorno=True):
    C.collezione('F14 Radio sala controllo')
    p = []
    ante = _mobile(p)
    _altoparlante(p, -0.515, 0.04)
    _stazione(p, -0.27, 0.06)
    ya = _rastrelliera(p)
    stazione = C.unisci('F14_StazioneRadio', p, (0, 0, 0))
    for o in ante:
        C.figlio(o, stazione)

    radio_ = []
    spie = []
    for i in range(6):
        x = XR + (i - 2.5) * PASSO
        r, zr = radio(f'F14_Radio_{i + 1}', (x, YR, ZB))
        C.figlio(r, stazione)
        radio_.append(r)
        s = C.cil('spia', 0.0055, 0.006, (0, 0, 0), SPIE[i], asse='Y', seg=8)
        sp = C.unisci(f'F14_Spia_{i + 1}', [s], (0, 0, 0))
        sp.location = (x, ya - 0.002, ZB + 0.02)
        C.figlio(sp, stazione)
        spie.append(sp)

    cont = []
    if contorno:
        # pianta → plastico: X = x - 52,4, Y = 0,525 - y; il muro N dietro il mobile, il muro E a 0,60 m
        cont += C.plastico(-0.95, -0.95, 1.2, MD / 2, muri=('N', 'E'), alto=1.9)

    def posa(aperto=False):
        def f():
            # la radio 4 tolta dal posto e posata sul piano, coricata come in L7
            r = radio_[3]
            r.parent = None
            r.rotation_euler = (0, 0, math.radians(8))
            r.location = (0.18, -0.15, MH + zr)
            ante[0].rotation_euler.z = math.radians(-105 if aperto else 0)
            ante[1].rotation_euler.z = math.radians(100 if aperto else 0)
        return f

    return {
        'nome': NOME, 'radici': [stazione], 'contorno': cont,
        'pezzi': {**{r.name: r for r in radio_}, **{s.name: s for s in spie}, 'anta_sx': ante[0], 'anta_dx': ante[1]},
        'viste': [dict(nome='', azimut=-30, quota=22, lente=50, posa=posa(), inquadra=[stazione] + radio_ + cont, margine=0.95, lato=(1200, 1000)),
                  dict(nome='ricarica', azimut=-16, quota=22, lente=50, posa=posa(), inquadra=radio_ + spie, margine=0.9, lato=(1200, 900)),
                  dict(nome='aperto', azimut=-24, quota=16, lente=50, posa=posa(True), inquadra=[stazione] + ante + radio_, margine=0.92, lato=(1200, 1000))],
    }
