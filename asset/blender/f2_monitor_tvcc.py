# F2 · Parete dei monitor TVCC e rack del registratore (primo piano, stanza dei monitor accanto alla sala controllo).
# Dalla pianta: parete di monitor 4,80 × 0,30 m contro il muro; rack 0,60 × 1,10 m (qui 0,60 × 1,00 × 2,00 m).
# La parete: mobile basso con quattro ante e otto schermi da 1,12 × 0,66 m su due file, ognuno con la sua
# inquadratura stilizzata (corridoio, cancello, cortile, scala), la scritta CAM e il pallino rosso REC.
# Lo schermo della CAM 06 è nero, "NO SEGNALE": una telecamera spenta. Il rack: anta a vetri, gruppo di continuità,
# disco, due registratori con il display REC, il pannello delle prese con i cavi colorati e lo switch.
#
# Oggetti per il gioco:
#   F2_PareteMonitor   origine a terra al centro dell'ingombro, retro contro il muro (+Y)
#   F2_Anta_1…4        figlie della parete, le ante a ribalta del mobile basso (da sinistra): perno sull'orlo basso,
#                      dietro (z = 0,11, y = -0,15), al centro dell'anta; si aprono ruotando su X da 0 a +90° (cadono
#                      in avanti, verso -Y). Dietro, quattro vani con un ripiano: faldoni, la scatola di una telecamera di
#                      ricambio, un rotolo di cavo, le custodie dei dischi
#   F2_Rack            origine a terra al centro dell'ingombro, davanti verso -Y
#   F2_AntaRack        figlia del rack, perno sull'asse delle cerniere (spigolo sinistro davanti);
#                      si apre ruotando su Z da 0 a -110°
import math
import bpy, bmesh
import comune as C

NOME = 'F2-monitor-tvcc'
LP, PP = 4.80, 0.30        # parete di monitor
ZS = 0.95                  # bordo basso della fila di schermi di sotto
SW, SH = 1.12, 0.66        # un monitor
RW, RP, RH = 0.60, 1.00, 2.00   # rack
PERNO = (-RW / 2 + 0.01, -RP / 2 - 0.01)

C.colori({
    'f2_scuro':  ('#3B8DA6', 0.20, 1.0),
    'f2_chiaro': ('#BDEEF8', 0.20, 1.2),
    'f2_sagoma': ('#24485A', 0.20, 0.4),
    'f2_terra':  ('#7FC9A0', 0.20, 1.0),
})


# ---------------------------------------------------------------- attrezzi di questo file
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


def poligono(nome, punti, y, mat):
    """Faccia piatta nel piano y, rivolta verso -Y: punti [(x, z), ...] (le figure dentro gli schermi)."""
    bm = bmesh.new()
    f = bm.faces.new([bm.verts.new((x, y, z)) for x, z in punti])
    bm.normal_update()
    if f.normal.y > 0:
        f.normal_flip()
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


DAVANTI = (math.pi / 2, 0, 0)      # rotazione delle scritte che guardano verso -Y
STRATO = 0.0024                    # distacco fra il vetro e i disegni, e fra un disegno e quello che ha sopra


def buca_viva(ob, nome, dim, loc):
    """Foro passante dopo lo smusso: gli orli restano vivi (dentro i vani non si vedono) e costano poco."""
    t = C.buca(ob, nome, dim, loc)
    ob.modifiers.move(0, len(ob.modifiers) - 1)
    return t


