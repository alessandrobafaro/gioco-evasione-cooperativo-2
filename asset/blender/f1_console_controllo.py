# F1 · Console della sala controllo con la pulsantiera dei cancelli (primo piano, testata est dell'Ala A).
# Ingombro dalla pianta: 5,00 × 0,90 m, piano di lavoro a 76 cm. Davanti (-Y) siede l'operatore; il retro (+Y)
# va verso il vetro blindato sulla bussola. Al centro un leggio inclinato con otto pulsanti grandi, uno per cancello,
# numerati; dietro, la piantina luminosa dell'istituto con un LED per ogni cancello. Ai lati due monitor con le
# tastiere, il microfono a collo d'oca, il selettore a chiave e il fungo rosso di emergenza.
#
# Oggetti per il gioco:
#   F1_Console        origine a terra al centro dell'ingombro
#   F1_Pulsante_1…8   figli della console, origine al centro della base del pulsante; sono ruotati come il leggio
#                     (20° su X), così il loro asse Z locale è la normale del leggio: si premono traslando di
#                     -0,012 m lungo Z locale. Numerati da sinistra a destra come i LED della piantina.
#   F1_Sportello_1, _2  figli della console: gli sportelli dei due vani alle estremità (1 a sinistra, 2 a destra), con il
#                     perno sull'asse delle cerniere (orlo di dietro, dalla parte opposta alla maniglia: la 1 a sinistra, la 2
#                     a destra), a z = 0. Si aprono su Z: la 1 da 0 a -100°, la 2 da 0 a +100°. Nel vano di sinistra il
#                     computer e il gruppo di continuità, in quello di destra un ripiano con tre faldoni e una scatola.
import math
import bpy, bmesh
from mathutils import Vector, Matrix
import comune as C

NOME = 'F1-console-controllo'
L, P = 5.0, 0.9            # lunghezza (X) e profondità (Y)
ZP = 0.76                  # piano di lavoro
TH = math.radians(20)      # inclinazione del leggio dei pulsanti
XL = 1.18                  # mezza larghezza del leggio
Y0, Y1 = -0.14, 0.18       # leggio: orlo davanti e orlo dietro (in pianta)
ZB = ZP + 0.025            # quota dell'orlo davanti del leggio
ZM = ZB + (Y1 - Y0) * math.tan(TH)   # mensola dietro il leggio
# cancelli dell'istituto (coordinate di pianta, m): servono per i LED della piantina
CANCELLI = [(13, 6), (11.8, 12), (10.6, 15.9), (8.4, 35.2), (41, 35.2), (46, 35.2), (42.2, 12), (41, 6)]
APERTI = (3, 6)            # cancelli con il LED verde nell'anteprima (gli altri rossi)

C.colori({
    'f1_piantina': ('#4F93B8', 0.30, 0.9),
    'f1_cortile':  ('#20303F', 0.30, 0.2),
    'f1_immagine': ('#3D7F94', 0.20, 0.8),
})


# ---------------------------------------------------------------- attrezzi di questo file
def prisma(nome, profilo, x0, x1, mat, smussa=0.01, seg=2):
    """Solido a sezione costante: profilo [(y, z), ...] nel piano YZ, tirato lungo X da x0 a x1."""
    bm = bmesh.new()
    a = [bm.verts.new((x0, y, z)) for y, z in profilo]
    b = [bm.verts.new((x1, y, z)) for y, z in profilo]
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


def piano(origine, alfa):
    """Riferimento su un pannello ruotato di alfa attorno a X: p(x, s, h) con s in salita sul pannello e h sulla normale."""
    o = Vector(origine)
    v = Vector((0, math.cos(alfa), math.sin(alfa)))
    n = Vector((0, -math.sin(alfa), math.cos(alfa)))
    return lambda x, s, h=0.0: tuple(o + Vector((x, 0, 0)) + v * s + n * h)


