# H1 · Cortile passeggi (28,00 × 22,00 m, a cielo aperto sotto la rete): porte da calcetto, tettoia con la panca, fontanella.
# In pianta: campo da calcetto 16 × 10 m con le due porte; tettoia 6,00 × 4,40 m con la panca lunga 4,40 m contro il fondo;
# fontanella vicino al muro sud.
# È un kit: ogni pezzo è una radice a sé, a terra, origine al centro dell'ingombro, davanti verso -Y.
#   H1_Porta       porta da calcetto 3,00 × 2,00 m (luce interna), profonda 0,90 m; la bocca guarda -Y. La rete è fatta
#                  di teli chiari semitrasparenti (materiale con opacità 0,3) più pochi fili grossi.
#                  La linea di porta (il filo davanti dei pali) è a y = -0,45 dall'origine.
#   H1_Tettoia     tettoia 6,00 × 4,40 m a una falda (h 2,70 m davanti, 2,40 m dietro) con la panca lungo il fondo.
#   H1_Fontanella  fontanella a colonnina di ghisa sul suo pozzetto con la griglia (0,60 × 0,60 m, h 1,05 m),
#                  con il getto d'acqua acceso (materiale "acqua", si può nascondere).
# Nessuna parte mobile.
import math
import comune as C

NOME = 'H1-cortile'
PL, PH, PD = 3.0, 2.0, 0.9        # porta: luce, altezza, profondità
TL, TP = 6.0, 4.4                 # tettoia

C.colori({
    'h1_ghisa': ('#3E5F4C', 0.55, 0),
    'h1_rete': ('#ECEDE8', 0.90, 0),
    'h1_velo': ('#F4F4F0', 0.90, 0, 0.3),
})


# ---------------------------------------------------------------- porta da calcetto
def _porta():
    p = []
    s = 0.08                       # sezione dei pali
    y0 = -PD / 2                   # filo davanti dei pali
    yb = PD / 2                    # fondo della rete
    xp = PL / 2 + s / 2
    for k in (-1, 1):
        p.append(C.box_da(f'palo{k}', (k * xp - s / 2, y0, 0), (k * xp + s / 2, y0 + s, PH + s), 'bianco_smalto', smussa=0.012))
    p.append(C.box_da('traversa', (-xp - s / 2, y0, PH), (xp + s / 2, y0 + s, PH + s), 'bianco_smalto', smussa=0.012))
    # fasce rosse sui pali e sulla traversa
    for k in (-1, 1):
        for j in range(4):
            z = 0.2 + j * 0.5
            p.append(C.box_da(f'fascia{k}{j}', (k * xp - s / 2 - 0.003, y0 - 0.003, z), (k * xp + s / 2 + 0.003, y0 + s + 0.003, z + 0.25), 'rosso_sicurezza', smussa=0.012))
    for j in range(6):
        x = -PL / 2 + 0.25 + j * 0.5
        p.append(C.box_da(f'fascia_t{j}', (x, y0 - 0.003, PH - 0.003), (x + 0.25, y0 + s + 0.003, PH + s + 0.003), 'rosso_sicurezza', smussa=0.012))
    # telaio di dietro: tubi a terra e in alto
    r = 0.022
    for k in (-1, 1):
        x = k * xp
        p.append(C.cil(f'terra_lato{k}', r, yb - y0 - s, (x, (y0 + s + yb) / 2, r), 'acciaio_zincato', asse='Y', seg=8))
        p.append(C.cil(f'alto_lato{k}', r, yb - y0 - s, (x, (y0 + s + yb) / 2, PH + s / 2), 'acciaio_zincato', asse='Y', seg=8))
        p.append(C.cil(f'ritto_dietro{k}', r, PH + s / 2, (x, yb, (PH + s / 2) / 2), 'acciaio_zincato', seg=8))
        p.append(C.sfera(f'nodo{k}', r * 1.4, (x, yb, PH + s / 2), 'acciaio_zincato', seg=8))
    p.append(C.cil('terra_dietro', r, 2 * xp, (0, yb, r), 'acciaio_zincato', asse='X', seg=8))
    p.append(C.cil('alto_dietro', r, 2 * xp, (0, yb, PH + s / 2), 'acciaio_zincato', asse='X', seg=8))
    # rete: teli chiari semitrasparenti con i fili a maglia larga (fili sottili e fitti diventerebbero solo contorno nero)
    f = 0.022
    yr = yb - 0.03
    p.append(C.box_da('telo_fondo', (-xp, yr - 0.004, 0.02), (xp, yr + 0.004, PH + s / 2), 'h1_velo', smussa=0))
    p.append(C.box_da('telo_cielo', (-xp, y0 + s, PH + s / 2 - 0.004), (xp, yr, PH + s / 2 + 0.004), 'h1_velo', smussa=0))
    for k in (-1, 1):
        p.append(C.box_da(f'telo_fianco{k}', (k * (xp - 0.03) - 0.004, y0 + s, 0.02), (k * (xp - 0.03) + 0.004, yr, PH + s / 2), 'h1_velo', smussa=0))
    nx = 6
    for i in range(1, nx):
        x = -PL / 2 + i * PL / nx
        p.append(C.box_da(f'rete_v{i}', (x - f / 2, yr - f / 2, 0.02), (x + f / 2, yr + f / 2, PH + s / 2), 'h1_rete', smussa=0))
        p.append(C.box_da(f'rete_c{i}', (x - f / 2, y0 + s, PH + s / 2 - f / 2), (x + f / 2, yr, PH + s / 2 + f / 2), 'h1_rete', smussa=0))
    for j in range(1, 4):
        z = j * PH / 4
        p.append(C.box_da(f'rete_o{j}', (-xp, yr - f / 2, z - f / 2), (xp, yr + f / 2, z + f / 2), 'h1_rete', smussa=0))
        for k in (-1, 1):
            x = k * (xp - 0.03)
            p.append(C.box_da(f'rete_f{k}{j}', (x - f / 2, y0 + s, z - f / 2), (x + f / 2, yr, z + f / 2), 'h1_rete', smussa=0))
    p.append(C.box_da('rete_cx', (-xp, (y0 + s + yr) / 2 - f / 2, PH + s / 2 - f / 2), (xp, (y0 + s + yr) / 2 + f / 2, PH + s / 2 + f / 2), 'h1_rete', smussa=0))
    for k in (-1, 1):
        x = k * (xp - 0.03)
        y = (y0 + s + yr) / 2
        p.append(C.box_da(f'rete_fv{k}', (x - f / 2, y - f / 2, 0.02), (x + f / 2, y + f / 2, PH + s / 2), 'h1_rete', smussa=0))
    # piastre di ancoraggio a terra
    for k in (-1, 1):
        for y in (y0 + s / 2, yb):
            p.append(C.box_da(f'ancora{k}{y}', (k * xp - 0.07, y - 0.07, 0), (k * xp + 0.07, y + 0.07, 0.012), 'ferro_scuro', smussa=0.004))
    return C.unisci('H1_Porta', p, (0, 0, 0))


