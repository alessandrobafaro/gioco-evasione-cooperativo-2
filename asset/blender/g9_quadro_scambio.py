# G9 · Quadro di scambio del gruppo elettrogeno (sotterraneo, contro il muro ovest del locale del generatore; in pianta
# 1,80 × 0,30 m). Sceglie da dove arriva la corrente: dalla RETE o dal GENERATORE. Nella via di fuga 1, a gasolio chiuso
# (valvola di G7), spostare la leva sul generatore lascia il carcere al buio; con il gasolio aperto il generatore parte.
# Armadio grigio 1,80 × 0,30 m, alto 2,00 m con lo zoccolo. A sinistra lo scomparto con la porta (dentro: i due grossi
# contattori RETE e GENERATORE, le sbarre di rame, la morsettiera); a destra il pannello fisso con la leva rossa del
# commutatore, le scritte RETE in alto e GENERATORE in basso, le due spie e la targa QUADRO DI SCAMBIO.
#
# Oggetti per il gioco (origine a terra al centro dell'ingombro, davanti verso -Y, il retro contro il muro):
#   G9_Quadro       l'armadio, fisso (il vano a sinistra è fatto di pannelli: dietro la porta c'è spazio vero).
#     G9_Leva       figlia: la leva del commutatore. Perno sul mozzo, in (0,45, -0,22, 1,15). Ruota su X:
#                   0° = su, RETE (riposo); +180° = giù, GENERATORE (passa davanti, verso -Y, come la leva di G2).
#     G9_Porta      figlia: la porta dello scomparto di sinistra. Perno sull'asse delle cerniere, a sinistra
#                   (x = -0,875, y = -0,18), verticale. Ruota su Z da 0° (chiusa) a -105° (aperta: il bordo con la
#                   maniglia viene avanti, verso -Y).
#     G9_SpiaRete, G9_SpiaGeneratore
#                   figlie: le due spie tonde (verde e arancio), con luce propria; nel gioco si accende quella della
#                   fonte scelta (con il buio, nessuna). Origine al centro di ciascuna.
import math
import bpy
import comune as C

NOME = 'G9-quadro-scambio'
W, D, H = 1.80, 0.30, 2.00
YF = -D / 2
PL = (0.45, YF - 0.07, 1.15)           # perno della leva
LP = (-W / 2 + 0.02, -0.02)            # luce della porta (x0, x1)

C.colori({
    'g9_porta':      ('#C3CACF', 0.50, 0),
    'g9_verde':      ('#4FA36A', 0.45, 0),
    'g9_spia_rete':  ('#46E06A', 0.30, 3),
    'g9_spia_gen':   ('#FF9A2E', 0.30, 3),
})


def _testo(nome, s, alto, spessore, loc, rot, mat, grassetto=0.0, risoluzione=2):
    """Come C.testo, ma con le curve delle lettere più rade (come in C5): le scritte pesano meno."""
    cu = bpy.data.curves.new(nome, 'FONT')
    cu.body = s
    cu.size = alto
    cu.extrude = spessore / 2
    cu.offset = grassetto
    cu.align_x = 'CENTER'
    cu.align_y = 'CENTER'
    cu.resolution_u = risoluzione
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