def schermo_tvcc(nome, cx, cy, cz, w, h, parti, col=2, righe=2):
    """Faccia di un monitor (verso -Y) divisa in riquadri, ognuno con una inquadratura stilizzata di corridoio."""
    parti.append(C.box(f'{nome}_vetro', (w, 0.006, h), (cx, cy, cz), 'schermo_acceso', smussa=0))
    cw, ch = w / col, h / righe
    for i in range(col):
        for j in range(righe):
            x = cx - w / 2 + cw * (i + 0.5)
            z = cz - h / 2 + ch * (j + 0.5)
            # pavimento in fondo al riquadro e una porta al centro
            parti.append(C.box(f'{nome}_pav{i}{j}', (cw * 0.86, 0.004, ch * 0.3), (x, cy - 0.004, z - ch * 0.3), 'f1_immagine', smussa=0))
            parti.append(C.box(f'{nome}_porta{i}{j}', (cw * 0.16, 0.004, ch * 0.42), (x + cw * (0.18 if (i + j) % 2 else -0.2), cy - 0.004, z + ch * 0.06), 'f1_immagine', smussa=0))
    for i in range(1, col):
        parti.append(C.box(f'{nome}_divv{i}', (0.008, 0.008, h), (cx - w / 2 + cw * i, cy - 0.003, cz), 'plastica_nera', smussa=0))
    for j in range(1, righe):
        parti.append(C.box(f'{nome}_divo{j}', (w, 0.008, 0.008), (cx, cy - 0.003, cz - h / 2 + ch * j), 'plastica_nera', smussa=0))


def buca_viva(ob, nome, dim, loc):
    """Foro passante dopo lo smusso: gli orli restano vivi (dentro i vani non si vedono) e costano poco."""
    t = C.buca(ob, nome, dim, loc)
    ob.modifiers.move(0, len(ob.modifiers) - 1)
    return t


def ruota_locale(ob, alfa):
    """Ruota l'oggetto di alfa su X lasciando la mesh dov'è: l'asse Z locale diventa la normale del pannello."""
    ob.data.transform(Matrix.Rotation(-alfa, 4, 'X'))
    ob.rotation_euler = (alfa, 0, 0)


