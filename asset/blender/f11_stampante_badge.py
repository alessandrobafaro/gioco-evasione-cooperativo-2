# F11 · Uffici amministrativi (primo piano, Ala D): stampante multifunzione, plastificatrice, rastrelliera dei badge
# del personale civile e armadio d'ufficio. Dalla pianta: stampante 0,90 × 0,80 m d'ingombro (la macchina è
# 0,62 × 0,65 × 1,18 m), rastrelliera dei badge lunga 1,40 m sul muro (qui 1,00 × 0,70 m), armadio 0,50 m di
# profondità (qui 1,00 × 0,45 × 2,00 m, a due ante). Dalla plastificatrice esce un badge appena fatto.
#
# Oggetti per il gioco:
#   F11_Stampante        origine a terra al centro dell'ingombro, davanti (pannello, cassetti della carta) verso -Y
#   F11_Coperchio        figlio della stampante: alimentatore e coperchio dello scanner, perno sulla cerniera
#                        dietro; si alza ruotando su X da 0 a -70°
#   F11_CassettoCarta_1, F11_CassettoCarta_2   figli della stampante: i due cassetti della carta nel mobiletto
#                        (1 = in alto), con la risma dentro. Origine al centro del frontale chiuso, a metà spessore;
#                        si aprono traslando verso -Y da 0 a 0,32 m
#   F11_SportelloToner   figlio della stampante: lo sportello davanti al corpo, incernierato in basso (perno sull'orlo
#                        basso, a metà spessore: y = -0,331, z = 0,47); si apre ruotando su X da 0 a +90° (si abbassa
#                        verso -Y). Dietro, nel vano, la cartuccia del toner con la presa arancione e la leva di sblocco
#   F11_Plastificatrice  da tavolo: origine al centro della base, sul piano d'appoggio; la fessura d'uscita guarda -Y
#   F11_Rastrelliera     origine sul muro (piano y = 0) al centro del retro; sporge verso -Y; centro a circa 1,50 m
#   F11_Badge_01…18      figli della rastrelliera, origine al centro del badge (si possono prendere);
#                        numerati da sinistra a destra, dall'alto in basso
#   F11_Armadio          origine a terra al centro dell'ingombro, davanti verso -Y
#   F11_AntaSx, F11_AntaDx  figlie dell'armadio, perno sulle cerniere; si aprono su Z: sinistra 0 → -110°, destra 0 → +110°
import math
import bpy
import comune as C

NOME = 'F11-stampante-badge'
PW, PD = 0.62, 0.65                  # stampante
AW, AD, AH = 1.0, 0.45, 2.0          # armadio
BC, BR, BPX, BPZ = 6, 3, 0.15, 0.19  # badge: colonne, file, passo orizzontale e verticale
FASCE = ['plastica_blu', 'plastica_verde', 'plastica_arancio']

C.colori({
    'f11_tasca': ('#DCEFF6', 0.05, 0, 0.45),
})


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


