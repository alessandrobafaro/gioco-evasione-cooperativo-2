# D3 · Gabbia degli attrezzi dell'officina, col pannello a sagome.
# Dalla pianta: 3,50 × 3,20 m nell'angolo della stanza. Il recinto di rete sale fino al soffitto (3,20 m) sul davanti
# (-Y) e sul fianco destro (+X); dietro (+Y) e a sinistra (-X) ci sono i muri della stanza. Sul davanti la porta con il
# lucchetto e lo sportello di consegna con il registro delle firme. Sul muro di fondo il pannello verde scuro, 2,80 m,
# con le sagome gialle degli attrezzi: tutti appesi tranne il martello. A sinistra lo scaffale delle scorte.
#
# Oggetti per il gioco:
#   D3_Gabbia        origine a terra al centro dell'ingombro; fissa (rete, montanti, pannello, sagome, ganci, scaffale)
#     D3_Scritta     la scritta ATTREZZI sul cartello sopra la porta, origine al suo centro (a sé: chi specchia la
#                    gabbia sposta la scritta ma non la specchia)
#     D3_Porta       perno sulla cerniera a sinistra: si apre verso fuori ruotando su Z da 0 a -100°
#       D3_Lucchetto origine dove l'arco entra nell'occhiello: si toglie (lungo -Y) prima di aprire
#     D3_Sega, D3_Tronchese, D3_Seghetto, D3_Squadra, D3_Pinze, D3_ChiaveInglese, D3_Cacciavite1…3,
#     D3_Scalpello1…2, D3_Lima, D3_Livella
#                    gli attrezzi appesi, oggetti separati (si prendono); origine al centro di ciascuno.
#                    Il martello manca: al suo posto resta la sagoma gialla.
import math
import bmesh
import comune as C

NOME = 'D3-gabbia-attrezzi'
LX, LY, HZ = 3.50, 3.20, 3.20
A, B = LX / 2, LY / 2
PASSO = 0.15                    # maglia della rete (più larga del vero, per leggerla)
PORTA = (0.25, 1.15, 2.1)        # x0, x1, altezza: specchiata, coincide con la porta della pianta (x 24,5–25,4)
SPORT = (-0.6, 0.1, 0.95, 1.35)  # sportello di consegna: x0, x1, z0, z1
YP = B - 0.025                   # faccia del pannello
MANCANTE = 'martello'

C.colori({
    'd3_pannello': ('#3F5E55', 0.70, 0),
    'd3_sagoma':   ('#F2C230', 0.60, 0),
    'd3_rete':     ('#B3BCC1', 0.45, 0),
})

