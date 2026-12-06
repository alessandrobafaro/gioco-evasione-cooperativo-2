# P5 · Uffici e posti degli agenti: le cose di tutti i giorni (scrivanie e PC sono F10, gli armadi F8/F11, le
# rastrelliere dell'armeria F4, gli armadietti dello spogliatoio F5, la radio della sala controllo F14).
#
# Oggetti per il gioco (un kit: le radici sono esportate nell'origine; le parti mobili sono figlie):
#   P5_TazzaBianca, P5_TazzaBlu  tazza da caffè Ø 8 cm alta 9,5 cm col caffè dentro. Origine al centro della faccia di
#                      sotto, il manico verso +X.
#   P5_Attaccapanni    attaccapanni a piantana alto 1,75 m (base tonda Ø 0,40, sei pomoli in cima) con due figli:
#     P5_Giacca        la giacca blu della divisa appesa al pomolo verso -Y (origine nel pomolo);
#     P5_Berretto      il berretto appeso al pomolo verso +X (origine nel pomolo).
#   P5_AttaccapanniCivile  la stessa piantana con il cappotto beige (figlio P5_Cappotto, origine nel pomolo) e la
#                      borsa a tracolla (figlio P5_Borsa).
#   P5_PiantaGrande    ficus in vaso di terracotta Ø 0,36: alto 1,40 m. A terra, origine al centro.
#   P5_PiantaMedia     sansevieria in vaso quadrato grigio 0,26 × 0,26: alta 0,80 m. A terra, origine al centro.
#   P5_Ventilatore     ventilatore a piantana alto 1,25 m: base tonda, griglia Ø 0,45 con le pale ferme, guarda verso -Y.
#                      A terra, origine al centro della base.
#   P5_VentilatoreTavolo  ventilatore da tavolo alto 0,36 m, griglia Ø 0,26, guarda verso -Y. Origine sotto la base.
#   P5_ProntoSoccorso  cassetta di pronto soccorso a muro 0,32 × 0,40 m, sporge 0,14 m: cassa bianca con un ripiano e
#                      dentro garze, cerotti, un flacone e le forbici. Origine sul muro al centro.
#     P5_SportelloPS   lo sportello con la croce verde, figlio: perno sulla cerniera (spigolo sinistro davanti,
#                      x = -0,16, y = -0,14); si apre ruotando su Z da 0 a -110° (verso -Y, a sinistra).
#   P5_Faldoni         due faldoni a leva chiusi uno sull'altro e uno aperto accanto con i fogli: 0,62 × 0,32 m, alto
#                      0,16 m. Origine al centro della faccia di sotto.
#   P5_CaricatoreRadio caricatore multiplo con tre radio portatili nere in piedi (antenna, manopola, led verdi):
#                      0,30 × 0,12 m, alto 0,26 m. Origine al centro della faccia di sotto, le radio verso -Y.
#   P5_Ritratto        ritratto ufficiale in cornice dorata 0,42 × 0,55 m (una figura in giacca e cravatta, senza
#                      volto di nessuno), sporge 3 cm. Origine sul muro al centro.
#   P5_Bandiera        bandiera italiana su asta con la punta dorata e il piede: il drappo ricade a pieghe lungo l'asta
#                      (verde vicino all'asta, poi bianco e rosso). Alta 2,05 m. A terra, origine al centro del piede.
#   P5_ScudiCaschi     rastrelliera a pavimento dell'armeria: tre scudi antisommossa appoggiati in basso e tre caschi
#                      sul ripiano in alto. 1,40 × 0,45 m, alta 1,60 m. A terra, origine al centro, il davanti verso -Y.
#   P5_Anfibi          un paio di anfibi neri, 0,26 × 0,32 m, alti 0,26 m. A terra, origine al centro, punte verso -Y.
import math
import bpy
import bmesh
from mathutils import Vector
import comune as C

NOME = 'P5-uffici-agenti'

C.colori({
    'p5_caffe': ('#4A2C1D', 0.30, 0),
    'p5_terracotta': ('#C46A3E', 0.85, 0),
    'p5_foglia': ('#3E8A4E', 0.70, 0),
    'p5_foglia_chiara': ('#78A85A', 0.70, 0),
    'p5_beige': ('#C9B18A', 0.90, 0),
    'p5_verde_croce': ('#1F9D55', 0.45, 0),
    'p5_oro': ('#D3A645', 0.35, 0),
    'p5_sfondo_ritratto': ('#5F7C93', 0.85, 0),
    'p5_completo': ('#2E3440', 0.80, 0),
    'p5_verde_bandiera': ('#1E8A4C', 0.85, 0),
    'p5_rosso_bandiera': ('#CF2B37', 0.85, 0),
    'p5_scudo': ('#7E95A8', 0.25, 0),
    'p5_faldone': ('#2F5A8C', 0.70, 0),
})


