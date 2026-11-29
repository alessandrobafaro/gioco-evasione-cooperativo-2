# F13 · Docce degli agenti (spogliatoio degli agenti, primo piano dell'Ala C). In fondo allo spogliatoio, oltre il
# muretto della zona bagnata, due box doccia da 0,90 × 0,90 m affiancati lungo il muro sud, uno ogni 0,95 m.
# È il bagno del personale, più civile delle docce dei detenuti (B8): ogni doccia è un box chiuso da una tenda, con le
# pareti divisorie in laminato (HPL) sollevate da terra su piedini inox e alte 2,00 m, il piatto in ceramica con la
# piletta, il soffione fisso a muro (attacco nascosto), la doccetta sul saliscendi, il miscelatore esterno a leva con il
# deviatore, la mensolina con un flacone di bagnoschiuma e, fuori dalla tenda, il gancio con l'asciugamano.
# Il WC e i lavabi della stessa stanza sono di F12, con lo stesso laminato ('f13_hpl').
#
# Il modulo si ripete ogni 0,95 m lungo X; le pareti divisorie stanno a cavallo del confine fra due moduli
# (x = ±0,475). La parete in comune la mette il box di DESTRA (+X): ogni box ha sempre la sua parete sinistra (-X),
# con il gancio e l'asciugamano sul profilo di testa; la parete destra è un oggetto a parte, F13_Divisorio, che si
# tiene solo nell'ultimo box a destra della fila e si cancella in tutti gli altri (al suo posto c'è la parete sinistra
# del vicino). In una fila di n box le pareti sono quindi n + 1.
#
# Oggetti per il gioco:
#   F13_Box          origine sul muro di fondo (y = 0) a livello del pavimento, al centro del box; sporge verso -Y
#                    (0,925 m con il profilo delle pareti) e la tenda è sul davanti. Piatto, parete sinistra con gancio
#                    e asciugamano, bastone della tenda, soffione, saliscendi con la doccetta, miscelatore, mensolina
#   F13_Divisorio    figlio del box: la parete destra. Origine sul muro, a terra, nell'asse della parete (x = +0,475)
#   F13_Tenda        figlia del box: telo ondulato a tre onde con gli anelli. Origine sull'estremo fisso del bastone,
#                    a sinistra, nell'asse del bastone (x = -0,462, y = -0,87, z = 1,96). Si apre scalando su X da 1
#                    (chiusa, si esporta così) a 0,2 (aperta: le pieghe si stringono contro la parete sinistra)
#   F13_Leva         figlia del box: la leva del miscelatore, perno in cima alla cartuccia (0, -0,06, 1,17). A riposo
#                    (acqua chiusa) punta in avanti, un po' in giù; si apre ruotando su X da 0 a -30° (la punta si alza)
#   F13_Asciugamano  figlio del box: l'asciugamano appeso al gancio fuori dalla tenda (si prende). Origine nel punto
#                    di aggancio, sul gancio (x = -0,475, y = -0,967, z = 1,74); il gancio resta nel box
#   F13_Tappetino    tappetino antiscivolo da mettere davanti al box: origine a terra al centro (0,60 × 0,40 m)
import math
import bpy
import bmesh
import comune as C

NOME = 'F13-docce-agenti'

C.colori({
    'f13_hpl': ('#7E9FB8', 0.45, 0),          # laminato concordato con F12
    'f13_tenda': ('#EEDC9E', 0.90, 0),        # tenda giallina
})

PASSO = 0.95                 # un box ogni 0,95 m
XP = PASSO / 2               # asse delle pareti divisorie
TP = 0.026                   # spessore del laminato (un po' più del vero)
ZP0, ZP1 = 0.15, 2.00        # pannello: sollevato da terra, alto 2,00
YP = -0.905                  # testa del pannello, sul davanti
YF = YP - 0.02               # fronte del profilo di testa
LP, HP = 0.90, 0.07          # piatto 0,90 × 0,90 e la sua altezza
XB = XP - TP / 2             # estremi del bastone (facce interne delle pareti)
YB, ZB = -0.87, 1.96         # asse del bastone
ZM, YM = 1.10, -0.06         # miscelatore
ZC = ZM + 0.07               # cima della cartuccia, perno della leva
XS, YS = -0.22, -0.045       # saliscendi
ZA = 2.04                    # braccio del soffione