# attrezzi: nome, oggetto, (x, z) del gancio, parti [(poligono (u, v), colore, spessore)]
ATTREZZI = [
    ('sega', 'D3_Sega', (-1.2, 2.2), [
        ([(-0.06, 0), (0.06, 0), (0.075, -0.05), (0.055, -0.15), (-0.055, -0.15), (-0.075, -0.05)], 'legno_chiaro', 0.03),
        ([(-0.065, -0.14), (0.06, -0.14), (0.03, -0.76), (-0.025, -0.76)], 'acciaio_anello', 0.008)]),
    ('tronchese', 'D3_Tronchese', (-0.8, 2.2), [
        ([(-0.04, 0), (0.04, 0), (0.045, -0.13), (-0.045, -0.13)], 'ferro_scuro', 0.03),
        ([(-0.035, -0.13), (-0.012, -0.13), (-0.04, -0.5), (-0.062, -0.5)], 'ferro_medio', 0.022),
        ([(0.012, -0.13), (0.035, -0.13), (0.062, -0.5), (0.04, -0.5)], 'ferro_medio', 0.022),
        ([(-0.04, -0.5), (-0.065, -0.5), (-0.08, -0.78), (-0.05, -0.78)], 'rosso_sicurezza', 0.03),
        ([(0.065, -0.5), (0.04, -0.5), (0.05, -0.78), (0.08, -0.78)], 'rosso_sicurezza', 0.03)]),
    ('seghetto', 'D3_Seghetto', (-0.3, 2.2), [
        ([(-0.22, 0), (0.2, 0), (0.2, -0.022), (-0.22, -0.022)], 'arancio', 0.016),
        ([(0.178, -0.022), (0.2, -0.022), (0.2, -0.13), (0.178, -0.13)], 'arancio', 0.016),
        ([(-0.22, -0.022), (-0.198, -0.022), (-0.198, -0.13), (-0.22, -0.13)], 'arancio', 0.016),
        ([(-0.198, -0.1), (0.178, -0.1), (0.178, -0.118), (-0.198, -0.118)], 'acciaio_anello', 0.006),
        ([(-0.22, -0.03), (-0.2, -0.06), (-0.24, -0.19), (-0.31, -0.18), (-0.29, -0.06)], 'plastica_nera', 0.028)]),
    ('martello', 'D3_Martello', (0.28, 2.2), [
        ([(-0.075, 0), (0.075, 0), (0.075, -0.05), (-0.075, -0.05)], 'ferro_scuro', 0.035),
        ([(-0.016, -0.05), (0.016, -0.05), (0.019, -0.36), (-0.019, -0.36)], 'legno_chiaro', 0.03)]),
    ('squadra', 'D3_Squadra', (0.62, 2.2), [
        ([(-0.03, 0), (0.19, 0), (0.19, -0.04), (-0.03, -0.04)], 'legno_scuro', 0.022),
        ([(-0.03, -0.04), (-0.004, -0.04), (-0.004, -0.33), (-0.03, -0.33)], 'acciaio_anello', 0.006)]),
    ('livella', 'D3_Livella', (1.08, 2.15), [
        ([(-0.26, 0), (0.26, 0), (0.26, -0.06), (-0.26, -0.06)], 'giallo_sicurezza', 0.03),
        ([(-0.04, -0.015), (0.04, -0.015), (0.04, -0.045), (-0.04, -0.045)], 'd3_bolla', 0.034)]),
    ('pinze', 'D3_Pinze', (-0.35, 1.6), [
        ([(-0.02, 0), (0.02, 0), (0.024, -0.075), (-0.024, -0.075)], 'ferro_scuro', 0.022),
        ([(-0.024, -0.075), (-0.006, -0.075), (-0.028, -0.24), (-0.05, -0.24)], 'rosso_sicurezza', 0.024),
        ([(0.006, -0.075), (0.024, -0.075), (0.05, -0.24), (0.028, -0.24)], 'rosso_sicurezza', 0.024)]),
    ('chiave', 'D3_ChiaveInglese', (-0.08, 1.6), [
        ([(-0.04, 0), (0.04, 0), (0.04, -0.06), (0.014, -0.06), (0.014, -0.028), (-0.014, -0.028), (-0.014, -0.06), (-0.04, -0.06)], 'ferro_medio', 0.02),
        ([(-0.014, -0.06), (0.014, -0.06), (0.017, -0.29), (-0.017, -0.29)], 'ferro_medio', 0.016)]),
    ('cacciavite1', 'D3_Cacciavite1', (0.16, 1.6), [
        ([(-0.017, 0), (0.017, 0), (0.019, -0.11), (-0.019, -0.11)], 'plastica_gialla', 0.034),
        ([(-0.005, -0.11), (0.005, -0.11), (0.005, -0.28), (-0.005, -0.28)], 'acciaio_anello', 0.01)]),
    ('cacciavite2', 'D3_Cacciavite2', (0.3, 1.6), [
        ([(-0.016, 0), (0.016, 0), (0.018, -0.1), (-0.018, -0.1)], 'plastica_rossa', 0.032),
        ([(-0.005, -0.1), (0.005, -0.1), (0.005, -0.24), (-0.005, -0.24)], 'acciaio_anello', 0.01)]),
    ('cacciavite3', 'D3_Cacciavite3', (0.43, 1.6), [
        ([(-0.015, 0), (0.015, 0), (0.017, -0.09), (-0.017, -0.09)], 'plastica_blu', 0.03),
        ([(-0.004, -0.09), (0.004, -0.09), (0.004, -0.2), (-0.004, -0.2)], 'acciaio_anello', 0.008)]),
    ('scalpello1', 'D3_Scalpello1', (0.62, 1.6), [
        ([(-0.017, 0), (0.017, 0), (0.017, -0.11), (-0.017, -0.11)], 'legno_scuro', 0.034),
        ([(-0.014, -0.11), (0.014, -0.11), (0.014, -0.27), (-0.014, -0.27)], 'acciaio_anello', 0.01)]),
    ('scalpello2', 'D3_Scalpello2', (0.76, 1.6), [
        ([(-0.016, 0), (0.016, 0), (0.016, -0.1), (-0.016, -0.1)], 'legno_scuro', 0.032),
        ([(-0.009, -0.1), (0.009, -0.1), (0.009, -0.24), (-0.009, -0.24)], 'acciaio_anello', 0.01)]),
    ('lima', 'D3_Lima', (0.95, 1.6), [
        ([(-0.016, 0), (0.016, 0), (0.016, -0.1), (-0.016, -0.1)], 'legno_chiaro', 0.032),
        ([(-0.013, -0.1), (0.013, -0.1), (0.006, -0.36), (-0.006, -0.36)], 'ferro_scuro', 0.01)]),
]
C.colori({'d3_bolla': ('#7FD36A', 0.20, 0.4)})


