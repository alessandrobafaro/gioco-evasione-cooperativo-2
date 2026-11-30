# G10 · Borsa degli attrezzi del tecnico esterno, posata a terra (via di fuga 1). Il tecnico scende in centrale termica,
# posa la borsa e va ai contatori: in quel momento si prende dalla borsa il suo mazzo di chiavi (c'è quella del gruppo
# elettrogeno), e poi lo si rimette prima che torni.
# È la stessa borsa che il tecnico (M3_Tecnico) porta a tracolla: tela grigio scuro con il bordo e il fondo di gomma
# nera, aperta in alto; qui a grandezza vera (44 × 22 cm, alta 26), con i due manici, le tasche sul davanti con
# cacciaviti e pinze, e dentro martello, chiave inglese e tester. Il mazzo è quello di L15 (moschettone nero, tre chiavi,
# targhetta arancio C.T.), appoggiato in cima agli attrezzi, nella bocca della borsa.
#
# Oggetti per il gioco:
#   G10_Borsa   origine a terra al centro dell'ingombro; lunga lungo X, le tasche sul davanti (-Y). Aperta in alto: la tela
#               è fatta di pareti, dentro c'è spazio vero. Fissa (si sposta intera con il tecnico).
#     G10_Mazzo figlio: il mazzo di chiavi del tecnico, stessa forma e stessi colori di L15_MazzoTecnico. Origine al centro
#               del suo ingombro, in (0,03, -0,035, 0,298) rispetto alla borsa, girato di (14°, -6°, 8°) su X, Y, Z: le chiavi
#               pendono in avanti verso l'orlo. Si toglie
#               (il giocatore riceve L15_MazzoTecnico, "chiavi del tecnico") e si rimette nello stesso posto.
import math
import random
import bpy
import comune as C
import l15_mazzo_chiavi as L15

NOME = 'G10-borsa-tecnico'
LX, LY, LZ = 0.44, 0.22, 0.26
T = 0.012                                  # spessore della tela

C.colori({
    'g10_tela':   ('#3B4048', 0.85, 0),      # la stessa tela della borsa a tracolla di M3 (m_tela_attrezzi)
    'g10_cuoio':  ('#1E2024', 0.70, 0),
})

MAZZO = (0.03, -0.035, 0.298)              # dove sta il mazzo: appoggiato in cima agli attrezzi, nella bocca
MAZZO_ROT = (14, -6, 8)                    # e come è girato (gradi)


def _tubo(nome, punti, r, mat, passi=3):
    """Come C.tubo, ma con meno passi lungo la curva (come in I4): per i manici."""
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


