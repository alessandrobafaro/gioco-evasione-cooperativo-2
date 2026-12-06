# R2 · La lavagna dei turni del box agenti e la radiolina della sala comune (src/gioco/lavagna.gd, distrazioni.gd).
#
# Oggetti per il gioco (radici separate, esportate nell'origine):
#   R2_LavagnaTurni     lavagna bianca a muro 1,20 × 0,80 m con la cornice d'alluminio, la testata blu «TURNI E RONDE»,
#                       la griglia dei turni tirata a pennarello (righe blu, colonne, qualche segno rosso), le righe
#                       scritte a mano (tratti, non lettere: quello che c'è scritto lo dice il gioco), quattro calamite
#                       e la vaschetta con due pennarelli e il cancellino. Origine sul muro (y = 0) al centro della
#                       lavagna, sporge verso -Y.
#   R2_Mensola          mensola di legno a muro 0,40 × 0,20 m (spessa 22 mm) su due staffe di ferro: origine sul muro, alla
#                       quota del piano della mensola (z = 0: il piano è sotto lo zero), sporge verso -Y.
#   R2_Radio            radiolina portatile 0,27 × 0,09 × 0,15 m: guscio rosso mattone, frontale color crema con
#                       l'altoparlante a cerchi e la finestrella della sintonia, due manopole, la maniglia sopra e
#                       l'antenna inclinata. Origine a terra (sotto il guscio) al centro, il davanti verso -Y.
#     R2_RadioSpia      figlia: la spia verde della radio accesa (il gioco la mostra solo a radio accesa), origine al centro.
# Niente parti mobili.
import math
import bpy
import comune as C

NOME = 'R2-lavagna-radio'

C.colori({
    'r2_bianco_lavagna': ('#F4F5F0', 0.25, 0),
    'r2_pennarello_blu': ('#2F4F9A', 0.60, 0),
    'r2_pennarello_rosso': ('#C23B32', 0.60, 0),
    'r2_pennarello_nero': ('#2A2D33', 0.60, 0),
    'r2_radio': ('#B5523E', 0.45, 0),
    'r2_crema': ('#EDE3C8', 0.55, 0),
})

D = 0.003          # quanto sta fuori una cosa da quella che ha sotto (niente facce complanari di colori diversi)
W, H = 1.20, 0.80