def _area(p):
    n = len(p)
    return sum(p[i][0] * p[(i + 1) % n][1] - p[(i + 1) % n][0] * p[i][1] for i in range(n)) / 2


def _allarga(punti, d):
    """Sposta ogni lato del poligono di d verso fuori: la sagoma è un po' più grande dell'attrezzo."""
    p = punti if _area(punti) > 0 else punti[::-1]
    n = len(p)
    out = []
    for i in range(n):
        a, b, c = p[i - 1], p[i], p[(i + 1) % n]
        n1 = (b[1] - a[1], -(b[0] - a[0]))
        n2 = (c[1] - b[1], -(c[0] - b[0]))
        l1, l2 = math.hypot(*n1) or 1, math.hypot(*n2) or 1
        n1, n2 = (n1[0] / l1, n1[1] / l1), (n2[0] / l2, n2[1] / l2)
        m = (n1[0] + n2[0], n1[1] + n2[1])
        lm = math.hypot(*m) or 1
        m = (m[0] / lm, m[1] / lm)
        k = d / max(0.4, m[0] * n1[0] + m[1] * n1[1])
        out.append((b[0] + m[0] * k, b[1] + m[1] * k))
    return out


def _piatto(nome, punti, x, z, y0, y1, mat, smussa=0.0):
    """Poligono (u, v) estruso fra y0 e y1, nel piano verticale XZ: u → X, v → Z."""
    bm = bmesh.new()
    vs = [bm.verts.new((x + u, y0, z + v)) for u, v in punti]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    for e in r['geom']:
        if isinstance(e, bmesh.types.BMVert):
            e.co.y = y1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, 1)


