# D6 · Controllo visitatori: metal detector a portale, nastro a raggi X per le borse e armadietti con la chiave.
# Dalla pianta (Ingresso e portineria): portale con i fianchi a 0,88 m l'uno dall'altro, profondo 0,60 m;
# nastro 1,90 × 0,70 m; armadietti 2,60 × 0,50 m (qui un blocco da 1,30 m: due blocchi riempiono la pianta).
#
# Oggetti per il gioco (un kit: le radici sono tutte esportate nell'origine):
#   D6_MetalDetector  origine a terra al centro del passaggio; si attraversa lungo Y. Le lampade in cima
#                     (verde e rossa) hanno luce propria: nel gioco si accende la rossa quando suona.
#   D6_RaggiX         origine a terra al centro; il nastro corre lungo X, le borse entrano da -X ed escono a +X;
#                     l'operatore sta dal lato -Y, davanti al monitor.
#   D6_Armadietti     blocco di 4 × 4 armadietti, origine a terra al centro, sportelli verso -Y.
#   D6_Anta01…16      figli del blocco, numerati da sinistra a destra e dall'alto in basso; perno sull'asse della
#                     cerniera (bordo sinistro); si aprono ruotando su Z da 0 a -100°. La chiave con la
#                     targhetta è nella serratura (fa parte dell'anta); il 03, il 10 e il 14 sono in uso, senza chiave.
import math
import bpy
import comune as C

NOME = 'D6-controllo-visitatori'
C.colori({'d6_tenda': ('#3A3F47', 0.85, 0)})


