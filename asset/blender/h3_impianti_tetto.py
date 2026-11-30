# H3 · Impianti sui tetti alti (quota +7,00): antenna, parabola, pannelli fotovoltaici, serbatoio dell'acqua.
# In pianta: antenna sul tetto dell'Ala A (basamento Ø 0,80 m), parabole Ø 1,20 m sull'Ala D, otto file di pannelli
# 2,00 × 3,40 m e due serbatoi Ø 2,20 m sull'Ala C.
# È un kit: ogni pezzo è una radice a sé, a terra sul tetto, origine al centro dell'ingombro, davanti verso -Y.
#   H3_Antenna       palo di 4,80 m su un plinto, due antenne a pettine (verso -Y), uno stilo, tre tiranti a 1,50 m
#                    dal palo; ingombro Ø 3,00 m. Origine al piede del palo.
#   H3_Parabola      parabola Ø 1,20 m su un supporto zavorrato 1,10 × 1,10 m; guarda verso -Y, alzata di 35°.
#   H3_Fotovoltaico  una fila di quattro pannelli (2 × 2) inclinati di 25° verso -Y, 2,10 × 3,40 m.
#   H3_Serbatoio     serbatoio dell'acqua Ø 2,20 m, h 2,45 m su un telaio, con la scaletta alla marinara (sul fianco +X)
#                    e il passo d'uomo in alto: un collo aperto Ø 0,52 m, con l'acqua 0,28 m più giù.
#     H3_Coperchio   figlio del serbatoio: il coperchio a vite del passo d'uomo (Ø 0,64 m con le prese); origine al
#                    centro della faccia di sotto (z = 2,40). Non ha cerniera: si svita ruotando su Z (0 → +90°),
#                    poi si alza lungo Z e si toglie.
# Le altre parti non si muovono.
import math
import bpy
from mathutils import Vector, Matrix
import comune as C

NOME = 'H3-impianti-tetto'

C.colori({'h3_cella': ('#3A5F96', 0.25, 0), 'h3_buio': ('#26303A', 0.90, 0)})


# ---------------------------------------------------------------- attrezzi di questo file
def _muovi(parti, M):
    bpy.context.view_layer.update()
    for o in parti:
        o.matrix_world = M @ o.matrix_world


def _asta(nome, a, b, r, mat, seg=8):
    """Tubo dritto fra due punti qualsiasi."""
    return C.tubo(nome, [a, b], r, mat, seg=seg)


# ---------------------------------------------------------------- antenna
def _yagi(nome, z, lung, p):
    """Antenna a pettine: boom verso -Y, elementi lungo X, scatoletta del dipolo."""
    y0, y1 = 0.06, -lung
    p.append(C.cil(nome + '_boom', 0.018, y0 - y1, (0, (y0 + y1) / 2, z), 'alluminio', asse='Y', seg=8))
    p.append(C.box_da(nome + '_morsetto', (-0.05, -0.05, z - 0.05), (0.05, 0.05, z + 0.05), 'ferro_scuro', smussa=0.01))
    n = 7
    for k in range(n):
        y = -0.12 - k * (lung - 0.16) / (n - 1)
        l = 0.62 - k * 0.04 if k else 0.75
        p.append(C.cil(f'{nome}_el{k}', 0.007, l, (0, y, z), 'alluminio', asse='X', seg=6))
    p.append(C.box_da(nome + '_dipolo', (-0.06, -0.3, z - 0.035), (0.06, -0.2, z + 0.035), 'plastica_bianca', smussa=0.012))


