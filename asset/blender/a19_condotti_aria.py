# A19 · Condotti d'aerazione in lamiera zincata, abbastanza grandi da strisciarci dentro (luce 0,60 × 0,60 m).
# Lamiera con le crociere di irrigidimento a X, giunzioni a flangia imbullonate, interno più scuro.
# Kit: bocchetta a muro con la griglia asportabile (è da lì che si entra), tratto dritto, curva a 90°, incrocio a T.
#
# Oggetti per il gioco. Nei pezzi di condotto l'origine è sull'asse, a quota del fondo esterno (z = 0; il fondo dove
# si striscia è a +0,025, il cielo interno a +0,625); le teste finiscono con la flangia, a filo dell'ingombro:
#   A19_Dritto      lungo 2,00 m sull'asse X (teste a x = ±1,00), con due pendini di sospensione.
#   A19_Curva       curva a 90°: entra da -X (testa a x = -0,75) e gira verso +Y (testa a y = +0,75);
#                   l'origine è dove si incontrano gli assi dei due rami.
#   A19_Ti          incrocio a T: passante sull'asse X (teste a x = ±0,75), ramo verso +Y (testa a y = +0,75).
#   A19_Bocchetta   a muro: origine sul muro (piano y = 0) al centro del foro; la cornice sporge verso -Y,
#                   il condotto entra nel muro verso +Y per 0,60 m.
#     A19_Griglia   figlio; origine al centro del retro della griglia (y = -0,03). Tenuta da quattro viti:
#                   si toglie tirandola verso -Y (traslazione, poi si appoggia dove si vuole).
import math
from mathutils import Vector
import bmesh
import comune as C

NOME = 'A19-condotti-aria'
LI = 0.60                    # luce interna
S = 0.025                    # spessore (esagerato) della lamiera
HE = LI / 2 + S              # metà del lato esterno
ZA = HE                      # quota dell'asse sopra l'origine
E = 0.75                     # dall'incrocio degli assi alla testa, per curva e T
C.colori({'a19_interno': ('#737D83', 0.6, 0)})


