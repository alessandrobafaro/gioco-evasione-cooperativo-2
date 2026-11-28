# A2 · Pavimenti e soffitti a moduli quadrati, sulla stessa griglia dei muri A1.
#
# CONVENZIONE
#   - Moduli da 2 × 2, 1 × 1 e 0,5 × 0,5 m; origine al centro del modulo. I moduli da 2 m si mettono con il centro
#     sui metri dispari (1, 3, 5 ...) e i bordi cadono sugli assi dei muri ogni 2 m; i muri ci stanno sopra.
#   - Pavimenti (cemento, piastrelle, linoleum): la faccia di sopra è a z = 0 (pavimento finito, la stessa quota
#     dell'origine dei muri A1). Sono il SOLAIO intero, spesso 30 cm: la faccia di sotto, a z = -0,30, è intonacata e fa
#     da soffitto al piano di sotto. Con i piani ogni 3,50 m il soffitto viene a 3,20 m, cioè in cima ai muri A1.
#   - Cemento e linoleum sono lisci: si possono anche scalare in X e Y per le misure fuori griglia. Le piastrelle
#     (25 × 25 cm, fughe chiare fatte con la geometria, a filo) no: per i bordi ci sono i moduli piccoli.
#   - Grigliato metallico (ballatoi, passerelle, pianerottoli): aperto, ci si vede attraverso. Faccia di sopra a z = 0,
#     spesso 4 cm, con il piatto di bordo. I piatti portanti corrono lungo Y (il lato corto nel modulo 2 × 1).
#   - Pannello di soffitto: controsoffitto a quadrotti 50 × 50 su profili a T. Origine sulla faccia di SOTTO
#     (z = 0), alto 4 cm verso l'alto. Si appende sotto il solaio, più basso della sua faccia (per esempio a 3,00 m
#     nei piani da 3,20): uffici, infermeria, sala controllo. Dove non serve, il soffitto è la faccia intonacata del
#     solaio di sopra.
# Nomi: A2_<tipo>_<lato in cm>, per il grigliato A2_Grigliato_<X>x<Y>.
import bpy, bmesh
import comune as C

NOME = 'A2-pavimenti'
SOL = 0.30          # spessore del solaio
PIA = 0.25          # lato delle piastrelle
FUGA = 0.007        # larghezza delle fughe e dei giunti

C.colori({
    'a2_fuga':       ('#B4BEBC', 0.60, 0),
    'a2_giunto':     ('#8F8A82', 0.90, 0),
    'a2_saldatura':  ('#7F907C', 0.60, 0),
    'a2_quadrotto':  ('#F1EEE6', 0.90, 0),
})

LATI = (2.0, 1.0, 0.5)


def _strisce(L, passo, fuga, bordi=True):
    """Coordinate dei bordi di piastrelle e fughe lungo un lato lungo L centrato in 0.
    Restituisce (coordinate, tipo di ogni intervallo: True = fuga)."""
    n = round(L / passo)
    xs, tipo = [-L / 2], []
    for i in range(n + 1):
        c = -L / 2 + i * passo
        a, b = c - fuga / 2, c + fuga / 2
        if i == 0:
            if bordi:
                xs.append(b); tipo.append(True)
        elif i == n:
            if bordi:
                xs.append(a); tipo.append(False)
                xs.append(L / 2); tipo.append(True)
            else:
                xs.append(L / 2); tipo.append(False)
        else:
            xs.append(a); tipo.append(False)
            xs.append(b); tipo.append(True)
    return xs, tipo