def asta(nome, p0, p1, r, mat, seg=8):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    ob = C._oggetto(nome, C._cil(r, d.length, seg), mat, (p0 + p1) / 2, (0, 0, 0), 0, 1)
    ob.rotation_mode = 'QUATERNION'
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    return ob


def guscio(nome, profilo, mat, loc=(0, 0, 0), seg=12, spessore=0.004):
    """Solido di rotazione aperto in alto (tazze, vasi): il profilo dal fondo all'orlo, con lo spessore."""
    bm = bmesh.new()
    anelli = []
    for r, z in profilo:
        anelli.append([bm.verts.new((r * math.cos(2 * math.pi * i / seg), r * math.sin(2 * math.pi * i / seg), z)) for i in range(seg)])
    bm.faces.new(list(reversed(anelli[0])))
    for A, B in zip(anelli, anelli[1:]):
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=spessore)
    return C._oggetto(nome, bm, mat, loc, (0, 0, 0), 0, 1)


# ---------------------------------------------------------------- tazze
def _tazza(nome, mat):
    p = [guscio(nome + 'corpo', [(0.030, 0.0), (0.038, 0.012), (0.040, 0.095)], mat, seg=14, spessore=0.004)]
    p.append(C.cil(nome + 'caffe', 0.034, 0.004, (0, 0, 0.072), 'p5_caffe', seg=14))
    p.append(C._oggetto(nome + 'manico', C._toro(0.024, 0.0055, 10, 5), mat, (0.046, 0, 0.052), (math.pi / 2, 0, 0), 0, 1))
    return C.unisci(nome, p)


# ---------------------------------------------------------------- attaccapanni
def _piantana(nome):
    p = []
    p.append(C.cil(nome + 'base', 0.20, 0.03, (0, 0, 0.015), 'ferro_scuro', smussa=0.01, seg=20))
    p.append(C.cil(nome + 'colletto', 0.04, 0.06, (0, 0, 0.06), 'ferro_scuro', seg=10))
    p.append(C.cil(nome + 'palo', 0.018, 1.60, (0, 0, 0.85), 'legno_scuro', seg=10))   # comincia dentro il colletto
    p.append(C.sfera(nome + 'cima', 0.03, (0, 0, 1.68), 'legno_scuro', seg=10))
    for k in range(6):
        a = math.radians(-90 + 60 * k)
        d = Vector((math.cos(a), math.sin(a), 0))
        p.append(asta(nome + f'braccio{k}', Vector((0, 0, 1.58)) + d * 0.015, Vector((0, 0, 1.66)) + d * 0.13, 0.009, 'legno_scuro', seg=6))
        p.append(C.sfera(nome + f'pomolo{k}', 0.016, Vector((0, 0, 1.66)) + d * 0.135, 'legno_scuro', seg=8))
    return C.unisci(nome, p)


def _giacca(nome, mat, lungo, pomolo, giro):
    """Una giacca appesa per il collo: busto morbido, due maniche lungo i fianchi, il collo. Origine nel pomolo."""
    p = []
    h = lungo
    p.append(C.box(nome + 'busto', (0.40, 0.11, h), (0, 0.0, -0.06 - h / 2), mat, smussa=0.045, seg=3))
    p.append(C.box(nome + 'spalle', (0.44, 0.12, 0.10), (0, 0.0, -0.10), mat, smussa=0.05, seg=3))
    for s in (-1, 1):
        p.append(C.box(nome + f'manica{s}', (0.09, 0.10, h * 0.85), (0.215 * s, 0.01, -0.12 - h * 0.425), mat, smussa=0.035, seg=2,
                       rot=(0, math.radians(-4 * s), 0)))
    p.append(C.box(nome + 'collo', (0.14, 0.05, 0.06), (0, 0.035, -0.035), mat, smussa=0.02, seg=2))
    o = C.unisci(nome, p, (0, 0, 0))
    o.location = pomolo
    o.rotation_euler.z = giro
    return o