# ---------------------------------------------------------------- stampante multifunzione
def _stampante():
    p = []
    a, y0, y1 = PW / 2, -PD / 2, PD / 2
    # mobiletto con due cassetti della carta, su rotelle: guscio a pannelli, i cassetti sono oggetti a parte
    t = 0.015
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'rotella{sx}{sy}', 0.025, 0.02, (sx * (a - 0.06), sy * (PD / 2 - 0.06), 0.025), 'gomma_nera', asse='X', seg=10))
    for nome, q0, q1 in (('mob_fianco_sx', (-a, y0, 0.05), (-a + t, y1, 0.44)), ('mob_fianco_dx', (a - t, y0, 0.05), (a, y1, 0.44)),
                         ('mob_fondo', (-a, y0, 0.05), (a, y1, 0.07)), ('mob_retro', (-a, y1 - t, 0.05), (a, y1, 0.44)),
                         ('mob_divisorio', (-a + t, y0, 0.233), (a - t, y1 - t, 0.257)), ('mob_cielo', (-a, y0, 0.42), (a, y1, 0.44))):
        p.append(C.box_da(nome, q0, q1, 'plastica_bianca', smussa=0.006 if 'divisorio' in nome else 0.015))
    # corpo con lo sportello del toner (a parte) e il vano dietro, poi il vano d'uscita dei fogli
    for nome, q0, q1 in (('corpo_fianco_sx', (-a, y0, 0.44), (-a + t, y1, 0.78)), ('corpo_fianco_dx', (a - t, y0, 0.44), (a, y1, 0.78)),
                         ('corpo_fondo', (-a, y0, 0.44), (a, y1, 0.47)), ('corpo_cielo', (-a, y0, 0.75), (a, y1, 0.78))):
        p.append(C.box_da(nome, q0, q1, 'plastica_bianca', smussa=0.015))
    # nel vano: il fondo del meccanismo, la cartuccia del toner coricata con la presa arancione, la leva di sblocco blu
    yv = y0 + 0.2
    p.append(C.box_da('meccanismo', (-a + t, yv, 0.47), (a - t, y1, 0.75), 'plastica_grigia', smussa=0.006, seg=1))
    p.append(C.box_da('toner', (-a + 0.05, yv - 0.11, 0.56), (a - 0.06, yv, 0.66), 'plastica_nera', smussa=0.025, seg=2))
    p.append(C.box_da('toner_presa', (-0.09, yv - 0.13, 0.585), (0.09, yv - 0.105, 0.635), 'plastica_arancio', smussa=0.01, seg=1))
    p.append(C.box_da('toner_etichetta', (-a + 0.08, yv - 0.113, 0.6), (-0.13, yv - 0.11, 0.64), 'targhetta', smussa=0, seg=1))
    p.append(C.box_da('guida_toner', (-a + t, yv - 0.13, 0.535), (a - t, yv, 0.55), 'plastica_grigia', smussa=0.004, seg=1))
    p.append(C.box('leva_sblocco', (0.03, 0.08, 0.025), (a - 0.06, yv - 0.04, 0.7), 'plastica_blu', smussa=0.008, seg=1, rot=(math.radians(-20), 0, 0)))
    p.append(C.box_da('vano_pilastro', (a - 0.12, y0, 0.78), (a, y1, 0.9), 'plastica_bianca', smussa=0.012))
    p.append(C.box_da('vano_fondo', (-a, y0 + 0.02, 0.78), (a - 0.12, y1, 0.8), 'plastica_grigia', smussa=0.006))
    p.append(C.box_da('vano_retro', (-a, y1 - 0.12, 0.8), (a - 0.12, y1, 0.9), 'plastica_bianca', smussa=0.01))
    for k in range(3):
        p.append(C.box(f'stampa{k}', (0.3, 0.36, 0.004), (-0.07 + k * 0.006, -0.02 + k * 0.004, 0.805 + k * 0.004), 'carta', smussa=0, rot=(0, 0, math.radians(k * 3 - 2))))
    # scanner, con il pannello comandi inclinato davanti a destra
    p.append(C.box_da('scanner', (-a, y0, 0.9), (a, y1, 1.0), 'plastica_bianca', smussa=0.015))
    p.append(C.box('pannello', (0.3, 0.13, 0.04), (0.12, y0 - 0.03, 0.97), 'plastica_grigia', smussa=0.01, rot=(math.radians(25), 0, 0)))
    p.append(C.box('display', (0.14, 0.08, 0.006), (0.06, y0 - 0.036, 0.993), 'schermo_acceso', smussa=0.002, seg=1, rot=(math.radians(25), 0, 0)))
    for k, mat in enumerate(('plastica_verde', 'plastica_rossa', 'plastica_grigia')):
        p.append(C.cil(f'tasto{k}', 0.012, 0.012, (0.18 + (k % 2) * 0.04 - (0.02 if k == 2 else 0), y0 - 0.036 + (0.02 if k == 2 else -0.01), 0.994), mat, seg=10))
        p[-1].rotation_euler = (math.radians(25), 0, 0)
    p.append(C.box_da('vetro_scanner', (-a + 0.04, y0 + 0.04, 1.0), (a - 0.04, y1 - 0.04, 1.004), 'schermo', smussa=0, seg=1))
    stampante = C.unisci('F11_Stampante', p, (0, 0, 0))

    # cassetti della carta: frontale grigio con la presa e la spia del livello, cassa aperta in alto con la risma
    cassetti = []
    for i, z in enumerate((0.26, 0.07)):
        xi0, xi1, yi1 = -a + t + 0.008, a - t - 0.008, y1 - t - 0.02
        q = [C.box_da('frontale', (-a + 0.015, y0 - 0.012, z), (a - 0.015, y0, z + 0.16), 'plastica_grigia', smussa=0.008),
             C.box_da('presa', (-0.1, y0 - 0.016, z + 0.11), (0.1, y0 - 0.008, z + 0.14), 'plastica_nera', smussa=0.006),
             C.box_da('livello', (a - 0.1, y0 - 0.016, z + 0.03), (a - 0.04, y0 - 0.01, z + 0.05), 'schermo_verde', smussa=0, seg=1)]
        for nome, q0, q1 in (('fondo', (xi0, y0, z + 0.01), (xi1, yi1, z + 0.02)), ('sponda_sx', (xi0, y0, z + 0.01), (xi0 + 0.01, yi1, z + 0.12)),
                             ('sponda_dx', (xi1 - 0.01, y0, z + 0.01), (xi1, yi1, z + 0.12)), ('sponda_retro', (xi0, yi1 - 0.01, z + 0.01), (xi1, yi1, z + 0.12))):
            q.append(C.box_da(nome, q0, q1, 'plastica_grigia', smussa=0.003, seg=1))
        q.append(C.box_da('risma', (-0.15, y0 + 0.08, z + 0.02), (0.15, y0 + 0.5, z + 0.08), 'carta', smussa=0.003, seg=1))
        cas = C.unisci(f'F11_CassettoCarta_{i + 1}', q, (0, y0 - 0.006, z + 0.08))
        C.figlio(cas, stampante)
        cassetti.append(cas)

    # sportello del toner, incernierato in basso
    q = [C.box_da('sportello', (-a + 0.015, y0 - 0.012, 0.47), (a - 0.015, y0, 0.75), 'plastica_bianca', smussa=0.008),
         C.box_da('presa_sportello', (-0.12, y0 - 0.02, 0.7), (0.12, y0 - 0.008, 0.725), 'plastica_grigia', smussa=0.006)]
    sportello = C.unisci('F11_SportelloToner', q, (0, y0 - 0.006, 0.47))
    C.figlio(sportello, stampante)

    # coperchio con l'alimentatore dei fogli, incernierato dietro
    q = []
    q.append(C.box_da('coperchio', (-a + 0.01, y0 + 0.01, 1.004), (a - 0.01, y1 - 0.01, 1.05), 'plastica_bianca', smussa=0.012))
    q.append(C.box_da('alimentatore', (-a + 0.03, y0 + 0.12, 1.05), (a - 0.12, y1 - 0.03, 1.12), 'plastica_grigia', smussa=0.012))
    q.append(C.box('vassoio', (0.36, 0.3, 0.012), (-0.06, 0.06, 1.15), 'plastica_bianca', smussa=0.004, rot=(math.radians(10), 0, 0)))
    q.append(C.box('originali', (0.3, 0.27, 0.01), (-0.06, 0.06, 1.162), 'carta', smussa=0, rot=(math.radians(10), 0, 0)))
    q.append(C.box_da('presa_coperchio', (-0.1, y0 + 0.0, 1.02), (0.1, y0 + 0.012, 1.04), 'plastica_grigia', smussa=0.005))
    coperchio = C.unisci('F11_Coperchio', q, (0, y1 - 0.01, 1.004))
    C.figlio(coperchio, stampante)
    return stampante, coperchio, cassetti, sportello