def _lastra(nome, xs, ys, mat_di, mats, sopra=0.0, sotto=-SOL, mat_lati=0, mat_sotto=0):
    """Solaio con la faccia di sopra divisa a griglia (xs, ys) e un materiale per cella: mat_di(i, j) → indice in mats."""
    bm = bmesh.new()
    V = [[bm.verts.new((x, y, sopra)) for x in xs] for y in ys]
    for j in range(len(ys) - 1):
        for i in range(len(xs) - 1):
            f = bm.faces.new((V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i]))
            f.material_index = mat_di(i, j)
    # bordo della faccia di sopra, in senso antiorario, e i quattro spigoli di sotto
    giro = V[0][:] + [V[j][-1] for j in range(1, len(ys))] + V[-1][-2::-1] + [V[j][0] for j in range(len(ys) - 2, 0, -1)]
    x0, x1, y0, y1 = xs[0], xs[-1], ys[0], ys[-1]
    B = [bm.verts.new(p) for p in ((x0, y0, sotto), (x1, y0, sotto), (x1, y1, sotto), (x0, y1, sotto))]
    f = bm.faces.new(B[::-1])
    f.material_index = mat_sotto
    # quattro fianchi: ciascuno è un poligono con i vertici del bordo di sopra di quel lato
    n1, n2 = len(xs) - 1, len(ys) - 1
    lati = [giro[0:n1 + 1], giro[n1:n1 + n2 + 1], giro[n1 + n2:2 * n1 + n2 + 1], giro[2 * n1 + n2:] + [giro[0]]]
    for k, lato in enumerate(lati):
        a, b = B[k], B[(k + 1) % 4]
        f = bm.faces.new([a, b] + lato[::-1])
        f.material_index = mat_lati
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(C.materiale(m))
    ob = bpy.data.objects.new(nome, me)
    C._coll.objects.link(ob)
    return ob


def pavimento(tipo, lato, nome=None):
    nome = nome or f'A2_{tipo}_{round(lato * 100):03d}'
    h = lato / 2
    if tipo == 'Piastrelle':
        xs, tx = _strisce(lato, PIA, FUGA)
        ob = _lastra(nome + '_l', xs, xs, lambda i, j: 1 if (tx[i] or tx[j]) else 0,
                     ['piastrella', 'a2_fuga', 'cemento', 'intonaco'], mat_lati=2, mat_sotto=3)
    elif tipo == 'Cemento':
        # giunti di dilatazione sui bordi del modulo da 2 m (mezzo giunto per parte)
        if lato >= 2:
            xs = [-h, -h + FUGA / 2, h - FUGA / 2, h]
            ob = _lastra(nome + '_l', xs, xs, lambda i, j: 0 if (i == 1 and j == 1) else 1,
                         ['cemento', 'a2_giunto', 'intonaco'], mat_lati=0, mat_sotto=2)
        else:
            ob = _lastra(nome + '_l', [-h, h], [-h, h], lambda i, j: 0, ['cemento', 'intonaco'], mat_lati=0, mat_sotto=1)
    else:   # linoleum: teli larghi 2 m, saldati lungo i bordi ±Y del modulo grande
        if lato >= 2:
            ys = [-h, -h + 0.002, h - 0.002, h]
            ob = _lastra(nome + '_l', [-h, h], ys, lambda i, j: 0 if j == 1 else 1,
                         ['linoleum', 'a2_saldatura', 'cemento', 'intonaco'], mat_lati=2, mat_sotto=3)
        else:
            ob = _lastra(nome + '_l', [-h, h], [-h, h], lambda i, j: 0, ['linoleum', 'cemento', 'intonaco'], mat_lati=1, mat_sotto=2)
    return C.unisci(nome, [ob], (0, 0, 0))


def grigliato(lx, ly, nome=None):
    """Grigliato elettrosaldato: piatti portanti lungo Y, tondini di collegamento lungo X, piatto di bordo."""
    nome = nome or f'A2_Grigliato_{round(lx * 100)}x{round(ly * 100)}'
    p = []
    hx, hy, alto = lx / 2, ly / 2, 0.04
    b = 0.02        # piatto di bordo (più grosso del vero)
    for s in (-1, 1):
        p.append(C.box_da(f'bordo_x{s}', (-hx, s * hy - (b if s > 0 else 0), -alto), (hx, s * hy + (0 if s > 0 else b), 0), 'acciaio_zincato', smussa=0.003))
        p.append(C.box_da(f'bordo_y{s}', (s * hx - (b if s > 0 else 0), -hy + b, -alto), (s * hx + (0 if s > 0 else b), hy - b, 0), 'acciaio_zincato', smussa=0.003))
    # maglia più larga e piatti più grossi del vero (12,5 × 25 cm), come i particolari dei cartoni: deve leggersi da lontano
    passo = 0.125
    n = round(lx / passo)
    for i in range(1, n):
        x = -hx + i * passo
        p.append(C.box_da(f'portante{i}', (x - 0.013, -hy + b, -alto + 0.004), (x + 0.013, hy - b, -0.002), 'acciaio_zincato', smussa=0.003))
    passo = 0.25
    n = round(ly / passo)
    for j in range(1, n):
        y = -hy + j * passo
        p.append(C.box_da(f'tondino{j}', (-hx + b, y - 0.011, -0.014), (hx - b, y + 0.011, 0), 'acciaio_zincato', smussa=0.003))
    return C.unisci(nome, p, (0, 0, 0))