# ---------------------------------------------------------------- pezzi
def _console(p):
    a = L / 2
    # mobile: dorso sotto il piano (spazio per le ginocchia davanti) e due vani chiusi alle estremità
    p.append(C.box_da('zoccolo_dorso', (-1.9, 0.14, 0), (1.9, 0.43, 0.08), 'gomma_nera', smussa=0.01))
    p.append(C.box_da('dorso', (-1.9, 0.12, 0.08), (1.9, 0.45, ZP - 0.04), 'grigio_armadio', smussa=0.015))
    for k in range(6):
        x = -1.5 + k * 0.6
        p.append(C.box_da(f'griglia{k}', (x - 0.16, 0.112, 0.36), (x + 0.16, 0.12, 0.40), 'ferro_scuro', smussa=0.003, seg=1))
    sportelli = []
    for s in (-1, 1):
        x0, x1 = sorted((s * 1.9, s * (a - 0.02)))
        p.append(C.box_da(f'zoccolo{s}', (x0 + 0.02, -0.41, 0), (x1 - 0.02, 0.43, 0.08), 'gomma_nera', smussa=0.01))
        xc = (x0 + x1) / 2
        # vano chiuso dallo sportello: foro passante, chiuso dietro dal fondo; dentro il computer o un ripiano coi manuali
        vano = C.box_da(f'vano{s}', (x0, -0.44, 0.08), (x1, 0.45, ZP - 0.04), 'grigio_armadio', smussa=0.015)
        buca_viva(vano, f'interno{s}', (0.46, 1.0, 0.5), (xc, 0, 0.4))
        p.append(vano)
        p.append(C.box_da(f'fondo_vano{s}', (xc - 0.23, 0.41, 0.15), (xc + 0.23, 0.435, 0.65), 'ferro_scuro', smussa=0, seg=1))
        if s < 0:
            p.append(C.box_da('computer', (xc - 0.2, -0.22, 0.15), (xc - 0.02, 0.3, 0.57), 'plastica_nera', smussa=0.012, seg=1))
            p.append(C.box_da('computer_lettore', (xc - 0.18, -0.224, 0.49), (xc - 0.04, -0.22, 0.52), 'ferro_scuro', smussa=0, seg=1))
            p.append(C.sfera('computer_led', 0.008, (xc - 0.11, -0.222, 0.45), 'led_verde', seg=6, scala=(1, 0.5, 1)))
            p.append(C.box_da('gruppo_continuita', (xc + 0.03, -0.1, 0.15), (xc + 0.2, 0.3, 0.33), 'plastica_grigia', smussa=0.01, seg=1))
        else:
            p.append(C.box_da('ripiano_vano', (xc - 0.23, -0.4, 0.39), (xc + 0.23, 0.41, 0.41), 'grigio_armadio', smussa=0, seg=1))
            for k, (mat, w) in enumerate((('cartella_rossa', 0.07), ('cartella_azzurra', 0.07), ('cartella_gialla', 0.06))):
                xf = xc - 0.2 + k * 0.08
                p.append(C.box_da(f'faldone{k}', (xf, -0.3, 0.41), (xf + w, 0.0, 0.63), mat, smussa=0.006, seg=1))
                p.append(C.box_da(f'etichetta{k}', (xf + 0.012, -0.304, 0.48), (xf + w - 0.012, -0.3, 0.58), 'carta', smussa=0, seg=1))
            p.append(C.box_da('scatola_vano', (xc - 0.15, -0.25, 0.15), (xc + 0.15, 0.15, 0.3), 'cartone', smussa=0.008, seg=1))
        # lo sportello, a parte: cerniere dalla parte opposta alla maniglia, sull'orlo di dietro
        q = [C.box_da('sportello', (xc - 0.25, -0.452, 0.13), (xc + 0.25, -0.44, ZP - 0.09), 'plastica_grigia', smussa=0.006)]
        for k in range(4):
            z = 0.52 + k * 0.035
            q.append(C.box_da(f'feritoia{k}', (xc - 0.15, -0.456, z), (xc + 0.15, -0.451, z + 0.012), 'ferro_scuro', smussa=0.002, seg=1))
        q.append(C.box_da('maniglia', (xc - s * 0.2 - 0.015, -0.47, 0.34), (xc - s * 0.2 + 0.015, -0.452, 0.46), 'ferro_scuro', smussa=0.006))
        sportelli.append(C.unisci(f'F1_Sportello_{(s + 3) // 2}', q, (xc + s * 0.25, -0.44, 0)))
    # piano di lavoro con il bordo in gomma
    p.append(C.box_da('piano', (-a - 0.02, -0.46, ZP - 0.04), (a + 0.02, P / 2 + 0.02, ZP), 'plastica_grigia', smussa=0.012))
    p.append(C.cil('bordo', 0.024, L + 0.04, (0, -0.462, ZP - 0.02), 'gomma_nera', asse='X', smussa=0.006))
    # leggio inclinato con la mensola dietro (sezione costante)
    p.append(prisma('leggio', [(Y0, ZP - 0.01), (Y0, ZB), (Y1, ZM), (P / 2, ZM), (P / 2, ZP - 0.01)], -XL, XL, 'ferro_scuro', smussa=0.012))
    return sportelli


def _pulsantiera(p, console_parti):
    """Pulsanti dei cancelli (oggetti a parte), con base, targhetta numerata e LED; fungo di emergenza e chiave."""
    q = piano((0, Y0, ZB), TH)
    rot = (TH, 0, 0)
    pulsanti = []
    for i in range(8):
        x = -0.7 + i * 0.2
        base = C.cil(f'base{i}', 0.05, 0.016, q(x, 0.1, 0.008), 'ferro_medio', smussa=0.004, seg=12)
        base.rotation_euler = rot
        console_parti.append(base)
        console_parti.append(C.box(f'targa{i}', (0.1, 0.07, 0.006), q(x, 0.218, 0.003), 'targhetta', smussa=0.005, seg=1, rot=rot))
        console_parti.append(scritta(f'num{i}', str(i + 1), 0.06, q(x, 0.218, 0.0075), rot, 'inchiostro'))
        console_parti.append(C.sfera(f'led{i}', 0.012, q(x, 0.302, 0.002), 'led_verde' if i + 1 in APERTI else 'led_rosso', seg=6, scala=(1, 1, 0.7)))
        # il pulsante: fungo verde con la ghiera
        b = []
        cap = C.cil(f'cap{i}', 0.04, 0.028, q(x, 0.1, 0.016 + 0.014), 'plastica_verde', smussa=0.009, seg=16)
        cap.rotation_euler = rot
        b.append(cap)
        pul = C.unisci(f'F1_Pulsante_{i + 1}', b, q(x, 0.1, 0.016))
        ruota_locale(pul, TH)
        pulsanti.append(pul)
    # fungo rosso di emergenza su base gialla
    xe = 0.97
    console_parti.append(C.box('base_emergenza', (0.15, 0.15, 0.02), q(xe, 0.15, 0.01), 'giallo_sicurezza', smussa=0.008, rot=rot))
    for nome, r, h, z, mat in (('collo_emerg', 0.025, 0.03, 0.035, 'ferro_medio'), ('fungo', 0.05, 0.03, 0.06, 'plastica_rossa')):
        o = C.cil(nome, r, h, q(xe, 0.15, z), mat, smussa=0.01 if nome == 'fungo' else 0.004, seg=16)
        o.rotation_euler = rot
        console_parti.append(o)
    # selettore a chiave dall'altra parte
    xk = -0.97
    console_parti.append(C.box('base_chiave', (0.13, 0.13, 0.012), q(xk, 0.15, 0.006), 'ferro_medio', smussa=0.006, rot=rot))
    o = C.cil('cilindro_chiave', 0.03, 0.03, q(xk, 0.15, 0.025), 'ottone', smussa=0.006, seg=14)
    o.rotation_euler = rot
    console_parti.append(o)
    console_parti.append(C.box('chiave_selettore', (0.012, 0.05, 0.05), q(xk, 0.15, 0.06), 'ottone', smussa=0.004, rot=rot))
    console_parti.append(C.cil('testa_chiave', 0.024, 0.01, q(xk, 0.15, 0.095), 'ottone', asse='X', smussa=0.003))
    return pulsanti