def _testo(nome, s, alto, spessore, loc, rot, mat, grassetto=0.0015, ris=2):
    """Come C.testo, ma con le curve delle lettere più rade (ris): per le scritte piccole e numerose."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = ris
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


# ---------------------------------------------------------------- metal detector
def _metal_detector():
    p = []
    lv, hv, prof, sp = 0.76, 2.02, 0.60, 0.12      # luce del passaggio, profondità, spessore dei fianchi
    xf = lv / 2 + sp / 2
    for s in (-1, 1):
        p.append(C.box(f'fianco{s}', (sp, prof, hv), (s * xf, 0, hv / 2 + 0.02), 'plastica_grigia', smussa=0.03, seg=3))
        # bordi scuri davanti e dietro, con la colonna di LED che si accende al passaggio
        for sy in (-1, 1):
            p.append(C.box(f'bordo{s}{sy}', (sp + 0.012, 0.04, hv - 0.04), (s * xf, sy * (prof / 2 - 0.015), hv / 2 + 0.02), 'plastica_nera', smussa=0.015, seg=2))
        for k in range(7):
            p.append(C.box(f'led{s}{k}', (0.05, 0.012, 0.09), (s * xf, -prof / 2 - 0.006, 0.45 + k * 0.19), 'led_verde', smussa=0.005))
        # piede a terra
        p.append(C.box(f'piede{s}', (sp + 0.08, prof + 0.06, 0.04), (s * xf, 0, 0.02), 'plastica_nera', smussa=0.012, seg=2))
    # traversa in alto con la centralina, il display e le due lampade
    lt = lv + 2 * sp
    p.append(C.box('traversa', (lt + 0.02, prof + 0.02, 0.24), (0, 0, hv + 0.02 + 0.12), 'plastica_grigia', smussa=0.035, seg=3))
    p.append(C.box('fascia', (lt + 0.03, prof + 0.03, 0.05), (0, 0, hv + 0.02 + 0.02), 'plastica_blu', smussa=0.012, seg=2))
    p.append(C.box('centralina', (0.42, 0.06, 0.16), (0, -prof / 2 - 0.03, hv + 0.15), 'plastica_nera', smussa=0.015, seg=2))
    p.append(C.box('display', (0.22, 0.01, 0.07), (-0.06, -prof / 2 - 0.062, hv + 0.15), 'schermo_verde', smussa=0.004))
    for k in range(3):
        p.append(C.cil(f'tasto{k}', 0.013, 0.014, (0.1 + k * 0.035, -prof / 2 - 0.064, hv + 0.15), 'plastica_bianca', asse='Y', smussa=0.004, seg=8))
    for s, col in ((-1, 'led_verde'), (1, 'led_rosso')):
        x = s * 0.30
        p.append(C.cil(f'base_lampada{s}', 0.04, 0.025, (x, 0, hv + 0.27), 'plastica_nera', smussa=0.006, seg=12))
        p.append(C.tornio(f'lampada{s}', [(0.032, 0.0), (0.034, 0.05), (0.022, 0.075), (0.0, 0.08)], (x, 0, hv + 0.28), col, seg=12))
    # cavo che scende al pavimento
    p.append(C.tubo('cavo', [(xf + 0.03, 0.2, hv), (xf + 0.11, 0.24, hv - 0.4), (xf + 0.1, 0.25, 0.3), (xf + 0.2, 0.25, 0.01)], 0.012, 'gomma_nera'))
    return C.unisci('D6_MetalDetector', p)


# ---------------------------------------------------------------- nastro a raggi X
def _raggi_x():
    p = []
    L, P = 1.90, 0.70
    zn = 0.78                     # piano del nastro
    lt = 0.95                     # lunghezza del tunnel
    # tunnel: cassone con l'apertura per le borse e la fascia blu
    tunnel = C.box_da('tunnel', (-lt / 2, -P / 2, 0.06), (lt / 2, P / 2, 1.32), 'bianco_smalto', smussa=0.04, seg=3)
    C.buca(tunnel, 'bocca', (lt + 0.4, 0.58, 0.42), (0, 0, zn + 0.21))
    p.append(tunnel)
    p.append(C.box_da('fascia', (-lt / 2 - 0.006, -P / 2 - 0.006, 1.1), (lt / 2 + 0.006, P / 2 + 0.006, 1.18), 'plastica_blu', smussa=0.01))
    p.append(C.box_da('zoccolo', (-lt / 2 + 0.02, -P / 2 + 0.02, 0.0), (lt / 2 - 0.02, P / 2 - 0.02, 0.07), 'plastica_nera', smussa=0.01))
    # tende di gomma a strisce, ai due capi del tunnel
    for s in (-1, 1):
        x = s * (lt / 2 - 0.02)
        for k in range(6):
            y = -0.29 + 0.58 * (k + 0.5) / 6
            p.append(C.box(f'tenda{s}{k}', (0.008, 0.088, 0.38), (x, y, zn + 0.23), 'd6_tenda', smussa=0.003))
    # cartello giallo di pericolo sul fianco
    p.append(C.box('cartello', (0.16, 0.01, 0.14), (-0.22, -P / 2 - 0.005, 0.95), 'giallo_sicurezza', smussa=0.006))
    p.append(C.cil('cartello_segno', 0.035, 0.012, (-0.22, -P / 2 - 0.01, 0.95), 'inchiostro', asse='Y', seg=12))
    # nastri d'entrata e d'uscita su rulli, con le sponde e le gambe
    for s in (-1, 1):
        x0, x1 = (s * lt / 2, s * L / 2)
        xa, xb = min(x0, x1), max(x0, x1)
        xm = (xa + xb) / 2
        p.append(C.box_da(f'nastro{s}', (xa - 0.02, -0.29, zn - 0.04), (xb, 0.29, zn), 'gomma_nera', smussa=0.012))
        for sy in (-1, 1):
            p.append(C.box_da(f'sponda{s}{sy}', (xa - 0.02, sy * 0.29 - 0.025, zn - 0.08), (xb + 0.01, sy * 0.29 + 0.025, zn + 0.03), 'alluminio', smussa=0.01))
        p.append(C.cil(f'rullo{s}', 0.045, 0.6, (s * (L / 2 - 0.03), 0, zn - 0.045), 'alluminio', asse='Y', seg=12))
        for sy in (-1, 1):
            p.append(C.box(f'gamba{s}{sy}', (0.05, 0.05, zn - 0.08), (s * (L / 2 - 0.08), sy * 0.26, (zn - 0.08) / 2), 'alluminio', smussa=0.01))
            p.append(C.cil(f'piede{s}{sy}', 0.03, 0.02, (s * (L / 2 - 0.08), sy * 0.26, 0.01), 'gomma_nera', seg=8))
        p.append(C.box(f'traverso{s}', (0.04, 0.5, 0.04), (s * (L / 2 - 0.08), 0, 0.2), 'alluminio', smussa=0.008))
        # rulli finti sotto il nastro, a vista sul fianco
        for k in range(3):
            p.append(C.cil(f'perno{s}{k}', 0.012, 0.02, (xm + (k - 1) * 0.12, -0.32, zn - 0.03), 'ferro_scuro', asse='Y', seg=8))
    # vaschetta grigia con una borsa, sul nastro d'entrata
    xv = -L / 2 + 0.25
    v = C.box_da('vaschetta', (xv - 0.2, -0.22, zn), (xv + 0.2, 0.22, zn + 0.09), 'plastica_grigia', smussa=0.012)
    C.buca(v, 'vaschetta_vuoto', (0.37, 0.41, 0.1), (xv, 0, zn + 0.1))
    p.append(v)
    p.append(C.box('borsa', (0.26, 0.14, 0.18), (xv, 0, zn + 0.1), 'similpelle', smussa=0.04, seg=3, rot=(0, 0, 0.15)))
    p.append(C.tubo('borsa_manico', [(xv - 0.09, -0.01, zn + 0.18), (xv - 0.06, -0.015, zn + 0.27), (xv + 0.06, 0.02, zn + 0.27), (xv + 0.09, 0.025, zn + 0.18)], 0.01, 'similpelle'))
    # monitor e quadro comandi dell'operatore, sul lato -Y a valle del tunnel
    xm = lt / 2 - 0.12
    p.append(C.box('braccio', (0.05, 0.16, 0.05), (xm, -P / 2 - 0.06, 1.0), 'plastica_grigia', smussa=0.01))
    p.append(C.box('quadro', (0.32, 0.18, 0.05), (xm, -P / 2 - 0.13, 1.0), 'plastica_grigia', smussa=0.015, rot=(math.radians(15), 0, 0)))
    for k in range(4):
        col = ('plastica_verde', 'plastica_rossa', 'plastica_bianca', 'plastica_bianca')[k]
        p.append(C.cil(f'comando{k}', 0.014, 0.02, (xm - 0.1 + k * 0.065, -P / 2 - 0.135, 1.03), col, smussa=0.004, seg=8, r2=0.012))
    p.append(C.box('monitor_asta', (0.04, 0.04, 0.24), (xm, -P / 2 + 0.06, 1.42), 'plastica_nera', smussa=0.01))
    p.append(C.box('monitor', (0.42, 0.06, 0.30), (xm, -P / 2 + 0.03, 1.62), 'plastica_nera', smussa=0.02, seg=2, rot=(math.radians(-8), 0, math.radians(-10))))
    p.append(C.box('monitor_schermo', (0.36, 0.01, 0.24), (xm - 0.006, -P / 2 - 0.003, 1.625), 'schermo_acceso', smussa=0.004, rot=(math.radians(-8), 0, math.radians(-10))))
    # la sagoma della borsa vista ai raggi X, sullo schermo
    p.append(C.box('monitor_sagoma', (0.14, 0.01, 0.09), (xm - 0.01, -P / 2 - 0.009, 1.615), 'arancio', smussa=0.01, rot=(math.radians(-8), 0, math.radians(-10))))
    return C.unisci('D6_RaggiX', p)


# ---------------------------------------------------------------- armadietti
NC, NR = 4, 4
AW, AP, AH, AZ = 1.30, 0.50, 1.86, 0.12      # larghezza, profondità, altezza, zoccolo
VUOTI = (3, 10, 14)                          # armadietti in uso: senza chiave


def _armadietti():
    p = []
    sp = 0.02
    p.append(C.box_da('fondo', (-AW / 2, AP / 2 - sp, 0), (AW / 2, AP / 2, AH), 'grigio_armadio', smussa=0.008))
    for s in (-1, 1):
        p.append(C.box_da(f'fianco{s}', (s * AW / 2 - (sp if s > 0 else 0), -AP / 2, 0), (s * AW / 2 + (0 if s > 0 else sp), AP / 2, AH), 'grigio_armadio', smussa=0.008))
    p.append(C.box_da('cielo', (-AW / 2, -AP / 2, AH - sp), (AW / 2, AP / 2, AH), 'grigio_armadio', smussa=0.008))
    # (lo zoccolo si ferma 2 mm prima del fondo: le due facce di dietro non stanno sullo stesso piano)
    p.append(C.box_da('zoccolo', (-AW / 2 + 0.03, -AP / 2 + 0.03, 0), (AW / 2 - 0.03, AP / 2 - 0.002, AZ), 'ferro_scuro', smussa=0.008))
    hc = (AH - AZ - sp) / NR
    wc = (AW - 2 * sp) / NC
    for r in range(NR + 1):
        z = AZ + r * hc
        p.append(C.box_da(f'ripiano{r}', (-AW / 2 + sp, -AP / 2, z - sp / 2), (AW / 2 - sp, AP / 2 - sp, z + sp / 2), 'grigio_armadio', smussa=0.004))
    for c in range(1, NC):
        x = -AW / 2 + sp + c * wc
        p.append(C.box_da(f'divisorio{c}', (x - 0.006, -AP / 2, AZ), (x + 0.006, AP / 2 - sp, AH - sp), 'grigio_armadio', smussa=0.003))
    # targa in alto
    p.append(C.box_da('targa', (-0.32, -AP / 2 - 0.012, AH + 0.02), (0.32, -AP / 2 + 0.03, AH + 0.14), 'targhetta', smussa=0.01))
    p.append(C.testo('targa_testo', 'VISITATORI', 0.065, 0.006, (0, -AP / 2 - 0.014, AH + 0.08), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.002))
    p.append(C.box_da('targa_staffa', (-0.3, -AP / 2, AH - 0.01), (0.3, -AP / 2 + 0.03, AH + 0.03), 'grigio_armadio', smussa=0.006))
    blocco = C.unisci('D6_Armadietti', p)

    ante = []
    n = 0
    for r in range(NR):
        for c in range(NC):
            n += 1
            x0 = -AW / 2 + sp + c * wc + 0.004
            x1 = x0 + wc - 0.008
            z0 = AZ + (NR - 1 - r) * hc + sp / 2 + 0.004
            z1 = z0 + hc - sp - 0.008
            y0, y1 = -AP / 2 - 0.018, -AP / 2
            q = [C.box_da(f'anta{n}', (x0, y0, z0), (x1, y1, z1), 'azzurro', smussa=0.006, seg=2)]
            xm, zm = (x0 + x1) / 2, (z0 + z1) / 2
            # feritoie d'aria in alto
            for k in range(3):
                q.append(C.box(f'feritoia{n}{k}', (wc * 0.5, 0.008, 0.012), (xm - 0.02, y0 - 0.002, z1 - 0.05 - k * 0.03), 'ferro_scuro', smussa=0))
            # numero su targhetta bianca
            q.append(C.box(f'numero_targa{n}', (0.09, 0.008, 0.06), (xm - 0.06, y0 - 0.003, zm - 0.04), 'targhetta', smussa=0.004, seg=1))
            q.append(_testo(f'numero{n}', f'{n:02d}', 0.042, 0.004, (xm - 0.06, y0 - 0.008, zm - 0.04), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0015))
            # serratura a cilindro sul lato libero, con la chiave e la targhetta arancione
            xs = x1 - 0.05
            q.append(C.cil(f'serratura{n}', 0.024, 0.02, (xs, y0 - 0.008, zm), 'acciaio_anello', asse='Y', seg=12))
            q.append(C.box(f'toppa{n}', (0.006, 0.01, 0.022), (xs, y0 - 0.018, zm), 'inchiostro', smussa=0.0))
            if n not in VUOTI:
                q.append(C.box(f'chiave_canna{n}', (0.008, 0.03, 0.02), (xs, y0 - 0.03, zm), 'ottone', smussa=0.002, seg=1))
                q.append(C.box(f'chiave_testa{n}', (0.012, 0.016, 0.05), (xs, y0 - 0.052, zm), 'plastica_arancio', smussa=0.005, seg=1))
                q.append(C.box(f'chiave_anello{n}', (0.006, 0.006, 0.03), (xs, y0 - 0.052, zm - 0.04), 'acciaio_anello', smussa=0.002, seg=1))
                q.append(C.box(f'chiave_targhetta{n}', (0.03, 0.006, 0.045), (xs, y0 - 0.052, zm - 0.075), 'plastica_arancio', smussa=0.006, seg=1))
            anta = C.unisci(f'D6_Anta{n:02d}', q, (x0, y1, z0))
            C.figlio(anta, blocco)
            ante.append(anta)
    return blocco, ante


def costruisci(contorno=True):
    C.collezione('D6 Controllo visitatori')
    md = _metal_detector()
    rx = _raggi_x()
    blocco, ante = _armadietti()

    cont = []
    if contorno:
        cont = C.plastico(-2.55, -1.2, 2.75, 0.6, muri=('N',), alto=2.6, zoccolo=1.2)

    def posa():
        blocco.location = (-1.75, 0.33, 0)
        md.location = (0.05, -0.45, 0)
        rx.location = (1.7, -0.3, 0)
        rx.rotation_euler.z = math.radians(-28)      # così si vede la bocca del tunnel
        for n in (2, 7):
            ante[n - 1].rotation_euler.z = math.radians(-100)

    return {
        'nome': NOME, 'radici': [md, rx, blocco], 'contorno': cont, 'pezzi': {f'anta{i + 1:02d}': a for i, a in enumerate(ante)},
        'viste': [dict(nome='', azimut=24, quota=16, lente=50, posa=posa, inquadra=[md, rx, blocco] + ante + cont, margine=0.95, lato=(1400, 900))],
    }