def _attaccapanni(civile):
    nome = 'P5_AttaccapanniCivile' if civile else 'P5_Attaccapanni'
    st = _piantana(nome)
    # i pomoli: k = 0 verso -Y, k = 1 verso -Y +X, ...; posizione del pomolo k
    def pom(k):
        a = math.radians(-90 + 60 * k)
        return Vector((math.cos(a), math.sin(a), 0)) * 0.155 + Vector((0, 0, 1.655))
    if civile:
        g = _giacca('P5_Cappotto', 'p5_beige', 0.82, pom(0) + Vector((0, -0.07, 0)), 0)
        C.figlio(g, st)
        # borsa a tracolla appesa al pomolo verso +X: la cinghia e la borsa
        pb = pom(2)
        b = []
        b.append(asta('cinghia1', pb, pb + Vector((0.05, 0.03, -0.55)), 0.006, 'similpelle', seg=5))
        b.append(asta('cinghia2', pb, pb + Vector((0.05, -0.03, -0.55)), 0.006, 'similpelle', seg=5))
        b.append(C.box('borsa', (0.30, 0.09, 0.24), tuple(pb + Vector((0.05, 0, -0.66))), 'similpelle', smussa=0.025, seg=2))
        b.append(C.box('patta', (0.30, 0.012, 0.11), tuple(pb + Vector((0.05, -0.05, -0.60))), 'similpelle', smussa=0.004, seg=1))
        borsa = C.unisci('P5_Borsa', b, tuple(pb))
        borsa.rotation_euler.z = math.radians(30)
        C.figlio(borsa, st)
    else:
        g = _giacca('P5_Giacca', 'blu_agenti', 0.62, pom(0) + Vector((0, -0.07, 0)), 0)
        C.figlio(g, st)
        pb = pom(2)
        # berretto rigido calzato sul pomolo verso +X (il pomolo sta dentro la cupola), inclinato in fuori
        b = []
        b.append(C.cil('cupola', 0.092, 0.075, (0, 0, 0.0), 'blu_agenti', seg=14, r2=0.105))
        b.append(C.cil('fascia', 0.096, 0.03, (0, 0, -0.045), 'ferro_scuro', seg=14))
        b.append(C.box('visiera', (0.13, 0.07, 0.010), (0, -0.115, -0.055), 'plastica_nera', smussa=0.004, seg=1,
                       rot=(math.radians(12), 0, 0)))
        b.append(C.cil('fregio', 0.018, 0.006, (0, -0.096, -0.005), 'p5_oro', asse='Y', seg=10))
        berretto = C.unisci('P5_Berretto', b, (0, 0, 0))
        berretto.location = pb + Vector((0, 0, 0.012))
        berretto.rotation_euler = (math.radians(-18), 0, math.radians(30 + 90))
        C.figlio(berretto, st)
    return st


# ---------------------------------------------------------------- piante
def _pianta_grande():
    p = [guscio('vaso', [(0.13, 0.0), (0.16, 0.06), (0.18, 0.34)], 'p5_terracotta', seg=14, spessore=0.012)]
    p.append(C._oggetto('orlo', C._toro(0.182, 0.014, 14, 5), 'p5_terracotta', (0, 0, 0.335), (0, 0, 0), 0, 1))
    p.append(C.cil('terra', 0.17, 0.02, (0, 0, 0.30), 'cemento_scuro', seg=14))
    p.append(asta('tronco1', (0, 0, 0.30), (0.03, 0.02, 0.95), 0.022, 'legno_scuro', seg=7))
    p.append(asta('tronco2', (0.01, 0.0, 0.55), (-0.12, -0.05, 1.05), 0.015, 'legno_scuro', seg=6))
    chiome = (((0.04, 0.02, 1.15), 0.24, 'p5_foglia'), ((-0.14, -0.06, 1.05), 0.19, 'p5_foglia_chiara'), ((0.15, -0.05, 0.98), 0.17, 'p5_foglia'),
              ((0.02, 0.12, 1.00), 0.17, 'p5_foglia_chiara'), ((-0.04, -0.03, 1.30), 0.15, 'p5_foglia'), ((0.08, 0.06, 0.78), 0.13, 'p5_foglia'))
    for i, (c, r, m) in enumerate(chiome):
        p.append(C.sfera(f'chioma{i}', r, c, m, seg=9, scala=(1, 1, 0.85)))
    return C.unisci('P5_PiantaGrande', p)