def inquadratura(tipo, nome, cx, y, cz, w, h, p):
    """Disegno stilizzato dentro uno schermo: (cx, cz) centro, y piano del vetro, w × h misure. Due strati, ognuno
    STRATO davanti a quello sotto: 2 mm dopo la scala, di fronte puliti fino a una ventina di metri."""
    y1, y2 = y - STRATO, y - 2 * STRATO
    def P(u, v):                    # coordinate dello schermo da -1 a 1
        return (cx + u * w / 2, cz + v * h / 2)
    if tipo == 'corridoio':
        p.append(poligono(nome + '_pav', [P(-1, -1), P(1, -1), P(0.18, -0.1), P(-0.18, -0.1)], y1, 'f2_scuro'))
        p.append(poligono(nome + '_mur_s', [P(-1, -1), P(-0.18, -0.1), P(-0.18, 0.5), P(-1, 1)], y1, 'f2_chiaro'))
        p.append(poligono(nome + '_porta', [P(-0.1, -0.1), P(0.1, -0.1), P(0.1, 0.35), P(-0.1, 0.35)], y1, 'f2_sagoma'))
        p.append(poligono(nome + '_omino', [P(0.32, -0.62), P(0.44, -0.62), P(0.44, -0.1), P(0.32, -0.1)], y2, 'f2_sagoma'))
        p.append(poligono(nome + '_testa', [P(0.34, -0.06), P(0.42, -0.06), P(0.42, 0.06), P(0.34, 0.06)], y2, 'f2_sagoma'))
    elif tipo == 'sbarre':
        p.append(poligono(nome + '_pav', [P(-1, -1), P(1, -1), P(1, -0.55), P(-1, -0.55)], y1, 'f2_scuro'))
        for k in range(6):
            u = -0.75 + k * 0.3
            p.append(poligono(nome + f'_sb{k}', [P(u - 0.05, -0.55), P(u + 0.05, -0.55), P(u + 0.05, 0.85), P(u - 0.05, 0.85)], y2, 'f2_sagoma'))
        p.append(poligono(nome + '_trav', [P(-0.95, 0.25), P(0.95, 0.25), P(0.95, 0.35), P(-0.95, 0.35)], y2, 'f2_sagoma'))
    elif tipo == 'cortile':
        p.append(poligono(nome + '_prato', [P(-1, -1), P(1, -1), P(1, -0.2), P(-1, -0.2)], y1, 'f2_terra'))
        p.append(poligono(nome + '_muro', [P(-1, -0.2), P(1, -0.2), P(1, 0.45), P(-1, 0.45)], y1, 'f2_chiaro'))
        for k, u in enumerate((-0.45, 0.1)):
            p.append(poligono(nome + f'_om{k}', [P(u, -0.62), P(u + 0.1, -0.62), P(u + 0.1, -0.15), P(u, -0.15)], y2, 'f2_sagoma'))
            p.append(poligono(nome + f'_te{k}', [P(u + 0.01, -0.11), P(u + 0.09, -0.11), P(u + 0.09, 0.01), P(u + 0.01, 0.01)], y2, 'f2_sagoma'))
    elif tipo == 'scala':
        pts = [P(-1, -1)]
        for k in range(6):
            u, v = -1 + k * 0.33, -1 + (k + 1) * 0.28
            pts += [P(u, v), P(u + 0.33, v)]
        pts += [P(1, -1)]
        p.append(poligono(nome + '_gradini', pts, y1, 'f2_scuro'))
        p.append(poligono(nome + '_corrimano', [P(-1, -0.35), P(0.9, 0.95), P(0.9, 1), P(-1, -0.28)], y2, 'f2_sagoma'))


def _monitor(i, cx, cz, tipo, p):
    yb = -PP / 2 + 0.02          # faccia davanti degli schermi
    p.append(C.box(f'cassa{i}', (SW, 0.06, SH), (cx, yb + 0.03, cz), 'plastica_nera', smussa=0.012, seg=2))
    w, h = SW - 0.06, SH - 0.06
    if tipo == 'spento':
        p.append(C.box(f'vetro{i}', (w, 0.006, h), (cx, yb, cz), 'schermo', smussa=0))
        p.append(scritta(f'nosegnale{i}', 'NO SEGNALE', 0.1, (cx, yb - 0.003 - STRATO, cz), DAVANTI, 'bianco_smalto'))
    else:
        p.append(C.box(f'vetro{i}', (w, 0.006, h), (cx, yb, cz), 'schermo_acceso', smussa=0))
        inquadratura(tipo, f'img{i}', cx, yb - 0.003, cz, w, h, p)
        p.append(C.sfera(f'rec{i}', 0.022, (cx + w / 2 - 0.06, yb - 0.006, cz + h / 2 - 0.055), 'led_rosso', seg=8, scala=(1, 0.4, 1)))
    # la scritta CAM sta sul vetro nero (schermo spento) o sopra il secondo strato del disegno (le sbarre)
    ycam = yb - 0.003 - (STRATO if tipo == 'spento' else 3 * STRATO)
    p.append(scritta(f'cam{i}', f'CAM 0{i + 1}', 0.065, (cx - w / 2 + 0.14, ycam, cz + h / 2 - 0.055), DAVANTI, 'bianco_smalto' if tipo == 'spento' else 'inchiostro'))