# ---------------------------------------------------------------- tettoia con panca
def _tettoia():
    p = []
    hf, hb = 2.7, 2.4
    yf, yb = -TP / 2 + 0.25, TP / 2 - 0.25        # file dei pilastri
    pend = math.atan2(hf - hb, TP)
    for x in (-TL / 2 + 0.3, 0, TL / 2 - 0.3):
        for y, h in ((yf, hf - 0.03), (yb, hb + 0.0)):
            p.append(C.box_da(f'pilastro{x}{y}', (x - 0.06, y - 0.06, 0.02), (x + 0.06, y + 0.06, h), 'verde_blindo', smussa=0.014))
            p.append(C.box_da(f'piastra{x}{y}', (x - 0.12, y - 0.12, 0), (x + 0.12, y + 0.12, 0.025), 'ferro_scuro', smussa=0.006))
        # trave inclinata sopra ogni coppia di pilastri
        zc = (hf + hb) / 2 + 0.02
        p.append(C.box(f'trave{x}', (0.1, TP + 0.2, 0.14), (x, 0, zc + 0.05), 'verde_blindo', smussa=0.014, rot=(pend, 0, 0)))
        # saette fra pilastro e trave
        for y, h, s in ((yf, hf, 1), (yb, hb, -1)):
            p.append(C.tubo(f'saetta{x}{y}', [(x, y, h - 0.55), (x, y + s * 0.5, h - 0.02 + s * 0.5 * math.tan(-pend))], 0.025, 'verde_blindo', seg=6))
    for y, h in ((yf, hf), (yb, hb)):
        p.append(C.box_da(f'corrente{y}', (-TL / 2 + 0.2, y - 0.05, h - 0.12), (TL / 2 - 0.2, y + 0.05, h), 'verde_blindo', smussa=0.012))
    # copertura in lamiera grecata con la gronda dietro
    zc = (hf + hb) / 2 + 0.16
    p.append(C.box('lamiera', (TL + 0.3, TP + 0.4, 0.03), (0, 0, zc), 'acciaio_zincato', smussa=0.008, rot=(pend, 0, 0)))
    for k in range(25):
        x = -TL / 2 - 0.1 + k * (TL + 0.2) / 24
        p.append(C.box(f'greca{k}', (0.07, TP + 0.4, 0.04), (x, 0, zc + 0.03), 'acciaio_zincato', smussa=0.012, seg=1, rot=(pend, 0, 0)))
    zg = zc - (TP / 2 + 0.2) * math.tan(pend) - 0.05
    p.append(C.cil('gronda', 0.07, TL + 0.3, (0, TP / 2 + 0.25, zg), 'ferro_medio', asse='X', seg=12))
    p.append(C.cil('pluviale', 0.04, zg, (TL / 2 + 0.1, TP / 2 + 0.25, zg / 2), 'ferro_medio', seg=10))
    # panca lungo il fondo: due appoggi di cemento e quattro listelli
    yp = yb - 0.4
    for x in (-1.7, 0, 1.7):
        p.append(C.box_da(f'appoggio{x}', (x - 0.12, yp - 0.2, 0), (x + 0.12, yp + 0.2, 0.4), 'cemento', smussa=0.02))
    for k in range(4):
        y = yp - 0.18 + k * 0.12
        p.append(C.box_da(f'listello{k}', (-2.2, y - 0.05, 0.4), (2.2, y + 0.05, 0.45), 'legno_chiaro', smussa=0.012))
    return C.unisci('H1_Tettoia', p, (0, 0, 0))