def _antenna():
    p = []
    H = 4.8
    p.append(C.box_da('plinto', (-0.4, -0.4, 0), (0.4, 0.4, 0.25), 'cemento', smussa=0.03))
    p.append(C.box_da('piastra', (-0.18, -0.18, 0.25), (0.18, 0.18, 0.27), 'ferro_scuro', smussa=0.006))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'dado{sx}{sy}', 0.018, 0.03, (sx * 0.13, sy * 0.13, 0.285), 'ferro_medio', seg=6))
    p.append(C.cil('palo', 0.045, H - 0.27, (0, 0, 0.27 + (H - 0.27) / 2), 'acciaio_zincato', seg=12))
    p.append(C.cil('palo_alto', 0.03, 0.9, (0, 0, H + 0.45), 'acciaio_zincato', seg=10))
    p.append(C.sfera('luce', 0.05, (0, 0, H + 0.95), 'led_rosso', seg=10))
    p.append(C.cil('luce_base', 0.045, 0.05, (0, 0, H + 0.89), 'ferro_scuro', seg=10))
    _yagi('yagi1', 3.6, 1.1, p)
    _yagi('yagi2', 4.35, 0.9, p)
    # stilo per le radio con il suo braccio
    p.append(C.cil('braccio', 0.015, 0.5, (0.25, 0, 2.9), 'acciaio_zincato', asse='X', seg=8))
    p.append(C.cil('stilo', 0.008, 1.3, (0.5, 0, 3.5), 'inchiostro', seg=6))
    p.append(C.cil('stilo_base', 0.03, 0.12, (0.5, 0, 2.94), 'plastica_bianca', seg=10, smussa=0.006))
    # cavi neri lungo il palo
    p.append(C.cil('cavo', 0.012, 3.4, (0.06, 0.03, 0.3 + 1.7), 'gomma_nera', seg=6))
    for z in (0.8, 1.6, 2.4, 3.2):
        p.append(C.cil(f'fascetta{z}', 0.06, 0.02, (0.02, 0.01, z), 'gomma_nera', seg=10))
    # tiranti a 120° con i tenditori e gli ancoraggi
    for k in range(3):
        a = math.radians(90 + 120 * k + 60)
        xa, ya = 1.5 * math.cos(a), 1.5 * math.sin(a)
        p.append(_asta(f'tirante{k}', (0, 0, 3.2), (xa, ya, 0.12), 0.006, 'ferro_medio', seg=6))
        p.append(C.box_da(f'ancora{k}', (xa - 0.12, ya - 0.12, 0), (xa + 0.12, ya + 0.12, 0.1), 'cemento', smussa=0.012))
        p.append(C.cil(f'tenditore{k}', 0.015, 0.12, (xa * 0.93, ya * 0.93, 0.32), 'ferro_scuro', seg=6))
    p.append(C.cil('collare', 0.065, 0.06, (0, 0, 3.2), 'ferro_scuro', seg=12, smussa=0.01))
    return C.unisci('H3_Antenna', p, (0, 0, 0))


# ---------------------------------------------------------------- parabola
def _parabola():
    p = []
    # supporto zavorrato: croce di profilati con quattro blocchi di cemento
    for a in (0, 90):
        p.append(C.box('profilato' + str(a), (1.1, 0.1, 0.08), (0, 0, 0.04), 'acciaio_zincato', smussa=0.008, rot=(0, 0, math.radians(a))))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.box_da(f'blocco{sx}{sy}', (sx * 0.32 - 0.15, sy * 0.32 - 0.15, 0.0), (sx * 0.32 + 0.15, sy * 0.32 + 0.15, 0.16), 'cemento', smussa=0.015))
    zp = 1.05
    p.append(C.cil('palo', 0.04, zp, (0, 0.1, zp / 2), 'acciaio_zincato', seg=12))
    for a in (0, 120, 240):
        x, y = 0.4 * math.cos(math.radians(a)), 0.1 + 0.4 * math.sin(math.radians(a))
        p.append(_asta(f'puntone{a}', (0, 0.1, 0.65), (x, y, 0.09), 0.015, 'acciaio_zincato', seg=6))
    # parabola costruita con l'asse su Z, poi girata verso -Y e alzata di 35°
    q = []
    f, R, s = 0.5, 0.6, 0.025
    prof = [(0, -s)] + [(R * k / 6, (R * k / 6) ** 2 / (4 * f) - s) for k in range(1, 7)] + [(R + 0.02, R ** 2 / (4 * f) + 0.005)] + \
           [(R * k / 6, (R * k / 6) ** 2 / (4 * f)) for k in range(6, 0, -1)] + [(0, 0.0)]
    q.append(C.tornio('piatto', prof, (0, 0, 0), 'plastica_bianca', seg=28))
    q.append(C.box_da('attacco', (-0.12, -0.12, -0.1), (0.12, 0.12, -s), 'ferro_medio', smussa=0.01))
    q.append(_asta('braccio', (0, -R + 0.04, R ** 2 / (4 * f) - 0.03), (0, 0, f - 0.06), 0.016, 'ferro_medio'))
    q.append(C.cil('lnb', 0.035, 0.12, (0, 0, f), 'plastica_grigia', seg=12, smussa=0.008))
    q.append(C.cil('lnb_bocca', 0.045, 0.04, (0, 0, f - 0.07), 'plastica_nera', seg=12, smussa=0.006))
    q.append(C.tubo('lnb_cavo', [(0, 0.02, f + 0.05), (0, 0.05, f - 0.1), (0, -R + 0.08, R ** 2 / (4 * f) - 0.04)], 0.007, 'gomma_nera', seg=6))
    _muovi(q, Matrix.Translation((0, 0.1, zp + 0.08)) @ Matrix.Rotation(math.radians(55), 4, 'X'))
    p += q
    p.append(C.box_da('snodo', (-0.06, 0.04, zp - 0.05), (0.06, 0.16, zp + 0.12), 'ferro_medio', smussa=0.01))
    p.append(C.tubo('cavo', [(0, 0.15, zp - 0.05), (0.05, 0.15, 0.6), (0.1, 0.2, 0.15), (0.3, 0.45, 0.02)], 0.008, 'gomma_nera', seg=6))
    return C.unisci('H3_Parabola', p, (0, 0, 0))