def _pianta_media():
    p = [C.box('vaso', (0.26, 0.26, 0.26), (0, 0, 0.13), 'grigio_armadio', smussa=0.02, seg=2)]
    p.append(C.box('terra', (0.22, 0.22, 0.02), (0, 0, 0.255), 'cemento_scuro', smussa=0))
    for k in range(8):
        a = 2 * math.pi * k / 8 + 0.3
        r = 0.05 + 0.02 * (k % 3)
        h = 0.38 + 0.08 * ((k * 5) % 4)
        bm = bmesh.new()
        w = 0.05
        v = [bm.verts.new((-w / 2, 0, 0)), bm.verts.new((w / 2, 0, 0)), bm.verts.new((w / 2 * 0.8, 0, h * 0.7)), bm.verts.new((0, 0, h)),
             bm.verts.new((-w / 2 * 0.8, 0, h * 0.7))]
        bm.faces.new(v)
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.008)
        f = C._oggetto(f'foglia{k}', bm, 'p5_foglia' if k % 2 else 'p5_foglia_chiara', (r * math.cos(a), r * math.sin(a), 0.25),
                       (math.radians(8) * math.cos(a), -math.radians(8) * math.sin(a), a + math.pi / 2), 0, 1)
        p.append(f)
    return C.unisci('P5_PiantaMedia', p)