def _tubo(nome, punti, r, mat, passi=3, giro=1):
    """Come C.tubo ma leggero: pochi passi lungo la curva e pochi lati (giro=1: otto lati)."""
    cu = bpy.data.curves.new(nome, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = r
    cu.bevel_resolution = giro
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


def _cil_ruotato(nome, r, h, loc, rot, mat, seg=12, smussa=0.0):
    """Cilindro lungo Z ruotato a piacere (per la doccetta inclinata)."""
    return C._oggetto(nome, C._cil(r, h, seg), mat, loc, rot, smussa, 2)


# ---------------------------------------------------------------- pezzi del box
def _parete(x, n, p):
    """Parete divisoria in laminato nell'asse x: pannello, profilo a muro, profilo di testa e due piedini inox."""
    p.append(C.box_da(f'pannello{n}', (x - TP / 2, YP, ZP0), (x + TP / 2, -0.012, ZP1), 'f13_hpl', smussa=0.008, seg=2))
    p.append(C.box_da(f'profilo_muro{n}', (x - 0.02, -0.032, ZP0), (x + 0.02, 0, ZP1), 'inox', smussa=0.005, seg=1))
    p.append(C.box_da(f'profilo_testa{n}', (x - 0.021, YF, ZP0 - 0.004), (x + 0.021, YP + 0.014, ZP1 + 0.004), 'inox', smussa=0.009, seg=2))
    for y in (-0.17, YP + 0.075):
        p.append(C.cil(f'gamba{n}{y}', 0.012, ZP0 - 0.03, (x, y, 0.012 + (ZP0 - 0.03) / 2), 'inox', seg=10))
        p.append(C.cil(f'base{n}{y}', 0.022, 0.012, (x, y, 0.006), 'inox', seg=10))
        p.append(C.box_da(f'staffa{n}{y}', (x - TP / 2 - 0.006, y - 0.028, ZP0 - 0.03), (x + TP / 2 + 0.006, y + 0.028, ZP0 + 0.035), 'inox', smussa=0.004, seg=1))


def _piatto(p):
    """Piatto in ceramica con il bordo rialzato, la vasca ribassata e la piletta al centro."""
    bm = C._box(LP, LP, HP)
    sopra = [f for f in bm.faces if f.normal.z > 0.9]
    bmesh.ops.inset_individual(bm, faces=sopra, thickness=0.065, depth=0)
    bmesh.ops.translate(bm, verts=list(sopra[0].verts), vec=(0, 0, -0.028))
    p.append(C._oggetto('piatto', bm, 'ceramica', (0, -LP / 2, HP / 2), (0, 0, 0), 0.012, 2))
    zf = HP - 0.028
    p.append(C.cil('piletta', 0.06, 0.008, (0, -LP / 2, zf + 0.003), 'inox', seg=14))
    p.append(C.cil('piletta_buco', 0.045, 0.004, (0, -LP / 2, zf + 0.008), 'ferro_scuro', seg=14))
    for a in (0, 90):
        p.append(C.box(f'piletta_croce{a}', (0.088, 0.01, 0.006), (0, -LP / 2, zf + 0.01), 'inox', smussa=0, rot=(0, 0, math.radians(a))))


def _miscelatore(p):
    """Miscelatore esterno: due raccordi a muro, corpo orizzontale, cartuccia in cima, deviatore e uscita in basso."""
    for s in (-1, 1):
        x = s * 0.075
        p.append(C.cil(f'rosone{s}', 0.03, 0.012, (x, -0.006, ZM), 'inox', asse='Y', seg=12))
        p.append(C.cil(f'raccordo{s}', 0.011, 0.05, (x, -0.035, ZM), 'inox', asse='Y', seg=10))
    p.append(C.cil('corpo', 0.03, 0.22, (0, YM, ZM), 'inox', asse='X', seg=16, smussa=0.009))
    p.append(C.cil('cartuccia', 0.023, 0.05, (0, YM, ZM + 0.045), 'inox', seg=14))
    for x, m in ((-0.06, 'rosso_etichetta'), (0.06, 'plastica_blu')):
        p.append(C.cil(f'bollino{x}', 0.009, 0.006, (x, YM - 0.03, ZM), m, asse='Y', seg=10))
    # deviatore fra soffione e doccetta: pomello sulla testata sinistra
    p.append(C.cil('deviatore', 0.01, 0.03, (-0.125, YM, ZM), 'inox', asse='X', seg=10))
    p.append(C.box('deviatore_presa', (0.02, 0.016, 0.05), (-0.145, YM, ZM), 'inox', smussa=0.006, seg=1))
    # uscita della doccetta, sotto
    p.append(C.cil('uscita', 0.012, 0.035, (0, YM, ZM - 0.04), 'inox', seg=10))


def _leva(nome):
    q = [C.cil('mozzo', 0.024, 0.026, (0, YM, ZC + 0.013), 'inox', seg=12),
         C.box('braccio', (0.024, 0.13, 0.014), (0, YM - 0.08, ZC + 0.014), 'inox', smussa=0.0065, seg=2, rot=(math.radians(7), 0, 0))]
    return C.unisci(nome, q, (0, YM, ZC))


def _saliscendi(p):
    """Asta del saliscendi con il cursore, la doccetta appoggiata e il flessibile che scende dal miscelatore."""
    for z in (1.0, 1.84):
        p.append(C.cil(f'rosetta{z}', 0.022, 0.01, (XS, -0.005, z), 'inox', asse='Y', seg=12))
        p.append(C.cil(f'supporto{z}', 0.013, 0.045, (XS, -0.03, z), 'inox', asse='Y', seg=10))
    p.append(C.cil('asta', 0.011, 0.88, (XS, YS - 0.012, 1.42), 'inox', seg=10))
    zc = 1.58
    p.append(C.box('cursore', (0.042, 0.04, 0.065), (XS, YS - 0.012, zc), 'plastica_grigia', smussa=0.01, seg=1))
    p.append(C.box_da('forcella', (XS - 0.018, YS - 0.04, zc - 0.022), (XS + 0.018, YS - 0.07, zc + 0.022), 'plastica_grigia', smussa=0.006, seg=1))
    # doccetta: impugnatura inclinata in avanti, testa tonda con la faccia verso avanti-giù
    a = math.radians(20)
    u = (0, -math.sin(a), math.cos(a))           # asse dell'impugnatura
    n = (0, -math.cos(a), -math.sin(a))          # asse della testa
    h0 = (XS, YS - 0.085, zc)
    pt = lambda k, m=0: tuple(h0[i] + k * u[i] + m * n[i] for i in range(3))
    p.append(_cil_ruotato('impugnatura', 0.016, 0.2, pt(-0.04), (a, 0, 0), 'inox', seg=10))
    p.append(C._oggetto('testa_doccetta', C._cil(0.045, 0.034, 14, 0.03), 'inox', pt(0.085, 0.01), (math.pi / 2 + a, 0, 0), 0, 1))
    p.append(_cil_ruotato('faccia_doccetta', 0.036, 0.004, pt(0.085, 0.028), (math.pi / 2 + a, 0, 0), 'plastica_grigia', seg=14))
    # flessibile: scende dal miscelatore, fa l'ansa e risale all'impugnatura
    fondo = pt(-0.14)
    p.append(_tubo('flessibile', [(0, YM, ZM - 0.055), (0, YM - 0.015, 0.88), (-0.035, -0.09, 0.71), (-0.11, -0.1, 0.655),
                                   (-0.185, -0.1, 0.72), (XS, -0.095, 0.95), (XS, fondo[1], fondo[2] - 0.1), fondo], 0.011, 'acciaio_anello', passi=3))


def _soffione(p):
    """Braccio a muro (attacco nascosto) e soffione tondo, quasi a filo del bordo delle pareti."""
    p.append(C.cil('rosone_braccio', 0.03, 0.012, (0, -0.006, ZA), 'inox', asse='Y', seg=12))
    p.append(_tubo('braccio_soffione', [(0, -0.01, ZA), (0, -0.2, ZA), (0, -0.285, ZA - 0.012), (0, -0.3, ZA - 0.035)], 0.012, 'inox', passi=3))
    p.append(C.tornio('soffione', [(0.016, 0.03), (0.022, 0.02), (0.095, 0.007), (0.1, 0.0), (0.0, -0.004)], (0, -0.3, ZA - 0.07), 'inox', seg=20))


def _mensola(p):
    """Mensolina inox nell'angolo, con un flacone di bagnoschiuma (etichetta senza scritte)."""
    x0, x1, z = -0.445, -0.295, 1.24
    p.append(C.box_da('mensola', (x0, -0.11, z - 0.012), (x1, 0, z), 'inox', smussa=0.004, seg=1))
    p.append(C.box_da('mensola_bordo', (x0, -0.112, z), (x1, -0.1, z + 0.025), 'inox', smussa=0.004, seg=1))
    p.append(C.box_da('mensola_attacco', (x0 + 0.02, -0.012, z - 0.05), (x1 - 0.02, 0, z), 'inox', smussa=0.004, seg=1))
    xf = -0.375
    p.append(C.box('flacone', (0.075, 0.042, 0.15), (xf, -0.052, z + 0.075), 'plastica_verde', smussa=0.016, seg=2))
    p.append(C.box('etichetta', (0.06, 0.044, 0.07), (xf, -0.052, z + 0.07), 'targhetta', smussa=0.006, seg=1))
    p.append(C.cil('tappo', 0.017, 0.035, (xf, -0.052, z + 0.16), 'plastica_bianca', seg=10))


def _telo(nome, righe, onde, col, y0, mat, spessore, strisce=(), mat2=None):
    """Stoffa ondulata nel piano XZ: righe = [(z, x0, x1, ampiezza), ...] dall'alto in basso; le onde vanno in Y.
    Le fasce fra le righe elencate in `strisce` prendono il secondo colore."""
    bm = bmesh.new()
    vv = [[bm.verts.new((xa + (xb - xa) * i / col, y0 + amp * math.sin(2 * math.pi * onde * i / col), z)) for i in range(col + 1)]
          for z, xa, xb, amp in righe]
    for k in range(len(righe) - 1):
        for i in range(col):
            f = bm.faces.new((vv[k][i], vv[k][i + 1], vv[k + 1][i + 1], vv[k + 1][i]))
            f.material_index = 1 if k in strisce else 0
    ob = C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)
    if mat2:
        ob.data.materials.append(C.materiale(mat2))
    sol = ob.modifiers.new('Spessore', 'SOLIDIFY')
    sol.thickness = spessore
    sol.offset = 0
    return ob


