# F7 · Ufficio del comandante di reparto (primo piano, Ala C): scrivania con la radio e armadio blindato delle chiavi
# di riserva. Dalla pianta: scrivania 2,20 × 0,90 m, armadio 0,80 × 0,80 m (qui 0,80 × 0,60 × 1,85 m).
# Sulla scrivania: la radio base con il microfono a mano e la radio portatile nel caricatore, gli ordini di servizio
# (una pila e un foglio firmato e timbrato), il telefono, la lampada e il portapenne.
# Nell'armadio: tre pannelli di ganci con le chiavi di riserva, più altri ganci sul retro dell'anta.
#
# Oggetti per il gioco:
#   F7_Scrivania        origine a terra al centro dell'ingombro; il lato del comandante (cassettiera, spazio per le
#                       gambe) guarda verso -Y, quello dei visitatori verso +Y
#   F7_Radio            figlia della scrivania, origine sotto la radio base, sul piano
#   F7_Cassetto_1…3     figli della scrivania, i cassetti della cassettiera (dall'alto): origine al centro del frontale
#                       chiuso (y = -0,435); scorrono verso -Y da 0 a 0,45 m. Dentro: penne, cucitrice e foglietti;
#                       due cartelline; cinque cartelle sospese
#   F7_ArmadioBlindato  origine a terra al centro dell'ingombro, davanti verso -Y
#   F7_Anta             figlia dell'armadio, perno sull'asse delle cerniere (spigolo sinistro); si apre su Z da 0 a -110°
#   F7_CassettoSicurezza  figlio dell'armadio, il cassetto blindato in basso (con la toppa): origine al centro del
#                       frontale chiuso (y = -0,18, z = 0,18); scorre verso -Y da 0 a 0,28 m (con l'anta aperta).
#                       Dentro una busta sigillata e una cartellina rossa
import math
import bpy
import comune as C

NOME = 'F7-ufficio-comandante'
DL, DP, DH = 2.2, 0.9, 0.76         # scrivania
AW, AD, AH = 0.8, 0.6, 1.85          # armadio
PERNO = (-AW / 2 - 0.005, -AD / 2 - 0.045)
COLORI_CHIAVI = ['rosso_etichetta', 'plastica_blu', 'plastica_gialla', 'plastica_verde']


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
SOPRA = (0, 0, 0)
CASSETTI = ((0.54, DH - 0.07), (0.34, 0.52), (0.06, 0.32))    # frontali dei cassetti della scrivania, dall'alto


def buca_viva(ob, nome, dim, loc):
    """Foro passante dopo lo smusso: gli orli restano vivi (dentro i vani non si vedono) e costano poco."""
    t = C.buca(ob, nome, dim, loc)
    ob.modifiers.move(0, len(ob.modifiers) - 1)
    return t


def _cassa(q, x0, x1, y0, y1, z0, z1, mat='grigio_armadio', t=0.012):
    """Scatola aperta in alto di un cassetto, dietro il frontale: fondo, due sponde e il retro."""
    q.append(C.box_da('fondo', (x0, y0, z0), (x1, y1, z0 + t), mat, smussa=0, seg=1))
    q.append(C.box_da('sponda_sx', (x0, y0, z0), (x0 + t, y1, z1), mat, smussa=0, seg=1))
    q.append(C.box_da('sponda_dx', (x1 - t, y0, z0), (x1, y1, z1), mat, smussa=0, seg=1))
    q.append(C.box_da('sponda_retro', (x0, y1 - t, z0), (x1, y1, z1), mat, smussa=0, seg=1))