# ---------------------------------------------------------------- fontanella
def _fontanella():
    p = []
    a = 0.3
    p.append(C.box_da('pozzetto', (-a, -a, 0), (a, a, 0.1), 'cemento', smussa=0.02))
    p.append(C.box_da('griglia_cornice', (-a + 0.06, -a + 0.04, 0.1), (a - 0.06, 0.08, 0.115), 'ferro_scuro', smussa=0.004))
    for k in range(7):
        x = -a + 0.1 + k * 0.067
        p.append(C.box_da(f'griglia{k}', (x - 0.008, -a + 0.06, 0.112), (x + 0.008, 0.06, 0.12), 'ferro_medio', smussa=0))
    # colonnina di ghisa con il cappello e le modanature
    yc = 0.15
    prof = [(0.13, 0.1), (0.13, 0.16), (0.11, 0.18), (0.11, 0.86), (0.135, 0.88), (0.135, 0.93), (0.115, 0.96), (0.075, 0.99), (0, 1.0)]
    p.append(C.tornio('colonna', prof, (0, yc, 0), 'h1_ghisa', seg=20))
    for z in (0.3, 0.75):
        p.append(C.cil(f'anello{z}', 0.118, 0.03, (0, yc, z), 'h1_ghisa', seg=20, smussa=0.008))
    # becco curvo in ottone e pulsante
    p.append(C.tubo('becco', [(0, yc - 0.1, 0.72), (0, yc - 0.2, 0.74), (0, yc - 0.27, 0.68), (0, yc - 0.28, 0.62)], 0.022, 'ottone', seg=8))
    p.append(C.cil('becco_attacco', 0.035, 0.04, (0, yc - 0.11, 0.72), 'ottone', asse='Y', seg=10, smussa=0.006))
    p.append(C.cil('pulsante', 0.025, 0.03, (0.07, yc - 0.105, 0.85), 'ottone', asse='Y', seg=10, smussa=0.006))
    # getto d'acqua che cade nella griglia
    p.append(C.cil('getto', 0.012, 0.5, (0, yc - 0.28, 0.36), 'acqua', seg=8))
    p.append(C.sfera('schizzo', 0.05, (0, yc - 0.28, 0.12), 'acqua', seg=10, scala=(1, 1, 0.25)))
    return C.unisci('H1_Fontanella', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('H1 Cortile')
    porta = _porta()
    tettoia = _tettoia()
    fontanella = _fontanella()
    radici = [porta, tettoia, fontanella]

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('cortile', (-8.0, -4.5, -0.08), (6.0, 3.0, 0), 'asfalto', smussa=0.02))
        cont.append(C.box_da('campo', (-8.0, -4.5, 0), (-2.0, 0.5, 0.004), 'campo_verde', smussa=0))
        # linee del campo: fondo e area di porta
        cont.append(C.box_da('linea_fondo', (-6.06, -4.5, 0.004), (-5.94, 0.5, 0.008), 'linee_campo', smussa=0))
        cont.append(C.box_da('linea_lato', (-8.0, 0.32, 0.004), (-2.0, 0.44, 0.008), 'linee_campo', smussa=0))
        for k in range(18):
            a0 = math.radians(-90 + k * 10)
            r = 3.0
            x, y = -6.0 + r * math.cos(a0 + math.radians(5)), -2.5 + r * math.sin(a0 + math.radians(5))
            cont.append(C.box(f'area{k}', (0.12, 0.54, 0.004), (x, y, 0.006), 'linee_campo', smussa=0, rot=(0, 0, a0 + math.radians(5))))
        cont.append(C.box_da('muro_sud', (-8.0, 3.0, 0), (6.0, 3.3, 3.6), 'intonaco', smussa=0.01))
        cont.append(C.box_da('zoccolo_sud', (-8.0, 2.994, 0), (6.0, 3.0, 1.2), 'zoccolo', smussa=0))

    def posa():
        porta.location = (-6.0 - PD / 2, -2.5, 0)
        porta.rotation_euler.z = math.radians(90)
        tettoia.location = (2.5, 0.6, 0)
        fontanella.location = (-0.9, 2.5, 0)

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=22, quota=22, lente=45, posa=posa, inquadra=radici + cont, margine=0.95, lato=(1400, 1000)),
                  dict(nome='fontanella', azimut=30, quota=16, lente=50, posa=posa, inquadra=[fontanella], margine=0.7, lato=(900, 900))],
    }