def _asciugamano(p, nome):
    """Gancio sul profilo di testa della parete sinistra (in p) e asciugamano appeso fuori dalla tenda, raccolto sul
    gancio: l'asciugamano è un oggetto a parte, con l'origine nel punto di aggancio."""
    x, zg = -XP, 1.74
    p.append(C.box_da('gancio_base', (x - 0.017, YF - 0.012, zg - 0.04), (x + 0.017, YF + 0.002, zg + 0.03), 'inox', smussa=0.006, seg=1))
    p.append(_tubo('gancio', [(x, YF - 0.01, zg), (x, YF - 0.055, zg + 0.004), (x, YF - 0.07, zg + 0.04)], 0.008, 'inox', passi=2))
    ya = YF - 0.042
    q = [C.box('asciugamano_nodo', (0.09, 0.05, 0.08), (x, ya, zg - 0.01), 'stoffa_arancio', smussa=0.022, seg=2)]
    righe = [(zg - dz, x - w, x + w, a) for dz, w, a in
             ((0.0, 0.035, 0.006), (0.1, 0.1, 0.016), (0.25, 0.125, 0.022), (0.44, 0.13, 0.024), (0.46, 0.13, 0.024),
              (0.49, 0.13, 0.025), (0.51, 0.13, 0.025), (0.6, 0.13, 0.026))]
    q.append(_telo('asciugamano', righe, 2, 12, ya, 'stoffa_arancio', 0.018, strisce=(3, 5), mat2='lenzuolo'))
    return C.unisci(nome, q, (x, ya, zg))


