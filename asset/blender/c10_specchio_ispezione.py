# C10 · Specchio d'ispezione dei veicoli: nella baia di carico il furgone "viene ispezionato prima di ripartire,
# sopra e sotto", e l'agente guarda sotto la scocca con questo. Asta telescopica di alluminio lunga 1,20 m (tre
# tubi con le ghiere nere di bloccaggio) con l'impugnatura di gomma nera; in fondo, sullo snodo a forcella col
# galletto, lo specchio convesso tondo Ø 30 cm con il bordo di gomma arancio e due rotelline sotto; sull'asta,
# vicino allo snodo, una torcia fissata con due fascette, puntata verso lo specchio. Lungo in tutto 1,57 m.
#
# Oggetti per il gioco (attrezzo dell'agente e oggetto da raccogliere):
#   C10_Specchio   asta, impugnatura, torcia e forcella. Adagiato a terra con lo specchio che guarda in su:
#                  l'asta è lungo X (impugnatura verso -X, specchio verso +X); origine al centro dell'asta, sull'asse
#                  del tubo (l'impugnatura e le rotelle toccano terra a z = -0,021).
#     C10_Testa    figlia: lo specchio con le rotelle. Perno sull'asse del bullone della forcella
#                  (x = +0,63, z = 0 rispetto all'origine dell'asta). Si inclina ruotando su Y: 0° a riposo (specchio
#                  piano), da -60° a +30° (con -θ il bordo lontano si alza e lo specchio si gira verso chi lo tiene,
#                  con +θ si abbassa). Con -θ la testa resta piana sulle rotelle quando l'asta si alza di θ dalla parte
#                  dell'impugnatura (l'asta ruota di +θ su Y attorno al perno), come quando l'agente lo spinge sotto
#                  il furgone: è la seconda anteprima, con l'asta alzata di 35°.
import math
import bpy
from mathutils import Vector, Matrix
import comune as C

NOME = 'C10-specchio-ispezione'

C.colori({
    'c10_specchio':   ('#CFE3EE', 0.05, 0),
    'c10_riflesso':   ('#F6FBFF', 0.05, 0.3),
    'c10_vetro_torcia': ('#FFE58A', 0.10, 0.6),
})

ZA = 0.021            # asse dell'asta sopra terra (raggio dell'impugnatura)
XJ = 1.23             # perno dello snodo, misurato dalla punta dell'impugnatura
XM = XJ + 0.18        # centro dello specchio
RS = 0.15             # raggio dello specchio (Ø 30 cm)