# ---------------------------------------------------------------- ventilatori
def _griglia(nome, R, y, zc, prof=0.08, n=20):
    """n: lati degli anelli (il ventilatore da tavolo è piccolo e ne vuole meno)."""
    p = []
    p.append(C._oggetto(nome + 'anello_d', C._toro(R, 0.006, n, 4), 'plastica_bianca', (0, y - prof / 2, zc), (math.pi / 2, 0, 0), 0, 1))
    p.append(C._oggetto(nome + 'anello_r', C._toro(R, 0.006, n, 3), 'plastica_bianca', (0, y + prof / 2, zc), (math.pi / 2, 0, 0), 0, 1))
    p.append(C._oggetto(nome + 'anello_m', C._toro(R * 0.55, 0.004, n * 3 // 4, 3), 'plastica_bianca', (0, y - prof / 2 - 0.004, zc), (math.pi / 2, 0, 0), 0, 1))
    for k in range(4):
        a = math.pi * k / 4
        d = Vector((math.cos(a), 0, math.sin(a))) * R
        p.append(asta(nome + f'raggio{k}', Vector((0, y - prof / 2 - 0.006, zc)) - d, Vector((0, y - prof / 2 - 0.006, zc)) + d, 0.004, 'plastica_bianca', seg=4))
    p.append(C.cil(nome + 'stemma', 0.035, 0.012, (0, y - prof / 2 - 0.008, zc), 'azzurro', asse='Y', seg=n * 3 // 5))
    for k in range(3):
        a = math.radians(30 + 120 * k)
        pala = C.sfera(nome + f'pala{k}', 1.0, (math.cos(a) * R * 0.48, y, zc + math.sin(a) * R * 0.48), 'azzurro', seg=n // 2,
                       scala=(R * 0.42, 0.006, R * 0.22))
        pala.rotation_euler = (0, -a, 0)
        p.append(pala)
    p.append(C.cil(nome + 'mozzo', 0.03, 0.04, (0, y, zc), 'plastica_bianca', asse='Y', seg=10))
    return p


def _ventilatore():
    p = [C.cil('base', 0.20, 0.035, (0, 0, 0.0175), 'plastica_bianca', smussa=0.012, seg=20)]
    p.append(C.cil('palo', 0.016, 0.92, (0, 0, 0.49), 'inox', seg=8))
    p.append(C.cil('motore', 0.07, 0.16, (0, 0.11, 1.0), 'plastica_bianca', asse='Y', seg=12))
    p.append(C.box('snodo', (0.05, 0.05, 0.08), (0, 0.08, 0.95), 'plastica_bianca', smussa=0.01, seg=1))
    p += _griglia('g', 0.225, 0.0, 1.0)
    return C.unisci('P5_Ventilatore', p)


def _ventilatore_tavolo():
    p = [C.box('base', (0.20, 0.16, 0.03), (0, 0.02, 0.015), 'plastica_bianca', smussa=0.01, seg=1)]
    p.append(C.cil('collo', 0.014, 0.12, (0, 0.04, 0.09), 'plastica_bianca', seg=8))
    p.append(C.cil('motore', 0.05, 0.10, (0, 0.07, 0.21), 'plastica_bianca', asse='Y', seg=10))
    p += _griglia('g', 0.13, 0.0, 0.21, prof=0.06, n=12)
    p.append(C.box('pulsanti', (0.10, 0.03, 0.012), (0, -0.04, 0.035), 'azzurro', smussa=0.003, seg=1))
    return C.unisci('P5_VentilatoreTavolo', p)


# ---------------------------------------------------------------- pronto soccorso
def _pronto_soccorso():
    W, H, D, T = 0.32, 0.40, 0.14, 0.012
    p = []
    p.append(C.box('fondo', (W, T, H), (0, -T / 2, 0), 'bianco_smalto', smussa=0.003, seg=1))
    for s in (-1, 1):
        p.append(C.box(f'fianco{s}', (T, D - T, H), (s * (W / 2 - T / 2), -T - (D - T) / 2 + 0.001, 0), 'bianco_smalto', smussa=0.003, seg=1))
        p.append(C.box(f'piano{s}', (W - 2 * T, D - T, T), (0, -T - (D - T) / 2 + 0.001, s * (H / 2 - T / 2)), 'bianco_smalto', smussa=0.003, seg=1))
    p.append(C.box('ripiano', (W - 2 * T, D - T - 0.02, 0.008), (0, -T - (D - T - 0.02) / 2, 0.0), 'bianco_smalto', smussa=0.002, seg=1))
    # dentro: garze, cerotti, flacone, forbici
    p.append(C.box('garze', (0.10, 0.07, 0.08), (-0.07, -0.06, 0.044), 'carta', smussa=0.004, seg=1))
    p.append(C.box('cerotti', (0.08, 0.05, 0.05), (0.06, -0.05, 0.029), 'arancio', smussa=0.004, seg=1))
    p.append(C.cil('flacone', 0.025, 0.11, (-0.06, -0.06, -0.133), 'plastica_bianca', seg=10))
    p.append(C.cil('tappo', 0.012, 0.02, (-0.06, -0.06, -0.068), 'rosso_sicurezza', seg=8))
    p.append(C.box('benda', (0.09, 0.06, 0.06), (0.06, -0.06, -0.158), 'p5_beige', smussa=0.02, seg=2))
    cassa = C.unisci('P5_ProntoSoccorso', p)
    # sportello: perno sullo spigolo sinistro davanti
    s = []
    s.append(C.box('anta', (W, 0.012, H), (W / 2, -0.006, 0), 'bianco_smalto', smussa=0.004, seg=1))
    s.append(C.box('croce_v', (0.035, 0.004, 0.12), (W / 2, -0.014, 0.03), 'p5_verde_croce', smussa=0))
    s.append(C.box('croce_h', (0.12, 0.004, 0.035), (W / 2, -0.014, 0.03), 'p5_verde_croce', smussa=0))
    s.append(C.box('maniglia', (0.012, 0.018, 0.06), (W - 0.03, -0.018, -0.02), 'ferro_medio', smussa=0.003, seg=1))
    for k in range(3):
        s.append(C.box(f'scritta{k}', (0.16 - 0.03 * k, 0.003, 0.009), (W / 2, -0.0135, -0.08 - 0.02 * k), 'p5_verde_croce', smussa=0))
    sp = C.unisci('P5_SportelloPS', s, (0, 0, 0))
    sp.location = (-W / 2, -D, 0)
    C.figlio(sp, cassa)
    return cassa


# ---------------------------------------------------------------- faldoni
def _faldone(nome, dorso_mat, loc, giro, sdraiato=True):
    """Faldone a leva 0,29 × 0,32 × 0,08: copertine, dorso con l'etichetta e l'anello, i fogli dentro."""
    p = []
    L, Pp, S = 0.29, 0.32, 0.08
    p.append(C.box(nome + 'sotto', (L, Pp, 0.004), (0, 0, 0.002), dorso_mat, smussa=0.001, seg=1))
    p.append(C.box(nome + 'sopra', (L, Pp, 0.004), (0, 0, S - 0.002), dorso_mat, smussa=0.001, seg=1))
    p.append(C.box(nome + 'dorso', (0.006, Pp, S), (-L / 2 + 0.003, 0, S / 2), dorso_mat, smussa=0.002, seg=1))
    p.append(C.box(nome + 'fogli', (L - 0.02, Pp - 0.016, S - 0.012), (0.004, 0, S / 2), 'carta', smussa=0.002, seg=1))
    p.append(C.box(nome + 'etichetta', (0.004, 0.10, 0.045), (-L / 2 - 0.0015, 0.06, S / 2), 'carta', smussa=0))
    p.append(C._oggetto(nome + 'anello', C._toro(0.012, 0.003, 8, 4), 'ferro_medio', (-L / 2 - 0.002, -0.08, S / 2), (0, math.pi / 2, 0), 0, 1))
    o = C.unisci(nome, p)
    o.location = loc
    o.rotation_euler.z = math.radians(giro)
    return o


def _faldoni():
    a = _faldone('fA', 'p5_faldone', (-0.17, 0, 0), 2)
    b = _faldone('fB', 'cartella_rossa', (-0.165, 0.005, 0.0805), -4)
    p = [a, b]
    # quello aperto: due copertine stese e il meccanismo con i fogli
    p.append(C.box('aperto_sx', (0.29, 0.32, 0.004), (0.17, 0, 0.002), 'p5_faldone', smussa=0.001, seg=1))
    p.append(C.box('aperto_fogli', (0.26, 0.30, 0.03), (0.17, 0, 0.019), 'carta', smussa=0.002, seg=1))
    p.append(C.box('aperto_mecc', (0.02, 0.16, 0.012), (0.06, 0, 0.040), 'ferro_medio', smussa=0.002, seg=1))
    for s in (-1, 1):
        p.append(C._oggetto(f'aperto_anello{s}', C._toro(0.025, 0.003, 10, 4), 'ferro_medio', (0.06, 0.04 * s, 0.040), (0, math.pi / 2, 0), 0, 1))
    for k in range(6):
        p.append(C.box(f'aperto_riga{k}', (0.18, 0.004, 0.003), (0.19, -0.11 + 0.04 * k, 0.0355), 'plastica_grigia', smussa=0))
    bpy.context.view_layer.update()
    return C.unisci('P5_Faldoni', p)


# ---------------------------------------------------------------- caricatore radio
def _caricatore():
    p = [C.box('base', (0.30, 0.12, 0.06), (0, 0, 0.03), 'plastica_nera', smussa=0.01, seg=2)]
    for i in range(3):
        x = -0.095 + 0.095 * i
        p.append(C.box(f'radio{i}', (0.058, 0.036, 0.13), (x, 0.0, 0.05 + 0.065), 'ferro_scuro', smussa=0.01, seg=2))
        p.append(C.box(f'griglia{i}', (0.04, 0.004, 0.05), (x, -0.0195, 0.13), 'plastica_nera', smussa=0))
        p.append(C.cil(f'antenna{i}', 0.006, 0.09, (x + 0.016, 0.0, 0.225), 'plastica_nera', seg=6))
        p.append(C.cil(f'manopola{i}', 0.009, 0.015, (x - 0.014, 0.0, 0.187), 'plastica_nera', seg=8))
        p.append(C.box(f'led{i}', (0.012, 0.004, 0.008), (x, -0.0615, 0.045), 'led_verde', smussa=0))
    return C.unisci('P5_CaricatoreRadio', p)


# ---------------------------------------------------------------- ritratto
def _ritratto():
    W, H = 0.42, 0.55
    p = []
    p.append(C.box('cornice', (W, 0.03, H), (0, -0.015, 0), 'p5_oro', smussa=0.008, seg=2))
    p.append(C.box('tela', (W - 0.07, 0.004, H - 0.07), (0, -0.032, 0), 'p5_sfondo_ritratto', smussa=0))
    y = -0.034
    # busto in giacca scura, camicia, cravatta, testa, capelli (sagome piatte, 3 mm l'una sull'altra)
    p.append(C.box('giacca', (0.26, 0.003, 0.16), (0, y - 0.0015, -0.16), 'p5_completo', smussa=0.02, seg=2))
    p.append(C.box('camicia', (0.07, 0.003, 0.11), (0, y - 0.0045, -0.135), 'bianco_smalto', smussa=0, rot=(0, 0, 0)))
    p.append(C.box('cravatta', (0.022, 0.003, 0.10), (0, y - 0.0075, -0.14), 'rosso_sicurezza', smussa=0))
    p.append(C.box('collo', (0.05, 0.003, 0.035), (0, y - 0.0015, -0.0625), 'pelle_1', smussa=0))   # fino alla giacca, non sopra
    p.append(C.sfera('viso', 0.06, (0, y - 0.004, 0.0), 'pelle_1', seg=12, scala=(0.85, 0.06, 1.1)))
    p.append(C.sfera('capelli', 0.064, (0, y - 0.0015, 0.018), 'capelli_grigi', seg=12, scala=(0.92, 0.04, 1.0)))
    return C.unisci('P5_Ritratto', p)


# ---------------------------------------------------------------- bandiera
def _bandiera():
    p = []
    p.append(C.cil('piede', 0.17, 0.04, (0, 0, 0.02), 'ottone', smussa=0.01, seg=16))
    p.append(C.cil('colletto', 0.035, 0.08, (0, 0, 0.08), 'ottone', seg=10))
    p.append(C.cil('asta', 0.013, 1.90, (0, 0, 1.03), 'legno_scuro', seg=8))
    p.append(C.sfera('pomo', 0.022, (0, 0, 1.98), 'ottone', seg=8))
    p.append(C.cil('punta', 0.018, 0.07, (0, 0, 2.03), 'ottone', seg=8, r2=0.0))
    # drappo a pieghe: nove falde verticali a zig-zag che si allontanano dall'asta verso +X e un poco verso -Y,
    # tre per colore; alte 1,0 m, il fondo un po' più stretto
    mats = ['p5_verde_bandiera'] * 3 + ['bianco_smalto'] * 3 + ['p5_rosso_bandiera'] * 3
    bm = bmesh.new()
    z0, z1 = 0.92, 1.92
    pts = [(0.015, 0.0)]
    for k in range(9):
        x = 0.015 + 0.055 * (k + 1)
        pts.append((x, (-0.04 if k % 2 == 0 else 0.0) - 0.004 * k))
    su = [bm.verts.new((x, y, z1)) for x, y in pts]
    giu = [bm.verts.new((x * 0.92, y * 0.8 - 0.01, z0 + 0.02 * i)) for i, (x, y) in enumerate(pts)]
    for k in range(9):
        f = bm.faces.new((giu[k], giu[k + 1], su[k + 1], su[k]))
        f.material_index = k // 3
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.006)
    dr = C._oggetto('drappo', bm, 'p5_verde_bandiera', (0, 0, 0), (0, 0, 0), 0, 1)
    dr.data.materials.append(C.materiale('bianco_smalto'))
    dr.data.materials.append(C.materiale('p5_rosso_bandiera'))
    p.append(dr)
    p.append(C.cil('cordone', 0.006, 0.30, (0.0, -0.02, 1.80), 'p5_oro', seg=6))
    return C.unisci('P5_Bandiera', p)


# ---------------------------------------------------------------- scudi e caschi
def _scudi_caschi():
    W, D, H = 1.40, 0.45, 1.60
    p = []
    for s in (-1, 1):
        x = s * (W / 2 - 0.02)
        p.append(C.box(f'ritto_d{s}', (0.04, 0.04, H), (x, -D / 2 + 0.02, H / 2), 'ferro_scuro', smussa=0.005, seg=1))
        p.append(C.box(f'ritto_r{s}', (0.04, 0.04, H), (x, D / 2 - 0.02, H / 2), 'ferro_scuro', smussa=0.005, seg=1))
        p.append(C.box(f'traverso{s}', (0.04, D, 0.04), (x, 0, 0.06), 'ferro_scuro', smussa=0.005, seg=1))
    p.append(C.box('ripiano', (W - 0.04, D - 0.04, 0.025), (0, 0, 1.30), 'grigio_armadio', smussa=0.004, seg=1))
    p.append(C.box('battuta', (W - 0.04, 0.04, 0.05), (0, -D / 2 + 0.06, 0.095), 'ferro_scuro', smussa=0.005, seg=1))   # dalla pedana in su
    p.append(C.box('appoggio', (W - 0.04, 0.03, 0.03), (0, D / 2 - 0.03, 1.02), 'ferro_scuro', smussa=0.005, seg=1))
    # la pedana 5 mm sopra i traversi (sullo stesso piano le due facce di sopra si contenderebbero i pixel)
    p.append(C.box('pedana', (W - 0.04, D - 0.04, 0.02), (0, 0, 0.075), 'grigio_armadio', smussa=0.004, seg=1))
    for i in range(3):
        x = -0.44 + 0.44 * i
        sc = []
        sc.append(C.box(f'scudo{i}', (0.42, 0.012, 0.95), (0, 0, 0.475), 'p5_scudo', smussa=0.012, seg=2))
        sc.append(C.box(f'fascia{i}', (0.36, 0.004, 0.06), (0, -0.008, 0.80), 'bianco_smalto', smussa=0))
        sc.append(C.box(f'impugnatura{i}', (0.12, 0.04, 0.03), (0, 0.025, 0.50), 'plastica_nera', smussa=0.006, seg=1))
        o = C.unisci(f'scudo{i}', sc)
        o.location = (x, 0.05, 0.085)
        o.rotation_euler.x = math.radians(-9)
        p.append(o)
        # casco sul ripiano: calotta, visiera alzata, paranuca
        cs = []
        cal = C.tornio(f'calotta{i}', [(0.135, 0.0), (0.133, 0.05), (0.11, 0.105), (0.06, 0.142), (0.0, 0.152)], (0, 0, 0), 'blu_agenti', seg=14)
        cal.scale = (1, 1.15, 1)
        cs.append(cal)
        cs.append(C.box(f'paranuca{i}', (0.22, 0.03, 0.07), (0, 0.15, 0.04), 'plastica_nera', smussa=0.012, seg=2))
        cs.append(C.box(f'visiera{i}', (0.26, 0.012, 0.12), (0, -0.14, 0.06), 'p5_scudo', smussa=0.01, seg=2, rot=(math.radians(-40), 0, 0)))
        c = C.unisci(f'casco{i}', cs)
        c.location = (x, 0.0, 1.3125)
        c.rotation_euler.z = math.radians((-8, 5, -3)[i])
        p.append(c)
    bpy.context.view_layer.update()
    return C.unisci('P5_ScudiCaschi', p)


# ---------------------------------------------------------------- anfibi
def _anfibio(nome, x, giro):
    p = []
    p.append(C.box(nome + 'suola', (0.11, 0.30, 0.03), (0, -0.02, 0.015), 'gomma_nera', smussa=0.012, seg=2))
    p.append(C.box(nome + 'piede', (0.10, 0.26, 0.09), (0, -0.03, 0.07), 'plastica_nera', smussa=0.035, seg=3))
    p.append(C.box(nome + 'gambale', (0.10, 0.12, 0.17), (0, 0.06, 0.17), 'plastica_nera', smussa=0.03, seg=2))
    p.append(C.box(nome + 'lingua', (0.04, 0.012, 0.15), (0, -0.002, 0.16), 'ferro_scuro', smussa=0.004, seg=1, rot=(math.radians(-12), 0, 0)))
    o = C.unisci(nome, p)
    o.location = (x, 0, 0)
    o.rotation_euler.z = math.radians(giro)
    return o


def _anfibi():
    a = _anfibio('aS', -0.07, 4)
    b = _anfibio('aD', 0.075, -7)
    bpy.context.view_layer.update()
    return C.unisci('P5_Anfibi', [a, b])


def costruisci(contorno=True):
    C.collezione('P5 Uffici agenti')
    radici = [_tazza('P5_TazzaBianca', 'ceramica'), _tazza('P5_TazzaBlu', 'plastica_blu'), _attaccapanni(False), _attaccapanni(True),
              _pianta_grande(), _pianta_media(), _ventilatore(), _ventilatore_tavolo(), _pronto_soccorso(), _faldoni(), _caricatore(),
              _ritratto(), _bandiera(), _scudi_caschi(), _anfibi()]
    (tb, tblu, att, attc, pg, pm, vent, ventt, ps, fald, car, rit, band, scudi, anf) = radici
    cont = []
    if contorno:
        cont = C.plastico(-3.4, -1.4, 3.4, 0.0, muri=('N',), alto=2.2)
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('scrivania', (0.4, -1.3, 0.70), (2.4, -0.7, 0.75), 'legno_chiaro', smussa=0.01))
        C.collezione('P5 Uffici agenti')

    def posa():
        scudi.location = (-2.6, -0.3, 0)
        band.location = (-1.6, -0.25, 0)
        rit.location = (-1.1, 0, 1.4)
        att.location = (-0.6, -0.45, 0)
        attc.location = (-0.05, -0.6, 0)
        ps.location = (0.55, 0, 1.4)
        sp = [c for c in ps.children if c.name.startswith('P5_SportelloPS')][0]
        sp.rotation_euler.z = math.radians(-100)
        pg.location = (2.9, -0.35, 0)
        pm.location = (2.6, -1.1, 0)
        vent.location = (3.15, -1.0, 0)
        tb.location = (0.6, -1.0, 0.75)
        tblu.location = (0.8, -0.9, 0.75)
        fald.location = (1.25, -1.0, 0.75)
        car.location = (1.8, -0.85, 0.75)
        ventt.location = (2.2, -0.95, 0.75)
        anf.location = (-0.5, -1.15, 0)
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=18, quota=16, lente=40, posa=posa, inquadra=radici, margine=0.95, lato=(1700, 900))],
    }