# ---------------------------------------------------------------- plastificatrice
def _plastificatrice():
    p = []
    p.append(C.box_da('corpo', (-0.22, -0.08, 0.0), (0.22, 0.08, 0.075), 'plastica_grigia', smussa=0.03, seg=3))
    p.append(C.box_da('coperchio', (-0.2, -0.07, 0.07), (0.2, 0.06, 0.1), 'plastica_bianca', smussa=0.025, seg=3))
    p.append(C.box_da('fessura', (-0.15, -0.084, 0.035), (0.15, -0.075, 0.045), 'plastica_nera', smussa=0.002, seg=1))
    p.append(C.box_da('fessura_retro', (-0.15, 0.075, 0.07), (0.15, 0.084, 0.08), 'plastica_nera', smussa=0.002, seg=1))
    p.append(C.sfera('led_acceso', 0.007, (0.16, -0.02, 0.1), 'led_rosso', seg=8))
    p.append(C.sfera('led_pronta', 0.007, (0.18, -0.02, 0.1), 'led_verde', seg=8))
    p.append(C.box('interruttore', (0.03, 0.02, 0.012), (-0.16, -0.01, 0.102), 'plastica_nera', smussa=0.004, seg=1))
    # badge appena plastificato che esce davanti
    p.append(C.box_da('busta', (-0.06, -0.19, 0.038), (0.06, -0.075, 0.042), 'f11_tasca', smussa=0, seg=1))
    p.append(C.box_da('badge', (-0.045, -0.175, 0.0385), (0.045, -0.09, 0.0415), 'plastica_bianca', smussa=0, seg=1))
    p.append(C.box_da('badge_fascia', (-0.045, -0.175, 0.0417), (0.045, -0.155, 0.0419), 'plastica_arancio', smussa=0, seg=1))
    p.append(C.box_da('badge_foto', (-0.035, -0.145, 0.0417), (-0.008, -0.11, 0.0419), 'cartella_azzurra', smussa=0, seg=1))
    p.append(C.box_da('badge_nome', (0.0, -0.13, 0.0417), (0.035, -0.12, 0.0419), 'inchiostro', smussa=0, seg=1))
    # cavo che esce dal retro
    p.append(C.tubo('cavo', [(0.18, 0.08, 0.02), (0.2, 0.14, 0.01), (0.28, 0.18, 0.006)], 0.005, 'plastica_nera', seg=6))
    return C.unisci('F11_Plastificatrice', p, (0, 0, 0))