def _dentro(k, q, xm, y0, z):
    """Cosa c'è nei cassetti della scrivania: k = 0 il primo in alto. y0 è il retro del frontale, z il fondo."""
    if k == 0:
        # penne, la cucitrice e un blocchetto di foglietti
        for i, mat in enumerate(('plastica_blu', 'plastica_rossa', 'plastica_nera')):
            q.append(C.cil(f'penna{i}', 0.006, 0.14, (xm - 0.12 + i * 0.025, y0 + 0.12, z + 0.006), mat, asse='Y', seg=6))
        q.append(C.box_da('cucitrice', (xm + 0.02, y0 + 0.06, z), (xm + 0.07, y0 + 0.22, z + 0.045), 'plastica_nera', smussa=0.01, seg=1))
        q.append(C.box_da('foglietti', (xm - 0.1, y0 + 0.3, z), (xm - 0.02, y0 + 0.38, z + 0.03), 'plastica_gialla', smussa=0.003, seg=1))
    elif k == 1:
        # due cartelline una sull'altra
        for i, mat in enumerate(('cartella_gialla', 'cartella_azzurra')):
            q.append(C.box_da(f'cartellina{i}', (xm - 0.13 + i * 0.01, y0 + 0.08, z + i * 0.02), (xm + 0.13 + i * 0.01, y0 + 0.42, z + i * 0.02 + 0.018), mat, smussa=0.003, seg=1))
    else:
        # cartelle sospese, in piedi di traverso
        for i, mat in enumerate(('stoffa_verde', 'cartella_gialla', 'cartella_rossa', 'cartella_azzurra', 'cartella_gialla')):
            yc = y0 + 0.07 + i * 0.09
            q.append(C.box_da(f'sospesa{i}', (xm - 0.17, yc, z), (xm + 0.17, yc + 0.012, z + 0.2), mat, smussa=0.003, seg=1))


