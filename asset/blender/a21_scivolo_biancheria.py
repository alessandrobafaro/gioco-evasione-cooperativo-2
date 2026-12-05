# A21 · Scivolo della biancheria: dal locale biancheria (piano terra, accanto alle docce) scende dritto in lavanderia.
# Condotto in acciaio inox, luce 0,80 × 0,80 m: ci passa un sacco di lenzuola, e ci passa una persona.
# Tre pezzi da comporre: la bocca a muro con lo sportello a ribalta, il tratto verticale (due per piano), l'arrivo in
# basso con il becco inclinato e la tenda di strisce di gomma, sopra il carrello della biancheria sporca.
#
# Oggetti per il gioco:
#   A21_Bocca       a muro: origine sul muro (piano y = 0) a filo pavimento, al centro della bocca. La bocca (luce
#                   0,80 × 0,80, soglia a +0,70) sporge verso -Y con la cornice; dietro il muro la gola scende nella
#                   testa del condotto (asse in y = +0,70, da z = -0,50 a +1,70; flangia in basso a z = -0,50).
#     A21_Sportello figlio; perno sull'asse della cerniera in basso (y = -0,055, z = +0,68). Si apre a ribalta
#                   ruotando su X da 0 a +85° (il bordo alto viene verso la stanza).
#   A21_Tratto      tratto verticale lungo 1,75 m con le flange alle teste; origine sull'asse alla testa bassa.
#                   Si impilano ogni 1,75 m sotto la testa della bocca: il primo ha la testa alta a z = -0,50 della
#                   bocca (da piano terra a sotterraneo l'Arrivo si attacca direttamente lì, senza tratti).
#   A21_Arrivo      origine sull'asse alla testa alta (z = 0, dove si attacca l'ultimo tratto): scende di 0,45 m, poi
#                   il becco piega a 45° verso -Y e sputa a z = -1,10 circa, con la tenda di gomma sulla bocca.
import math
from mathutils import Vector
import bmesh
import comune as C

NOME = 'A21-scivolo-biancheria'
LI = 0.80                    # luce del condotto
S = 0.025                    # lamiera (esagerata)
HE = LI / 2 + S
YC = 0.70                    # asse del condotto dietro al muro
ZS = 0.70                    # soglia della bocca
LT = 1.75                    # lunghezza di un tratto
C.colori({'a21_interno': ('#8B9298', 0.5, 0)})