# ---------------------------------------------------------------- rastrelliera dei badge
def _badge(i, x, z, fascia):
    """Badge bianco con la fascia colorata, la foto e la clip in alto; (x, z) è il centro."""
    y = -0.034
    q = [C.box('tessera', (0.075, 0.004, 0.11), (x, y, z), 'plastica_bianca', smussa=0.004, seg=1),
         C.box('fascia', (0.075, 0.002, 0.022), (x, y - 0.0025, z + 0.044), fascia, smussa=0),
         C.box('foto', (0.03, 0.002, 0.036), (x - 0.017, y - 0.0025, z + 0.005), 'cartella_azzurra', smussa=0),
         C.box('nome', (0.026, 0.002, 0.008), (x + 0.019, y - 0.0025, z + 0.012), 'inchiostro', smussa=0),
         C.box('nome2', (0.026, 0.002, 0.006), (x + 0.019, y - 0.0025, z - 0.004), 'stoffa_grigia', smussa=0),
         C.box('codice', (0.055, 0.002, 0.012), (x, y - 0.0025, z - 0.035), 'inchiostro', smussa=0),
         C.box('clip', (0.02, 0.008, 0.025), (x, y, z + 0.066), 'ferro_medio', smussa=0.003, seg=1)]
    return C.unisci(f'F11_Badge_{i:02d}', q, (x, y, z))