def _tenda(nome):
    """Telo ondulato (tre onde larghe) appeso con gli anelli al bastone; origine sull'estremo fisso, a sinistra."""
    xa, xb = -XB + 0.02, XB - 0.02
    onde = 3
    telo = _telo('telo', [(ZB - 0.016, xa, xb, 0.032), (0.095, xa, xb, 0.04)], onde, 24, YB, 'f13_tenda', 0.008)
    parti = [telo]
    # anelli dove il telo passa sotto il bastone
    for k in range(2 * onde + 1):
        x = xa + (xb - xa) * k / (2 * onde)
        parti.append(C.cil(f'anello{k}', 0.022, 0.006, (x, YB, ZB), 'inox', asse='X', seg=10))
    return C.unisci(nome, parti, (-XB, YB, ZB))


def _modulo(n='', divisorio=True):
    """Un box doccia completo. n = '' per gli oggetti del gioco, un suffisso per le copie dell'anteprima."""
    p = []
    _piatto(p)
    _parete(-XP, 'sx', p)
    # bastone della tenda con le due flange
    p.append(C.cil('bastone', 0.012, 2 * XB, (0, YB, ZB), 'inox', asse='X', seg=12))
    for s in (-1, 1):
        p.append(C.cil(f'flangia{s}', 0.024, 0.012, (s * (XB - 0.006), YB, ZB), 'inox', asse='X', seg=12))
    _soffione(p)
    _miscelatore(p)
    _saliscendi(p)
    _mensola(p)
    asciugamano = _asciugamano(p, 'F13_Asciugamano' + n)
    box = C.unisci('F13_Box' + n, p, (0, 0, 0))
    figli = [_tenda('F13_Tenda' + n), _leva('F13_Leva' + n)]
    if divisorio:
        d = []
        _parete(XP, 'dx', d)
        figli.append(C.unisci('F13_Divisorio' + n, d, (XP, 0, 0)))
    figli.append(asciugamano)
    for f in figli:
        C.figlio(f, box)
    return [box] + figli