def _parete():
    p = []
    a, y0, y1 = LP / 2, -PP / 2, PP / 2
    # mobile basso con quattro vani (fori passanti chiusi dietro dal fondo, un ripiano ciascuno) e il piano;
    # le quattro ante a ribalta sono oggetti a parte
    p.append(C.box_da('zoccolo', (-a + 0.03, y0 + 0.03, 0), (a - 0.03, y1, 0.07), 'gomma_nera', smussa=0.01))
    mobile = C.box_da('mobile', (-a, y0, 0.07), (a, y1, 0.8), 'grigio_armadio', smussa=0.015)
    ante = []
    for k in range(4):
        x = -a + LP * (k + 0.5) / 4
        buca_viva(mobile, f'vano{k}', (1.1, 1.0, 0.61), (x, 0, 0.435))
        p.append(C.box_da(f'ripiano{k}', (x - 0.55, y0 + 0.02, 0.42), (x + 0.55, y1 - 0.03, 0.44), 'grigio_armadio', smussa=0, seg=1))
        q = [C.box_da('anta', (x - 0.57, y0 - 0.012, 0.11), (x + 0.57, y0, 0.76), 'plastica_grigia', smussa=0.006),
             C.box_da('maniglia', (x - 0.08, y0 - 0.03, 0.66), (x + 0.08, y0 - 0.012, 0.69), 'ferro_scuro', smussa=0.006)]
        ante.append(C.unisci(f'F2_Anta_{k + 1}', q, (x, y0, 0.11)))
    p.append(mobile)
    p.append(C.box_da('fondo', (-a + 0.03, y1 - 0.03, 0.12), (a - 0.03, y1 - 0.01, 0.75), 'grigio_armadio', smussa=0, seg=1))
    p.append(C.box_da('piano', (-a - 0.01, y0 - 0.02, 0.8), (a + 0.01, y1, 0.84), 'plastica_grigia', smussa=0.012))
    # dentro: faldoni dei registri, la scatola di una telecamera di ricambio, un rotolo di cavo, custodie dei dischi
    for k, mat in enumerate(('cartella_azzurra', 'cartella_rossa', 'cartella_azzurra')):
        xf = -2.3 + k * 0.085
        p.append(C.box_da(f'faldone{k}', (xf, y0 + 0.05, 0.44), (xf + 0.075, y1 - 0.05, 0.72), mat, smussa=0.006, seg=1))
        p.append(C.box_da(f'etichetta{k}', (xf + 0.012, y0 + 0.046, 0.52), (xf + 0.063, y0 + 0.05, 0.64), 'carta', smussa=0, seg=1))
    p.append(C.box_da('scatola_cam', (-0.95, y0 + 0.04, 0.13), (-0.55, y1 - 0.05, 0.33), 'cartone', smussa=0.008, seg=1))
    p.append(C.box_da('scatola_cam_etichetta', (-0.85, y0 + 0.036, 0.2), (-0.65, y0 + 0.04, 0.27), 'carta', smussa=0, seg=1))
    p.append(C._oggetto('cavo_rotolo', C._toro(0.1, 0.025, 12, 6), 'plastica_blu', (0.45, -0.01, 0.465), (0, 0, 0), 0, 1))
    for k in range(4):
        p.append(C.box_da(f'custodia{k}', (1.3 + k * 0.02, y0 + 0.06, 0.13), (1.316 + k * 0.02, y0 + 0.2, 0.32), 'plastica_nera', smussa=0, seg=1))
    # telaio dietro gli schermi
    for x in (-1.7, 0, 1.7):
        p.append(C.box_da(f'montante{x}', (x - 0.04, y1 - 0.1, 0.84), (x + 0.04, y1 - 0.02, ZS + 2 * SH - 0.02), 'ferro_scuro', smussa=0.01))
    p.append(C.box_da('traversa', (-2.2, y1 - 0.1, ZS + 2 * SH - 0.1), (2.2, y1 - 0.02, ZS + 2 * SH - 0.02), 'ferro_scuro', smussa=0.01))
    # otto schermi su due file
    tipi = ['corridoio', 'sbarre', 'cortile', 'scala', 'sbarre', 'spento', 'corridoio', 'sbarre']
    for r in range(2):
        for c in range(4):
            i = r * 4 + c
            cx = -1.5 * (SW + 0.02) + c * (SW + 0.02)
            cz = ZS + SH / 2 + (1 - r) * (SH + 0.02)
            _monitor(i, cx, cz, tipi[i], p)
    parete = C.unisci('F2_PareteMonitor', p, (0, 0, 0))
    for anta in ante:
        C.figlio(anta, parete)
    return parete, ante


