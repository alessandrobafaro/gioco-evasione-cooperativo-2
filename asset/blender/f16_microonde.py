# F16 · Microonde e tavolini della sala ristoro degli agenti: all'ora di pranzo si fa la fila per scaldare il pranzo
# portato da casa, quindi i microonde sono due, ognuno sul suo tavolino aggiunto accanto al cucinotto.
# Misure: microonde 0,50 × 0,38 m, alto 0,30 (il secondo, più vecchio, uguale ma beige e sporco di sugo);
# tavolino 0,60 × 0,45 m, piano a 0,85 m, con il ripiano sotto (rotolo di carta, piatti di plastica, tovaglioli)
# e la presa multipla sul piano, con i cavi. Cartello scritto a mano "PULIRE DOPO L'USO!" da attaccare al muro.
#
# Oggetti per il gioco:
#   F16_Tavolino      origine a terra al centro dell'ingombro, davanti verso -Y. Il microonde va sul piano, a z = 0,85,
#                     in (-0,03, -0,01): la presa multipla sta sulla destra del piano, il cavo del microonde arriva lì
#   F16_Microonde     origine a terra (sotto i piedini) al centro dell'ingombro, davanti verso -Y. Bianco, display con
#                     l'ora, tasti e manopola; dentro il piatto girevole con una vaschetta di pasta al sugo
#     F16_Sportello   perno sulla cerniera a sinistra (x = -0,25, davanti): si apre ruotando su Z da 0 a -100°
#   F16_Microonde2    come sopra, più vecchio: beige con il pannello marrone, due manopole, l'orologio a 0:00 e
#                     schizzi di sugo dentro e fuori
#     F16_Sportello2  perno sulla cerniera a sinistra: si apre ruotando su Z da 0 a -100°
#   F16_Cartello      foglio scritto a mano fissato con lo scotch: origine sul muro (piano y = 0) al centro del foglio,
#                     sporge verso -Y; si appende con il centro a circa 1,45 m
import math
import bpy, bmesh
import comune as C

NOME = 'F16-microonde'
ZT = 0.85                   # piano del tavolino
W, D, H = 0.50, 0.38, 0.30  # microonde
XC = 0.12                   # dove comincia la colonna dei comandi
DAVANTI = (math.pi / 2, 0, 0)

