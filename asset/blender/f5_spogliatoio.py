# F5 · Spogliatoio degli agenti (primo piano, Ala C): armadietti col lucchetto, panca con l'appendiabiti e cesta
# delle divise sporche, a misura di pianta (Spogliatoio agenti, 10,60 × 7,00 m): due file di armadietti lunghe
# 6,00 m e profonde 0,45 m, con le divisioni ogni 0,60 m (10 armadietti per fila), una di fronte all'altra a 1,40 m,
# e in mezzo una panca da 6,00 × 0,30 m (a 0,55 m da ciascuna fila).
# Qui i moduli da ripetere: un blocco da 5 armadietti (3,00 × 0,45 × 1,95 m; due blocchi fanno una fila, quattro
# la stanza, la fila sud girata di 180°), una panca da 3,00 × 0,30 m (due fanno quella della pianta) con
# l'appendiabiti a colonna in mezzo, e il carrello-cesta da 0,90 × 0,60 m. Dentro ogni armadietto: cappello sul
# ripiano, giacca della divisa sulla gruccia, anfibi sul fondo. Numeri da 41 a 45 (le copie li ripetono).
#
# Oggetti per il gioco (origine a terra al centro dell'ingombro, davanti verso -Y):
#   F5_Armadietti        il blocco da 5
#   F5_Anta_1…5          figlie del blocco, perno sulla cerniera (spigolo sinistro dell'anta, sul davanti):
#                        si aprono su Z da 0 a -110°. Con la panca a 0,55 m come in pianta, oltre -65° l'anta
#                        (larga 0,60 m) arriva sopra la panca: nel gioco conviene fermarla lì.
#   F5_Lucchetto_1…5     figli delle ante, origine in cima all'arco; si tolgono (lucchetti da poco)
#   Dentro ogni armadietto, figli del blocco (il travestimento da agente: si prendono):
#   F5_Cappello_1…5      il cappello sul ripiano: origine al centro della faccia di sotto (sul ripiano, z = 1,615)
#   F5_Giacca_1…5        la giacca della divisa con la gruccia: origine nel punto di aggancio, sull'asse dell'asta
#                        (z = 1,54); il ripiano e l'asta restano nel blocco
#   F5_Anfibi_1…5        il paio di anfibi sul fondo: origine al centro della faccia di sotto (z = 0,12)
#   F5_Panca             la panca, con l'appendiabiti a colonna sul cavalletto di mezzo (quattro ganci doppi a 1,70 m)
#   Figli della panca (si prendono):
#   F5_Asciugamano       l'asciugamano piegato sul piano: origine al centro della faccia di sotto (z = 0,45)
#   F5_GiaccaPanca       la giacca appesa al gancio davanti a destra: origine nel punto di aggancio, in fondo al gancio
#   F5_Telo              il telo appeso al gancio dietro a sinistra: origine nel punto di aggancio
#   F5_CappelloPanca     il cappello in cima alla colonna: origine al centro della faccia di sotto (z = 1,72)
#   F5_Cesta             il carrello delle divise sporche, con il mucchio nel sacco
#   F5_DivisaSporca_1, F5_DivisaSporca_2   figli della cesta: i due pezzi in cima al mucchio (pantaloni blu e camicia
#                        azzurra), origine al centro della faccia di sotto; si prendono
import math
import bpy
import comune as C

NOME = 'F5-spogliatoio'
N, LW, LD, LH = 5, 0.60, 0.45, 1.95     # armadietti: quanti, larghezza di ognuno, profondità, altezza
Z0 = 0.1                                 # piedini
NUMERI = ['41', '42', '43', '44', '45']
LP, PP, HP = 3.0, 0.30, 0.45             # panca: lunghezza, profondità, quota del piano