def _piantina(p):
    """Piantina luminosa dell'istituto su un pannello appena inclinato all'indietro, con un LED per cancello."""
    fi = math.radians(8)
    alfa = math.pi / 2 - fi
    zc = ZM + 0.38
    q = piano((0, 0.33, zc), alfa)
    rot = (alfa, 0, 0)
    W, H = 1.04, 0.72
    p.append(C.box('pannello', (W, H, 0.06), q(0, 0, -0.03), 'ferro_scuro', smussa=0.014, seg=3, rot=rot))
    p.append(C.box('fondo_mappa', (W - 0.08, H - 0.1, 0.006), q(0, 0.01, 0.002), 'schermo', smussa=0.002, rot=rot))
    for s in (-1, 1):
        p.append(C.box_da(f'piede_pannello{s}', (s * 0.36 - 0.05, 0.3, ZM - 0.01), (s * 0.36 + 0.05, 0.42, ZM + 0.05), 'ferro_scuro', smussa=0.01))
    # le quattro ali attorno al cortile (pianta 54 × 44 m)
    k = 0.0125
    def m(x, y):
        return (x - 27) * k, (22 - y) * k + 0.01
    ali = [(0, 0, 54, 12), (0, 34, 54, 44), (0, 12, 13, 34), (41, 12, 54, 34)]
    for i, (x0, y0, x1, y1) in enumerate(ali):
        (u0, s1), (u1, s0) = m(x0, y0), m(x1, y1)
        g = 0.004
        p.append(C.box(f'ala{i}', (u1 - u0 - 2 * g, s1 - s0 - 2 * g, 0.004), q((u0 + u1) / 2, (s0 + s1) / 2, 0.006), 'f1_piantina', smussa=0, rot=rot))
    # celle dell'Ala A e del lato sud
    for xc in (13, 16.5, 20, 23.5, 27, 30.5, 34, 37.5, 41):
        for (ya, yb) in ((0, 12), (34, 44)):
            u, s0 = m(xc, yb)
            _, s1 = m(xc, ya)
            p.append(C.box(f'cella{xc}{ya}', (0.004, s1 - s0 - 0.01, 0.003), q(u, (s0 + s1) / 2, 0.009), 'f1_cortile', smussa=0, rot=rot))
    for i, (x, y) in enumerate(CANCELLI):
        u, s = m(x, y)
        mat = 'led_verde' if i + 1 in APERTI else 'led_rosso'
        p.append(C.sfera(f'led_mappa{i}', 0.016, q(u, s, 0.01), mat, seg=6, scala=(1, 1, 0.6)))