C.colori({
    'f16_oblo':       ('#27313B', 0.10, 0, 0.72),
    'f16_piatto':     ('#CFE3EA', 0.05, 0, 0.55),
    'f16_interno':    ('#DCDDD4', 0.50, 0),
    'f16_beige':      ('#DCCB9F', 0.45, 0),
    'f16_marrone':    ('#6E5642', 0.50, 0),
    'f16_sugo_secco': ('#A33B25', 0.60, 0),
    'f16_scotch':     ('#F3E9BE', 0.30, 0, 0.6),
    'f16_pennarello': ('#D23A2E', 0.60, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
def scritta(nome, s, alto, loc, rot, mat, res=2, grassetto=0.0):
    """Scritta piatta (una faccia sola, pochi triangoli): va staccata di un paio di millimetri dalla superficie."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.offset = grassetto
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


def cavo(nome, punti, r, mat, ris=3):
    """Come C.tubo, ma leggero: otto lati e poche sezioni per tratto (cavi elettrici)."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = 1
    cu.use_fill_caps = True
    sp = cu.splines.new('BEZIER')
    sp.bezier_points.add(len(punti) - 1)
    for bp, q in zip(sp.bezier_points, punti):
        bp.co = q
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
    cu.resolution_u = ris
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


def macchia(nome, x, y, z, r, mat, asse='Y', sx=1.0, sz=0.7, giro=0.0, alto=0.003):
    """Schizzo piatto e storto (sugo secco): un dischetto schiacciato, girato nel suo piano."""
    ob = C.cil(nome, r, alto, (x, y, z), mat, asse=asse, seg=8)
    ob.scale = (sx, sz, 1.0)
    if asse == 'Y':
        ob.rotation_euler = (math.pi / 2, giro, 0)
    else:
        ob.rotation_euler.z = giro
    return ob


# ---------------------------------------------------------------- microonde
def _microonde(nome, nome_sp, vecchio=False):
    p = []
    a, b = W / 2, D / 2
    corpo = 'f16_beige' if vecchio else 'plastica_bianca'
    x0, z0, z1 = -a + 0.02, 0.04, H - 0.03          # vano di cottura: da x0 a XC, da z0 a z1
    xm, ym = (x0 + XC) / 2, -0.01                    # centro del piatto
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'piede{sx}{sy}', 0.016, 0.012, (sx * (a - 0.05), sy * (b - 0.05), 0.006), 'gomma_nera', seg=8))
    # guscio con il vano passante (il retro lo chiude il fondo del vano), colonna dei comandi a destra
    guscio = C.box_da('guscio', (-a, -b, 0.012), (a, b, H), corpo, smussa=0.01)
    C.buca(guscio, 'vano', (XC - x0, D + 0.1, z1 - z0), ((x0 + XC) / 2, 0, (z0 + z1) / 2))
    p.append(guscio)
    p.append(C.box_da('pannello', (XC + 0.008, -b - 0.003, 0.02), (a - 0.008, -b + 0.01, H - 0.008), 'f16_marrone' if vecchio else corpo, smussa=0.006, seg=1))
    # rivestimento del vano, più grigio, e la lampadina
    k = 0.003
    for nome_r, q0, q1 in (('fondo_vano', (x0, b - 0.03, z0), (XC, b - 0.012, z1)),
                           ('pavimento_vano', (x0, -b + 0.004, z0), (XC, b - 0.03, z0 + k)),
                           ('cielo_vano', (x0, -b + 0.004, z1 - k), (XC, b - 0.03, z1)),
                           ('fianco_vano_s', (x0, -b + 0.004, z0), (x0 + k, b - 0.03, z1)),
                           ('fianco_vano_d', (XC - k, -b + 0.004, z0), (XC, b - 0.03, z1))):
        p.append(C.box_da(nome_r, q0, q1, 'f16_interno', smussa=0, seg=1))
    p.append(C.box_da('lampadina', (XC - k - 0.003, 0.02, z1 - 0.07), (XC - k, 0.09, z1 - 0.03), 'luce_gialla', smussa=0, seg=1))
    for kk in range(4):
        p.append(C.box_da(f'griglia_vapore{kk}', (XC - k - 0.002, -0.1 + kk * 0.025, z1 - 0.1), (XC - k, -0.09 + kk * 0.025, z1 - 0.02), 'plastica_grigia', smussa=0, seg=1))
    # piatto girevole di vetro sul suo anello
    zp = z0 + k
    # l'anello è 2 mm più basso del fondo del piatto: a contatto, la sua cima si vedeva attraverso il vetro sullo stesso
    # piano e i due colori si contendevano i pixel
    p.append(C.cil('anello_rulli', 0.075, 0.008, (xm, ym, zp + 0.004), 'plastica_grigia', seg=12))
    p.append(C.cil('piatto', 0.135, 0.008, (xm, ym, zp + 0.014), 'f16_piatto', seg=20))
    zs = zp + 0.018                                  # sopra il piatto
    if not vecchio:
        # vaschetta di plastica con la pasta al sugo, un po' di traverso
        g = math.radians(12)
        p.append(C.box('vaschetta', (0.16, 0.115, 0.045), (xm, ym, zs + 0.0225), 'plastica_bianca', smussa=0.01, seg=2, rot=(0, 0, g)))
        p.append(C.box('pasta', (0.145, 0.1, 0.01), (xm, ym, zs + 0.04), 'sugo', smussa=0.004, seg=1, rot=(0, 0, g)))
        for i, (u, v, r) in enumerate(((-0.04, 0.02, 30), (0.0, -0.022, -40), (0.04, 0.022, 75), (-0.035, -0.024, -70))):
            p.append(C.cil(f'penna{i}', 0.0095, 0.042, (xm + u * math.cos(g) - v * math.sin(g), ym + u * math.sin(g) + v * math.cos(g), zs + 0.047),
                           'cibo', asse='X', seg=6))
            p[-1].rotation_euler = (0, math.pi / 2, g + math.radians(r))
    else:
        # sugo schizzato sul piatto, sul cielo del vano e sui fianchi
        for i, (u, v, r) in enumerate(((-0.05, 0.03, 0.03), (0.05, -0.04, 0.022))):
            # le macchie sul piatto affondano a metà del vetro (4 mm sotto la faccia di sopra e sopra quella di sotto):
            # a 0,5 mm, attraverso il vetro il loro fondo sfarfallava con la faccia di sopra del piatto
            p.append(macchia(f'sugo_piatto{i}', xm + u, ym + v, zs - 0.00075, r, 'f16_sugo_secco', asse='Z', sx=1.3, sz=0.8, giro=i, alto=0.0065))
        for i, (u, v, r) in enumerate(((-0.08, -0.06, 0.025), (0.02, 0.03, 0.03), (0.07, -0.1, 0.018))):
            p.append(macchia(f'sugo_cielo{i}', xm + u, v, z1 - k - 0.002, r, 'f16_sugo_secco', asse='Z', sx=1.4, sz=0.8, giro=i * 0.7))
        p.append(macchia('sugo_fianco', x0 + k + 0.002, 0.0, z0 + 0.12, 0.025, 'f16_sugo_secco', asse='X', sx=1.0, sz=0.6))
        p[-1].rotation_euler = (0, math.pi / 2, 0)
        p[-1].scale = (0.6, 1.4, 1.0)
    # colonna dei comandi
    yf = -b - 0.003
    xc = (XC + a) / 2
    if not vecchio:
        p.append(C.box_da('display', (XC + 0.02, yf - 0.004, H - 0.075), (a - 0.02, yf + 0.002, H - 0.035), 'schermo', smussa=0, seg=1))
        p.append(scritta('ora', '12:30', 0.027, (xc, yf - 0.006, H - 0.055), DAVANTI, 'schermo_verde', grassetto=0.0006))
        for r in range(2):
            for c in range(3):
                p.append(C.box_da(f'tasto{r}{c}', (XC + 0.022 + c * 0.03, yf - 0.006, H - 0.11 - r * 0.026), (XC + 0.042 + c * 0.03, yf, H - 0.095 - r * 0.026),
                                  'plastica_grigia', smussa=0, seg=1))
        p.append(C.cil('manopola', 0.026, 0.02, (xc, yf - 0.01, 0.135), 'plastica_grigia', asse='Y', smussa=0.004, seg=12))
        p.append(C.box_da('manopola_segno', (xc - 0.003, yf - 0.0215, 0.14), (xc + 0.003, yf - 0.019, 0.157), 'inchiostro', smussa=0, seg=1))
        p.append(C.box_da('tasto_avvio', (XC + 0.02, yf - 0.006, 0.075), (a - 0.02, yf, 0.095), 'plastica_verde', smussa=0, seg=1))
        p.append(C.box_da('tasto_apri', (XC + 0.02, yf - 0.007, 0.03), (a - 0.02, yf, 0.06), 'plastica_grigia', smussa=0, seg=1))
    else:
        # vecchio: orologio rosso fermo a 0:00 e due manopole cromate con la ghiera bianca
        p.append(C.box_da('display', (XC + 0.025, yf - 0.004, H - 0.07), (a - 0.025, yf + 0.002, H - 0.038), 'schermo', smussa=0, seg=1))
        p.append(scritta('ora', '0:00', 0.022, (xc, yf - 0.006, H - 0.054), DAVANTI, 'led_rosso', grassetto=0.0006))
        for nome_m, z, r in (('timer', 0.175, 0.03), ('potenza', 0.085, 0.024)):
            p.append(C.cil(f'ghiera_{nome_m}', r + 0.014, 0.003, (xc, yf - 0.0015, z), 'plastica_bianca', asse='Y', seg=12))
            p.append(C.cil(f'manopola_{nome_m}', r, 0.022, (xc, yf - 0.014, z), 'acciaio_anello', asse='Y', smussa=0.004, seg=12))
            p.append(C.box_da(f'presa_{nome_m}', (xc - 0.005, yf - 0.03, z - r + 0.004), (xc + 0.005, yf - 0.024, z + r - 0.004), 'acciaio_anello', smussa=0, seg=1))
            for t in range(5 if nome_m == 'timer' else 3):
                ang = math.radians(-60 + t * (30 if nome_m == 'timer' else 60))
                rr = r + 0.009
                p.append(C.box(f'tacca_{nome_m}{t}', (0.003, 0.002, 0.006), (xc + rr * math.sin(ang), yf - 0.004, z + rr * math.cos(ang)), 'inchiostro', smussa=0,
                               rot=(0, ang, 0)))
        p.append(C.cil('spia', 0.006, 0.006, (xc + 0.035, yf - 0.002, 0.13), 'arancio', asse='Y', seg=8))
        p.append(macchia('sugo_pannello', xc - 0.02, yf - 0.002, 0.04, 0.012, 'f16_sugo_secco', sx=1.0, sz=1.6, giro=0.3))
    # cavo che esce dal retro e scende sul piano, verso la presa multipla (a destra)
    p.append(cavo('cavo', [(a - 0.06, b - 0.01, 0.05), (a - 0.06, b + 0.02, 0.035), (a - 0.03, b + 0.03, 0.006)], 0.0045, 'plastica_nera', ris=2))
    mw = C.unisci(nome, p, (0, 0, 0))

    # sportello: cornice con la finestra passante, vetro scuro, maniglia a destra
    q = []
    dx0, dx1 = -a + 0.003, XC - 0.003
    yd0, yd1 = -b - 0.028, -b - 0.003
    porta = C.box_da('porta', (dx0, yd0, 0.016), (dx1, yd1, H - 0.004), corpo, smussa=0.008)
    fx0, fx1, fz0, fz1 = dx0 + 0.035, dx1 - 0.07, 0.055, H - 0.045
    C.buca(porta, 'finestra', (fx1 - fx0, 0.1, fz1 - fz0), ((fx0 + fx1) / 2, (yd0 + yd1) / 2, (fz0 + fz1) / 2))
    q.append(porta)
    q.append(C.box_da('vetro', (fx0 - 0.01, (yd0 + yd1) / 2 - 0.002, fz0 - 0.01), (fx1 + 0.01, (yd0 + yd1) / 2 + 0.002, fz1 + 0.01), 'f16_oblo', smussa=0, seg=1))
    q.append(C.box_da('riflesso', (fx0 + 0.02, yd0 + 0.006, fz1 - 0.12), (fx0 + 0.035, yd0 + 0.008, fz1 - 0.02), 'vetro', smussa=0, seg=1))
    if not vecchio:
        xh = dx1 - 0.032
        q.append(C.box_da('maniglia', (xh - 0.011, yd0 - 0.03, 0.07), (xh + 0.011, yd0 - 0.014, H - 0.06), 'plastica_grigia', smussa=0.007, seg=2))
        for z in (0.08, H - 0.07):
            q.append(C.box_da(f'attacco{z}', (xh - 0.009, yd0 - 0.016, z - 0.012), (xh + 0.009, yd0, z + 0.012), 'plastica_grigia', smussa=0.004, seg=1))
    else:
        xh = dx1 - 0.035
        q.append(C.box_da('maniglia', (xh - 0.012, yd0 - 0.026, 0.06), (xh + 0.012, yd0 - 0.012, H - 0.05), 'acciaio_anello', smussa=0.006, seg=1))
        for z in (0.07, H - 0.06):
            q.append(C.box_da(f'attacco{z}', (xh - 0.009, yd0 - 0.014, z - 0.012), (xh + 0.009, yd0, z + 0.012), 'acciaio_anello', smussa=0.004, seg=1))
        # schizzi sul vetro, di dentro, e sulla cornice
        for i, (x, z, r) in enumerate(((fx0 + 0.06, fz1 - 0.04, 0.02), (fx1 - 0.05, fz0 + 0.05, 0.018))):
            q.append(macchia(f'sugo_vetro{i}', x, (yd0 + yd1) / 2 + 0.004, z, r, 'f16_sugo_secco', sx=1.3, sz=0.8, giro=i * 0.9))
        for i, (x, z, r) in enumerate(((dx0 + 0.018, 0.16, 0.012), (fx0 + 0.1, fz1 + 0.022, 0.01))):
            q.append(macchia(f'sugo_porta{i}', x, yd0 - 0.0015, z, r, 'f16_sugo_secco', sx=1.0, sz=1.5, giro=i * 1.3))
    sportello = C.unisci(nome_sp, q, (-a, (yd0 + yd1) / 2, 0))
    C.figlio(sportello, mw)
    return mw, sportello


# ---------------------------------------------------------------- tavolino porta-microonde
def _tavolino():
    p = []
    L, P = 0.60, 0.45
    a, b = L / 2, P / 2
    zr = 0.22                                         # ripiano basso
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (a - 0.03), sy * (b - 0.03)
            p.append(C.box_da(f'gamba{sx}{sy}', (x - 0.015, y - 0.015, 0.015), (x + 0.015, y + 0.015, ZT - 0.03), 'ferro_medio', smussa=0.006, seg=1))
            p.append(C.cil(f'piedino{sx}{sy}', 0.019, 0.015, (x, y, 0.0075), 'gomma_nera', seg=8))
        # traversi sotto il piano e sotto il ripiano, sui fianchi
        for z in (ZT - 0.08, zr - 0.05):
            p.append(C.box_da(f'traverso{sx}{z}', (sx * (a - 0.03) - 0.012, -b + 0.045, z), (sx * (a - 0.03) + 0.012, b - 0.045, z + 0.03), 'ferro_medio', smussa=0.005, seg=1))
    p.append(C.box_da('fascia_dietro', (-a + 0.045, b - 0.042, ZT - 0.08), (a - 0.045, b - 0.018, ZT - 0.03), 'ferro_medio', smussa=0.005, seg=1))
    # il piano finisce 2 mm sopra il fondo del bordo (due facce di sotto sullo stesso piano si contendono i pixel)
    p.append(C.box_da('piano', (-a, -b, ZT - 0.028), (a, b, ZT), 'legno_chiaro', smussa=0.012))
    p.append(C.box_da('bordo', (-a - 0.004, -b - 0.004, ZT - 0.03), (a + 0.004, b + 0.004, ZT - 0.014), 'plastica_grigia', smussa=0.005, seg=1))
    p.append(C.box_da('ripiano', (-a + 0.012, -b + 0.012, zr - 0.02), (a - 0.012, b - 0.012, zr), 'legno_chiaro', smussa=0.006, seg=1))
    p.append(C.box_da('sponda', (-a + 0.045, b - 0.03, zr), (a - 0.045, b - 0.015, zr + 0.06), 'ferro_medio', smussa=0.005, seg=1))
    # sul ripiano: rotolo di carta in piedi, pila di piatti di plastica, pacco di tovaglioli
    xr, yr = -0.19, 0.0
    p.append(C.cil('rotolo', 0.056, 0.23, (xr, yr, zr + 0.115), 'carta', seg=14))
    p.append(C.cil('rotolo_anima', 0.021, 0.232, (xr, yr, zr + 0.115), 'cartone', seg=10))
    p.append(C.cil('rotolo_buco', 0.016, 0.234, (xr, yr, zr + 0.115), 'ferro_scuro', seg=10))
    p.append(C.box('rotolo_strappo', (0.075, 0.003, 0.11), (xr + 0.012, yr - 0.057, zr + 0.17), 'carta', smussa=0.0, rot=(0, math.radians(8), math.radians(-6))))
    prof = [(0.0, 0.0), (0.06, 0.0), (0.1, 0.014), (0.112, 0.018), (0.112, 0.03), (0.107, 0.033), (0.112, 0.036), (0.112, 0.05), (0.068, 0.044), (0.0, 0.044)]
    p.append(C.tornio('piatti', prof, (0.02, 0.0, zr), 'plastica_bianca', seg=14))
    xt = 0.19
    p.append(C.box_da('tovaglioli', (xt - 0.075, -0.075, zr), (xt + 0.075, 0.075, zr + 0.07), 'carta', smussa=0.012, seg=1))
    # la fascia entra 3 mm nel ripiano (con 1 mm il suo fondo e quello del pacco si contendevano i pixel)
    p.append(C.box_da('tovaglioli_fascia', (xt - 0.077, -0.025, zr - 0.003), (xt + 0.077, 0.025, zr + 0.072), 'plastica_blu', smussa=0.01, seg=1))
    # presa multipla sul piano, a destra, con la spina del microonde e il caricabatterie di un telefono
    xp, y0, y1 = 0.258, -0.06, 0.19
    zp = ZT
    p.append(C.box_da('presa', (xp - 0.026, y0, zp), (xp + 0.026, y1, zp + 0.035), 'plastica_bianca', smussa=0.008, seg=1))
    p.append(C.box_da('interruttore', (xp - 0.014, y0 + 0.012, zp + 0.03), (xp + 0.014, y0 + 0.04, zp + 0.044), 'plastica_rossa', smussa=0.005, seg=1))
    for k, y in enumerate((-0.0, 0.055, 0.11, 0.155)):
        p.append(C.cil(f'buco{k}', 0.015, 0.003, (xp, y, zp + 0.0355), 'plastica_grigia', seg=10))
    # spina nera del microonde, col cavo che va dietro al microonde; spina bianca del caricabatterie col cavo che pende di lato
    p.append(C.box_da('spina_mw', (xp - 0.014, 0.11 - 0.017, zp + 0.035), (xp + 0.014, 0.11 + 0.017, zp + 0.075), 'plastica_nera', smussa=0.006, seg=1))
    p.append(cavo('cavo_mw', [(xp - 0.008, 0.11, zp + 0.07), (xp - 0.03, 0.13, zp + 0.06), (0.25, 0.185, zp + 0.006), (0.21, 0.2, zp + 0.005)], 0.0045, 'plastica_nera', ris=2))
    p.append(C.box_da('caricatore', (xp - 0.015, -0.02, zp + 0.035), (xp + 0.015, 0.02, zp + 0.08), 'plastica_bianca', smussa=0.007, seg=1))
    p.append(cavo('cavo_telefono', [(xp + 0.01, 0.0, zp + 0.065), (xp + 0.045, -0.01, zp + 0.03), (a + 0.012, -0.03, zp - 0.12), (a + 0.008, -0.05, zp - 0.3),
                                    (a - 0.004, -0.08, zp - 0.36)], 0.0028, 'plastica_bianca', ris=2))
    p.append(C.box_da('spinotto', (a - 0.012, -0.088, zp - 0.392), (a + 0.002, -0.074, zp - 0.36), 'plastica_bianca', smussa=0.003, seg=1))
    # cavo della presa: esce dal retro, scende dietro il tavolino fino a terra
    p.append(cavo('cavo_presa', [(xp, y1 - 0.01, zp + 0.018), (xp, b + 0.012, zp - 0.01), (xp - 0.02, b + 0.014, 0.45), (xp - 0.06, b + 0.012, 0.012),
                                 (xp - 0.12, b + 0.01, 0.006)], 0.005, 'plastica_bianca', ris=2))
    return C.unisci('F16_Tavolino', p, (0, 0, 0))


# ---------------------------------------------------------------- cartello scritto a mano
def _cartello():
    p = []
    w, h = 0.32, 0.22
    g = math.radians(-2.5)
    p.append(C.box('foglio', (w, 0.002, h), (0, -0.001, 0), 'carta', smussa=0, rot=(0, g, 0)))
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (w / 2 - 0.006), sz * (h / 2 - 0.006)
            p.append(C.box(f'scotch{sx}{sz}', (0.06, 0.0016, 0.02), (x * math.cos(g) + z * math.sin(g), -0.0028, -x * math.sin(g) + z * math.cos(g)),
                           'f16_scotch', smussa=0, rot=(0, g + sx * sz * math.radians(-40), 0)))
    p.append(scritta('riga1', 'PULIRE', 0.072, (-0.01, -0.0032, 0.048), (math.pi / 2, math.radians(-4), 0), 'f16_pennarello', grassetto=0.0022))
    p.append(scritta('riga2', "DOPO L'USO!", 0.046, (0.005, -0.0032, -0.032), (math.pi / 2, math.radians(2), 0), 'plastica_blu', grassetto=0.0016))
    # sottolineatura due volte, storta
    for k, (dz, r) in enumerate(((-0.068, 1.5), (-0.078, 3.5))):
        p.append(C.box(f'sotto{k}', (0.24 - k * 0.04, 0.0012, 0.005), (0.01, -0.0028, dz), 'f16_pennarello', smussa=0, rot=(0, math.radians(r), 0)))
    return C.unisci('F16_Cartello', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('F16 Microonde')
    tavolino = _tavolino()
    mw1, sp1 = _microonde('F16_Microonde', 'F16_Sportello')
    mw2, sp2 = _microonde('F16_Microonde2', 'F16_Sportello2', vecchio=True)
    cartello = _cartello()

    cont = []
    if contorno:
        cont = C.plastico(-0.85, -0.8, 0.9, 0.0, muri=('N', 'W'), alto=1.9)
        C.collezione('Anteprima (non si esporta)')
        t2 = tavolino.copy()
        C._coll.objects.link(t2)
        cont.append(t2)
        C.collezione('F16 Microonde')

    def posa():
        yt = -0.225 - 0.02
        tavolino.location = (-0.34, yt, 0)
        cont[-1].location = (0.36, yt, 0)
        mw1.location = (-0.34 - 0.03, yt - 0.01, ZT)
        mw2.location = (0.36 - 0.03, yt - 0.01, ZT)
        sp1.rotation_euler.z = math.radians(-100)
        cartello.location = (0.0, 0.0, 1.45)

    radici = [tavolino, mw1, mw2, cartello]
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont, 'pezzi': {'sportello': sp1, 'sportello2': sp2},
        'viste': [dict(nome='', azimut=24, quota=18, lente=50, posa=posa, inquadra=radici + [sp1] + cont, margine=0.95, lato=(1200, 1100))],
    }
