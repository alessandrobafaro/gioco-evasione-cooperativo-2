# H5 · La strada davanti al carcere (lato sud, oltre la carraia e l'ingresso pedonale): solo quello che si vede dalle
# finestre, quindi pochi particolari e grossi.
# È un kit: ogni pezzo è una radice a sé, origine a terra (piano della strada) al centro dell'ingombro; il lato della
# strada è verso -Y.
#   H5_Marciapiede   tratto di marciapiede 2,00 × 1,80 m con il cordolo verso -Y, alto 0,15 m; si accosta ogni 2,00 m.
#   H5_Strada        tratto di una corsia d'asfalto 2,00 × 3,50 m (piano a 0,00) con un pezzo di linea tratteggiata
#                    sul bordo -Y (la mezzeria); si accosta ogni 2,00 m.
#   H5_Lampione      palo di 6,50 m con il braccio verso -Y e la lampada; origine al piede del palo.
#     H5_Portello    figlio del lampione: il portello d'ispezione dei collegamenti elettrici, in basso sul palo verso -Y
#                    (0,12 × 0,35 m, da 0,40 a 0,75 m); dietro c'è il vano con la morsettiera e il fusibile.
#                    Perno sull'asse della cerniera, spigolo davanti a sinistra (x = -0,06, y = -0,14); si apre
#                    ruotando su Z da 0 a -100°.
#   H5_Divieto       cartello rotondo di divieto di sosta su palo (2,60 m); il cartello guarda -Y.
#   H5_SensoUnico    cartello rettangolare di senso unico (freccia verso +X) su palo; il cartello guarda -Y.
#   H5_Pericolo      cartello triangolare di pericolo generico (punto esclamativo) su palo; il cartello guarda -Y.
# Cartelli generici del codice della strada, senza marchi né scritte di luoghi.
import math
import bpy, bmesh
import comune as C

NOME = 'H5-strada'
ML, MW, MH = 2.0, 1.8, 0.15      # marciapiede
SW = 3.5                         # corsia

C.colori({
    'h5_blu_cartello': ('#2F5FA8', 0.50, 0),
    'h5_lastre': ('#C4BDB0', 0.90, 0),
})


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


def _palo(p, h, r=0.03):
    p.append(C.cil('palo', r, h, (0, 0, h / 2), 'acciaio_zincato', seg=10))
    p.append(C.cil('tappo', r * 1.15, 0.03, (0, 0, h + 0.015), 'plastica_grigia', seg=10, smussa=0.008))
    p.append(C.cil('piede', 0.08, 0.04, (0, 0, 0.02), 'cemento_scuro', seg=10, smussa=0.01))


def _staffe(p, z0, z1, y):
    for z in (z0, z1):
        p.append(C.cil(f'collare{z}', 0.042, 0.05, (0, 0, z), 'ferro_medio', seg=10))
        p.append(C.box_da(f'staffa{z}', (-0.03, y, z - 0.02), (0.03, -0.03, z + 0.02), 'ferro_medio', smussa=0.004))


# ---------------------------------------------------------------- marciapiede e corsia
def _marciapiede():
    p = []
    y0 = -MW / 2
    c = 0.16                                  # cordolo
    p.append(C.box_da('cordolo', (-ML / 2, y0, 0), (ML / 2, y0 + c, MH + 0.005), 'cemento', smussa=0.025, seg=2))
    p.append(C.box_da('lastre', (-ML / 2, y0 + c, 0), (ML / 2, MW / 2, MH), 'h5_lastre', smussa=0.004))
    # fughe delle lastre (quadrotte da 0,50 m)
    for k in range(1, 4):
        x = -ML / 2 + k * 0.5
        p.append(C.box_da(f'fuga_x{k}', (x - 0.008, y0 + c, MH - 0.002), (x + 0.008, MW / 2, MH + 0.002), 'cemento_scuro', smussa=0))
    for k in range(1, 4):
        y = y0 + c + k * (MW - c) / 4
        p.append(C.box_da(f'fuga_y{k}', (-ML / 2, y - 0.008, MH - 0.002), (ML / 2, y + 0.008, MH + 0.002), 'cemento_scuro', smussa=0))
    p.append(C.box_da('giunto', (ML / 2 - 0.012, y0, MH - 0.002), (ML / 2, y0 + c, MH + 0.008), 'cemento_scuro', smussa=0))
    return C.unisci('H5_Marciapiede', p, (0, 0, 0))