def _rack():
    p = []
    a, y0, y1 = RW / 2, -RP / 2, RP / 2
    # armadio: fianchi, fondo, cielo e zoccolo; il davanti è aperto (lo chiude l'anta)
    p.append(C.box_da('zoccolo', (-a + 0.02, y0 + 0.02, 0), (a - 0.02, y1 - 0.02, 0.07), 'gomma_nera', smussa=0.01))
    for s in (-1, 1):
        p.append(C.box_da(f'fianco{s}', (s * a - 0.025, y0, 0.07), (s * a + 0.025, y1, RH), 'ferro_scuro', smussa=0.012))
        p.append(C.box_da(f'guida{s}', (s * 0.245 - 0.02, y0 + 0.07, 0.1), (s * 0.245 + 0.02, y0 + 0.09, RH - 0.06), 'ferro_medio', smussa=0.004))
    p.append(C.box_da('fondo', (-a, y1 - 0.03, 0.07), (a, y1, RH), 'ferro_scuro', smussa=0.01))
    p.append(C.box_da('base', (-a, y0, 0.07), (a, y1, 0.1), 'ferro_scuro', smussa=0.008))
    p.append(C.box_da('cielo', (-a - 0.01, y0 - 0.01, RH), (a + 0.01, y1 + 0.01, RH + 0.04), 'ferro_scuro', smussa=0.012))
    for x in (-0.13, 0.13):
        p.append(C.cil(f'ventola{x}', 0.09, 0.012, (x, 0.1, RH + 0.044), 'plastica_nera', smussa=0.004, seg=16))
        p.append(C.cil(f'mozzo{x}', 0.03, 0.016, (x, 0.1, RH + 0.046), 'ferro_medio', seg=10))
    yf = y0 + 0.07               # facce davanti degli apparati
    w = 0.47
    # gruppo di continuità in basso
    p.append(C.box_da('ups', (-w / 2, yf, 0.12), (w / 2, y1 - 0.08, 0.42), 'plastica_nera', smussa=0.012))
    p.append(C.box_da('ups_display', (-0.12, yf - 0.006, 0.31), (0.02, yf, 0.37), 'schermo_verde', smussa=0.002))
    p.append(C.sfera('ups_led', 0.012, (0.12, yf - 0.004, 0.34), 'led_verde', seg=8))
    for k in range(5):
        p.append(C.box_da(f'ups_griglia{k}', (-0.18 + k * 0.08, yf - 0.004, 0.16), (-0.14 + k * 0.08, yf, 0.26), 'ferro_scuro', smussa=0.002, seg=1))
    # disco con otto cassetti
    p.append(C.box_da('disco', (-w / 2, yf, 0.5), (w / 2, y1 - 0.1, 0.72), 'plastica_nera', smussa=0.01))
    for k in range(8):
        x = -0.2 + k * 0.0571
        p.append(C.box_da(f'cassetto_hd{k}', (x - 0.022, yf - 0.008, 0.53), (x + 0.022, yf, 0.69), 'ferro_medio', smussa=0.004, seg=1))
        p.append(C.sfera(f'led_hd{k}', 0.006, (x, yf - 0.01, 0.665), 'led_verde' if k != 5 else 'led_rosso', seg=6))
    # due registratori con il display REC
    for k, z in enumerate((0.84, 1.02)):
        p.append(C.box_da(f'dvr{k}', (-w / 2, yf, z), (w / 2, y1 - 0.12, z + 0.13), 'plastica_nera', smussa=0.01))
        p.append(C.box_da(f'dvr_display{k}', (-0.19, yf - 0.006, z + 0.035), (-0.02, yf, z + 0.095), 'schermo', smussa=0.002))
        p.append(scritta(f'dvr_rec{k}', 'REC', 0.04, (-0.105, yf - 0.009, z + 0.065), DAVANTI, 'led_rosso'))
        for j in range(4):
            p.append(C.cil(f'dvr_tasto{k}{j}', 0.012, 0.01, (0.03 + j * 0.04, yf - 0.004, z + 0.065), 'ferro_medio', asse='Y', seg=10))
        p.append(C.sfera(f'dvr_led{k}', 0.008, (0.2, yf - 0.006, z + 0.065), 'led_verde', seg=8))
    # pannello delle prese, switch e cavi colorati
    zp = 1.34
    p.append(C.box_da('pannello_prese', (-w / 2, yf, zp), (w / 2, yf + 0.05, zp + 0.07), 'ferro_medio', smussa=0.006))
    zs = 1.5
    p.append(C.box_da('switch', (-w / 2, yf, zs), (w / 2, y1 - 0.2, zs + 0.07), 'plastica_grigia', smussa=0.008))
    cavi = ['plastica_blu', 'plastica_gialla', 'plastica_rossa', 'plastica_verde', 'plastica_blu', 'plastica_gialla']
    for k in range(6):
        x = -0.18 + k * 0.072
        p.append(C.box_da(f'presa{k}', (x - 0.014, yf - 0.004, zp + 0.022), (x + 0.014, yf, zp + 0.05), 'plastica_nera', smussa=0.002, seg=1))
        p.append(C.box_da(f'porta_sw{k}', (x - 0.014, yf - 0.004, zs + 0.02), (x + 0.014, yf, zs + 0.048), 'plastica_nera', smussa=0.002, seg=1))
        p.append(C.sfera(f'led_sw{k}', 0.005, (x, yf - 0.006, zs + 0.058), 'led_verde', seg=6))
        x2 = x + (0.03 if k % 2 else -0.03)
        # dal pannello il cavo scende un poco a ricciolo e risale allo switch
        p.append(C.tubo(f'cavo{k}', [(x, yf - 0.005, zp + 0.036), (x, yf - 0.05, zp - 0.005), ((x + x2) / 2, yf - 0.07, (zp + zs) / 2 + 0.03),
                                     (x2, yf - 0.04, zs + 0.034), (x2, yf - 0.005, zs + 0.034)], 0.006, cavi[k], seg=4))
    # ripiano con un portatile chiuso sopra lo switch
    p.append(C.box_da('ripiano', (-w / 2, yf, 1.72), (w / 2, y1 - 0.1, 1.74), 'ferro_medio', smussa=0.004))
    p.append(C.box_da('portatile', (-0.17, yf + 0.06, 1.74), (0.17, yf + 0.3, 1.765), 'plastica_grigia', smussa=0.006))
    rack = C.unisci('F2_Rack', p, (0, 0, 0))

    # anta: telaio, vetro, maniglia con la serratura e le cerniere
    q = []
    x0, x1, ya, yb = -a + 0.005, a - 0.005, y0 - 0.035, y0 - 0.005
    za, zb = 0.1, RH - 0.01
    b = 0.05
    for nome, u0, v0, u1, v1 in (('sx', x0, za, x0 + b, zb), ('dx', x1 - b, za, x1, zb), ('basso', x0 + b, za, x1 - b, za + b), ('alto', x0 + b, zb - b, x1 - b, zb)):
        q.append(C.box_da(f'telaio_{nome}', (u0, ya, v0), (u1, yb, v1), 'ferro_scuro', smussa=0.008))
    q.append(C.box_da('vetro', (x0 + b - 0.01, ya + 0.012, za + b - 0.01), (x1 - b + 0.01, yb - 0.012, zb - b + 0.01), 'vetro', smussa=0))
    q.append(C.box_da('maniglia_base', (x1 - 0.042, ya - 0.012, 0.95), (x1 - 0.008, ya, 1.2), 'ferro_medio', smussa=0.008))
    q.append(C.box_da('maniglia', (x1 - 0.034, ya - 0.04, 1.0), (x1 - 0.016, ya - 0.012, 1.15), 'ferro_medio', smussa=0.006))
    q.append(C.cil('serratura', 0.011, 0.012, (x1 - 0.025, ya - 0.016, 0.9), 'ottone', asse='Y', seg=10))
    for z in (0.35, 1.75):
        q.append(C.cil(f'cerniera{z}', 0.014, 0.08, (PERNO[0], PERNO[1], z), 'ferro_medio', seg=8))
    anta = C.unisci('F2_AntaRack', q, (PERNO[0], PERNO[1], 0))
    C.figlio(anta, rack)
    return rack, anta