def _tappetino():
    p = []
    L, P = 0.60, 0.40
    p.append(C.box_da('tappeto', (-L / 2, -P / 2, 0), (L / 2, P / 2, 0.012), 'plastica_blu', smussa=0.006, seg=2))
    # fori antiscivolo
    for i in range(7):
        for j in range(4):
            x, y = -L / 2 + 0.06 + i * (L - 0.12) / 6, -P / 2 + 0.07 + j * (P - 0.14) / 3
            p.append(C.box('foro' + str(i) + str(j), (0.04, 0.04, 0.004), (x, y, 0.0115), 'blu_agenti', smussa=0))
    return C.unisci('F13_Tappetino', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('F13 Docce degli agenti')
    box, tenda, leva, div, asciugamano = _modulo()
    tapp = _tappetino()

    cont, copia = [], []
    if contorno:
        x0, x1 = -PASSO - XP - 0.27, XP + 0.5
        cont += C.plastico(x0, -1.75, x1, 0, muri=('N', 'W'), alto=2.5)
        C.collezione('Anteprima (non si esporta)')
        # parete piastrellata 20 × 20 cm, come nelle docce dei detenuti
        cont.append(C.box_da('piastrelle', (x0, -0.012, 0), (x1, 0, 2.2), 'piastrella', smussa=0))
        for k in range(1, 11):
            z = 0.2 * k
            cont.append(C.box_da(f'fuga_o{k}', (x0, -0.014, z - 0.003), (x1, -0.011, z + 0.003), 'cemento', smussa=0))
        x, k = x0 + 0.2, 0
        while x < x1 - 0.01:
            cont.append(C.box_da(f'fuga_v{k}', (x - 0.003, -0.014, 0), (x + 0.003, -0.011, 2.2), 'cemento', smussa=0))
            x, k = x + 0.2, k + 1
        cont.append(C.box_da('coprifilo', (x0, -0.03, 2.2), (x1, 0, 2.23), 'piastrella', smussa=0.008))
        # il secondo box, accanto a sinistra: senza la parete destra, che è la sinistra del primo
        copia = _modulo('_copia', divisorio=False)
        copia[0].location = (-PASSO, -0.014, 0)
        cont += copia

    def posa(aperta):
        def f():
            box.location = (0, -0.014, 0)
            tapp.location = (0.02, -1.22, 0)
            tapp.rotation_euler.z = math.radians(-4)
            s = 0.2 if aperta else 1.0
            for t in [tenda] + copia[1:2]:
                t.scale.x = s
            leva.rotation_euler.x = math.radians(-30 if aperta else 0)
            asciugamano.hide_render = aperta         # aperta: l'asciugamano è stato preso
        return f

    tutti = [box, div, tenda, leva, asciugamano, tapp] + cont
    return {
        'nome': NOME, 'radici': [box, tapp], 'contorno': cont,
        'pezzi': {'tenda': tenda, 'leva': leva, 'divisorio': div, 'asciugamano': asciugamano},
        'viste': [
            dict(nome='chiusa', azimut=26, quota=17, lente=50, posa=posa(False), inquadra=tutti, margine=0.95, lato=(1200, 1100)),
            dict(nome='aperta', azimut=26, quota=17, lente=50, posa=posa(True), inquadra=tutti, margine=0.95, lato=(1200, 1100)),
        ],
    }