def _strada():
    p = []
    p.append(C.box_da('asfalto', (-ML / 2, -SW / 2, -0.12), (ML / 2, SW / 2, 0), 'asfalto', smussa=0.004))
    p.append(C.box_da('mezzeria', (-0.5, -SW / 2, 0), (0.5, -SW / 2 + 0.12, 0.004), 'linee_campo', smussa=0))
    # cunetta lungo il cordolo
    p.append(C.box_da('cunetta', (-ML / 2, SW / 2 - 0.3, -0.004), (ML / 2, SW / 2, 0.002), 'cemento_scuro', smussa=0))
    return C.unisci('H5_Strada', p, (0, 0, 0))


# ---------------------------------------------------------------- lampione
def _lampione():
    p = []
    H = 6.2
    prof = [(0.13, 0.0), (0.13, 0.9), (0.1, 0.95), (0.085, 1.2), (0.06, H)]
    palo = C.tornio('palo', prof, (0, 0, 0), 'ferro_scuro', seg=14)
    # dietro il portello, il vano dei collegamenti scavato nel palo (profondo 9 cm), con la morsettiera e il fusibile
    C.buca(palo, 'vano', (0.09, 0.16, 0.31), (0, -0.12, 0.575))
    p.append(palo)
    p.append(C.box_da('morsettiera', (-0.03, -0.055, 0.5), (0.03, -0.04, 0.62), 'plastica_grigia', smussa=0.004, seg=1))
    for k in range(3):
        p.append(C.box_da(f'morsetto{k}', (-0.025 + k * 0.018, -0.065, 0.585), (-0.013 + k * 0.018, -0.055, 0.605), 'ottone', smussa=0))
    p.append(C.cil('fusibile', 0.008, 0.06, (0.0, -0.06, 0.66), 'plastica_bianca', seg=8))
    p.append(C.box_da('cavi', (-0.012, -0.05, 0.42), (0.012, -0.04, 0.5), 'gomma_nera', smussa=0))
    p.append(C.box_da('plinto', (-0.22, -0.22, -0.02), (0.22, 0.22, 0.08), 'cemento', smussa=0.015))
    p.append(C.cil('anello', 0.11, 0.05, (0, 0, 0.95), 'ferro_medio', seg=14))
    # braccio curvo verso -Y e lampada a piatto, con la luce sotto
    p.append(C.tubo('braccio', [(0, 0, H - 0.3), (0, -0.15, H + 0.2), (0, -0.7, H + 0.4), (0, -1.4, H + 0.38)], 0.045, 'ferro_scuro', seg=10))
    p.append(C.tubo('braccio_sotto', [(0, 0, H - 0.8), (0, -0.35, H - 0.2), (0, -0.75, H + 0.37)], 0.022, 'ferro_scuro', seg=8))
    p.append(C.sfera('nodo', 0.07, (0, 0, H), 'ferro_scuro', seg=12))
    yl = -1.7
    p.append(C.box('lampada', (0.36, 0.7, 0.12), (0, yl, H + 0.33), 'plastica_grigia', smussa=0.04, seg=3, rot=(math.radians(-5), 0, 0)))
    p.append(C.box('lampada_vetro', (0.28, 0.56, 0.03), (0, yl - 0.01, H + 0.265), 'luce_neon', smussa=0.01, rot=(math.radians(-5), 0, 0)))
    lamp = C.unisci('H5_Lampione', p, (0, 0, 0))
    q = [C.box_da('portello', (-0.06, -0.14, 0.4), (0.06, -0.11, 0.75), 'ferro_medio', smussa=0.008)]
    q.append(C.cil('portello_serratura', 0.009, 0.006, (0.035, -0.142, 0.575), 'inchiostro', asse='Y', seg=8))
    portello = C.unisci('H5_Portello', q, (-0.06, -0.14, 0))
    C.figlio(portello, lamp)
    return lamp, portello


# ---------------------------------------------------------------- cartelli
def _divieto():
    p = []
    zc, R = 2.3, 0.3
    _palo(p, 2.65)
    _staffe(p, zc - 0.15, zc + 0.15, -0.1)
    y = -0.1
    p.append(C.cil('retro', R + 0.005, 0.02, (0, y + 0.01, zc), 'acciaio_zincato', asse='Y', seg=28, smussa=0.004))
    p.append(C.cil('bordo', R, 0.01, (0, y - 0.005, zc), 'rosso_sicurezza', asse='Y', seg=28))
    p.append(C.cil('fondo', R * 0.78, 0.01, (0, y - 0.012, zc), 'h5_blu_cartello', asse='Y', seg=28))
    p.append(C.box('barra', (R * 1.56, 0.012, R * 0.2), (0, y - 0.016, zc), 'rosso_sicurezza', smussa=0, rot=(0, math.radians(-45), 0)))
    return C.unisci('H5_Divieto', p, (0, 0, 0))