# ---------------------------------------------------------------- scrivania
def _scrivania():
    p = []
    a, y0, y1 = DL / 2, -DP / 2, DP / 2
    # cassettiera a destra (lato del comandante), fianco a sinistra e pannello davanti ai visitatori
    xc0, xc1 = a - 0.5, a - 0.03
    xm = (xc0 + xc1) / 2
    # cassettiera: un foro passante per cassetto (chiuso dietro dal fondo), i cassetti sono oggetti a parte
    cassettiera = C.box_da('cassettiera', (xc0, y0 + 0.03, 0.03), (xc1, y1 - 0.03, DH - 0.04), 'grigio_armadio', smussa=0.012)
    cassetti = []
    for k, (z0, z1) in enumerate(reversed(CASSETTI)):
        buca_viva(cassettiera, f'vano{k}', (xc1 - xc0 - 0.06, 1.0, z1 - z0 - 0.02), (xm, 0, (z0 + z1) / 2))
    p.append(cassettiera)
    p.append(C.box_da('fondo_cassettiera', (xc0 + 0.03, y1 - 0.06, 0.05), (xc1 - 0.03, y1 - 0.035, DH - 0.06), 'grigio_armadio', smussa=0, seg=1))
    for k, (z0, z1) in enumerate(CASSETTI):
        q = [C.box_da('frontale', (xc0 + 0.015, y0 + 0.015, z0), (xc1 - 0.015, y0 + 0.03, z1), 'grigio_armadio', smussa=0.008),
             C.box_da('maniglia', (xm - 0.08, y0 - 0.01, z1 - 0.05), (xm + 0.08, y0 + 0.015, z1 - 0.03), 'ferro_scuro', smussa=0.006)]
        _cassa(q, xc0 + 0.035, xc1 - 0.035, y0 + 0.03, y0 + 0.6, z0 + 0.012, z1 - 0.03)
        _dentro(k, q, xm, y0 + 0.03, z0 + 0.024)
        cassetti.append(C.unisci(f'F7_Cassetto_{k + 1}', q, (xm, y0 + 0.015, (z0 + z1) / 2)))
    p.append(C.box_da('fianco', (-a + 0.03, y0 + 0.05, 0.03), (-a + 0.07, y1 - 0.05, DH - 0.04), 'grigio_armadio', smussa=0.01))
    p.append(C.box_da('pannello', (-a + 0.07, y1 - 0.1, 0.25), (xc0, y1 - 0.08, DH - 0.04), 'grigio_armadio', smussa=0.008))
    for x, w in ((-a + 0.05, 0.05), ((xc0 + xc1) / 2, 0.44)):
        p.append(C.box_da(f'piedino{x}', (x - w / 2, y0 + 0.06, 0), (x + w / 2, y1 - 0.06, 0.03), 'gomma_nera', smussa=0.006))
    p.append(C.box_da('piano', (-a, y0, DH - 0.04), (a, y1, DH), 'legno_chiaro', smussa=0.012))
    p.append(C.box_da('sottomano', (-0.45, y0 + 0.08, DH), (0.25, y0 + 0.5, DH + 0.006), 'similpelle', smussa=0.004))
    # ordini di servizio: una pila e un foglio firmato con il timbro
    p.append(C.box('pila', (0.24, 0.32, 0.05), (-0.72, 0.1, DH + 0.025), 'carta', smussa=0.006, seg=1, rot=(0, 0, math.radians(6))))
    p.append(C.box('cartellina', (0.26, 0.34, 0.008), (-0.72, 0.1, DH + 0.054), 'cartella_gialla', smussa=0.003, seg=1, rot=(0, 0, math.radians(3))))
    p.append(C.box('foglio', (0.22, 0.3, 0.003), (-0.12, -0.2, DH + 0.0075), 'carta', smussa=0, rot=(0, 0, math.radians(-8))))
    for k in range(5):
        p.append(C.box(f'riga{k}', (0.15, 0.008, 0.001), (-0.12 + 0.01 * math.sin(math.radians(8)) * k, -0.12 - k * 0.035, DH + 0.0095), 'inchiostro', smussa=0, rot=(0, 0, math.radians(-8))))
    p.append(C.cil('timbro_segno', 0.03, 0.001, (-0.07, -0.3, DH + 0.0095), 'cartella_azzurra', seg=12))
    p.append(C.cil('timbro', 0.025, 0.03, (0.06, -0.08, DH + 0.015), 'plastica_nera', seg=10))
    p.append(C.sfera('timbro_pomo', 0.022, (0.06, -0.08, DH + 0.05), 'legno_scuro', seg=10))
    p.append(C.cil('penna', 0.006, 0.14, (0.0, -0.3, DH + 0.012), 'plastica_blu', asse='X', seg=8))
    # telefono da tavolo
    xt = 0.62
    p.append(C.box('telefono', (0.2, 0.22, 0.06), (xt, 0.1, DH + 0.03), 'plastica_grigia', smussa=0.015, seg=2, rot=(math.radians(-8), 0, 0)))
    p.append(C.box('cornetta', (0.22, 0.06, 0.04), (xt, 0.14, DH + 0.08), 'plastica_nera', smussa=0.018, seg=2))
    p.append(C.box('tasti', (0.1, 0.08, 0.006), (xt, 0.03, DH + 0.06), 'plastica_bianca', smussa=0.002, seg=1, rot=(math.radians(-8), 0, 0)))
    # lampada da tavolo e portapenne
    xl, yl = 0.95, 0.3
    p.append(C.cil('lampada_base', 0.08, 0.025, (xl, yl, DH + 0.0125), 'verde_istituto', smussa=0.008, seg=14))
    p.append(C.tubo('lampada_braccio', [(xl, yl, DH + 0.02), (xl - 0.02, yl, DH + 0.3), (xl - 0.12, yl - 0.08, DH + 0.42)], 0.012, 'verde_istituto'))
    p.append(C.tornio('paralume', [(0.03, 0.03), (0.09, -0.06)], (xl - 0.14, yl - 0.1, DH + 0.42), 'verde_istituto', seg=14, rot=(math.radians(20), math.radians(-10), 0)))
    p.append(C.cil('portapenne', 0.035, 0.1, (-0.95, -0.25, DH + 0.05), 'ferro_medio', seg=10))
    for k, mat in enumerate(('plastica_rossa', 'plastica_blu', 'plastica_nera')):
        pen = C.cil(f'penna_pp{k}', 0.006, 0.14, (-0.95 + (k - 1) * 0.012, -0.25 + (k % 2) * 0.01, DH + 0.12), mat, seg=6)
        pen.rotation_euler = (math.radians((k - 1) * 10), math.radians((k - 1) * 8), 0)
        p.append(pen)
    scrivania = C.unisci('F7_Scrivania', p, (0, 0, 0))
    for c in cassetti:
        C.figlio(c, scrivania)

    # radio base sul lato sinistro del piano
    xr, yr = -0.3, 0.2
    q = []
    q.append(C.box_da('radio', (xr - 0.18, yr - 0.12, DH), (xr + 0.18, yr + 0.12, DH + 0.11), 'plastica_nera', smussa=0.012))
    yf = yr - 0.12
    q.append(C.box_da('display', (xr - 0.15, yf - 0.006, DH + 0.055), (xr - 0.02, yf, DH + 0.095), 'schermo_verde', smussa=0.003))
    q.append(scritta('canale', 'CH 3', 0.026, (xr - 0.085, yf - 0.008, DH + 0.075), DAVANTI, 'inchiostro'))
    for k in range(5):
        q.append(C.box_da(f'griglia{k}', (xr + 0.02, yf - 0.004, DH + 0.02 + k * 0.016), (xr + 0.15, yf, DH + 0.028 + k * 0.016), 'ferro_medio', smussa=0.002, seg=1))
    for k, x in enumerate((xr - 0.13, xr - 0.06)):
        q.append(C.cil(f'manopola{k}', 0.016, 0.02, (x, yf - 0.01, DH + 0.028), 'ferro_medio', asse='Y', seg=10))
    q.append(C.sfera('led', 0.007, (xr - 0.01, yf - 0.003, DH + 0.028), 'led_verde', seg=8))
    q.append(C.cil('antenna_base', 0.012, 0.03, (xr + 0.13, yr + 0.08, DH + 0.125), 'ferro_scuro', seg=8))
    q.append(C.cil('antenna', 0.004, 0.42, (xr + 0.13, yr + 0.08, DH + 0.35), 'plastica_nera', seg=6))
    q.append(C.sfera('antenna_punta', 0.008, (xr + 0.13, yr + 0.08, DH + 0.56), 'plastica_nera', seg=8))
    # microfono a mano appoggiato davanti, con il cavo
    xm, ym = xr + 0.06, yr - 0.27
    q.append(C.box('microfono', (0.065, 0.1, 0.035), (xm, ym, DH + 0.0175), 'plastica_nera', smussa=0.015, seg=2, rot=(0, 0, math.radians(20))))
    q.append(C.box('microfono_tasto', (0.02, 0.04, 0.012), (xm - 0.035, ym + 0.01, DH + 0.02), 'ferro_scuro', smussa=0.004, seg=1, rot=(0, 0, math.radians(20))))
    q.append(C.tubo('cavo', [(xm - 0.015, ym + 0.05, DH + 0.015), (xm - 0.05, ym + 0.1, DH + 0.01), (xr + 0.0, yf - 0.03, DH + 0.02), (xr + 0.0, yf - 0.002, DH + 0.03)], 0.006, 'plastica_nera'))
    # radio portatile nel caricatore
    xp = xr + 0.3
    q.append(C.box_da('caricatore', (xp - 0.05, yr - 0.05, DH), (xp + 0.05, yr + 0.05, DH + 0.04), 'plastica_grigia', smussa=0.01))
    q.append(C.box_da('portatile', (xp - 0.035, yr - 0.022, DH + 0.025), (xp + 0.035, yr + 0.022, DH + 0.18), 'plastica_nera', smussa=0.012))
    q.append(C.cil('portatile_antenna', 0.008, 0.09, (xp + 0.018, yr, DH + 0.22), 'plastica_nera', seg=8))
    q.append(C.box_da('portatile_display', (xp - 0.025, yr - 0.026, DH + 0.13), (xp + 0.025, yr - 0.022, DH + 0.165), 'schermo_verde', smussa=0.002, seg=1))
    q.append(C.sfera('caricatore_led', 0.006, (xp + 0.03, yr - 0.05, DH + 0.025), 'led_rosso', seg=8))
    radio = C.unisci('F7_Radio', q, (xr, yr, DH))
    C.figlio(radio, scrivania)
    return scrivania, radio, cassetti