def _rete(nome, x0, y0, x1, y1, z0, z1, p, passo=PASSO, filo=0.012):
    """Rete elettrosaldata in un piano verticale da (x0, y0) a (x1, y1), fra z0 e z1."""
    lung = math.hypot(x1 - x0, y1 - y0)
    ux, uy = (x1 - x0) / lung, (y1 - y0) / lung
    nv = max(1, round(lung / passo))
    nz = max(1, round((z1 - z0) / passo))
    for k in range(1, nv):
        t = lung * k / nv
        x, y = x0 + ux * t, y0 + uy * t
        p.append(C.box_da(f'{nome}_v{k}', (x - filo / 2, y - filo / 2, z0), (x + filo / 2, y + filo / 2, z1), 'd3_rete', smussa=0))
    for k in range(1, nz):
        z = z0 + (z1 - z0) * k / nz
        # i fili orizzontali stanno appena fuori dai verticali
        ox, oy = -uy * filo, ux * filo
        p.append(C.box_da(f'{nome}_o{k}', (min(x0, x1) + ox - filo / 2 * abs(uy), min(y0, y1) + oy - filo / 2 * abs(ux), z - filo / 2),
                          (max(x0, x1) + ox + filo / 2 * abs(uy), max(y0, y1) + oy + filo / 2 * abs(ux), z + filo / 2), 'd3_rete', smussa=0))


def _montante(nome, x, y, p, z1=HZ):
    p.append(C.box_da(nome, (x - 0.025, y - 0.025, 0), (x + 0.025, y + 0.025, z1), 'ferro_scuro', smussa=0.006, seg=1))
    p.append(C.box_da(nome + '_piede', (x - 0.05, y - 0.05, 0), (x + 0.05, y + 0.05, 0.01), 'ferro_scuro', smussa=0.003, seg=1))


def _scaffale(p):
    x0, x1, y0, y1 = -A + 0.03, -A + 0.48, -1.1, 0.7
    for x in (x0 + 0.02, x1 - 0.02):
        for y in (y0 + 0.02, y1 - 0.02):
            p.append(C.box_da(f'sc_ritto{x:.2f}{y:.2f}', (x - 0.018, y - 0.018, 0), (x + 0.018, y + 0.018, 2.0), 'acciaio_zincato', smussa=0.004, seg=1))
    for k, z in enumerate((0.15, 0.6, 1.05, 1.5, 1.95)):
        p.append(C.box_da(f'sc_ripiano{k}', (x0, y0, z - 0.025), (x1, y1, z), 'acciaio_zincato', smussa=0.005, seg=1))
    xc = (x0 + x1) / 2
    roba = [(0.15, -0.75, 0.32, 0.2, 'rosso_sicurezza'), (0.15, -0.3, 0.32, 0.2, 'rosso_sicurezza'), (0.15, 0.3, 0.4, 0.32, 'cartone'),
            (0.6, -0.8, 0.3, 0.18, 'plastica_blu'), (0.6, -0.35, 0.3, 0.25, 'cartone'), (0.6, 0.25, 0.3, 0.2, 'plastica_gialla'),
            (1.05, -0.7, 0.4, 0.3, 'cartone'), (1.05, 0.2, 0.36, 0.22, 'rosso_sicurezza'), (1.5, -0.5, 0.5, 0.2, 'cartone')]
    for k, (z, y, d, h, mat) in enumerate(roba):
        p.append(C.box_da(f'sc_scatola{k}', (xc - 0.17, y - d / 2, z), (xc + 0.17, y + d / 2, z + h), mat, smussa=0.012, seg=1))
        if mat == 'rosso_sicurezza':
            p.append(C.box_da(f'sc_maniglia{k}', (xc - 0.1, y - 0.012, z + h), (xc + 0.1, y + 0.012, z + h + 0.035), 'plastica_nera', smussa=0.008, seg=1))
    for k, y in enumerate((0.45, 0.58)):
        p.append(C.cil(f'sc_barattolo{k}', 0.07, 0.17, (xc, y, 1.5 + 0.085), 'acciaio_zincato', seg=12))
        p.append(C.cil(f'sc_etichetta{k}', 0.072, 0.08, (xc, y, 1.5 + 0.085), 'plastica_verde' if k else 'azzurro', seg=12))