def _rastrelliera():
    p = []
    W, H = 1.0, 0.72
    a, h = W / 2, H / 2
    p.append(C.box_da('pannello', (-a, -0.02, -h), (a, 0, h), 'plastica_grigia', smussa=0.012))
    p.append(C.box_da('intestazione', (-0.3, -0.026, h - 0.1), (0.3, -0.02, h - 0.03), 'blu_agenti', smussa=0.006))
    p.append(scritta('scritta', 'BADGE PERSONALE', 0.04, (0, -0.0285, h - 0.065), DAVANTI, 'bianco_smalto'))
    badge = []
    z0 = h - 0.2
    for r in range(BR):
        z = z0 - r * BPZ
        # mensolina con la fila di tasche trasparenti
        p.append(C.box_da(f'mensola{r}', (-a + 0.04, -0.045, z - 0.075), (a - 0.04, -0.02, z - 0.062), 'plastica_bianca', smussa=0.004))
        for c in range(BC):
            i = r * BC + c + 1
            x = -BPX * (BC - 1) / 2 + c * BPX
            p.append(C.box_da(f'gancio{i}', (x - 0.006, -0.03, z + 0.07), (x + 0.006, -0.02, z + 0.085), 'ferro_scuro', smussa=0, seg=1))
            p.append(C.box_da(f'tasca{i}', (x - 0.05, -0.042, z - 0.062), (x + 0.05, -0.038, z - 0.0), 'f11_tasca', smussa=0, seg=1))
            badge.append(_badge(i, x, z, FASCE[(c + r) % 3]))
    rast = C.unisci('F11_Rastrelliera', p, (0, 0, 0))
    for b in badge:
        C.figlio(b, rast)
    return rast, badge


# ---------------------------------------------------------------- armadio d'ufficio
def _armadio():
    p = []
    a, y0, y1 = AW / 2, -AD / 2, AD / 2
    t = 0.02
    p.append(C.box_da('zoccolo', (-a + 0.02, y0 + 0.03, 0), (a - 0.02, y1 - 0.01, 0.06), 'ferro_scuro', smussa=0.008))
    for nome, q0, q1 in (('fianco_sx', (-a, y0, 0.06), (-a + t, y1, AH)), ('fianco_dx', (a - t, y0, 0.06), (a, y1, AH)),
                         ('cielo', (-a, y0, AH - t), (a, y1, AH)), ('fondo', (-a, y0, 0.06), (a, y1, 0.06 + t)), ('retro', (-a, y1 - t, 0.06), (a, y1, AH))):
        p.append(C.box_da(nome, q0, q1, 'grigio_armadio', smussa=0.01))
    cols = ['cartella_azzurra', 'cartella_gialla', 'cartella_rossa', 'cartone', 'stoffa_verde']
    for k, z in enumerate((0.48, 0.9, 1.32, 1.72)):
        p.append(C.box_da(f'ripiano{k}', (-a + t, y0 + 0.03, z - 0.02), (a - t, y1 - t, z), 'grigio_armadio', smussa=0.004))
    for k, z in enumerate((0.08, 0.48, 0.9, 1.32)):
        if k == 0:
            # risme di carta in basso
            for j in range(4):
                p.append(C.box_da(f'risma{j}', (-a + 0.05 + j * 0.23, y0 + 0.06, z), (-a + 0.26 + j * 0.23, y0 + 0.36, z + 0.18 - (j % 2) * 0.06), 'carta', smussa=0.006, seg=1))
                p.append(C.box_da(f'risma_fascia{j}', (-a + 0.05 + j * 0.23, y0 + 0.058, z + 0.05), (-a + 0.26 + j * 0.23, y0 + 0.062, z + 0.08), 'plastica_blu', smussa=0, seg=1))
            continue
        x = -a + 0.04
        j = 0
        while x < a - 0.12:
            w = 0.075 if (j + k) % 3 else 0.06
            p.append(C.box_da(f'faldone{k}{j}', (x, y0 + 0.05, z), (x + w - 0.004, y1 - 0.05, z + 0.32), cols[(j * 2 + k) % 5], smussa=0.006, seg=1))
            p.append(C.box_da(f'etichetta{k}{j}', (x + 0.01, y0 + 0.046, z + 0.15), (x + w - 0.014, y0 + 0.05, z + 0.27), 'carta', smussa=0, seg=1))
            x += w
            j += 1
    p.append(C.box_da('scatola', (-0.3, y0 + 0.06, 1.72), (0.1, y1 - 0.04, 1.95), 'cartone', smussa=0.008))
    armadio = C.unisci('F11_Armadio', p, (0, 0, 0))

    ante = []
    for s in (-1, 1):
        px, py = s * (a - 0.004), y0 - 0.012
        xa, xb = sorted((s * (a - 0.004), s * 0.003))
        q = [C.box_da('anta', (xa, y0 - 0.022, 0.065), (xb, y0 - 0.002, AH - 0.005), 'grigio_armadio', smussa=0.008)]
        xm = s * 0.05
        q.append(C.box_da('maniglia', (xm - 0.012, y0 - 0.05, 0.95), (xm + 0.012, y0 - 0.022, 1.15), 'ferro_scuro', smussa=0.008))
        if s > 0:
            q.append(C.cil('serratura', 0.012, 0.01, (xm + 0.0, y0 - 0.026, 1.22), 'ottone', asse='Y', seg=10))
        q.append(C.box_da('portaetichetta', ((xa + xb) / 2 - 0.08, y0 - 0.026, 1.55), ((xa + xb) / 2 + 0.08, y0 - 0.022, 1.63), 'targhetta', smussa=0.003))
        for z in (0.25, 1.8):
            q.append(C.cil(f'cerniera{z}', 0.01, 0.07, (px, py, z), 'ferro_medio', seg=8))
        anta = C.unisci('F11_AntaSx' if s < 0 else 'F11_AntaDx', q, (px, py, 0))
        C.figlio(anta, armadio)
        ante.append(anta)
    return armadio, ante