# ---------------------------------------------------------------- armadio blindato
def _chiave(nome, x, y, z, mat, p, verso=-1):
    """Chiave piccola appesa (anello piatto, canna, mappa) con la medaglietta colorata; verso = da che parte guarda."""
    p.append(C.cil(nome + '_occhio', 0.014, 0.004, (x, y, z - 0.016), 'ottone', asse='Y', seg=8))
    p.append(C.box(nome + '_canna', (0.008, 0.004, 0.05), (x, y, z - 0.05), 'ottone', smussa=0))
    p.append(C.box(nome + '_mappa', (0.014, 0.004, 0.012), (x + 0.008, y, z - 0.07), 'ottone', smussa=0))
    p.append(C.box(nome + '_medaglia', (0.022, 0.003, 0.03), (x - 0.016, y - verso * 0.004, z - 0.035), mat, smussa=0, rot=(0, math.radians(-15), 0)))


def _pannello_chiavi(nome, x0, x1, z0, z1, y, file, colonne, p, verso=-1):
    """Pannello forato con file di ganci e chiavi; y = faccia del pannello, verso = dove sporgono i ganci."""
    p.append(C.box_da(nome, (x0, y - 0.008 if verso < 0 else y, z0), (x1, y if verso < 0 else y + 0.008, z1), 'bianco_smalto', smussa=0.003))
    for r in range(file):
        z = z1 - 0.06 - r * (z1 - z0 - 0.06) / file
        p.append(C.box_da(f'{nome}_targhetta{r}', (x0 + 0.02, y + verso * 0.012, z + 0.012), (x1 - 0.02, y + verso * 0.008, z + 0.03), 'cartella_gialla', smussa=0, seg=1))
        for c in range(colonne):
            x = x0 + (x1 - x0) * (c + 0.5) / colonne
            if (r * 7 + c * 3) % 11 == 4:
                p.append(C.box(f'{nome}_gancio{r}{c}', (0.006, 0.03, 0.006), (x, y + verso * 0.02, z), 'ferro_medio', smussa=0))
                continue                      # gancio vuoto: manca una chiave
            p.append(C.box(f'{nome}_gancio{r}{c}', (0.006, 0.03, 0.006), (x, y + verso * 0.02, z), 'ferro_medio', smussa=0))
            _chiave(f'{nome}_ch{r}{c}', x, y + verso * 0.026, z, COLORI_CHIAVI[(r + c) % 4], p, verso)