def costruisci(contorno=True):
    C.collezione('D3 Gabbia degli attrezzi')
    p = []
    yf = -B
    # montanti e correnti del recinto
    for nome, x, y in (('m_sx', -A + 0.03, yf), ('m_sport', SPORT[0] - 0.03, yf), ('m_porta_sx', PORTA[0] - 0.03, yf), ('m_porta_dx', PORTA[1] + 0.03, yf),
                       ('m_angolo', A, yf), ('m_fianco', A, 0.0), ('m_fondo', A, B - 0.03)):
        _montante(nome, x, y, p)
    for nome, q0, q1 in (('corr_basso_f', (-A + 0.03, yf), (PORTA[0] - 0.03, yf)), ('corr_basso_f2', (PORTA[1] + 0.03, yf), (A, yf)),
                         ('corr_basso_d', (A, yf), (A, B - 0.03))):
        for z in (0.06, PORTA[2] + 0.05, HZ - 0.03):
            p.append(C.box_da(f'{nome}{z}', (min(q0[0], q1[0]) - 0.02, min(q0[1], q1[1]) - 0.02, z - 0.02), (max(q0[0], q1[0]) + 0.02, max(q0[1], q1[1]) + 0.02, z + 0.02), 'ferro_scuro', smussa=0.004, seg=1))
    p.append(C.box_da('architrave_porta', (PORTA[0] - 0.03, yf - 0.02, PORTA[2] + 0.03), (PORTA[1] + 0.03, yf + 0.02, PORTA[2] + 0.07), 'ferro_scuro', smussa=0.004, seg=1))
    p.append(C.box_da('corr_alto_porta', (PORTA[0] - 0.03, yf - 0.02, HZ - 0.05), (PORTA[1] + 0.03, yf + 0.02, HZ - 0.01), 'ferro_scuro', smussa=0.004, seg=1))
    # reti: davanti (in quattro pezzi, intorno allo sportello e alla porta), sopra la porta, sul fianco destro
    _rete('rete_f1', -A + 0.03, yf, SPORT[0] - 0.03, yf, 0.08, HZ - 0.05, p)
    _rete('rete_f2a', SPORT[0] - 0.03, yf, PORTA[0] - 0.03, yf, 0.08, SPORT[2], p)
    _rete('rete_f2b', SPORT[0] - 0.03, yf, PORTA[0] - 0.03, yf, SPORT[3], HZ - 0.05, p)
    _rete('rete_f2c', SPORT[1], yf, PORTA[0] - 0.03, yf, SPORT[2], SPORT[3], p)
    _rete('rete_f3', PORTA[0] - 0.03, yf, PORTA[1] + 0.03, yf, PORTA[2] + 0.07, HZ - 0.05, p)
    _rete('rete_f4', PORTA[1] + 0.03, yf, A, yf, 0.08, HZ - 0.05, p)
    _rete('rete_d', A, yf, A, B - 0.03, 0.08, HZ - 0.05, p)
    # sportello di consegna: cornice, mensola passante, registro con la penna
    x0, x1, z0, z1 = SPORT
    for nome, q0, q1 in (('sp_basso', (x0, z0 - 0.02), (x1, z0 + 0.02)), ('sp_alto', (x0, z1 - 0.02), (x1, z1 + 0.02)), ('sp_dx', (x1 - 0.02, z0), (x1 + 0.02, z1))):
        p.append(C.box_da(nome, (q0[0], yf - 0.025, q0[1]), (q1[0], yf + 0.025, q1[1]), 'ferro_scuro', smussa=0.004, seg=1))
    p.append(C.box_da('mensola', (x0 + 0.02, yf - 0.22, z0 + 0.02), (x1 - 0.02, yf + 0.22, z0 + 0.045), 'legno_chiaro', smussa=0.006, seg=1))
    p.append(C.box_da('registro', (x0 + 0.15, yf - 0.2, z0 + 0.045), (x0 + 0.45, yf - 0.02, z0 + 0.07), 'cartella_azzurra', smussa=0.006, seg=1))
    p.append(C.box_da('registro_pagine', (x0 + 0.152, yf - 0.198, z0 + 0.07), (x0 + 0.448, yf - 0.022, z0 + 0.074), 'carta', smussa=0, seg=1))
    p.append(C.cil('penna', 0.006, 0.14, (x0 + 0.53, yf - 0.12, z0 + 0.052), 'plastica_blu', asse='Y', seg=6))
    p.append(C.box_da('cartello_firme', (x0 + 0.1, yf - 0.03, z1 + 0.05), (x1 - 0.1, yf - 0.02, z1 + 0.2), 'targhetta', smussa=0.006, seg=1))
    for k in range(2):
        p.append(C.box_da(f'cartello_riga{k}', (x0 + 0.15, yf - 0.034, z1 + 0.09 + k * 0.05), (x1 - 0.15 - 0.12 * k, yf - 0.03, z1 + 0.11 + k * 0.05), 'inchiostro', smussa=0))
    # cartello ATTREZZI sopra la porta, riscontro del lucchetto
    xm = (PORTA[0] + PORTA[1]) / 2
    zs = HZ - 0.42
    p.append(C.box_da('targa', (xm - 0.4, yf - 0.035, zs - 0.1), (xm + 0.4, yf - 0.02, zs + 0.1), 'giallo_sicurezza', smussa=0.01, seg=1))
    # la scritta è un oggetto a sé (D3_Scritta): quando il gioco specchia la gabbia, la scritta non si specchia
    scritta = C.testo('D3_Scritta', 'ATTREZZI', 0.11, 0.004, (xm, yf - 0.037, zs), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.002)
    p.append(C.box_da('occhiello_piastra', (PORTA[1] + 0.005, yf - 0.035, 1.02), (PORTA[1] + 0.055, yf - 0.025, 1.12), 'ferro_medio', smussa=0.003, seg=1))
    p.append(C.toro('occhiello', 0.02, 0.006, (PORTA[1] + 0.03, yf - 0.06, 1.07), 'ferro_medio', rot=(0, math.pi / 2, 0), seg=12))

    # pannello a sagome sul muro di fondo
    # (il pannello si ferma 2 mm prima del fondo della cornice: le due facce di dietro non stanno sullo stesso piano)
    p.append(C.box_da('pannello', (-1.45, YP, 1.05), (1.35, B - 0.002, 2.32), 'd3_pannello', smussa=0.01, seg=2))
    p.append(C.box_da('pannello_cornice', (-1.47, YP + 0.004, 1.03), (1.37, B, 2.34), 'legno_chiaro', smussa=0.008, seg=1))
    attrezzi = {}
    for nome, ogg, (x, z), parti in ATTREZZI:
        for k, (poli, mat, sp) in enumerate(parti):
            p.append(_piatto(f'sagoma_{nome}{k}', _allarga(poli, 0.012), x, z, YP, YP - 0.002, 'd3_sagoma'))
        p.append(C.cil(f'gancio_{nome}', 0.007, 0.06, (x, YP - 0.03, z - 0.01), 'ferro_medio', asse='Y', seg=6))
    _scaffale(p)
    gabbia = C.unisci('D3_Gabbia', p, (0, 0, 0))
    C.figlio(scritta, gabbia)

    for nome, ogg, (x, z), parti in ATTREZZI:
        if nome == MANCANTE:
            continue
        us = [u for poli, m, s in parti for u, v in poli]
        vs = [v for poli, m, s in parti for u, v in poli]
        spmax = max(s for poli, m, s in parti)
        pezzi = [_piatto(f'{nome}{k}', poli, x, z, YP - 0.006 - (spmax - sp) / 2, YP - 0.006 - (spmax + sp) / 2, mat, smussa=min(0.004, sp / 3))
                 for k, (poli, mat, sp) in enumerate(parti)]
        o = C.unisci(ogg, pezzi, (x + (min(us) + max(us)) / 2, YP - 0.006 - spmax / 2, z + (min(vs) + max(vs)) / 2))
        C.figlio(o, gabbia)
        attrezzi[nome] = o

    # porta: telaio, rete, cerniere, maniglia e chiavistello col lucchetto
    q = []
    x0, x1 = PORTA[0] + 0.005, PORTA[1] - 0.005
    za, zb = 0.06, PORTA[2]
    yd = yf - 0.045
    for nome, c0, c1 in (('p_sx', (x0, za), (x0 + 0.04, zb)), ('p_dx', (x1 - 0.04, za), (x1, zb)), ('p_basso', (x0, za), (x1, za + 0.04)),
                         ('p_alto', (x0, zb - 0.04), (x1, zb)), ('p_mezzo', (x0, 1.0), (x1, 1.04))):
        q.append(C.box_da(nome, (c0[0], yd - 0.02, c0[1]), (c1[0], yd + 0.02, c1[1]), 'ferro_scuro', smussa=0.005, seg=1))
    _rete('rete_porta_a', x0 + 0.04, yd, x1 - 0.04, yd, za + 0.04, 1.0, q)
    _rete('rete_porta_b', x0 + 0.04, yd, x1 - 0.04, yd, 1.04, zb - 0.04, q)
    for z in (0.3, 1.05, 1.85):
        q.append(C.cil(f'cerniera{z}', 0.016, 0.1, (PORTA[0] - 0.01, yd, z), 'ferro_medio', seg=8))
    q.append(C.box_da('chiavistello', (x1 - 0.12, yd - 0.04, 1.05), (x1 + 0.03, yd - 0.025, 1.09), 'ferro_medio', smussa=0.004, seg=1))
    q.append(C.box_da('maniglia', (x1 - 0.12, yd - 0.08, 1.18), (x1 - 0.09, yd - 0.02, 1.36), 'plastica_nera', smussa=0.012, seg=1))
    porta = C.unisci('D3_Porta', q, (PORTA[0] - 0.01, yd, 0))
    yl, zl = yf - 0.06, 1.07
    lp = [C.box_da('lucchetto_corpo', (PORTA[1] + 0.03 - 0.032, yl - 0.012, zl - 0.085), (PORTA[1] + 0.03 + 0.032, yl + 0.012, zl - 0.03), 'ottone', smussa=0.008, seg=2),
          C.toro('lucchetto_arco', 0.021, 0.0055, (PORTA[1] + 0.03, yl, zl - 0.03), 'acciaio_anello', rot=(math.pi / 2, 0, 0), seg=14)]
    lucchetto = C.unisci('D3_Lucchetto', lp, (PORTA[1] + 0.03, yl, zl - 0.01))
    C.figlio(lucchetto, porta)
    C.figlio(porta, gabbia)

    cont, cornice = [], []
    if contorno:
        cont = C.plastico(-A, -B - 0.9, A + 0.6, B, muri=('N', 'W'), alto=HZ, zoccolo=1.2)
        # riquadro invisibile che serve solo a inquadrare il pannello nella seconda vista
        C.collezione('Anteprima (non si esporta)')
        r = C.box_da('riquadro_pannello', (-1.5, B - 0.1, 1.0), (1.4, B, 2.38), 'pavimento', smussa=0)
        r.hide_render = True
        cornice = [r]

    def posa(aperta):
        def f():
            porta.rotation_euler.z = math.radians(-95 if aperta else 0)
            lucchetto.hide_render = aperta
        return f

    tutti = [gabbia, porta, lucchetto] + list(attrezzi.values()) + cont
    return {
        'nome': NOME, 'radici': [gabbia], 'contorno': cont, 'pezzi': {'porta': porta, 'lucchetto': lucchetto, **attrezzi},
        'viste': [
            dict(nome='', azimut=22, quota=14, lente=40, posa=posa(True), inquadra=tutti, margine=0.95, lato=(1200, 1100)),
            dict(nome='pannello', azimut=8, quota=6, lente=24, posa=posa(True), inquadra=cornice, margine=0.95, lato=(1300, 800)),
        ],
    }