# ---------------------------------------------------------------- fotovoltaico
def _fotovoltaico():
    p = []
    a = math.radians(25)
    lp, hp = 1.0, 1.65          # pannello: larghezza lungo X, lunghezza lungo la falda
    gap = 0.03
    lato = 2 * hp + gap         # falda
    zf = 0.45                   # bordo basso
    # pannelli costruiti in piano e poi inclinati attorno al bordo basso
    q = []
    for i in range(2):
        for j in range(2):
            x0 = -lp - gap / 2 + i * (lp + gap)
            y0 = j * (hp + gap)
            q.append(C.box_da(f'cornice{i}{j}', (x0, y0, 0), (x0 + lp, y0 + hp, 0.04), 'alluminio', smussa=0.008))
            q.append(C.box_da(f'celle{i}{j}', (x0 + 0.03, y0 + 0.03, 0.035), (x0 + lp - 0.03, y0 + hp - 0.03, 0.045), 'h3_cella', smussa=0))
            for c in range(1, 6):
                x = x0 + 0.03 + c * (lp - 0.06) / 6
                q.append(C.box_da(f'riga_v{i}{j}{c}', (x - 0.004, y0 + 0.03, 0.044), (x + 0.004, y0 + hp - 0.03, 0.047), 'bianco_smalto', smussa=0))
            for r in range(1, 10):
                y = y0 + 0.03 + r * (hp - 0.06) / 10
                q.append(C.box_da(f'riga_o{i}{j}{r}', (x0 + 0.03, y - 0.004, 0.044), (x0 + lp - 0.03, y + 0.004, 0.047), 'bianco_smalto', smussa=0))
    # binari sotto i pannelli
    for x in (-0.6, 0.6):
        q.append(C.box_da(f'binario{x}', (x - 0.025, -0.05, -0.06), (x + 0.025, lato + 0.05, 0.0), 'acciaio_zincato', smussa=0.006))
    q.append(C.box_da('scatola', (0.3, 0.4, -0.12), (0.45, 0.55, -0.06), 'plastica_nera', smussa=0.01))
    yc = -lato * math.cos(a) / 2
    _muovi(q, Matrix.Translation((0, yc, zf)) @ Matrix.Rotation(a, 4, 'X'))
    p += q
    # cavalletti: piede basso e piede alto su due zavorre lunghe
    ya, yb = yc + 0.2 * math.cos(a), yc + (lato - 0.25) * math.cos(a)
    for x in (-0.6, 0.6):
        p.append(C.box_da(f'zavorra{x}', (x - 0.12, yc - 0.15, 0), (x + 0.12, -yc + 0.12, 0.12), 'cemento', smussa=0.015))
        za = zf + 0.2 * math.sin(a) - 0.07
        zb = zf + (lato - 0.25) * math.sin(a) - 0.07
        p.append(C.box_da(f'piede_basso{x}', (x - 0.02, ya - 0.02, 0.12), (x + 0.02, ya + 0.02, za), 'acciaio_zincato', smussa=0.004))
        p.append(C.box_da(f'piede_alto{x}', (x - 0.02, yb - 0.02, 0.12), (x + 0.02, yb + 0.02, zb), 'acciaio_zincato', smussa=0.004))
        p.append(_asta(f'diagonale{x}', (x, ya, 0.14), (x, yb, zb - 0.1), 0.012, 'acciaio_zincato', seg=6))
    p.append(C.tubo('cavi', [(0.4, yc + 0.6, zf + 0.12), (0.45, yc + 0.9, 0.2), (0.7, -yc - 0.3, 0.05), (1.0, -yc, 0.03)], 0.012, 'gomma_nera', seg=6))
    return C.unisci('H3_Fotovoltaico', p, (0, 0, 0))