def condotto(nome, stazioni, mi=LI / 2, me=HE, mat='inox', mat_dentro='a21_interno', tappi=True):
    """Condotto quadrato cavo lungo le stazioni [(centro, tangente, lato)]: lato è un versore ortogonale alla tangente."""
    bm = bmesh.new()
    giri = []
    for c, t, l in stazioni:
        c, t, l = Vector(c), Vector(t).normalized(), Vector(l).normalized()
        w = t.cross(l).normalized()
        fuori = [bm.verts.new(c + l * a * me + w * b * me) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        dentro = [bm.verts.new(c + l * a * mi + w * b * mi) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        giri.append((fuori, dentro))
    for (fa, da), (fb, db) in zip(giri, giri[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((fa[i], fa[j], fb[j], fb[i]))
            f = bm.faces.new((da[j], da[i], db[i], db[j]))
            f.material_index = 1
    if tappi:
        for k, (f, d) in enumerate((giri[0], giri[-1])):
            for i in range(4):
                j = (i + 1) % 4
                bm.faces.new((f[i], f[j], d[j], d[i]) if k == 0 else (f[j], f[i], d[i], d[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0.006, 1)
    ob.data.materials.append(C.materiale(mat_dentro))
    return ob


def flangia_v(nome, c, p):
    """Flangia orizzontale (condotto verticale) con i bulloni agli angoli."""
    c = Vector(c)
    p.append(condotto(nome, [(c - Vector((0, 0, 0.025)), (0, 0, 1), (1, 0, 0)), (c + Vector((0, 0, 0.025)), (0, 0, 1), (1, 0, 0))],
                      mi=HE - 0.004, me=HE + 0.05, mat='ferro_medio', mat_dentro='ferro_medio'))
    for a in (-1, 1):
        for b in (-1, 1):
            p.append(C.cil(f'{nome}_bullone{a}{b}', 0.013, 0.08, (c.x + a * (HE + 0.026), c.y + b * (HE + 0.026), c.z), 'ferro_scuro', seg=8))


def _bocca():
    p = []
    a, z0, z1 = LI / 2, ZS, ZS + LI
    zc = (z0 + z1) / 2
    # cornice inox a muro, con la soglia sporgente
    b = 0.10
    for nome, q0, q1 in (('alto', (-a - b, z1), (a + b, z1 + b)), ('basso', (-a - b, z0 - b), (a + b, z0)),
                         ('sx', (-a - b, z0), (-a, z1)), ('dx', (a, z0), (a + b, z1))):
        p.append(C.box_da(f'cornice_{nome}', (q0[0], -0.04, q0[1]), (q1[0], 0.0, q1[1]), 'inox', smussa=0.01))
    p.append(C.box_da('soglia', (-a - 0.02, -0.07, z0 - 0.03), (a + 0.02, 0.0, z0), 'inox', smussa=0.01))
    # metà fisse della cerniera
    for x in (-0.3, 0.3):
        p.append(C.cil(f'cern{x}', 0.016, 0.06, (x, -0.055, z0 - 0.02), 'ferro_scuro', asse='X'))
    # targa sopra la bocca
    p.append(C.box_da('targa', (-0.34, -0.012, z1 + 0.16), (0.34, 0, z1 + 0.34), 'targhetta', smussa=0.01))
    p.append(C.testo('scritta', 'BIANCHERIA', 0.085, 0.006, (0, -0.015, z1 + 0.25), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.002))
    # gola: dalla bocca scende inclinata nella testa del condotto
    yg = YC - HE + 0.01
    p.append(condotto('gola', [((0, -0.0, zc), (0, 1, 0), (1, 0, 0)), ((0, yg, zc - 0.12), (0, 1, -0.35), (1, 0, 0))], tappi=True))
    # testa del condotto, chiusa in alto, con il foro della gola davanti
    testa = condotto('testa', [((0, YC, -0.475), (0, 0, 1), (1, 0, 0)), ((0, YC, 1.70), (0, 0, 1), (1, 0, 0))])
    C.buca(testa, 'foro_gola', (LI, 0.3, LI - 0.1), (0, YC - HE, zc - 0.12))
    p.append(testa)
    p.append(C.box_da('cappello', (-HE - 0.02, YC - HE - 0.02, 1.70), (HE + 0.02, YC + HE + 0.02, 1.74), 'inox', smussa=0.01))
    flangia_v('flangia', (0, YC, -0.475), p)
    # staffe al muro
    for z in (0.2, 1.45):
        for s in (-1, 1):
            # le staffe cominciano 3 mm dietro la faccia del muro: a filo, il loro davanti era sul piano della bocca
            # della gola (dietro la cornice)
            p.append(C.box_da(f'staffa{z}{s}', (s * (HE + 0.0) - 0.02, 0.003, z - 0.03), (s * (HE + 0.0) + 0.02, YC, z + 0.03), 'ferro_scuro', smussa=0.004))
    bocca = C.unisci('A21_Bocca', p)

    q = []
    m = 0.03
    yb = -0.055
    q.append(C.box_da('pannello', (-a - m, yb - 0.02, z0 - 0.01), (a + m, yb + 0.012, z1 + m), 'inox', smussa=0.012, seg=3))
    q.append(C.box_da('rilievo', (-a + 0.06, yb - 0.03, z0 + 0.08), (a - 0.06, yb - 0.02, z1 - 0.08), 'inox', smussa=0.006))
    q.append(C.cil('cerniera', 0.016, LI - 0.2, (0, yb, z0 - 0.02), 'ferro_scuro', asse='X'))
    # maniglia in alto e catenelle di fermo
    for x in (-0.12, 0.12):
        q.append(C.cil(f'ritto{x}', 0.012, 0.05, (x, yb - 0.05, z1 - 0.07), 'ferro_scuro', asse='Y'))
    q.append(C.cil('presa', 0.016, 0.3, (0, yb - 0.075, z1 - 0.07), 'ferro_scuro', asse='X'))
    sport = C.unisci('A21_Sportello', q, (0, yb, z0 - 0.02))
    C.figlio(sport, bocca)
    return bocca, sport


def _tratto():
    p = []
    p.append(condotto('lamiera', [((0, 0, 0.03), (0, 0, 1), (1, 0, 0)), ((0, 0, LT - 0.03), (0, 0, 1), (1, 0, 0))]))
    flangia_v('flangia_b', (0, 0, 0.025), p)
    flangia_v('flangia_a', (0, 0, LT - 0.025), p)
    # nervature orizzontali e un collare di sostegno con le staffe verso il muro (+Y)
    for z in (0.6, 1.15):
        p.append(condotto(f'nervatura{z}', [((0, 0, z - 0.015), (0, 0, 1), (1, 0, 0)), ((0, 0, z + 0.015), (0, 0, 1), (1, 0, 0))],
                          mi=HE - 0.004, me=HE + 0.01, mat='inox', mat_dentro='inox'))
    p.append(condotto('collare', [((0, 0, 0.84), (0, 0, 1), (1, 0, 0)), ((0, 0, 0.91), (0, 0, 1), (1, 0, 0))],
                      mi=HE - 0.004, me=HE + 0.025, mat='ferro_scuro', mat_dentro='ferro_scuro'))
    for s in (-1, 1):
        p.append(C.box_da(f'staffa{s}', (s * 0.3 - 0.02, HE, 0.84), (s * 0.3 + 0.02, HE + 0.30, 0.91), 'ferro_scuro', smussa=0.004))
        p.append(C.box_da(f'piastra{s}', (s * 0.3 - 0.07, HE + 0.29, 0.78), (s * 0.3 + 0.07, HE + 0.31, 0.97), 'ferro_scuro', smussa=0.004))
    return C.unisci('A21_Tratto', p)


def _arrivo():
    p = []
    # dritto in giù, poi curva a 45° verso -Y, poi il becco
    st = [((0, 0, -0.03), (0, 0, -1), (1, 0, 0)), ((0, 0, -0.45), (0, 0, -1), (1, 0, 0))]
    R = 0.55
    n = 5
    for i in range(1, n + 1):
        a = (math.pi / 4) * i / n
        c = Vector((0, -R + R * math.cos(a), -0.45 - R * math.sin(a)))
        st.append((tuple(c), (0, -math.sin(a), -math.cos(a)), (1, 0, 0)))
    fine = Vector(st[-1][0]) + Vector((0, -1, -1)).normalized() * 0.45
    st.append((tuple(fine), (0, -1, -1), (1, 0, 0)))
    p.append(condotto('becco', st))
    flangia_v('flangia', (0, 0, -0.025), p)
    # orlo della bocca e tenda di strisce di gomma
    t = Vector((0, -1, -1)).normalized()
    w = t.cross(Vector((1, 0, 0))).normalized()
    p.append(condotto('orlo', [(tuple(fine - t * 0.04), tuple(t), (1, 0, 0)), (tuple(fine + t * 0.005), tuple(t), (1, 0, 0))],
                      mi=LI / 2 - 0.01, me=HE + 0.03, mat='ferro_scuro', mat_dentro='ferro_scuro'))
    # le strisce pendono dritte dal bordo alto della bocca
    top = fine + w * (HE - 0.01)
    n = 6
    for i in range(n):
        x = -LI / 2 + (i + 0.5) * LI / n
        hgt = 0.62
        c = top + Vector((x, -0.06, -hgt / 2))
        p.append(C.box(f'striscia{i}', (LI / n - 0.012, 0.014, hgt), tuple(c), 'gomma_nera', smussa=0.004))
    p.append(C.box('barra_tenda', (LI + 0.08, 0.04, 0.04), tuple(top + Vector((0, -0.06, 0))), 'ferro_scuro', smussa=0.006))
    return C.unisci('A21_Arrivo', p)


def costruisci(contorno=True):
    C.collezione('A21 Scivolo della biancheria')
    bocca, sport = _bocca()
    tratto = _tratto()
    arrivo = _arrivo()

    Q = 4.4                  # piano della bocca nell'anteprima (sotto c'è la lavanderia)
    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        sol = C.box_da('solaio', (-1.6, -1.8, Q - 0.45), (1.6, 1.4, Q), 'pavimento', smussa=0.02)
        C.buca(sol, 'foro', (2 * HE + 0.06, 2 * HE + 0.06, 2), (0, YC, Q))
        cont.append(sol)
        muro = C.box_da('muro', (-1.6, 0, Q), (1.6, 0.25, Q + 2.2), 'intonaco', smussa=0.01)
        C.buca(muro, 'vano', (LI + 0.02, 1.0, LI + 0.02), (0, 0.1, Q + ZS + LI / 2))
        cont.append(muro)
        cont.append(C.box_da('zoccolo', (-1.6, -0.006, Q), (1.6, 0, Q + 1.2), 'zoccolo', smussa=0))
        cont.append(C.box_da('pavimento_sotto', (-1.6, -1.8, -0.08), (1.6, 1.4, 0), 'pavimento', smussa=0.02))
        # carrello di tela della lavanderia, sotto il becco
        cont.append(C.box_da('carrello', (-0.45, -1.55, 0.12), (0.45, -0.65, 0.85), 'tela_grezza', smussa=0.05))
        cont.append(C.box_da('carrello_dentro', (-0.4, -1.5, 0.6), (0.4, -0.7, 0.86), 'stoffa_grigia', smussa=0.02))
        for x in (-0.38, 0.38):
            for y in (-1.48, -0.72):
                cont.append(C.cil(f'ruota{x}{y}', 0.05, 0.04, (x, y, 0.05), 'gomma_nera', asse='X'))
        cont.append(C.manichino((-1.05, -0.7, Q)))
        cont.append(C.manichino((-1.0, -1.1, 0)))

    def posa(sezione):
        def f():
            bocca.location = (0, 0, Q)
            sport.rotation_euler.x = math.radians(70 if not sezione else 0)
            tratto.location = (0, YC, Q - 0.50 - LT)
            arrivo.location = (0, YC, Q - 0.50 - LT)
        return f

    tutti = [bocca, sport, tratto, arrivo]
    return {
        'nome': NOME, 'radici': [bocca, tratto, arrivo], 'contorno': cont, 'pezzi': {'sportello': sport},
        'viste': [
            dict(nome='bocca', azimut=28, quota=12, lente=50, posa=posa(False), inquadra=[bocca, sport] + cont[1:3] + cont[-2:-1], margine=0.85, lato=(1100, 1100)),
            dict(nome='sezione', azimut=104, quota=10, lente=45, posa=posa(True), inquadra=tutti + cont, margine=0.9, lato=(1100, 1100)),
        ],
    }