def _borsa():
    p = []
    a, b = LX / 2, LY / 2
    # fondo di gomma, un po' più largo, e le quattro pareti di tela
    p.append(C.box_da('fondo', (-a - 0.008, -b - 0.008, 0), (a + 0.008, b + 0.008, 0.045), 'gomma_nera', smussa=0.012))
    for nome, q0, q1 in (('davanti', (-a, -b, 0.03), (a, -b + T, LZ)), ('dietro', (-a, b - T, 0.03), (a, b, LZ)),
                         ('sx', (-a, -b, 0.03), (-a + T, b, LZ)), ('dx', (a - T, -b, 0.03), (a, b, LZ))):
        p.append(C.box_da('tela_' + nome, q0, q1, 'g10_tela', smussa=0.005, seg=1))
    # orlo di gomma tutt'intorno alla bocca
    for nome, q0, q1 in (('davanti', (-a - 0.006, -b - 0.006, LZ - 0.025), (a + 0.006, -b + T + 0.004, LZ + 0.008)),
                         ('dietro', (-a - 0.006, b - T - 0.004, LZ - 0.025), (a + 0.006, b + 0.006, LZ + 0.008)),
                         ('sx', (-a - 0.006, -b - 0.006, LZ - 0.025), (-a + T + 0.004, b + 0.006, LZ + 0.008)),
                         ('dx', (a - T - 0.004, -b - 0.006, LZ - 0.025), (a + 0.006, b + 0.006, LZ + 0.008))):
        p.append(C.box_da('orlo_' + nome, q0, q1, 'gomma_nera', smussa=0.006, seg=1))
    # i due manici, dalle pareti lunghe, che si incontrano sopra la borsa
    for s in (-1, 1):
        y = s * (b - T / 2)
        for x in (-0.12, 0.12):
            p.append(C.box_da(f'attacco{s}{x}', (x - 0.025, y - 0.006 * s - 0.004, LZ - 0.09), (x + 0.025, y + 0.004, LZ - 0.01), 'g10_cuoio', smussa=0.003, seg=1))
        p.append(_tubo(f'manico{s}', [(-0.12, y, LZ - 0.02), (-0.09, y * 0.6, LZ + 0.12), (0.0, y * 0.35, LZ + 0.165), (0.09, y * 0.6, LZ + 0.12), (0.12, y, LZ - 0.02)],
                       0.011, 'g10_cuoio'))
    p.append(C.box_da('impugnatura', (-0.07, -0.02, LZ + 0.15), (0.07, 0.02, LZ + 0.185), 'g10_cuoio', smussa=0.012))
    # tasche sul davanti, con gli attrezzi che spuntano
    yd = -b - 0.03
    for k, x in enumerate((-0.14, 0.0, 0.14)):
        p.append(C.box_da(f'tasca{k}', (x - 0.06, yd, 0.06), (x + 0.06, -b + 0.002, 0.18), 'g10_tela', smussa=0.012, seg=2))
        p.append(C.box_da(f'tasca_orlo{k}', (x - 0.062, yd - 0.003, 0.165), (x + 0.062, yd + 0.012, 0.185), 'gomma_nera', smussa=0.004, seg=1))
    for k, (x, col, alto) in enumerate(((-0.165, 'plastica_gialla', 0.07), (-0.125, 'plastica_rossa', 0.06), (0.14, 'plastica_blu', 0.065))):
        p.append(C.cil(f'cacciavite{k}', 0.012, alto, (x, yd + 0.016, 0.18 + alto / 2 - 0.01), col, smussa=0.004, seg=8))
    # pinze nella tasca di mezzo: i due manici rossi aperti a V
    for s in (-1, 1):
        p.append(C.box(f'pinza{s}', (0.016, 0.012, 0.1), (s * 0.016, yd + 0.016, 0.21), 'rosso_sicurezza', smussa=0.004, seg=1, rot=(0, math.radians(-14 * s), 0)))
    p.append(C.box('pinza_testa', (0.035, 0.014, 0.04), (0, yd + 0.016, 0.27), 'ferro_scuro', smussa=0.006, seg=1))
    # dentro: martello, chiave inglese, tester giallo, un rotolo di nastro
    p.append(C.box_da('pieno', (-a + T, -b + T, 0.04), (a - T, b - T, 0.16), 'gomma_nera', smussa=0.01))
    p.append(C.cil('martello_manico', 0.014, 0.24, (-0.15, 0.04, 0.17), 'legno_chiaro', smussa=0.005, seg=10))
    p.append(C.box('martello_testa', (0.11, 0.032, 0.035), (-0.15, 0.04, 0.3), 'ferro_scuro', smussa=0.008, seg=1))
    ch = C.box('chiave_manico', (0.024, 0.01, 0.2), (-0.06, 0.05, 0.22), 'acciaio_anello', smussa=0.004, seg=1, rot=(0, math.radians(12), 0))
    p.append(ch)
    p.append(C.box('chiave_testa', (0.06, 0.014, 0.04), (-0.04, 0.05, 0.32), 'acciaio_anello', smussa=0.006, seg=1, rot=(0, math.radians(12), 0)))
    p.append(C.box('tester', (0.09, 0.045, 0.15), (0.13, 0.04, 0.2), 'giallo_sicurezza', smussa=0.012, seg=2, rot=(math.radians(-8), 0, math.radians(6))))
    p.append(C.box('tester_schermo', (0.06, 0.004, 0.04), (0.13, 0.014, 0.245), 'schermo', smussa=0, rot=(math.radians(-8), 0, math.radians(6))))
    p.append(C.cil('nastro', 0.04, 0.03, (0.05, 0.05, 0.175), 'plastica_nera', seg=14))
    return C.unisci('G10_Borsa', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('G10 Borsa del tecnico')
    borsa = _borsa()
    mazzo, _ = L15._tecnico()
    mazzo.name = 'G10_Mazzo'
    mazzo.data.name = 'G10_Mazzo'
    mazzo.location = MAZZO
    mazzo.rotation_euler = tuple(math.radians(g) for g in MAZZO_ROT)
    C.figlio(mazzo, borsa)

    cont = []
    if contorno:
        cont = C.plastico(-0.6, -0.55, 0.6, 0.4, muri=('N',), alto=0.9, zoccolo=0.9)

    def posa(fuori):
        def f():
            borsa.rotation_euler.z = math.radians(-12)
            if fuori:
                mazzo.parent = None
                mazzo.location = (0.12, -0.48, 0.012)
                mazzo.rotation_euler = (0, 0, math.radians(15))
        return f

    return {
        'nome': NOME, 'radici': [borsa], 'contorno': cont, 'pezzi': {'mazzo': mazzo},
        'viste': [dict(nome='', azimut=18, quota=34, lente=50, posa=posa(False), inquadra=[borsa, mazzo], margine=0.86, lato=(1100, 1000)),
                  dict(nome='mazzo-fuori', azimut=18, quota=40, lente=50, posa=posa(True), inquadra=[borsa, mazzo], margine=0.86, lato=(1100, 1000))],
    }
