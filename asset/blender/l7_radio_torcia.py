# L7 · Radio portatile e torcia degli agenti.
# Oggetti da raccogliere. SCALA: la radio 1,5:1 (corpo vero 6 × 3,5 × 12 cm, qui 9 × 5 × 18, antenna compresa 29 cm);
# la torcia a grandezza vera (26 cm).
# Due oggetti, adagiati sul piano XY con la lunghezza lungo X; origine al centro dell'ingombro. Nessuna parte mobile.
#   L7_Radio    ricetrasmittente coricata sulla schiena (davanti verso +Z, antenna verso +X): griglia dell'altoparlante,
#               display verde, tastiera, manopole, LED, tasto per parlare sul fianco, clip da cintura sotto
#   L7_Torcia   torcia di metallo scuro con la testa larga, il vetro giallo, l'impugnatura zigrinata, il pulsante
#               di gomma e il laccetto in coda; la testa verso +X
import math
from mathutils import Matrix, Vector
import bmesh
import comune as C

NOME = 'L7-radio-torcia'

C.colori({
    'l7_vetro_torcia': ('#FFE58A', 0.10, 0.6),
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


def centra(ob, M=None):
    """Applica la rotazione M ai dati della mesh, mette l'origine al centro dell'ingombro e l'oggetto nell'origine.
    Restituisce la quota a cui va messo per stare appoggiato a terra."""
    if M is not None:
        ob.data.transform(M)
    vs = [v.co for v in ob.data.vertices]
    lo = Vector([min(v[i] for v in vs) for i in range(3)])
    hi = Vector([max(v[i] for v in vs) for i in range(3)])
    c = (lo + hi) / 2
    ob.data.transform(Matrix.Translation(-c))
    ob.location = (0, 0, 0)
    return c.z - lo.z


# ---------------------------------------------------------------- radio
def _radio():
    """Costruita in piedi (davanti verso -Y), poi coricata."""
    p = []
    w, d, h = 0.087, 0.05, 0.18
    p.append(C.box('corpo', (w, d, h), (0, 0, h / 2), 'plastica_nera', smussa=0.012, seg=2))
    # fascia di gomma grigia attorno al davanti
    p.append(C.box('cornice', (w - 0.01, 0.006, h - 0.016), (0, -d / 2, h / 2 + 0.002), 'ferro_scuro', smussa=0.004))
    yf = -d / 2 - 0.003
    # griglia dell'altoparlante (in alto)
    for k in range(6):
        p.append(C.box(f'feritoia{k}', (0.05, 0.004, 0.0055), (0, yf - 0.0005, h - 0.032 - k * 0.0105), 'plastica_nera', smussa=0))
    # display acceso
    p.append(C.box('display', (0.05, 0.004, 0.026), (0, yf - 0.0005, 0.084), 'schermo_verde', smussa=0.002))
    p.append(C.box('display_cornice', (0.058, 0.003, 0.034), (0, yf + 0.0005, 0.084), 'plastica_nera', smussa=0.002))
    # tastiera 3 × 3
    for i in range(3):
        for j in range(3):
            p.append(C.box(f'tasto{i}{j}', (0.016, 0.006, 0.009), ((i - 1) * 0.021, yf - 0.001, 0.055 - j * 0.0145), 'plastica_grigia', smussa=0.0025))
    # tasto per parlare (giallo) sul fianco sinistro, e il fermo della batteria
    p.append(C.box('ptt', (0.008, 0.024, 0.04), (-w / 2 - 0.002, 0.0, 0.112), 'plastica_gialla', smussa=0.003))
    p.append(C.box('batteria', (w - 0.006, 0.01, 0.07), (0, d / 2 + 0.002, 0.04), 'ferro_scuro', smussa=0.004))
    # clip da cintura sul dorso
    p.append(C.box('clip', (0.04, 0.008, 0.085), (0, d / 2 + 0.008, 0.11), 'plastica_grigia', smussa=0.003))
    # sopra: antenna, manopola dei canali, manopola del volume e LED rosso
    p.append(C.cil('antenna_base', 0.011, 0.02, (-0.022, 0.004, h + 0.008), 'gomma_nera', seg=12, smussa=0.003))
    p.append(C.tornio('antenna', [(0.0085, 0.0), (0.0085, 0.085), (0.0075, 0.1), (0.0, 0.106)], (-0.022, 0.004, h + 0.016), 'gomma_nera', seg=10))
    p.append(C.cil('manopola_canali', 0.011, 0.02, (0.012, 0.004, h + 0.01), 'ferro_medio', seg=12, smussa=0.003))
    p.append(C.cil('manopola_volume', 0.009, 0.014, (0.032, 0.004, h + 0.006), 'ferro_medio', seg=12, smussa=0.003))
    p.append(C.sfera('led', 0.0045, (0.012, -0.016, h + 0.001), 'led_rosso', seg=8))
    radio = C.unisci('L7_Radio', p, (0, 0, 0))
    # coricata: il davanti va in alto (+Z) e l'antenna verso +X
    z = centra(radio, Matrix.Rotation(math.radians(-90), 4, 'Z') @ Matrix.Rotation(math.radians(-90), 4, 'X'))
    return radio, z


# ---------------------------------------------------------------- torcia
def _torcia():
    p = []
    rot = (0, math.radians(90), 0)          # il tornio lavora su Z: lo si corica lungo X, con la testa verso +X
    corpo = [(0.0, 0.0), (0.017, 0.0), (0.0195, 0.004), (0.0195, 0.03), (0.0175, 0.034), (0.0175, 0.17), (0.022, 0.182),
             (0.03, 0.2), (0.031, 0.235), (0.0, 0.235)]
    p.append(C.tornio('corpo', corpo, (-0.13, 0, 0), 'ferro_scuro', seg=16, rot=rot))
    # impugnatura zigrinata: anelli in rilievo
    for k in range(7):
        p.append(C.cil(f'zigrino{k}', 0.0188, 0.007, (-0.075 + k * 0.012, 0, 0), 'plastica_nera', asse='X', seg=16))
    # ghiera della testa, vetro e parabola
    p.append(C.cil('ghiera', 0.0335, 0.016, (0.109, 0, 0), 'alluminio', asse='X', seg=20, smussa=0.003))
    p.append(C.cil('vetro', 0.025, 0.004, (0.117, 0, 0), 'l7_vetro_torcia', asse='X', seg=20))
    p.append(C.cil('lampadina', 0.006, 0.006, (0.118, 0, 0), 'luce_gialla', asse='X', seg=10))
    # pulsante di gomma e coda con il laccetto
    p.append(C.cil('pulsante_base', 0.008, 0.008, (0.03, 0, 0.0175), 'ferro_scuro', seg=12, smussa=0.002))
    p.append(C.sfera('pulsante', 0.0072, (0.03, 0, 0.022), 'plastica_rossa', seg=10, scala=(1, 1, 0.7)))
    p.append(C.cil('tappo', 0.0205, 0.012, (-0.124, 0, 0), 'alluminio', asse='X', seg=16, smussa=0.003))
    p.append(toro('occhiello', 0.008, 0.0025, (-0.138, 0, 0), 'alluminio', rot=(math.radians(90), 0, 0), seg=12))
    p.append(C.tubo('laccetto', [(-0.144, 0, 0.0), (-0.165, -0.012, -0.02), (-0.2, 0.004, -0.0295), (-0.205, 0.03, -0.0295),
                                 (-0.175, 0.036, -0.028), (-0.15, 0.012, -0.012), (-0.144, 0.003, -0.002)], 0.0028, 'gomma_nera', seg=6))
    torcia = C.unisci('L7_Torcia', p, (0, 0, 0))
    z = centra(torcia)
    return torcia, z


def costruisci(contorno=True):
    C.collezione('L7 Radio e torcia')
    pezzi = [_radio(), _torcia()]
    radici = [o for o, _ in pezzi]

    def posa():
        for (o, z), r in zip(pezzi, (75, -62)):
            o.location.z = z
            o.rotation_euler.z = math.radians(r)
        C.in_fila(radici, spazio=0.08)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=12, quota=50, lente=60, posa=posa, inquadra=radici, margine=0.84, lato=(1100, 900))],
    }