def _armadio():
    p = []
    a, y0, y1 = AW / 2, -AD / 2, AD / 2
    t = 0.045                             # pareti spesse
    p.append(C.box_da('zoccolo', (-a + 0.03, y0 + 0.03, 0), (a - 0.03, y1, 0.06), 'gomma_nera', smussa=0.01))
    for nome, q0, q1 in (('fianco_sx', (-a, y0, 0.06), (-a + t, y1, AH)), ('fianco_dx', (a - t, y0, 0.06), (a, y1, AH)),
                         ('cielo', (-a, y0, AH - t), (a, y1, AH)), ('fondo', (-a, y0, 0.06), (a, y1, 0.06 + t)),
                         ('retro', (-a, y1 - t, 0.06), (a, y1, AH))):
        p.append(C.box_da(nome, q0, q1, 'verde_blindo', smussa=0.015))
    # tre pannelli di chiavi sul fondo e un cassetto di sicurezza in basso
    yp = y1 - t
    for k, (z0, z1) in enumerate(((1.25, 1.75), (0.72, 1.2), (0.3, 0.67))):
        _pannello_chiavi(f'pannello{k}', -a + t + 0.02, a - t - 0.02, z0, z1, yp, 2, 7, p)
    cassetta = C.box_da('cassetta', (-0.25, -0.165, 0.06 + t), (0.25, 0.2, 0.25), 'ferro_scuro', smussa=0.012)
    buca_viva(cassetta, 'vano_cassetta', (0.43, 1.0, 0.105), (0, 0, 0.1775))
    p.append(cassetta)
    p.append(C.box_da('cassetta_fondo', (-0.215, 0.165, 0.125), (0.215, 0.19, 0.23), 'ferro_scuro', smussa=0, seg=1))
    # metà fisse delle cerniere
    for z in (0.35, 1.0, 1.65):
        p.append(C.cil(f'cerniera_fissa{z}', 0.022, 0.1, (PERNO[0], PERNO[1], z - 0.05), 'ferro_scuro', seg=10))
    armadio = C.unisci('F7_ArmadioBlindato', p, (0, 0, 0))

    # cassetto di sicurezza: frontale con la toppa; dentro una busta sigillata e una cartellina rossa
    q = [C.box_da('frontale', (-0.25, -0.18, 0.107), (0.25, -0.165, 0.248), 'ferro_scuro', smussa=0.006),
         C.cil('toppa', 0.014, 0.01, (0, -0.185, 0.17), 'ottone', asse='Y', seg=10)]
    _cassa(q, -0.205, 0.205, -0.165, 0.15, 0.13, 0.205, mat='ferro_medio', t=0.008)
    q.append(C.box_da('busta', (-0.17, -0.12, 0.138), (0.05, -0.005, 0.146), 'carta', smussa=0.002, seg=1))
    q.append(C.box_da('sigillo', (-0.07, -0.07, 0.146), (-0.05, -0.05, 0.149), 'rosso_etichetta', smussa=0, seg=1))
    q.append(C.box_da('cartellina', (-0.02, 0.0, 0.138), (0.18, 0.13, 0.15), 'cartella_rossa', smussa=0.003, seg=1))
    sicurezza = C.unisci('F7_CassettoSicurezza', q, (0, -0.18, (0.107 + 0.248) / 2))
    C.figlio(sicurezza, armadio)

    # anta spessa con serratura a doppia mappa, maniglia a leva, targa e chiavi sul retro
    q = []
    ya, yb = y0 - 0.07, y0 - 0.002
    q.append(C.box_da('anta', (-a + 0.005, ya, 0.07), (a - 0.005, yb, AH - 0.01), 'verde_blindo', smussa=0.014, seg=3))
    q.append(C.box_da('rilievo', (-a + 0.07, ya - 0.012, 0.15), (a - 0.07, ya, AH - 0.09), 'verde_blindo', smussa=0.01))
    q.append(C.box_da('targa', (-0.17, ya - 0.016, 1.5), (0.17, ya - 0.012, 1.62), 'targhetta', smussa=0.006))
    q.append(scritta('scritta', 'RISERVA', 0.055, (0, ya - 0.019, 1.56), DAVANTI, 'inchiostro'))
    xs = a - 0.15
    q.append(C.box_da('serratura', (xs - 0.07, ya - 0.03, 0.82), (xs + 0.07, ya - 0.012, 1.12), 'ferro_medio', smussa=0.01, seg=3))
    q.append(C.cil('toppa', 0.016, 0.01, (xs, ya - 0.034, 1.06), 'inchiostro', asse='Y', seg=10))
    q.append(C.box('toppa_fessura', (0.012, 0.01, 0.03), (xs, ya - 0.034, 1.04), 'inchiostro', smussa=0))
    q.append(C.cil('leva_mozzo', 0.03, 0.035, (xs, ya - 0.045, 0.9), 'ferro_scuro', asse='Y', smussa=0.006, seg=12))
    q.append(C.box_da('leva', (xs - 0.17, ya - 0.08, 0.88), (xs, ya - 0.05, 0.92), 'ferro_scuro', smussa=0.012))
    q.append(C.sfera('leva_pomo', 0.024, (xs - 0.17, ya - 0.065, 0.9), 'ferro_scuro', seg=10))
    for z in (0.35, 1.0, 1.65):
        q.append(C.cil(f'cerniera{z}', 0.022, 0.1, (PERNO[0], PERNO[1], z + 0.05), 'ferro_scuro', seg=10))
    # chiavi appese sul retro dell'anta
    _pannello_chiavi('retro_anta', -a + 0.1, a - 0.1, 0.9, 1.55, yb, 2, 5, q, verso=1)
    anta = C.unisci('F7_Anta', q, (PERNO[0], PERNO[1], 0))
    C.figlio(anta, armadio)
    return armadio, anta, sicurezza