def _senso_unico():
    p = []
    zc, w, h = 2.25, 0.8, 0.27
    _palo(p, 2.5)
    _staffe(p, zc - 0.08, zc + 0.08, -0.1)
    y = -0.1
    p.append(C.box_da('retro', (-w / 2 - 0.005, y, zc - h / 2 - 0.005), (w / 2 + 0.005, y + 0.02, zc + h / 2 + 0.005), 'acciaio_zincato', smussa=0.01))
    p.append(C.box_da('fondo', (-w / 2, y - 0.01, zc - h / 2), (w / 2, y, zc + h / 2), 'h5_blu_cartello', smussa=0.01))
    p.append(C.box_da('orlo', (-w / 2 + 0.02, y - 0.012, zc - h / 2 + 0.02), (w / 2 - 0.02, y - 0.01, zc + h / 2 - 0.02), 'bianco_smalto', smussa=0))
    p.append(C.box_da('fondo2', (-w / 2 + 0.035, y - 0.014, zc - h / 2 + 0.035), (w / 2 - 0.035, y - 0.012, zc + h / 2 - 0.035), 'h5_blu_cartello', smussa=0))
    freccia = [(-0.3, zc - 0.035), (0.12, zc - 0.035), (0.12, zc - 0.085), (0.31, zc), (0.12, zc + 0.085), (0.12, zc + 0.035), (-0.3, zc + 0.035)]
    p.append(_prisma('freccia', freccia, 0.004, y - 0.014, 'bianco_smalto'))
    return C.unisci('H5_SensoUnico', p, (0, 0, 0))


def _pericolo():
    p = []
    zc, L = 2.2, 0.7
    _palo(p, 2.55)
    _staffe(p, zc - 0.12, zc + 0.12, -0.1)
    y = -0.1
    hh = L * math.sqrt(3) / 2
    def tri(k, dz=0.0):
        return [(-L / 2 * k, zc - hh / 3 * k + dz), (L / 2 * k, zc - hh / 3 * k + dz), (0, zc + 2 * hh / 3 * k + dz)]
    p.append(_prisma('retro', tri(1.03), 0.02, y + 0.02, 'acciaio_zincato'))
    p.append(_prisma('bordo', tri(1.0), 0.01, y, 'rosso_sicurezza'))
    p.append(_prisma('fondo', tri(0.72, -0.005), 0.004, y - 0.01, 'bianco_smalto'))
    p.append(C.box_da('esclamativo', (-0.025, y - 0.017, zc - 0.03), (0.025, y - 0.013, zc + 0.15), 'inchiostro', smussa=0))
    p.append(C.box_da('punto', (-0.025, y - 0.017, zc - 0.11), (0.025, y - 0.013, zc - 0.06), 'inchiostro', smussa=0))
    return C.unisci('H5_Pericolo', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('H5 Strada')
    marc = _marciapiede()
    strada = _strada()
    lamp, portello = _lampione()
    divieto = _divieto()
    senso = _senso_unico()
    pericolo = _pericolo()
    radici = [marc, strada, lamp, divieto, senso, pericolo]

    cont, copie = [], []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        for k in range(-2, 3):
            for o, y in ((marc, 0.0), (strada, -MW / 2 - SW / 2)):
                if k == 0:
                    continue
                c = o.copy()
                C.collezione('Anteprima (non si esporta)').objects.link(c)
                c['dove'] = (k * ML, y)
                copie.append(c)
        cont.append(C.box_da('muro_cinta', (-5.0, MW / 2, 0), (5.0, MW / 2 + 0.4, 3.2), 'intonaco', smussa=0.01))
        cont.append(C.box_da('muro_zoccolo', (-5.0, MW / 2 - 0.006, 0), (5.0, MW / 2, 0.8), 'cemento_scuro', smussa=0))
        cont.append(C.box_da('muro_copertina', (-5.05, MW / 2 - 0.05, 3.2), (5.05, MW / 2 + 0.45, 3.28), 'cemento', smussa=0.01))

    def posa():
        for c in copie:
            c.location.x, c.location.y = c['dove']
        strada.location.y = -MW / 2 - SW / 2
        lamp.location = (-2.6, -0.45, MH)
        divieto.location = (0.6, -0.55, MH)
        senso.location = (2.0, -0.55, MH)
        pericolo.location = (3.6, -0.55, MH)

    def posa_aperto():
        # il piede del lampione da vicino, con il portello aperto
        posa()
        portello.rotation_euler.z = math.radians(-100)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont + copie, 'pezzi': {'portello': portello},
        'viste': [dict(nome='', azimut=22, quota=16, lente=40, posa=posa, inquadra=radici + cont + copie, margine=0.95, lato=(1300, 1000)),
                  dict(nome='aperto', azimut=28, quota=14, lente=50, posa=posa_aperto, inquadra=[portello], margine=0.22, lato=(900, 1000))],
    }