def costruisci(contorno=True):
    C.collezione('F2 Monitor TVCC')
    parete, ante = _parete()
    rack, anta = _rack()

    cont = []
    if contorno:
        cont = C.plastico(-2.6, -1.3, 3.95, 0.15, muri=('N', 'W'), alto=2.6)

    def posa(aperte=False):
        def f():
            rack.location = (3.3, -0.4, 0)
            anta.rotation_euler.z = math.radians(-105)
            # due ante del mobile basso aperte a ribalta: la 2 tutta giù, la 4 a metà
            for a, gradi in zip(ante, (0, 90, 0, 45)):
                a.rotation_euler.x = math.radians(gradi if aperte else 0)
        return f

    return {
        'nome': NOME, 'radici': [parete, rack], 'contorno': cont, 'pezzi': {'anta_rack': anta, **{f'anta_{i + 1}': a for i, a in enumerate(ante)}},
        'viste': [dict(nome='', azimut=22, quota=16, lente=50, posa=posa(), inquadra=[parete, rack, anta] + cont, margine=0.95, lato=(1400, 950)),
                  dict(nome='rack', azimut=20, quota=12, lente=50, posa=posa(), inquadra=[rack, anta], margine=0.9, lato=(1000, 1000)),
                  dict(nome='aperto', azimut=22, quota=20, lente=50, posa=posa(True), inquadra=[parete] + ante, margine=0.95, lato=(1400, 950))],
    }