def condotto(nome, stazioni, mi=LI / 2, me=HE, mat='acciaio_zincato', mat_dentro='a19_interno', tappi=True):
    """Condotto rettangolare cavo che segue le stazioni [(centro, tangente orizzontale)]: mi, me = metà lato dentro e fuori."""
    bm = bmesh.new()
    giri = []
    for c, t in stazioni:
        c, t = Vector(c), Vector(t).normalized()
        lat = t.cross(Vector((0, 0, 1))).normalized()
        su = Vector((0, 0, 1))
        fuori = [bm.verts.new(c + lat * a * me + su * b * me) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        dentro = [bm.verts.new(c + lat * a * mi + su * b * mi) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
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


def flangia(nome, c, t, p):
    """Flangia a cornice con quattro bulloni, centrata in c, ortogonale alla direzione t."""
    c, t = Vector(c), Vector(t).normalized()
    p.append(condotto(nome, [(c - t * 0.025, t), (c + t * 0.025, t)], mi=HE - 0.004, me=HE + 0.05, mat='ferro_medio', mat_dentro='ferro_medio'))
    lat = t.cross(Vector((0, 0, 1))).normalized()
    for a in (-1, 1):
        for b in (-1, 1):
            q = c + lat * a * (HE + 0.026) + Vector((0, 0, b * (HE + 0.026)))
            bu = C.cil(f'{nome}_bullone{a}{b}', 0.012, 0.08, tuple(q), 'ferro_scuro', seg=8)
            bu.rotation_euler = t.to_track_quat('Z', 'Y').to_euler()
            p.append(bu)


def crociere(pref, x0, x1, p, y=0.0):
    """Crociere a X sui fianchi e sul cielo di un tratto dritto lungo X (pieghe di irrigidimento in rilievo)."""
    lun = x1 - x0
    for s in (-1, 1):
        for d in (-1, 1):
            a = Vector((x0, y + s * (HE + 0.002), ZA - d * (HE - 0.04)))
            b = Vector((x1, y + s * (HE + 0.002), ZA + d * (HE - 0.04)))
            v = b - a
            pz = C.box(f'{pref}_piega{s}{d}', (v.length, 0.006, 0.014), tuple((a + b) / 2), 'acciaio_zincato', smussa=0)
            pz.rotation_euler.y = -math.atan2(v.z, v.x)
            p.append(pz)
    for d in (-1, 1):
        a = Vector((x0, y - d * (HE - 0.04), 2 * HE + 0.002))
        b = Vector((x1, y + d * (HE - 0.04), 2 * HE + 0.002))
        v = b - a
        pz = C.box(f'{pref}_cielo{d}', (v.length, 0.014, 0.006), tuple((a + b) / 2), 'acciaio_zincato', smussa=0)
        pz.rotation_euler.z = math.atan2(v.y, v.x)
        p.append(pz)


def _dritto():
    p = []
    L = 2.0
    p.append(condotto('lamiera', [((-L / 2 + 0.03, 0, ZA), (1, 0, 0)), ((L / 2 - 0.03, 0, ZA), (1, 0, 0))]))
    for s in (-1, 1):
        flangia(f'flangia{s}', (s * (L / 2 - 0.025), 0, ZA), (1, 0, 0), p)
    for x0, x1 in ((-L / 2 + 0.08, -0.04), (0.04, L / 2 - 0.08)):
        crociere(f'x{x0}', x0, x1, p)
    # giunto a metà e pendini: cavallotto sotto il condotto e barre filettate verso il soffitto
    p.append(condotto('giunto', [((-0.02, 0, ZA), (1, 0, 0)), ((0.02, 0, ZA), (1, 0, 0))], mi=HE - 0.004, me=HE + 0.012, mat='acciaio_zincato', mat_dentro='acciaio_zincato'))
    for x in (-0.55, 0.55):
        p.append(C.box_da(f'cavallotto{x}', (x - 0.025, -HE - 0.06, -0.03), (x + 0.025, HE + 0.06, -0.005), 'ferro_scuro', smussa=0.004))
        for y in (-HE - 0.035, HE + 0.035):
            p.append(C.cil(f'barra{x}{y}', 0.009, 0.75, (x, y, 0.33), 'ferro_scuro', seg=8))
            p.append(C.cil(f'dado{x}{y}', 0.016, 0.02, (x, y, -0.04), 'ferro_medio', seg=6))
    return C.unisci('A19_Dritto', p)


def _curva():
    p = []
    R = 0.6
    st = [((-E + 0.03, 0, ZA), (1, 0, 0)), ((-R, 0, ZA), (1, 0, 0))]
    n = 8
    for i in range(1, n):
        a = (math.pi / 2) * i / n
        st.append(((-R + R * math.sin(a), R - R * math.cos(a), ZA), (math.cos(a), math.sin(a), 0)))
    st += [((0, R, ZA), (0, 1, 0)), ((0, E - 0.03, ZA), (0, 1, 0))]
    p.append(condotto('lamiera', st))
    flangia('flangia_a', (-E + 0.025, 0, ZA), (1, 0, 0), p)
    flangia('flangia_b', (0, E - 0.025, ZA), (0, 1, 0), p)
    return C.unisci('A19_Curva', p)


def _ti():
    p = []
    main = condotto('lamiera', [((-E + 0.03, 0, ZA), (1, 0, 0)), ((E - 0.03, 0, ZA), (1, 0, 0))])
    C.buca(main, 'foro_ramo', (LI, 0.2, LI), (0, HE - 0.01, ZA))
    p.append(main)
    p.append(condotto('ramo', [((0, HE - S - 0.001, ZA), (0, 1, 0)), ((0, E - 0.03, ZA), (0, 1, 0))], tappi=True))
    flangia('flangia_a', (-E + 0.025, 0, ZA), (1, 0, 0), p)
    flangia('flangia_b', (E - 0.025, 0, ZA), (1, 0, 0), p)
    flangia('flangia_c', (0, E - 0.025, ZA), (0, 1, 0), p)
    # collare dell'innesto
    p.append(condotto('collare', [((0, HE + 0.002, ZA), (0, 1, 0)), ((0, HE + 0.03, ZA), (0, 1, 0))], mi=HE - 0.004, me=HE + 0.014, mat='acciaio_zincato', mat_dentro='acciaio_zincato'))
    return C.unisci('A19_Ti', p)


def _bocchetta():
    p = []
    # tronchetto di condotto che entra nel muro (asse lungo Y, centrato sull'origine)
    p.append(condotto('tronchetto', [((0, 0.0, 0), (0, 1, 0)), ((0, 0.60, 0), (0, 1, 0))]))
    # cornice a muro
    a, b = HE, HE + 0.09
    for nome, q0, q1 in (('alto', (-b, a), (b, b)), ('basso', (-b, -b), (b, -a)), ('sx', (-b, -a), (-a, a)), ('dx', (a, -a), (b, a))):
        p.append(C.box_da(f'cornice_{nome}', (q0[0], -0.03, q0[1]), (q1[0], 0.0, q1[1]), 'alluminio', smussa=0.008))
    bocch = C.unisci('A19_Bocchetta', p)

    q = []
    g = HE + 0.06
    t = 0.05
    yb, yf = -0.03, -0.06
    for nome, q0, q1 in (('alto', (-g, g - t), (g, g)), ('basso', (-g, -g), (g, -g + t)), ('sx', (-g, -g + t), (-g + t, g - t)), ('dx', (g - t, -g + t), (g, g - t))):
        q.append(C.box_da(f'telaio_{nome}', (q0[0], yf, q0[1]), (q1[0], yb, q1[1]), 'alluminio', smussa=0.008))
    n = 9
    for i in range(n):
        z = -g + t + (i + 0.5) * (2 * (g - t)) / n
        al = C.box(f'aletta{i}', (2 * (g - t), 0.012, 0.07), (0, (yb + yf) / 2, z), 'alluminio', smussa=0.003, seg=1)
        al.rotation_euler.x = math.radians(-40)
        q.append(al)
    for sx in (-1, 1):
        for sz in (-1, 1):
            q.append(C.cil(f'vite{sx}{sz}', 0.014, 0.012, (sx * (g - t / 2), yf - 0.006, sz * (g - t / 2)), 'ferro_scuro', asse='Y', smussa=0.003))
            q.append(C.box(f'taglio{sx}{sz}', (0.018, 0.004, 0.004), (sx * (g - t / 2), yf - 0.013, sz * (g - t / 2)), 'inchiostro', smussa=0))
    griglia = C.unisci('A19_Griglia', q, (0, yb, 0))
    C.figlio(griglia, bocch)
    return bocch, griglia


def costruisci(contorno=True):
    C.collezione('A19 Condotti')
    dritto = _dritto()
    curva = _curva()
    ti = _ti()
    bocch, griglia = _bocchetta()

    cont = []
    ZB, XB = 0.55, -2.0      # centro della bocchetta nell'anteprima
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont += C.parete(XB - 0.8, XB + 0.8, 0, 1.7, y=0.0, verso=-1, spessore=0.12)
        C.buca(cont[0], 'foro', (2 * HE + 0.01, 0.5, 2 * HE + 0.01), (XB, 0.06, ZB))
        cont.append(C.box_da('zoccolo', (XB - 0.8, -0.006, 0), (XB - HE - 0.1, 0, 0.12), 'zoccolo', smussa=0))
        cont.append(C.box_da('zoccolo2', (XB + HE + 0.1, -0.006, 0), (XB + 0.8, 0, 0.12), 'zoccolo', smussa=0))
        cont.append(C.box_da('buio', (XB - 0.3, 0.55, ZB - 0.3), (XB + 0.3, 0.58, ZB + 0.3), 'lente', smussa=0))

    def posa():
        bocch.location = (XB, 0, ZB)
        griglia.location = (0.75, -0.45, -ZB + 0.40)
        griglia.rotation_euler = (math.radians(-12), 0, math.radians(25))
        dritto.location = (0.6, -0.2, 0)
        curva.location = (2.8, -0.5, 0)
        ti.location = (4.9, -0.1, 0)
        ti.rotation_euler.z = math.pi

    return {
        'nome': NOME, 'radici': [dritto, curva, ti, bocch], 'contorno': cont, 'pezzi': {'griglia': griglia},
        'viste': [dict(nome='', azimut=24, quota=26, lente=50, posa=posa, inquadra=[dritto, curva, ti, bocch, griglia] + cont, margine=0.92, lato=(1400, 800))],
    }