def _monitor(p, x):
    """Monitor da tavolo con quattro inquadrature, tastiera e mouse davanti."""
    y = 0.17
    p.append(C.box('mon_base' + str(x), (0.24, 0.17, 0.016), (x, y, ZP + 0.008), 'plastica_nera', smussa=0.006))
    p.append(C.box('mon_collo' + str(x), (0.06, 0.035, 0.2), (x, y + 0.02, ZP + 0.11), 'plastica_nera', smussa=0.01))
    zc = ZP + 0.34
    p.append(C.box('mon_cassa' + str(x), (0.64, 0.045, 0.42), (x, y, zc), 'plastica_nera', smussa=0.012, seg=3))
    schermo_tvcc('mon' + str(x), x, y - 0.024, zc + 0.005, 0.58, 0.35, p)
    p.append(C.box('tastiera' + str(x), (0.46, 0.16, 0.022), (x, -0.28, ZP + 0.011), 'plastica_nera', smussa=0.007))
    p.append(C.box('tasti' + str(x), (0.42, 0.12, 0.008), (x, -0.28, ZP + 0.024), 'plastica_grigia', smussa=0.003))
    p.append(C.sfera('mouse' + str(x), 0.03, (x + 0.33, -0.27, ZP + 0.008), 'plastica_nera', seg=10, scala=(0.7, 1.1, 0.5)))


def _microfono(p):
    x, y = -1.36, 0.05
    p.append(C.cil('mic_base', 0.06, 0.03, (x, y, ZP + 0.015), 'plastica_nera', smussa=0.01, seg=14))
    p.append(C.cil('mic_tasto', 0.018, 0.012, (x + 0.025, y - 0.03, ZP + 0.032), 'plastica_rossa', smussa=0.004, seg=10))
    p.append(C.tubo('mic_collo', [(x, y, ZP + 0.03), (x, y, ZP + 0.18), (x + 0.03, y - 0.06, ZP + 0.3), (x + 0.06, y - 0.16, ZP + 0.33)], 0.009, 'ferro_scuro', seg=6))
    p.append(C.tubo('mic_testa', [(x + 0.06, y - 0.155, ZP + 0.33), (x + 0.07, y - 0.21, ZP + 0.325)], 0.02, 'plastica_nera'))


def costruisci(contorno=True):
    C.collezione('F1 Console sala controllo')
    p = []
    sportelli = _console(p)
    pulsanti = _pulsantiera(p, p)
    _piantina(p)
    for x in (-1.82, 1.82):
        _monitor(p, x)
    _microfono(p)
    console = C.unisci('F1_Console', p, (0, 0, 0))
    for b in pulsanti + sportelli:
        C.figlio(b, console)

    cont = []
    if contorno:
        cont = C.plastico(-2.75, -1.55, 2.75, 0.62, muri=('N', 'W'), alto=2.4)
    # sagoma invisibile che inquadra il leggio e la piantina, per la seconda vista
    C.collezione('Anteprima (non si esporta)')
    cornice = C.box_da('cornice_pulsantiera', (-1.2, -0.45, ZP - 0.02), (1.2, 0.4, 1.62), 'pavimento', smussa=0)
    cornice.hide_render = True
    # e un'altra attorno al vano di destra, per la vista con gli sportelli aperti
    cornice_vano = C.box_da('cornice_vano', (1.1, -1.05, 0), (L / 2 + 0.05, 0.45, 1.36), 'pavimento', smussa=0)
    cornice_vano.hide_render = True

    riposo = pulsanti[2].location.copy()

    def posa(aperti=False):
        def f():
            pulsanti[2].location = riposo + Vector((0, math.sin(TH), -math.cos(TH))) * 0.012     # il 3 è premuto
            for s, sp in zip((-1, 1), sportelli):
                sp.rotation_euler.z = math.radians(s * 100 if aperti else 0)
        return f

    return {
        'nome': NOME, 'radici': [console], 'contorno': cont,
        'pezzi': {**{f'pulsante_{i + 1}': b for i, b in enumerate(pulsanti)}, 'sportello_1': sportelli[0], 'sportello_2': sportelli[1]},
        'viste': [dict(nome='', azimut=24, quota=24, lente=50, posa=posa(), inquadra=[console] + cont, margine=0.95, lato=(1400, 950)),
                  dict(nome='pulsantiera', azimut=14, quota=30, lente=50, posa=posa(), inquadra=[cornice], margine=0.97, lato=(1200, 900)),
                  dict(nome='aperto', azimut=28, quota=14, lente=50, posa=posa(True), inquadra=[cornice_vano], margine=0.97, lato=(1100, 900))],
    }