def _armadio():
    p = []
    t = 0.02
    yb = D / 2
    p.append(C.box_da('zoccolo', (-W / 2 + 0.02, YF + 0.03, 0), (W / 2 - 0.02, yb - 0.02, 0.1), 'ferro_scuro', smussa=0.01))
    for s in (-1, 1):
        p.append(C.box_da(f'fianco{s}', (s * W / 2 - (t if s > 0 else 0), YF, 0.1), (s * W / 2 + (0 if s > 0 else t), yb, H), 'grigio_armadio', smussa=0.008))
    p.append(C.box_da('schiena', (-W / 2 + t, yb - t, 0.1), (W / 2 - t, yb, H), 'grigio_armadio', smussa=0.004))
    p.append(C.box_da('fondo', (-W / 2 + t, YF, 0.1), (W / 2 - t, yb - t, 0.14), 'grigio_armadio', smussa=0.006))
    p.append(C.box_da('cappello', (-W / 2 - 0.02, YF - 0.025, H - 0.02), (W / 2 + 0.02, yb + 0.02, H + 0.03), 'grigio_armadio', smussa=0.012))
    p.append(C.box_da('cielo', (-W / 2 + t, YF, H - 0.05), (W / 2 - t, yb - t, H), 'grigio_armadio', smussa=0.006))
    p.append(C.box_da('divisorio', (-0.01, YF, 0.14), (0.01, yb - t, H - 0.05), 'grigio_armadio', smussa=0.004))
    # canalina dei cavi che sale al soffitto (3,00 m), come quella del quadro generale
    p.append(C.box_da('canalina', (-0.6, yb - 0.16, H + 0.03), (-0.3, yb - 0.02, 3.0), 'grigio_armadio', smussa=0.008))

    # scomparto di sinistra: piastra arancio, i due contattori grossi, le sbarre, la morsettiera
    yp = yb - t - 0.012
    x0, x1 = LP
    p.append(C.box_da('piastra', (x0 + 0.04, yp, 0.24), (x1 - 0.04, yb - t, H - 0.12), 'arancio', smussa=0.004))
    for k, (x, nome, col) in enumerate(((-0.65, 'RETE', 'g9_verde'), (-0.3, 'GEN', 'arancio'))):
        p.append(C.box_da(f'contattore{k}', (x - 0.12, yp - 0.16, 1.0), (x + 0.12, yp, 1.4), 'plastica_grigia', smussa=0.012))
        p.append(C.box_da(f'contattore_fronte{k}', (x - 0.08, yp - 0.166, 1.12), (x + 0.08, yp - 0.16, 1.3), 'plastica_bianca', smussa=0, seg=1))
        p.append(C.box_da(f'contattore_targa{k}', (x - 0.07, yp - 0.17, 1.24), (x + 0.07, yp - 0.166, 1.29), col, smussa=0, seg=1))
        p.append(_testo(f'contattore_scritta{k}', nome, 0.036, 0.003, (x, yp - 0.172, 1.265), DAVANTI, 'bianco_smalto'))
        for j in range(3):
            xc = x - 0.07 + j * 0.07
            p.append(C.cil(f'cavo_su{k}{j}', 0.016, H - 0.12 - 1.4, (xc, yp - 0.05, (1.4 + H - 0.12) / 2), 'gomma_nera', seg=8))
            p.append(C.cil(f'cavo_giu{k}{j}', 0.016, 1.0 - 0.64, (xc, yp - 0.05, (1.0 + 0.64) / 2), 'gomma_nera', seg=8))
    # l'interblocco fra i due contattori (non possono stare chiusi insieme)
    p.append(C.box_da('interblocco', (-0.53, yp - 0.12, 1.16), (-0.42, yp - 0.02, 1.24), 'ferro_scuro', smussa=0.006))
    for k in range(3):
        z = 0.58 + k * 0.06
        p.append(C.box_da(f'sbarra{k}', (x0 + 0.08, yp - 0.1, z), (x1 - 0.08, yp - 0.07, z + 0.02), 'rame', smussa=0.003, seg=1))
    for k in range(18):
        x = x0 + 0.1 + k * 0.038
        p.append(C.box_da(f'morsetto{k}', (x - 0.014, yp - 0.05, 0.3), (x + 0.014, yp, 0.42), 'giallo_sicurezza' if k % 6 == 0 else 'plastica_grigia', smussa=0, seg=1))

    # pannello fisso di destra con i comandi
    yq = YF - 0.004
    p.append(C.box_da('pannello', (0.01, YF - 0.025, 0.14), (W / 2 - 0.005, YF, H - 0.05), 'g9_porta', smussa=0.012))
    p.append(C.box_da('targa', (0.12, yq - 0.025, 1.78), (0.78, yq - 0.017, 1.92), 'targhetta', smussa=0.006))
    p.append(_testo('targa_scritta', 'QUADRO DI SCAMBIO', 0.055, 0.004, (0.45, yq - 0.027, 1.85), DAVANTI, 'inchiostro', grassetto=0.001))
    # disco giallo del commutatore, con le tacche delle due posizioni
    p.append(C.cil('disco', 0.12, 0.012, (PL[0], yq - 0.027, PL[2]), 'giallo_sicurezza', asse='Y', smussa=0.004, seg=24))
    p.append(C.cil('mozzo_fisso', 0.05, 0.03, (PL[0], yq - 0.045, PL[2]), 'ferro_scuro', asse='Y', smussa=0.006, seg=16))
    for k, dz in enumerate((1, -1)):
        p.append(C.box(f'tacca{k}', (0.02, 0.006, 0.05), (PL[0], yq - 0.035, PL[2] + dz * 0.09), 'inchiostro', smussa=0))
    # le scritte delle due posizioni, ognuna con la sua fascia colorata e la sua spia
    for k, (z, s, col) in enumerate(((1.6, 'RETE', 'g9_verde'), (0.66, 'GENERATORE', 'arancio'))):
        p.append(C.box_da(f'fascia{k}', (0.1, yq - 0.025, z - 0.065), (0.8, yq - 0.017, z + 0.065), col, smussa=0.008))
        p.append(_testo(f'scritta{k}', s, 0.075, 0.005, (0.45, yq - 0.028, z), DAVANTI, 'bianco_smalto', grassetto=0.0015))
        p.append(C.box(f'freccia{k}', (0.05, 0.006, 0.05), (0.45, yq - 0.022, z - math.copysign(0.105, z - PL[2])), 'inchiostro', smussa=0,
                       rot=(0, math.radians(45), 0)))
    for k, z in enumerate((1.38, 0.92)):
        p.append(C.cil(f'ghiera_spia{k}', 0.04, 0.02, (0.75, yq - 0.03, z), 'ferro_medio', asse='Y', smussa=0.004, seg=14))
    # cartello del pericolo elettrico in basso
    p.append(C.box_da('cartello', (0.25, yq - 0.024, 0.24), (0.65, yq - 0.017, 0.48), 'giallo_sicurezza', smussa=0.006))
    p.append(_testo('cartello_scritta', 'ALTA TENSIONE', 0.045, 0.003, (0.45, yq - 0.026, 0.36), DAVANTI, 'inchiostro', grassetto=0.001))
    return C.unisci('G9_Quadro', p, (0, 0, 0))