# ---------------------------------------------------------------- serbatoio
def _serbatoio():
    p = []
    R, z0, H = 1.05, 0.35, 1.95
    for y in (-0.55, 0.0, 0.55):
        p.append(C.box_da(f'trave{y}', (-R - 0.05, y - 0.06, 0.08), (R + 0.05, y + 0.06, z0), 'ferro_scuro', smussa=0.01))
    for x in (-R + 0.1, R - 0.1):
        p.append(C.box_da(f'appoggio{x}', (x - 0.1, -0.75, 0), (x + 0.1, 0.75, 0.08), 'cemento', smussa=0.012))
    t = z0 + H
    # il fusto ha in cima il collo del passo d'uomo, aperto: sotto il coperchio si vede l'acqua scura
    prof = [(0, z0), (R - 0.06, z0), (R, z0 + 0.06), (R, t - 0.12), (R - 0.12, t), (0.4, t + 0.1), (0.3, t + 0.1), (0.3, t + 0.13),
            (0.26, t + 0.13), (0.26, t - 0.15), (0, t - 0.15)]
    p.append(C.tornio('fusto', prof, (0, 0, 0), 'azzurro', seg=36))
    p.append(C.cil('buio', 0.259, 0.01, (0, 0, t - 0.143), 'h3_buio', seg=24))
    p.append(C.cil('acqua', 0.259, 0.006, (0, 0, t - 0.132), 'acqua', seg=24))
    for k in range(5):
        p.append(C.cil(f'costola{k}', R + 0.02, 0.06, (0, 0, z0 + 0.3 + k * 0.33), 'azzurro', seg=36, smussa=0.02))
    # scaletta alla marinara sul fianco +X
    xs = R + 0.18
    for y in (-0.2, 0.2):
        p.append(C.cil(f'staggio{y}', 0.02, t + 0.25, (xs, y, (t + 0.25) / 2), 'acciaio_zincato', seg=8))
        p.append(C.tubo(f'corrimano{y}', [(xs, y, t + 0.25), (xs - 0.05, y, t + 0.42), (xs - 0.25, y, t + 0.42), (xs - 0.3, y, t + 0.12)], 0.018, 'acciaio_zincato', seg=8))
        for z in (0.7, t - 0.3):
            p.append(C.cil(f'staffa{y}{z}', 0.014, 0.2, (xs - 0.1, y, z), 'acciaio_zincato', asse='X', seg=6))
    for k in range(7):
        z = 0.3 + k * 0.3
        p.append(C.cil(f'piolo{k}', 0.016, 0.4, (xs, 0, z), 'ferro_medio', asse='Y', seg=8))
    # tubi: uscita in basso con la valvola, troppopieno in alto, indicatore di livello
    p.append(C.cil('uscita', 0.04, 0.35, (0, -R - 0.12, z0 + 0.15), 'plastica_grigia', asse='Y', seg=10))
    p.append(C.sfera('curva', 0.055, (0, -R - 0.3, z0 + 0.15), 'plastica_grigia', seg=10))
    p.append(C.cil('discesa', 0.04, z0 + 0.15, (0, -R - 0.3, (z0 + 0.15) / 2), 'plastica_grigia', seg=10))
    p.append(C.cil('valvola', 0.06, 0.12, (0, -R - 0.18, z0 + 0.15), 'ottone', asse='Y', seg=10, smussa=0.01))
    p.append(C.box('valvola_leva', (0.2, 0.03, 0.025), (0.08, -R - 0.18, z0 + 0.25), 'plastica_blu', smussa=0.008))
    p.append(C.cil('valvola_stelo', 0.012, 0.06, (0, -R - 0.18, z0 + 0.22), 'ferro_medio', seg=6))
    p.append(C.tubo('troppopieno', [(-0.6, -R + 0.25, t - 0.05), (-0.72, -R - 0.02, t - 0.2), (-0.75, -R - 0.05, 0.5), (-0.75, -R - 0.05, 0.02)], 0.03, 'plastica_grigia', seg=8))
    p.append(C.cil('livello', 0.012, H - 0.3, (-0.35, -R - 0.025, z0 + H / 2), 'vetro', seg=8))
    for z in (z0 + 0.15, t - 0.15):
        p.append(C.cil(f'livello_attacco{z}', 0.025, 0.05, (-0.35, -R + 0.0, z), 'plastica_grigia', asse='Y', seg=8))
    p.append(C.cil('livello_acqua', 0.0125, (H - 0.3) * 0.62, (-0.35, -R - 0.025, z0 + 0.15 + (H - 0.3) * 0.31), 'acqua', seg=8))
    serb = C.unisci('H3_Serbatoio', p, (0, 0, 0))
    # coperchio a vite del passo d'uomo, con le otto prese
    q = [C.cil('coperchio', 0.32, 0.08, (0, 0, t + 0.14), 'plastica_nera', seg=24, smussa=0.02)]
    for k in range(8):
        a = 2 * math.pi * k / 8
        q.append(C.box(f'presa{k}', (0.06, 0.03, 0.05), (0.33 * math.cos(a), 0.33 * math.sin(a), t + 0.15), 'plastica_nera', smussa=0.008, rot=(0, 0, a)))
    cop = C.unisci('H3_Coperchio', q, (0, 0, t + 0.1))
    C.figlio(cop, serb)
    return serb, cop