def costruisci(contorno=True):
    C.collezione('F7 Ufficio del comandante')
    scrivania, radio, cassetti = _scrivania()
    armadio, anta, sicurezza = _armadio()

    cont = []
    if contorno:
        cont = C.plastico(-1.6, -1.6, 2.6, 0.5, muri=('N', 'W'), alto=2.4)
    # sagoma invisibile attorno alla cassettiera e al fondo dell'armadio, per la vista con i cassetti aperti
    C.collezione('Anteprima (non si esporta)')
    cornice = C.box_da('cornice_cassetti', (0.2, -1.1, 0), (2.4, 0.5, 1.0), 'pavimento', smussa=0)
    cornice.hide_render = True

    def posa(aperti=False):
        def f():
            scrivania.location = (-0.2, -0.45, 0)
            armadio.location = (1.95, 0.18, 0)
            anta.rotation_euler.z = math.radians(-100)
            # aperti: il primo e il terzo cassetto della scrivania, il cassetto di sicurezza dell'armadio
            for c, corsa in zip(cassetti, (0.3, 0, 0.38)):
                c.location.y = -DP / 2 + 0.015 - (corsa if aperti else 0)
            sicurezza.location.y = -0.18 - (0.26 if aperti else 0)
        return f

    return {
        'nome': NOME, 'radici': [scrivania, armadio], 'contorno': cont,
        'pezzi': {'radio': radio, 'anta': anta, 'cassetto_sicurezza': sicurezza, **{f'cassetto_{i + 1}': c for i, c in enumerate(cassetti)}},
        'viste': [dict(nome='', azimut=24, quota=24, lente=50, posa=posa(), inquadra=[scrivania, armadio, anta] + cont, margine=0.95, lato=(1200, 1000)),
                  dict(nome='aperto', azimut=30, quota=30, lente=50, posa=posa(True), inquadra=[cornice], margine=0.97, lato=(1200, 1000))],
    }