def _leva():
    x, y, z = PL
    q = [C.cil('mozzo', 0.04, 0.05, (x, y + 0.01, z), 'ferro_scuro', asse='X', smussa=0.006, seg=14),
         C.box_da('braccio', (x - 0.022, y - 0.022, z), (x + 0.022, y + 0.022, z + 0.34), 'rosso_sicurezza', smussa=0.008),
         C.cil('impugnatura', 0.03, 0.16, (x, y, z + 0.36), 'plastica_nera', asse='X', smussa=0.01, seg=12)]
    return C.unisci('G9_Leva', q, PL)


def _porta():
    x0, x1 = LP
    yp = YF - 0.025
    q = [C.box_da('porta', (x0, yp, 0.14), (x1, YF, H - 0.05), 'g9_porta', smussa=0.012)]
    for z in (0.45, 1.65):
        q.append(C.cil(f'cerniera{z}', 0.012, 0.09, (x0 + 0.005, yp - 0.005, z), 'ferro_medio', seg=8))
    q.append(C.box_da('maniglia_base', (x1 - 0.08, yp - 0.015, 1.02), (x1 - 0.04, yp, 1.18), 'inchiostro', smussa=0.006))
    q.append(C.box_da('maniglia', (x1 - 0.075, yp - 0.04, 0.96), (x1 - 0.045, yp - 0.015, 1.14), 'inchiostro', smussa=0.008))
    q.append(C.cil('serratura', 0.012, 0.01, (x1 - 0.06, yp - 0.018, 1.155), 'ferro_medio', asse='Y', seg=8))
    for k in range(4):
        q.append(C.box_da(f'feritoia{k}', (x0 + 0.12, yp - 0.006, 0.26 + k * 0.05), (x1 - 0.12, yp, 0.28 + k * 0.05), 'ferro_scuro', smussa=0.004, seg=1))
    # lo schema sulla porta: due linee che arrivano al commutatore, una sola che esce
    xm = (x0 + x1) / 2
    for nome, a, b in (('linea_r', (xm - 0.2, 1.82), (xm - 0.2, 1.62)), ('linea_g', (xm + 0.2, 1.82), (xm + 0.2, 1.62)),
                       ('linea_o', (xm - 0.2, 1.62), (xm + 0.2, 1.6)), ('linea_u', (xm, 1.61), (xm, 1.36))):
        q.append(C.box_da(nome, (min(a[0], b[0]) - 0.008, yp - 0.004, min(a[1], b[1]) - 0.008), (max(a[0], b[0]) + 0.008, yp, max(a[1], b[1]) + 0.008),
                          'inchiostro', smussa=0))
    for nome, x, col in (('r', xm - 0.2, 'g9_verde'), ('g', xm + 0.2, 'arancio')):
        q.append(C.cil(f'nodo_{nome}', 0.03, 0.006, (x, yp - 0.004, 1.84), col, asse='Y', seg=12))
    q.append(C.cil('nodo_u', 0.03, 0.006, (xm, yp - 0.004, 1.34), 'inchiostro', asse='Y', seg=12))
    return C.unisci('G9_Porta', q, (x0 + 0.005, yp - 0.005, 0))


def costruisci(contorno=True):
    C.collezione('G9 Quadro di scambio')
    quadro = _armadio()
    leva = _leva()
    porta = _porta()
    yq = YF - 0.004
    spie = []
    for nome, z, mat in (('G9_SpiaRete', 1.38, 'g9_spia_rete'), ('G9_SpiaGeneratore', 0.92, 'g9_spia_gen')):
        s = C.sfera(nome + '_vetro', 0.03, (0.75, yq - 0.04, z), mat, seg=12, scala=(1, 0.6, 1))
        spie.append(C.unisci(nome, [s], (0.75, yq - 0.04, z)))
    for o in [leva, porta] + spie:
        C.figlio(o, quadro)

    cont = []
    if contorno:
        cont = C.plastico(-1.3, -1.6, 1.3, D / 2, muri=('N',), alto=3.0, zoccolo=1.2)

    def posa(aperto):
        def f():
            leva.rotation_euler.x = math.radians(180 if aperto else 0)
            porta.rotation_euler.z = math.radians(-100 if aperto else 0)
            spie[0].hide_render = aperto
        return f

    tutti = [quadro, leva, porta] + spie
    return {
        'nome': NOME, 'radici': [quadro], 'contorno': cont, 'pezzi': {'leva': leva, 'porta': porta},
        'viste': [dict(nome='', azimut=24, quota=14, lente=40, posa=posa(False), inquadra=tutti + cont[:1], margine=0.9, lato=(1200, 1100)),
                  dict(nome='generatore', azimut=-30, quota=12, lente=40, posa=posa(True), inquadra=tutti, margine=0.9, lato=(1200, 1100))],
    }