def costruisci(contorno=True):
    C.collezione('H3 Impianti sul tetto')
    antenna = _antenna()
    parabola = _parabola()
    foto = _fotovoltaico()
    serbatoio, coperchio = _serbatoio()
    radici = [antenna, parabola, foto, serbatoio]

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('tetto', (-4.6, -3.0, -0.12), (4.4, 3.0, 0), 'cemento_scuro', smussa=0.02))
        cont.append(C.box_da('parapetto', (-4.6, 3.0, -0.12), (4.4, 3.25, 0.6), 'intonaco', smussa=0.01))
        cont.append(C.box_da('copertina', (-4.65, 2.95, 0.6), (4.45, 3.3, 0.66), 'cemento', smussa=0.01))

    def posa():
        serbatoio.location = (-3.1, 1.5, 0)
        foto.location = (-2.6, -1.4, 0)
        antenna.location = (0.8, 1.0, 0)
        parabola.location = (3.2, -0.6, 0)
        parabola.rotation_euler.z = math.radians(-25)

    def posa_aperto():
        # il serbatoio da vicino, con il coperchio svitato e posato sul tetto accanto
        posa()
        foto.hide_render = True            # sta davanti al serbatoio: in questa vista lo coprirebbe
        coperchio.location = (0.5, -1.6, 0.0)
        coperchio.rotation_euler.z = math.radians(20)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont, 'pezzi': {'coperchio': coperchio},
        'viste': [dict(nome='', azimut=24, quota=20, lente=45, posa=posa, inquadra=radici + cont, margine=0.95, lato=(1400, 1050)),
                  dict(nome='aperto', azimut=30, quota=40, lente=50, posa=posa_aperto, inquadra=[serbatoio, coperchio], margine=0.9, lato=(1100, 1100))],
    }