def soffitto(lato, nome=None):
    """Controsoffitto a quadrotti 50 × 50 su profili a T: origine sulla faccia di sotto."""
    nome = nome or f'A2_Soffitto_{round(lato * 100):03d}'
    h = lato / 2
    p = []
    q = 0.5
    n = round(lato / q)
    t = 0.04            # ala dei profili (più larga del vero, per leggersi da lontano)
    for i in range(n):
        for j in range(n):
            x0, y0 = -h + i * q, -h + j * q
            p.append(C.box_da(f'quadrotto{i}{j}', (x0 + t / 2, y0 + t / 2, 0.006), (x0 + q - t / 2, y0 + q - t / 2, 0.026), 'a2_quadrotto', smussa=0.004))
    for k in range(n + 1):
        c = -h + k * q
        a = t / 2 if 0 < k < n else (t / 2 if k == 0 else 0)
        c0 = max(-h, c - t / 2)
        c1 = min(h, c + t / 2)
        p.append(C.box_da(f'profilo_x{k}', (c0, -h, 0), (c1, h, 0.008), 'alluminio', smussa=0))
        p.append(C.box_da(f'anima_x{k}', ((c0 + c1) / 2 - 0.002, -h, 0.008), ((c0 + c1) / 2 + 0.002, h, 0.04), 'alluminio', smussa=0))
        p.append(C.box_da(f'profilo_y{k}', (-h, c0, 0), (h, c1, 0.0075), 'alluminio', smussa=0))
    return C.unisci(nome, p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('A2 Pavimenti e soffitti')
    rad = {}
    for tipo in ('Cemento', 'Piastrelle', 'Linoleum'):
        for lato in LATI:
            rad[(tipo, lato)] = pavimento(tipo, lato)
    for lx, ly in ((2.0, 2.0), (2.0, 1.0), (1.0, 1.0)):
        rad[('Grigliato', lx, ly)] = grigliato(lx, ly)
    for lato in (2.0, 1.0):
        rad[('Soffitto', lato)] = soffitto(lato)
    radici = list(rad.values())

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        # trave e due montanti sotto il grigliato, per vederlo sollevato come un ballatoio
        cont.append(C.box_da('trave_a', (3.0, -1.0, 0.5), (3.1, 1.0, 0.66), 'ferro_scuro', smussa=0.01))
        cont.append(C.box_da('trave_b', (4.7, -1.0, 0.5), (4.8, 1.0, 0.66), 'ferro_scuro', smussa=0.01))
        for x in (3.05, 4.75):
            for y in (-0.9, 0.9):
                cont.append(C.box_da(f'montante{x}{y}', (x - 0.04, y - 0.04, 0), (x + 0.04, y + 0.04, 0.5), 'ferro_scuro', smussa=0.01))

    def posa():
        # i tre pavimenti da 2 m con i moduli piccoli davanti, il grigliato sollevato come un ballatoio, il soffitto
        # capovolto (si vede la faccia di sotto, quella che si guarda dal pavimento)
        for i, tipo in enumerate(('Cemento', 'Piastrelle', 'Linoleum')):
            x = -4.6 + i * 2.75
            rad[(tipo, 2.0)].location = (x, 0, SOL)
            rad[(tipo, 1.0)].location = (x - 0.45, -1.85, SOL)
            rad[(tipo, 0.5)].location = (x + 0.6, -1.6, SOL)
        rad[('Grigliato', 2.0, 2.0)].location = (3.9, 0, 0.70)
        rad[('Grigliato', 2.0, 1.0)].location = (3.9, -1.95, 0.04)
        rad[('Grigliato', 1.0, 1.0)].location = (5.9, -1.7, 0.04)
        for k, lato in ((0, 2.0), (1, 1.0)):
            o = rad[('Soffitto', lato)]
            o.rotation_euler.x = 3.14159265
            o.location = (-1.85 + k * 2.4, 2.65, 0.045)
        bpy.context.view_layer.update()

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=20, quota=36, lente=50, posa=posa, inquadra=radici, margine=0.95, lato=(1500, 1000))],
    }