def toro(nome, R, r, loc, mat, rot=(0, 0, 0), seg=24, seg_tubo=6):
    """Come C.toro, ma con meno facce attorno al tubo."""
    import bmesh
    bm = bmesh.new()
    anelli = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        anelli.append([bm.verts.new(((R + r * math.cos(2 * math.pi * j / seg_tubo)) * math.cos(a),
                                     (R + r * math.cos(2 * math.pi * j / seg_tubo)) * math.sin(a),
                                     r * math.sin(2 * math.pi * j / seg_tubo))) for j in range(seg_tubo)])
    for i in range(seg):
        A, B = anelli[i], anelli[(i + 1) % seg]
        for j in range(seg_tubo):
            bm.faces.new((A[j], B[j], B[(j + 1) % seg_tubo], A[(j + 1) % seg_tubo]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, loc, rot, 0, 1)


def guaina(nome, punti, raggi, mat, lati=8):
    """Tubo a sezione tonda lungo una spezzata, con il suo raggio per ogni punto (come in L14)."""
    import bmesh
    bm = bmesh.new()
    P = [Vector(q) for q in punti]
    n = len(P)
    T = [(P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized() for i in range(n)]
    u = T[0].orthogonal().normalized()
    giri = []
    for i in range(n):
        u = (u - T[i] * u.dot(T[i])).normalized()
        v = T[i].cross(u)
        giri.append([bm.verts.new(P[i] + raggi[i] * (math.cos(2 * math.pi * j / lati) * u + math.sin(2 * math.pi * j / lati) * v))
                     for j in range(lati)])
    for i in range(n - 1):
        A, B = giri[i], giri[i + 1]
        for j in range(lati):
            k = (j + 1) % lati
            bm.faces.new((A[j], B[j], B[k], A[k]))
    bm.faces.new(giri[0][::-1])
    bm.faces.new(giri[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def asta(nome, a, b, r, mat, seg=12, smussa=0.0):
    """Cilindro dal punto a al punto b."""
    a, b = Vector(a), Vector(b)
    d = b - a
    ob = C.cil(nome, r, d.length, tuple((a + b) / 2), mat, seg=seg, smussa=smussa)
    ob.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    return ob


def tornio_x(nome, profilo, x0, mat, seg=12, y=0.0, z=ZA):
    """Solido di rotazione attorno a un asse parallelo a X: profilo = [(raggio, distanza da x0), ...]."""
    return C.tornio(nome, profilo, (x0, y, z), mat, seg=seg, rot=(0, math.radians(90), 0))


# ---------------------------------------------------------------- asta, impugnatura, torcia e forcella
def _asta():
    p = []
    # impugnatura di gomma con le costole e il pomo in fondo
    prof = [(0.0, 0.0), (0.017, 0.0), (0.0225, 0.006), (0.0225, 0.02), (0.019, 0.026)]
    for k in range(4):
        z = 0.04 + k * 0.054
        prof += [(0.021, z + 0.006), (0.021, z + 0.034)]
    prof += [(0.0185, 0.26), (0.0, 0.26)]
    p.append(tornio_x('impugnatura', prof, 0.0, 'gomma_nera', seg=10))
    # i tre tubi telescopici e le ghiere di bloccaggio
    for nome, x0, x1, r in (('tubo1', 0.25, 0.71, 0.0155), ('tubo2', 0.7, 1.09, 0.0125), ('tubo3', 1.08, 1.2, 0.0105)):
        p.append(asta(nome, (x0, 0, ZA), (x1, 0, ZA), r, 'alluminio', seg=12))
    for x, r in ((0.25, 0.0205), (0.71, 0.0185), (1.09, 0.016)):
        p.append(tornio_x(f'ghiera{x}', [(r - 0.004, -0.022), (r, -0.015), (r, 0.013), (r - 0.004, 0.02)], x, 'plastica_nera', seg=12))
    # torcia sopra il secondo tubo, puntata verso lo specchio, con due fascette
    zt = ZA + 0.0125 + 0.0175 + 0.003
    corpo = [(0.0, 0.0), (0.014, 0.0), (0.0165, 0.004), (0.0165, 0.11), (0.0195, 0.125), (0.0235, 0.14), (0.0235, 0.165), (0.0, 0.165)]
    p.append(tornio_x('torcia', corpo, 0.8, 'ferro_scuro', seg=12, z=zt))
    p.append(C.cil('torcia_ghiera', 0.025, 0.012, (0.8 + 0.162, 0, zt), 'alluminio', asse='X', seg=12))
    p.append(C.cil('torcia_vetro', 0.019, 0.004, (0.8 + 0.169, 0, zt), 'c10_vetro_torcia', asse='X', seg=12))
    p.append(C.cil('torcia_pulsante', 0.0065, 0.008, (0.865, 0, zt + 0.0165), 'plastica_rossa', seg=8))
    for x in (0.83, 0.92):
        p.append(C.box(f'fascetta{x}', (0.016, 0.03, 0.068), (x, 0, (ZA + zt) / 2 + 0.004), 'plastica_nera', smussa=0.005, seg=1))
    # forcella in fondo all'asta: due guance, il bullone e il galletto per stringere lo snodo
    p.append(C.box_da('forcella_base', (1.19, -0.02, ZA - 0.014), (1.215, 0.02, ZA + 0.014), 'ferro_medio', smussa=0.004, seg=1))
    for s in (-1, 1):
        p.append(C.box_da(f'guancia{s}', (1.2, s * 0.0135 - 0.0035, ZA - 0.016), (XJ + 0.017, s * 0.0135 + 0.0035, ZA + 0.016), 'ferro_medio', smussa=0.003, seg=1))
    p.append(C.cil('bullone', 0.0055, 0.05, (XJ, 0, ZA), 'ferro_scuro', asse='Y', seg=8))
    p.append(C.box('galletto', (0.012, 0.008, 0.036), (XJ, 0.03, ZA + 0.004), 'plastica_nera', smussa=0.0035, seg=1))
    p.append(C.cil('galletto_dado', 0.009, 0.012, (XJ, 0.022, ZA), 'plastica_nera', asse='Y', seg=8))
    return p


# ---------------------------------------------------------------- testa: specchio e rotelle
def _testa():
    p = []
    zf = 0.06                       # fondo del guscio
    zb = 0.086                      # bordo di gomma
    # linguetta fra le guance dello snodo, che sale sotto il guscio
    p.append(asta('linguetta', (XJ - 0.012, 0, ZA), (XJ + 0.075, 0, zf - 0.004), 0.0095, 'ferro_medio', seg=8))
    p.append(C.cil('mozzo_snodo', 0.012, 0.02, (XJ, 0, ZA), 'ferro_medio', asse='Y', seg=10))
    p.append(C.cil('attacco', 0.034, 0.012, (XJ + 0.08, 0, zf - 0.002), 'plastica_nera', seg=12))
    # guscio scuro, bordo di gomma arancio e specchio convesso
    p.append(C.tornio('guscio', [(0.0, zf), (0.11, zf + 0.001), (RS - 0.004, zf + 0.012), (RS + 0.002, zb - 0.004), (0.0, zb - 0.004)],
                      (XM, 0, 0), 'plastica_nera', seg=28))
    p.append(toro('bordo', RS, 0.0135, (XM, 0, zb), 'arancio', seg=24, seg_tubo=6))
    p.append(C.tornio('specchio', [(RS - 0.004, zb - 0.002), (0.085, zb + 0.0105), (0.0, zb + 0.015)],
                      (XM, 0, 0), 'c10_specchio', seg=28))
    # il riflesso: un arco chiaro sul vetro bombato, vicino al bordo
    ra, zr = 0.106, zb + 0.0052
    arco = [(XM + ra * math.cos(math.radians(g)), ra * math.sin(math.radians(g)), zr) for g in range(105, 170, 9)]
    p.append(guaina('riflesso', arco, [0.0028] + [0.0048] * (len(arco) - 2) + [0.0028], 'c10_riflesso', lati=6))
    # due rotelline sotto il lato lontano, con le loro forcelle
    xr = XM + 0.085
    for s in (-1, 1):
        y = s * 0.08
        p.append(C.box_da(f'staffa{s}', (xr - 0.016, y - 0.016, 0.028), (xr + 0.016, y + 0.016, zf + 0.004), 'ferro_medio', smussa=0.004, seg=1))
        p.append(C.tornio(f'ruota{s}', [(0.012, -0.009), (0.025, -0.008), (0.025, 0.008), (0.012, 0.009)],
                          (xr, y, 0.025), 'gomma_nera', seg=12, rot=(math.radians(90), 0, 0)))
        p.append(C.cil(f'mozzo{s}', 0.0125, 0.02, (xr, y, 0.025), 'plastica_grigia', asse='Y', seg=10))
    return p


def costruisci(contorno=True):
    C.collezione('C10 Specchio d\'ispezione')
    xo = 0.6                                    # centro dell'asta
    specchio = C.unisci('C10_Specchio', _asta(), (xo, 0, ZA))
    testa = C.unisci('C10_Testa', _testa(), (XJ, 0, ZA))
    for o in (specchio, testa):
        o.location -= Vector((xo, 0, ZA))
    C.figlio(testa, specchio)

    cont, finto = [], []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        import c7_furgone                       # solo per l'anteprima: il furgone della baia di carico, intero
        furgone = c7_furgone._scocca()
        furgone.name = 'furgone_C7'
        cont = [furgone, C.box_da('pavimento', (-2.2, -4.6, -0.08), (2.2, 0.4, 0), 'cemento', smussa=0.02)]
        for s in (-1, 1):
            cont.append(C.box_da(f'striscia{s}', (s * 1.6 - 0.06, -4.5, 0), (s * 1.6 + 0.06, 0.3, 0.004), 'giallo_sicurezza', smussa=0))
        # riquadri invisibili per l'inquadratura
        finto = [C.box_da('inquadra_paraurti', (-1.1, -2.75, 0), (1.1, -2.2, 0.75), 'pavimento', smussa=0),
                 C.box_da('inquadra_testa', (0.05, -2.8, 0), (0.6, -2.1, 0.3), 'pavimento', smussa=0)]
        for f in finto:
            f.hide_render = True
        C.collezione('C10 Specchio d\'ispezione')

    def posa(vista):
        def f():
            # lo specchio per terra davanti al furgone, con la testa che entra sotto il paraurti
            specchio.rotation_euler = (0, 0, math.radians(72))
            testa.rotation_euler = (0, 0, 0)
            d = Vector((math.cos(math.radians(72)), math.sin(math.radians(72)), 0))
            centro_specchio = Vector((0.32, -2.44, 0))
            o = centro_specchio - d * (XM - 0.6)
            specchio.location = (o.x, o.y, ZA)
            if vista == 'uso':
                # l'asta alzata di 35° dalla parte dell'impugnatura, la testa resta piana sulle rotelle
                a = math.radians(35)
                perno = centro_specchio - d * (XM - XJ) + Vector((0, 0, ZA))
                specchio.rotation_euler = (0, 0, 0)
                R = Matrix.Rotation(math.radians(72), 4, 'Z') @ Matrix.Rotation(a, 4, 'Y')
                specchio.matrix_world = Matrix.Translation(perno) @ R @ Matrix.Translation((-(XJ - 0.6), 0, 0))
                testa.rotation_euler = (0, -a, 0)
        return f

    return {
        'nome': NOME, 'radici': [specchio], 'contorno': cont + finto, 'pezzi': {'testa': testa},
        'viste': [
            dict(nome='', azimut=30, quota=30, lente=50, posa=posa('terra'), inquadra=[specchio, testa] + finto[:1], margine=0.9, lato=(1300, 1000)),
            dict(nome='uso', azimut=58, quota=18, lente=60, posa=posa('uso'), inquadra=[specchio, testa] + finto[1:], margine=0.9, lato=(1200, 1000)),
        ],
    }