def costruisci(contorno=True):
    C.collezione('F11 Stampante e badge')
    stampante, coperchio, cassetti, sportello = _stampante()
    plast = _plastificatrice()
    rast, badge = _rastrelliera()
    armadio, ante = _armadio()

    cont = []
    if contorno:
        cont = C.plastico(-2.0, -1.5, 2.1, 0.5, muri=('N', 'W'), alto=2.4)
        # tavolino d'appoggio per la plastificatrice (solo anteprima)
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('tavolino_piano', (0.25, -0.05, 0.7), (0.95, 0.45, 0.73), 'plastica_bianca', smussa=0.008))
        for x in (0.29, 0.91):
            for y in (-0.01, 0.41):
                cont.append(C.box_da(f'tavolino_gamba{x}{y}', (x - 0.02, y - 0.02, 0), (x + 0.02, y + 0.02, 0.7), 'ferro_medio', smussa=0.006))

    def posa(aperto=False):
        def f():
            armadio.location = (-1.4, 0.27, 0)
            ante[1].rotation_euler.z = math.radians(105)
            ante[0].rotation_euler.z = math.radians(-100 if aperto else 0)
            rast.location = (-0.3, 0.5, 1.5)
            badge[7].hide_render = True              # un badge preso
            plast.location = (0.6, 0.18, 0.73)
            stampante.location = (1.6, 0.15, 0)
            coperchio.rotation_euler.x = math.radians(-35)
            cassetti[1].location.y = -PD / 2 - 0.006 - (0.3 if aperto else 0)
            sportello.rotation_euler.x = math.radians(88 if aperto else 0)
        return f

    figli_st = [coperchio, sportello] + cassetti
    return {
        'nome': NOME, 'radici': [stampante, plast, rast, armadio], 'contorno': cont,
        'pezzi': {'coperchio': coperchio, 'anta_sx': ante[0], 'anta_dx': ante[1], 'sportello_toner': sportello,
                  **{f'cassetto_carta_{i + 1}': c for i, c in enumerate(cassetti)}, **{f'badge_{i + 1:02d}': b for i, b in enumerate(badge)}},
        'viste': [dict(nome='', azimut=26, quota=20, lente=50, posa=posa(), inquadra=[stampante, rast, armadio, plast] + cont, margine=0.95, lato=(1200, 1050)),
                  dict(nome='badge', azimut=16, quota=12, lente=50, posa=posa(), inquadra=[rast, plast], margine=0.9, lato=(1100, 1000)),
                  dict(nome='aperto', azimut=28, quota=16, lente=50, posa=posa(True), inquadra=[stampante] + figli_st, margine=0.9, lato=(1000, 1100))],
    }