def scritta(nome, s, alto, x, z, y, mat, spessore=D, grassetto=0.001, allinea='CENTER'):
    """Scritta piatta parallela al muro, con le lettere da y a y - spessore (come in Q3)."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.align_x = allinea
    cu.align_y = 'CENTER'
    cu.resolution_u = 2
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
    ob.location = (x, y - spessore / 2, z)
    ob.rotation_euler = (math.pi / 2, 0, 0)
    return ob


def _tratto(nome, x0, x1, z, y, mat, spessore=0.006):
    """Una riga tirata a pennarello, orizzontale, sulla faccia y (sporge di D)."""
    return C.box_da(nome, (x0, y - D, z - spessore / 2), (x1, y + 0.0005, z + spessore / 2), mat, smussa=0)


def _lavagna():
    p = []
    yl = -0.016                                   # faccia della lavagna
    p.append(C.box_da('fondo', (-W / 2, yl, -H / 2), (W / 2, 0.0, H / 2), 'r2_bianco_lavagna', smussa=0))
    c = 0.025
    for n, a, b in (('sx', (-W / 2 - c, -H / 2 - c), (-W / 2, H / 2 + c)), ('dx', (W / 2, -H / 2 - c), (W / 2 + c, H / 2 + c)),
                    ('su', (-W / 2, H / 2), (W / 2, H / 2 + c)), ('giu', (-W / 2, -H / 2 - c), (W / 2, -H / 2))):
        p.append(C.box_da('cornice_' + n, (a[0], -0.024, a[1]), (b[0], 0.0, b[1]), 'alluminio', smussa=0.006))
    # testata blu con la scritta bianca
    zt = H / 2 - 0.06
    p.append(C.box_da('testata', (-W / 2 + 0.02, yl - D, zt - 0.04), (W / 2 - 0.02, yl + 0.0005, zt + 0.04), 'blu_agenti', smussa=0))
    p.append(scritta('titolo', 'TURNI E RONDE', 0.05, 0, zt, yl - D, 'r2_bianco_lavagna', grassetto=0.0012))
    # la griglia: righe orizzontali e tre colonne, a pennarello blu
    z0, z1 = -H / 2 + 0.05, zt - 0.06
    righe = 6
    for k in range(righe + 1):
        z = z1 - k * (z1 - z0) / righe
        p.append(_tratto(f'riga{k}', -W / 2 + 0.04, W / 2 - 0.04, z, yl, 'r2_pennarello_blu', 0.005))
    for k, x in enumerate((-0.30, 0.05, 0.33)):
        p.append(C.box_da(f'colonna{k}', (x - 0.0025, yl - D, z0), (x + 0.0025, yl + 0.0005, z1), 'r2_pennarello_blu', smussa=0))
    # la «scrittura»: tratti neri corti in ogni casella, qualcuno rosso (gli orari cambiati), 1,5 mm più fuori della griglia
    passo = (z1 - z0) / righe
    lunghi = [(0.20, 0.26, 0.18, 0.14), (0.16, 0.22, 0.20, 0.12), (0.22, 0.18, 0.15, 0.16), (0.18, 0.24, 0.17, 0.10),
              (0.21, 0.20, 0.19, 0.15), (0.15, 0.25, 0.16, 0.13)]
    colonne = (-W / 2 + 0.06, -0.28, 0.07, 0.35)
    for r in range(righe):
        z = z1 - (r + 0.5) * passo
        for k, x in enumerate(colonne):
            l = lunghi[r][k]
            mat = 'r2_pennarello_rosso' if (r * 4 + k) % 7 == 3 else 'r2_pennarello_nero'
            p.append(_tratto(f'testo{r}_{k}a', x, x + l, z + 0.012, yl - 0.0015, mat, 0.008))
            p.append(_tratto(f'testo{r}_{k}b', x, x + l * 0.6, z - 0.012, yl - 0.0015, mat, 0.008))
    # quattro calamite tonde
    for k, (x, z, m) in enumerate(((-0.5, 0.25, 'rosso_sicurezza'), (-0.12, -0.31, 'giallo_sicurezza'), (0.22, 0.12, 'plastica_verde'), (0.52, -0.2, 'plastica_blu'))):
        p.append(C.cil(f'calamita{k}', 0.018, 0.012, (x, yl - 0.006, z), m, asse='Y', smussa=0.003, seg=12))
    # vaschetta in basso con due pennarelli e il cancellino
    zv = -H / 2 - c
    p.append(C.box_da('vaschetta', (-0.35, -0.07, zv - 0.02), (0.35, -0.024, zv + 0.004), 'alluminio', smussa=0.005))
    p.append(C.cil('pennarello1', 0.009, 0.13, (-0.2, -0.05, zv + 0.013), 'r2_pennarello_blu', asse='X', seg=8))
    p.append(C.cil('pennarello2', 0.009, 0.13, (-0.03, -0.048, zv + 0.013), 'r2_pennarello_rosso', asse='X', seg=8))
    p.append(C.box_da('cancellino', (0.12, -0.066, zv + 0.004), (0.27, -0.03, zv + 0.03), 'plastica_nera', smussa=0.006))
    p.append(C.box_da('feltro', (0.124, -0.062, zv + 0.03), (0.266, -0.034, zv + 0.037), 'stoffa_grigia', smussa=0.002))
    return C.unisci('R2_LavagnaTurni', p, (0, 0, 0))


def _mensola():
    p = [C.box_da('piano', (-0.20, -0.20, -0.022), (0.20, 0.0, 0.0), 'legno_chiaro', smussa=0.004)]
    for s in (-1, 1):
        x = s * 0.13
        p.append(C.box_da(f'staffa_muro{s}', (x - 0.008, -0.006, -0.17), (x + 0.008, 0.0, -0.022), 'ferro_scuro', smussa=0.002))
        p.append(C.box_da(f'staffa_sotto{s}', (x - 0.008, -0.16, -0.028), (x + 0.008, -0.006, -0.022), 'ferro_scuro', smussa=0.002))
        p.append(C.box('staffa_diag' + str(s), (0.012, 0.18, 0.006), (x, -0.075, -0.095), 'ferro_scuro', smussa=0.002, rot=(math.radians(-43), 0, 0)))
    return C.unisci('R2_Mensola', p, (0, 0, 0))


def _radio():
    L, P, A = 0.27, 0.09, 0.15
    p = [C.box_da('guscio', (-L / 2, -P / 2, 0.0), (L / 2, P / 2, A), 'r2_radio', smussa=0.02, seg=3)]
    yf = -P / 2
    # frontale crema, l'altoparlante a sinistra (cerchi scuri), la sintonia a destra
    p.append(C.box_da('frontale', (-L / 2 + 0.018, yf - D, 0.018), (L / 2 - 0.018, yf + 0.01, A - 0.03), 'r2_crema', smussa=0.004))
    xa, za = -0.055, 0.065
    p.append(C.cil('altoparlante', 0.045, 0.004, (xa, yf - D - 0.002, za), 'plastica_nera', asse='Y', seg=16))
    for k, r in enumerate((0.036, 0.024, 0.012)):
        p.append(C.toro(f'cerchio{k}', r, 0.0025, (xa, yf - D - 0.004, za), 'plastica_grigia', rot=(math.pi / 2, 0, 0), seg=16))
    p.append(C.box_da('sintonia', (0.02, yf - D - 0.003, 0.075), (0.11, yf - D + 0.001, 0.105), 'r2_pennarello_nero', smussa=0))
    p.append(C.box_da('ago', (0.058, yf - D - 0.006, 0.078), (0.062, yf - D - 0.002, 0.102), 'rosso_sicurezza', smussa=0))
    for k, x in enumerate((0.04, 0.09)):
        p.append(C.cil(f'manopola{k}', 0.013, 0.014, (x, yf - D - 0.007, 0.045), 'plastica_nera', asse='Y', smussa=0.003, seg=12))
    # maniglia sopra e antenna
    for s in (-1, 1):
        p.append(C.box(f'attacco{s}', (0.016, 0.02, 0.02), (s * 0.09, 0, A + 0.006), 'plastica_nera', smussa=0.005, seg=1))
    p.append(C.tubo('maniglia', [(-0.09, 0, A + 0.012), (-0.06, 0, A + 0.04), (0.06, 0, A + 0.04), (0.09, 0, A + 0.012)], 0.006, 'plastica_nera', seg=6))
    p.append(C.cil('antenna_base', 0.006, 0.02, (L / 2 - 0.025, 0.02, A + 0.006), 'acciaio_anello', seg=8))
    an = C.cil('antenna', 0.0025, 0.32, (0, 0, 0), 'acciaio_anello', seg=6)
    an.rotation_euler = (0, math.radians(28), 0)
    an.location = (L / 2 - 0.025 + 0.16 * math.sin(math.radians(28)), 0.02, A + 0.012 + 0.16 * math.cos(math.radians(28)))
    p.append(an)
    p.append(C.sfera('pallino', 0.005, (L / 2 - 0.025 + 0.32 * math.sin(math.radians(28)), 0.02, A + 0.012 + 0.32 * math.cos(math.radians(28))), 'acciaio_anello', seg=8))
    bpy.context.view_layer.update()
    corpo = C.unisci('R2_Radio', p, (0, 0, 0))
    spia = C.unisci('R2_RadioSpia', [C.sfera('spia', 0.006, (0.1, yf - D - 0.002, 0.123), 'led_verde', seg=8, scala=(1, 0.6, 1))], (0.1, yf - D - 0.002, 0.123))
    C.figlio(spia, corpo)
    return corpo, spia


def costruisci(contorno=True):
    C.collezione('R2 Lavagna e radio')
    lavagna = _lavagna()
    mensola = _mensola()
    radio, spia = _radio()
    cont = []
    if contorno:
        cont += C.parete(-0.9, 2.0, 0.0, 2.2)
        cont += C.plastico(-0.9, -1.2, 2.0, 0.0, muri=(), alto=0.0)

    def posa():
        lavagna.location = (0, 0, 1.35)
        mensola.location = (1.35, 0, 1.25)
        radio.location = (1.35, -0.1, 1.25)

    return {
        'nome': NOME, 'radici': [lavagna, mensola, radio], 'contorno': cont,
        'viste': [dict(nome='', azimut=20, quota=10, lente=50, posa=posa, inquadra=[lavagna, mensola, radio], margine=0.9, lato=(1300, 900))],
    }