C.colori({
    'f5_anta': ('#5B86B5', 0.45, 0),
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


def _tubo(nome, punti, r, mat, passi=2):
    """Come C.tubo, ma con meno passi lungo la curva (archi dei lucchetti, ganci): un terzo dei triangoli."""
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


DAVANTI = (math.pi / 2, 0, 0)


# ---------------------------------------------------------------- armadietti
def _contenuto(i, x, p):
    """Ripiano e asta nel blocco (in p); cappello, giacca con la gruccia e anfibi sono oggetti a parte, che restituisce."""
    y0, y1 = -LD / 2, LD / 2
    zr = 1.6
    t = 0.02
    p.append(C.box_da(f'ripiano{i}', (x - LW / 2 + 0.02, y0 + 0.03, zr), (x + LW / 2 - 0.02, y1 - 0.02, zr + 0.015), 'grigio_armadio', smussa=0.004, seg=1))
    p.append(C.cil(f'asta{i}', 0.009, LW - 0.04, (x, 0.02, zr - 0.06), 'ferro_medio', asse='X', seg=8))
    # cappello: calotta, fascia e visiera
    xc = x - 0.06
    q = [C.cil(f'calotta{i}', 0.11, 0.06, (xc, 0.0, zr + 0.065), 'blu_agenti', smussa=0.02, seg=12),
         C.cil(f'fascia{i}', 0.1, 0.035, (xc, 0.0, zr + 0.032), 'inchiostro', seg=12),
         C.box(f'visiera{i}', (0.15, 0.08, 0.012), (xc, -0.1, zr + 0.02), 'plastica_nera', smussa=0.012, seg=2, rot=(math.radians(-12), 0, 0))]
    cappello = C.unisci(f'F5_Cappello_{i + 1}', q, (xc, 0.0, zr + 0.015))
    # gruccia e giacca, appese all'asta
    zg = zr - 0.12
    q = [_tubo(f'gancio{i}', [(x, 0.02, zr - 0.05), (x + 0.015, 0.02, zr - 0.075), (x, 0.02, zr - 0.1)], 0.004, 'ferro_medio'),
         C.box(f'spalle{i}', (0.36, 0.13, 0.08), (x, 0.02, zg - 0.03), 'blu_agenti', smussa=0.035, seg=2),
         C.box(f'giacca{i}', (0.32, 0.12, 0.62), (x, 0.02, zg - 0.34), 'blu_agenti', smussa=0.04, seg=2),
         C.box(f'abbottonatura{i}', (0.015, 0.01, 0.5), (x, -0.042, zg - 0.32), 'inchiostro', smussa=0.004, seg=1),
         C.box(f'mostrina{i}', (0.05, 0.01, 0.035), (x - 0.08, -0.044, zg - 0.14), 'ottone', smussa=0.004, seg=1)]
    giacca = C.unisci(f'F5_Giacca_{i + 1}', q, (x, 0.02, zr - 0.06))
    # anfibi, appoggiati sul fondo
    q = []
    zf = Z0 + t
    for s in (-1, 1):
        xs = x + s * 0.075
        q.append(C.box(f'gambale{i}{s}', (0.09, 0.1, 0.2), (xs, 0.06, zf + 0.01 + 0.1), 'gomma_nera', smussa=0.03, seg=1))
        q.append(C.box(f'piede{i}{s}', (0.1, 0.24, 0.08), (xs, 0.0, zf + 0.04), 'gomma_nera', smussa=0.035, seg=1))
    anfibi = C.unisci(f'F5_Anfibi_{i + 1}', q, (x, 0.0, zf))
    return [cappello, giacca, anfibi]


def _armadietti():
    p = []
    W = N * LW
    a, y0, y1 = W / 2, -LD / 2, LD / 2
    t = 0.02
    # piedini sotto ogni divisorio, davanti e dietro
    for k in range(N + 1):
        x = max(-a + 0.05, min(a - 0.05, -a + k * LW))
        for sy in (-1, 1):
            p.append(C.cil(f'piedino{k}{sy}', 0.025, Z0, (x, sy * (LD / 2 - 0.05), Z0 / 2), 'ferro_scuro', seg=8))
    p.append(C.box_da('fondo', (-a, y0, Z0), (a, y1, Z0 + t), 'grigio_armadio', smussa=0.006))
    p.append(C.box_da('cielo', (-a, y0, LH - t), (a, y1, LH), 'grigio_armadio', smussa=0.008))
    p.append(C.box_da('retro', (-a, y1 - t, Z0), (a, y1, LH), 'grigio_armadio', smussa=0.006))
    for k in range(N + 1):
        x = -a + k * LW
        p.append(C.box_da(f'divisorio{k}', (x - t / 2 if 0 < k < N else (x if k == 0 else x - t), y0, Z0), (x + t / 2 if 0 < k < N else (x + t if k == 0 else x), y1, LH), 'grigio_armadio', smussa=0.006))
    dentro = [_contenuto(i, -a + LW * (i + 0.5), p) for i in range(N)]
    blocco = C.unisci('F5_Armadietti', p, (0, 0, 0))
    for o in sum(dentro, []):
        C.figlio(o, blocco)

    ante, lucchetti = [], []
    yd0, yd1 = y0 - 0.02, y0
    for i in range(N):
        xa, xb = -a + i * LW + 0.004, -a + (i + 1) * LW - 0.004
        pv = (xa, yd0 + 0.002)
        q = []
        q.append(C.box_da('anta', (xa, yd0, Z0 + 0.01), (xb, yd1, LH - 0.01), 'f5_anta', smussa=0.008))
        xc = (xa + xb) / 2
        # feritoie in alto e in basso
        for k in range(4):
            for z in (LH - 0.2 - k * 0.035, Z0 + 0.12 + k * 0.035):
                q.append(C.box_da(f'feritoia{k}{z}', (xc - 0.13, yd0 - 0.004, z), (xc + 0.13, yd0, z + 0.014), 'inchiostro', smussa=0))
        # portanome con il numero
        q.append(C.box_da('portanome', (xc - 0.08, yd0 - 0.006, 1.44), (xc + 0.08, yd0, 1.53), 'targhetta', smussa=0.004))
        q.append(scritta('numero', NUMERI[i], 0.055, (xc, yd0 - 0.0085, 1.485), DAVANTI, 'inchiostro'))
        # maniglia e occhiello per il lucchetto
        xm = xb - 0.07
        q.append(C.box_da('maniglia_base', (xm - 0.022, yd0 - 0.012, 0.98), (xm + 0.022, yd0, 1.14), 'ferro_medio', smussa=0.006, seg=1))
        q.append(C.box_da('maniglia', (xm - 0.014, yd0 - 0.04, 1.0), (xm + 0.014, yd0 - 0.012, 1.05), 'ferro_scuro', smussa=0.006))
        q.append(C.box_da('occhiello', (xm - 0.006, yd0 - 0.035, 1.085), (xm + 0.006, yd0 - 0.012, 1.125), 'ferro_scuro', smussa=0.003, seg=1))
        for z in (0.35, 1.7):
            q.append(C.cil(f'cerniera{z}', 0.009, 0.08, (pv[0], pv[1], z), 'ferro_medio', seg=8))
        anta = C.unisci(f'F5_Anta_{i + 1}', q, (pv[0], pv[1], 0))
        # lucchetto appeso all'occhiello
        yl, zl = yd0 - 0.024, 1.1
        r = [_tubo('arco', [(xm - 0.014, yl, zl - 0.04), (xm - 0.014, yl, zl - 0.005), (xm, yl, zl + 0.01), (xm + 0.014, yl, zl - 0.005), (xm + 0.014, yl, zl - 0.04)], 0.004, 'acciaio_anello'),
             C.box('corpo', (0.046, 0.02, 0.045), (xm, yl, zl - 0.06), 'ottone', smussa=0.008, seg=1),
             C.cil('toppa', 0.005, 0.004, (xm, yl - 0.011, zl - 0.068), 'inchiostro', asse='Y', seg=8)]
        lucchetto = C.unisci(f'F5_Lucchetto_{i + 1}', r, (xm, yl, zl + 0.01))
        C.figlio(lucchetto, anta)
        C.figlio(anta, blocco)
        ante.append(anta)
        lucchetti.append(lucchetto)
    return blocco, ante, lucchetti, dentro


# ---------------------------------------------------------------- panca con l'appendiabiti
def _panca():
    p = []
    L, P, H = LP, PP, HP
    xs = (-(L / 2 - 0.2), 0.0, L / 2 - 0.2)          # tre cavalletti
    for i, x in enumerate(xs):
        for sy in (-1, 1):
            p.append(C.box_da(f'gamba{i}{sy}', (x - 0.02, sy * 0.105 - 0.02, 0.0), (x + 0.02, sy * 0.105 + 0.02, H - 0.04), 'ferro_medio', smussa=0.008, seg=1))
            p.append(C.cil(f'piedino{i}{sy}', 0.024, 0.02, (x, sy * 0.105, 0.01), 'gomma_nera', seg=8))
        p.append(C.box_da(f'traverso{i}', (x - 0.02, -0.135, H - 0.07), (x + 0.02, 0.135, H - 0.035), 'ferro_medio', smussa=0.008, seg=1))
        p.append(C.box_da(f'traverso_basso{i}', (x - 0.02, -0.125, 0.1), (x + 0.02, 0.125, 0.13), 'ferro_medio', smussa=0.008, seg=1))
    # poggiascarpe e tre listelli di legno
    for sy in (-1, 1):
        p.append(C.box_da(f'poggiascarpe{sy}', (-L / 2 + 0.16, sy * 0.055 - 0.03, 0.13), (L / 2 - 0.16, sy * 0.055 + 0.03, 0.155), 'legno_chiaro', smussa=0.008, seg=1))
    for k in range(3):
        y = (k - 1) * 0.1
        p.append(C.box_da(f'listello{k}', (-L / 2, y - 0.046, H - 0.035), (L / 2, y + 0.046, H), 'legno_chiaro', smussa=0.012, seg=2))
    # appendiabiti a colonna sul cavalletto di mezzo: palo tondo e quattro ganci doppi a raggiera
    zt = 1.72
    p.append(C.cil('colonna', 0.026, zt - (H - 0.07), (0, 0, (zt + H - 0.07) / 2), 'ferro_medio', seg=10))
    p.append(C.cil('collare', 0.04, 0.04, (0, 0, H + 0.02), 'ferro_scuro', seg=10))
    p.append(C.cil('mozzo', 0.04, 0.06, (0, 0, zt - 0.06), 'ferro_scuro', seg=10))
    for k in range(4):
        a = math.radians(45 + 90 * k)
        c, s = math.cos(a), math.sin(a)
        p.append(_tubo(f'gancio{k}', [(0.03 * c, 0.03 * s, zt - 0.06), (0.13 * c, 0.13 * s, zt - 0.12), (0.17 * c, 0.17 * s, zt - 0.05)], 0.011, 'ferro_scuro'))
        p.append(_tubo(f'gancetto{k}', [(0.03 * c, 0.03 * s, zt - 0.08), (0.08 * c, 0.08 * s, zt - 0.2), (0.11 * c, 0.11 * s, zt - 0.15)], 0.009, 'ferro_scuro'))
    panca = C.unisci('F5_Panca', p, (0, 0, 0))

    # asciugamano piegato sulla panca; sulla colonna una giacca davanti, un telo dietro e il cappello in cima:
    # oggetti a parte, figli della panca
    r8 = (0, 0, math.radians(8))
    q = [C.box('asciugamano', (0.32, 0.22, 0.07), (0.85, 0.0, H + 0.035), 'lenzuolo', smussa=0.025, seg=3, rot=r8),
         C.box('asciugamano_riga', (0.325, 0.225, 0.015), (0.85, 0.0, H + 0.035), 'stoffa_blu', smussa=0.006, seg=1, rot=r8)]
    asciugamano = C.unisci('F5_Asciugamano', q, (0.85, 0.0, H))

    def aggancio(k):
        """Fondo del gancio grande k (dove posa la stoffa appesa)."""
        a = math.radians(45 + 90 * k)
        return (0.13 * math.cos(a), 0.13 * math.sin(a), zt - 0.12)

    gx, gy = 0.1, -0.09                  # giacca appesa al gancio davanti a destra, col davanti verso -Y
    q = [C.box('giacca_spalle', (0.36, 0.11, 0.09), (gx, gy, zt - 0.15), 'blu_agenti', smussa=0.04, seg=2),
         C.box('giacca', (0.32, 0.1, 0.52), (gx, gy, zt - 0.43), 'blu_agenti', smussa=0.04, seg=2),
         C.box('giacca_bottoni', (0.015, 0.01, 0.42), (gx, gy - 0.051, zt - 0.42), 'inchiostro', smussa=0.004, seg=1),
         C.box('giacca_mostrina', (0.05, 0.01, 0.035), (gx - 0.08, gy - 0.052, zt - 0.24), 'ottone', smussa=0.004, seg=1)]
    giacca = C.unisci('F5_GiaccaPanca', q, aggancio(3))
    gx, gy = -0.1, 0.1                   # telo al gancio dietro a sinistra
    q = [C.box('telo', (0.18, 0.04, 0.46), (gx, gy, zt - 0.28), 'lenzuolo', smussa=0.016, seg=2),
         C.box('telo_riga', (0.184, 0.044, 0.03), (gx, gy, zt - 0.44), 'stoffa_blu', smussa=0.005, seg=1)]
    telo = C.unisci('F5_Telo', q, aggancio(1))
    zc = zt                              # il cappello posa sulla cima della colonna
    q = [C.cil('calotta', 0.11, 0.06, (0, 0, zc + 0.05), 'blu_agenti', smussa=0.02, seg=12),
         C.cil('fascia', 0.1, 0.035, (0, 0, zc + 0.017), 'inchiostro', seg=12),
         C.box('visiera', (0.15, 0.08, 0.012), (0, -0.1, zc + 0.005), 'plastica_nera', smussa=0.012, seg=2, rot=(math.radians(-12), 0, 0))]
    cappello = C.unisci('F5_CappelloPanca', q, (0, 0, zc))
    stoffe = [asciugamano, giacca, telo, cappello]
    for o in stoffe:
        C.figlio(o, panca)
    return panca, stoffe


# ---------------------------------------------------------------- carrello delle divise sporche
def _cesta():
    p = []
    L, P, H = 0.9, 0.6, 0.9
    zr = H                      # bordo del telaio
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (L / 2 - 0.02), sy * (P / 2 - 0.02)
            p.append(C.cil(f'montante{sx}{sy}', 0.014, zr - 0.12, (x, y, 0.12 + (zr - 0.12) / 2), 'ferro_medio', seg=8))
            p.append(C.box_da(f'forcella{sx}{sy}', (x - 0.02, y - 0.02, 0.085), (x + 0.02, y + 0.02, 0.13), 'ferro_scuro', smussa=0.006))
            p.append(C.cil(f'ruota{sx}{sy}', 0.045, 0.03, (x, y, 0.045), 'gomma_nera', asse='X', smussa=0.01, seg=12))
    for z in (zr, 0.14):
        for sy in (-1, 1):
            p.append(C.cil(f'lungo{z}{sy}', 0.014, L - 0.04, (0, sy * (P / 2 - 0.02), z), 'ferro_medio', asse='X', seg=8))
        for sx in (-1, 1):
            p.append(C.cil(f'corto{z}{sx}', 0.014, P - 0.04, (sx * (L / 2 - 0.02), 0, z), 'ferro_medio', asse='Y', seg=8))
    # sacco di tela con il risvolto sul bordo
    p.append(C.box_da('sacco', (-L / 2 + 0.03, -P / 2 + 0.03, 0.2), (L / 2 - 0.03, P / 2 - 0.03, zr - 0.02), 'tela_grezza', smussa=0.06, seg=3))
    for sy in (-1, 1):
        p.append(C.box_da(f'risvolto{sy}', (-L / 2 - 0.005, sy * (P / 2 - 0.02) - 0.022, zr - 0.12), (L / 2 + 0.005, sy * (P / 2 - 0.02) + 0.022, zr + 0.02), 'tela_grezza', smussa=0.018, seg=2))
    for sx in (-1, 1):
        p.append(C.box_da(f'risvolto_c{sx}', (sx * (L / 2 - 0.02) - 0.022, -P / 2 - 0.005, zr - 0.12), (sx * (L / 2 - 0.02) + 0.022, P / 2 + 0.005, zr + 0.02), 'tela_grezza', smussa=0.018, seg=2))
    # cartellino cucito sul davanti
    p.append(C.box_da('cartellino', (-0.17, -P / 2 - 0.03, zr - 0.3), (0.17, -P / 2 - 0.022, zr - 0.18), 'targhetta', smussa=0.006))
    p.append(scritta('scritta', 'DIVISE', 0.06, (0, -P / 2 - 0.034, zr - 0.24), DAVANTI, 'inchiostro'))
    # divise ammucchiate che spuntano dal sacco, e una manica che pende fuori: il mucchio resta nella cesta,
    # i due pezzi in cima (pantaloni blu e camicia azzurra) sono oggetti a parte
    sopra = []
    for k, (x, y, z, r, sx, sy, sz, mat) in enumerate([
            (-0.18, -0.05, zr - 0.02, 12, 0.34, 0.3, 0.14, 'blu_agenti'), (0.15, 0.06, zr - 0.01, -20, 0.36, 0.28, 0.15, 'blu_agenti'),
            (0.02, -0.1, zr + 0.04, 35, 0.28, 0.2, 0.1, 'stoffa_blu'), (-0.05, 0.12, zr + 0.03, -5, 0.3, 0.18, 0.1, 'azzurro')]):
        pezzo = C.box(f'divisa{k}', (sx, sy, sz), (x, y, z), mat, smussa=0.05, seg=3, rot=(math.radians(4), math.radians(-6), math.radians(r)))
        if k < 2:
            p.append(pezzo)
        else:
            sopra.append(C.unisci(f'F5_DivisaSporca_{k - 1}', [pezzo], (x, y, z - sz / 2)))
    p.append(C.tubo('manica', [(0.28, -0.12, zr + 0.03), (0.42, -0.2, zr + 0.02), (0.47, -0.3, zr - 0.08), (0.46, -0.33, zr - 0.25)], 0.04, 'blu_agenti', seg=8))
    cesta = C.unisci('F5_Cesta', p, (0, 0, 0))
    for o in sopra:
        C.figlio(o, cesta)
    return cesta, sopra


# ---------------------------------------------------------------- copie per l'anteprima
def _copia(o, padre=None):
    """Copia di un oggetto con tutti i figli (stessa mesh), per ripetere i blocchi nella stanza dell'anteprima.
    Restituisce {nome dell'originale: copia}; la radice è sotto None."""
    c = o.copy()
    C._coll.objects.link(c)
    if padre is not None:
        c.parent = padre
        c.matrix_parent_inverse = o.matrix_parent_inverse.copy()     # assegnare il padre la azzera
    out = {None if padre is None else o.name: c}
    for f in o.children:
        out.update(_copia(f, c))
    return out


def costruisci(contorno=True):
    C.collezione('F5 Spogliatoio')
    blocco, ante, lucchetti, dentro = _armadietti()
    panca, stoffe = _panca()
    cesta, sporche = _cesta()
    radici = [blocco, panca, cesta]

    # stanza come in pianta: x 43,40–54,00, y 16,50–23,50 (la y della pianta cresce verso sud: qui Y = 20 - y, X = x - 48,7)
    stanza, vicino, copie = [], [], []
    if contorno:
        stanza = C.plastico(-5.3, -3.5, 5.3, 3.5, muri=('N', 'W'), alto=2.4)
        vicino = C.plastico(-2.0, -1.75, 2.75, 0.24, muri=('N', 'W'), alto=2.4)
        C.collezione('Anteprima (non si esporta)')
        copie = [_copia(blocco) for _ in range(3)] + [_copia(panca)]
    tutte_copie = [o for c in copie for o in c.values()]
    cont = stanza + vicino + tutte_copie

    def mostra(oggetti, si):
        for o in oggetti:
            o.hide_render = not si

    # file: davanti a 17,55 (fila nord, guarda verso la panca) e a 18,95 (fila sud, girata); panca a 18,10–18,40
    YN, YS, YP = 20 - 17.325, 20 - 19.175, 20 - 18.25
    XA, XB = 46 + 1.5 - 48.7, 49 + 1.5 - 48.7

    def posa_stanza():
        mostra(vicino, False)
        mostra(stanza + tutte_copie, True)
        for o in ante + lucchetti:
            o.hide_render = False
            o.rotation_euler.z = 0
        for o in sum(dentro, []):
            o.hide_render = False
        blocco.location, blocco.rotation_euler.z = (XA, YN, 0), 0
        for c, (x, y, rz) in zip(copie[:3], ((XB, YN, 0), (XA, YS, math.pi), (XB, YS, math.pi))):
            c[None].location = (x, y, 0)
            c[None].rotation_euler.z = rz
        copie[3][None].location = (XB, YP, 0)
        panca.location = (XA, YP, 0)
        # un armadietto della fila nord socchiuso, col lucchetto tolto
        copie[0][ante[3].name].rotation_euler.z = math.radians(-55)
        copie[0][lucchetti[3].name].hide_render = True
        # cesta: 44,00–45,50 × 21,60–22,90
        cesta.location = (44.75 - 48.7, 20 - 22.25, 0)
        cesta.rotation_euler.z = math.radians(-8)

    def posa_vicino():
        mostra(stanza + tutte_copie, False)
        mostra(vicino, True)
        blocco.location, blocco.rotation_euler.z = (-0.3, 0.0, 0), 0
        ante[3].rotation_euler.z = math.radians(-100)
        lucchetti[3].hide_render = True          # il lucchetto dell'armadietto aperto è stato tolto
        panca.location = (-0.3, -1.05, 0)
        # dall'armadietto aperto la giacca è stata presa e il cappello è posato sulla panca
        cappello, giacca, _ = dentro[3]
        giacca.hide_render = True
        cappello.parent = None
        cappello.location = (-0.3 + 0.45, -1.05 + 0.02, HP)
        cappello.rotation_euler = (0, 0, math.radians(25))
        cesta.location = (2.15, -0.75, 0)
        cesta.rotation_euler.z = math.radians(-12)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'pezzi': {**{f'anta_{i + 1}': a for i, a in enumerate(ante)}, **{f'lucchetto_{i + 1}': l for i, l in enumerate(lucchetti)}},
        'viste': [
            dict(nome='', azimut=84, quota=52, lente=35, posa=posa_stanza, inquadra=radici + stanza, margine=0.96, lato=(1200, 1100)),
            dict(nome='aperto', azimut=26, quota=20, lente=50, posa=posa_vicino, inquadra=radici + vicino, margine=0.95, lato=(1200, 1050)),
        ],
    }
