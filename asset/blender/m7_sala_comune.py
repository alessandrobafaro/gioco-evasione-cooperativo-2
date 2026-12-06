# M7 · I giochi della sala comune: il calcio balilla, il tavolo da ping pong «midi» con la racchetta, e quello che sta
#   sui tavoli: la scacchiera con la partita a metà, la dama, le carte napoletane di una scopa, i giornali e le riviste.
#
# Misure vere. Calcio balilla: mobile 1,40 × 0,76, alto 0,92, campo 1,20 × 0,70 a 0,70 da terra, otto stecche cromate
#   a 0,80 con le manopole che sporgono di 16 cm dal lato della squadra (le punte dall'altro lato di 9 cm): ingombro
#   1,40 × 1,26. Da ovest (-X): portiere rosso, difesa rossa (2), attacco blu (3), centrocampo rosso (5), centrocampo
#   blu (5), attacco rosso (3), difesa blu (2), portiere blu. La squadra rossa gioca dal lato -Y (il davanti), quella
#   blu dal lato +Y. Ping pong midi 1,83 × 0,915 alto 0,76, rete alta 13 cm che sporge di 4 cm per lato.
#   Sui pezzi piatti i segni sporgono 2,5 mm (righe del campo e del tavolo, case della scacchiera, titoli dei giornali):
#   vedi ARCHITETTURA.md, «Superfici che si contendono i pixel». Colori opachi, senza luce propria (una superficie sola).
#
# Oggetti per il gioco (radici separate, esportate nell'origine; nessuna parte mobile):
#   M7_CalcioBalilla  origine a terra al centro; lungo X, la squadra rossa davanti (-Y)
#   M7_PingPong       origine a terra al centro; lungo X, la rete sull'asse Y
#   M7_Racchetta      da impugnare: origine al centro del manico, manico lungo +Z con la pala in alto (come gli
#                     attrezzi di L24: «dritto in mano»); la gomma rossa verso -Y, quella nera verso +Y
#   M7_Scacchiera     scacchiera 40 × 40 con i pezzi di una partita a metà; origine al centro sotto; il bianco verso -Y
#   M7_Dama           damiera 40 × 40 con le pedine; origine al centro sotto
#   M7_CarteTavolo    una mano di scopa: quattro carte in tavola, il mazzo, due mazzetti di prese; origine al centro sotto
#   M7_Giornali       due quotidiani piegati, uno sull'altro; origine al centro sotto
#   M7_Riviste        tre riviste sparse a ventaglio; origine al centro sotto
import math
import bpy, bmesh
from mathutils import Matrix, Vector
import comune as C

NOME = 'M7-sala-comune'

C.colori({
    'm7_legno':     ('#9A5B34', 0.60, 0),
    'm7_bordo':     ('#E9E3D2', 0.50, 0),
    'm7_campo':     ('#4E9A4A', 0.85, 0),
    'm7_porta':     ('#2A2D33', 0.80, 0),
    'm7_pelle':     ('#E8B68E', 0.60, 0),
    'm7_ping':      ('#2C5E8C', 0.50, 0),
    'm7_rete':      ('#3A3F47', 0.80, 0),
    'm7_gomma_r':   ('#D23A2E', 0.70, 0),
    'm7_casa_s':    ('#7A4E30', 0.60, 0),
    'm7_casa_c':    ('#E5CFA0', 0.60, 0),
    'm7_dorso':     ('#B9483B', 0.60, 0),
    'm7_giornale':  ('#ECE8DC', 0.90, 0),
    'm7_righe':     ('#A9A69C', 0.90, 0),
    'm7_foto':      ('#6E8FA8', 0.80, 0),
    'm7_rivista1':  ('#E2574C', 0.60, 0),
    'm7_rivista2':  ('#F2C230', 0.60, 0),
    'm7_rivista3':  ('#4FA3C7', 0.60, 0),
})

SU = 0.0025


def _asta(nome, a, b, r, mat, seg=8):
    a, b = Vector(a), Vector(b)
    d = b - a
    ob = C.cil(nome, r, d.length, tuple((a + b) / 2), mat, seg=seg)
    ob.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    return ob


def _riga(p, nome, x0, y0, x1, y1, z, mat):
    """Riga dipinta su un piano a quota z: una lastrina che sporge 2,5 mm (la base dentro il piano)."""
    p.append(C.box_da(nome, (x0, y0, z - 0.0015), (x1, y1, z + SU), mat, smussa=0, seg=1))


def _anello_piano(nome, cx, cy, r0, r1, z0, z1, mat, n=20):
    """Anello piatto (il cerchio di centrocampo): un tubo corto da z0 a z1."""
    bm = bmesh.new()
    giri = []
    for z in (z0, z1):
        for r in (r0, r1):
            giri.append([bm.verts.new((cx + r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n), z)) for i in range(n)])
    (a0, a1, b0, b1) = giri          # a: sotto, b: sopra; 0 dentro, 1 fuori
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((b0[i], b1[i], b1[j], b0[j]))
        bm.faces.new((a0[j], a1[j], a1[i], a0[i]))
        bm.faces.new((a1[i], a1[j], b1[j], b1[i]))
        bm.faces.new((a0[j], a0[i], b0[i], b0[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


# ---------------------------------------------------------------- calcio balilla
LB, PB = 1.40, 0.76           # mobile
LC, PC = 1.20, 0.70           # campo
ZC = 0.70                     # quota del campo
ZS = 0.80                     # quota delle stecche
HB = 0.92                     # bordo alto


def _omino(p, pref, x, y, mat):
    """Omino della stecca: testa, busto, gambe unite e piede che sfiora il campo (la stecca gli passa nel petto)."""
    p.append(C.box(pref + '_busto', (0.03, 0.022, 0.05), (x, y, ZS - 0.002), mat, smussa=0.006, seg=1))
    p.append(C.box(pref + '_gambe', (0.024, 0.018, 0.07), (x, y, ZS - 0.06), mat, smussa=0, seg=1))
    p.append(C.box(pref + '_piede', (0.03, 0.022, 0.012), (x + 0.004, y, ZC + 0.012), 'm7_porta', smussa=0, seg=1))
    p.append(C.sfera(pref + '_testa', 0.014, (x, y, ZS + 0.036), 'm7_pelle', seg=8))


def _calcio_balilla():
    p = []
    # il mobile: due sponde lunghe, due testate con la porta, il fondo sotto il campo, quattro gambe
    for s in (-1, 1):
        p.append(C.box_da(f'sponda{s}', (-LB / 2, s * PC / 2, 0.52), (LB / 2, s * PB / 2, HB), 'm7_legno', smussa=0.012, seg=2))
        p.append(C.box_da(f'bordo{s}', (-LB / 2 + 0.01, s * PC / 2 - s * 0.004, HB - 0.002), (LB / 2 - 0.01, s * (PB / 2 + 0.004), HB + 0.012), 'm7_bordo', smussa=0.006, seg=1))
    for s in (-1, 1):
        x0, x1 = sorted((s * LC / 2, s * LB / 2))
        # sotto la porta, sopra la porta, ai due lati della porta
        p.append(C.box_da(f'testata_sotto{s}', (x0, -PC / 2, 0.52), (x1, PC / 2, ZC), 'm7_legno', smussa=0.01, seg=2))
        p.append(C.box_da(f'testata_sopra{s}', (x0, -PC / 2, ZC + 0.085), (x1, PC / 2, HB), 'm7_legno', smussa=0.01, seg=2))
        for t in (-1, 1):
            y0, y1 = sorted((t * 0.1, t * PC / 2))
            p.append(C.box_da(f'testata_lato{s}{t}', (x0, y0, ZC), (x1, y1, ZC + 0.085), 'm7_legno', smussa=0.004, seg=1))
        # il fondo scuro della porta (rientrato) e il pallottoliere dei punti sulla testata
        xi = s * (LC / 2 + 0.06)
        p.append(C.box_da(f'porta{s}', (min(xi, s * LC / 2), -0.1, ZC), (max(xi, s * LC / 2), 0.1, ZC + 0.085), 'm7_porta', smussa=0, seg=1))
        xa = s * (LC / 2 + 0.05)
        p.append(_asta(f'filo_punti{s}', (xa, -0.28, HB + 0.03), (xa, 0.28, HB + 0.03), 0.0025, 'ferro_medio', seg=6))
        for t in (-1, 1):
            p.append(C.box(f'piedino_punti{s}{t}', (0.012, 0.012, 0.03), (xa, t * 0.28, HB + 0.015), 'ferro_medio', smussa=0, seg=1))
        for k in range(10):
            yk = (-0.2 + 0.02 * k) if k < 7 else (0.14 + 0.02 * (k - 7))
            p.append(C.box(f'punto{s}{k}', (0.018, 0.014, 0.018), (xa, yk, HB + 0.03), 'plastica_rossa' if s < 0 else 'plastica_blu', smussa=0.004, seg=1))
    p.append(C.box_da('fondo', (-LC / 2, -PC / 2, 0.52), (LC / 2, PC / 2, ZC - 0.015), 'm7_legno', smussa=0, seg=1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.box_da(f'gamba{sx}{sy}', (sx * 0.62 - 0.04, sy * 0.3 - 0.04, 0.03), (sx * 0.62 + 0.04, sy * 0.3 + 0.04, 0.53), 'm7_legno', smussa=0.008, seg=1))
            p.append(C.box_da(f'piede{sx}{sy}', (sx * 0.62 - 0.05, sy * 0.3 - 0.05, 0.0), (sx * 0.62 + 0.05, sy * 0.3 + 0.05, 0.03), 'plastica_nera', smussa=0.008, seg=1))
    # il campo con le righe bianche
    p.append(C.box_da('campo', (-LC / 2, -PC / 2, ZC - 0.015), (LC / 2, PC / 2, ZC), 'm7_campo', smussa=0, seg=1))
    zr = ZC
    _riga(p, 'centro', -0.005, -PC / 2 + 0.02, 0.005, PC / 2 - 0.02, zr, 'plastica_bianca')
    p.append(_anello_piano('cerchio', 0, 0, 0.085, 0.095, zr - 0.0015, zr + SU, 'plastica_bianca'))
    for s in (-1, 1):
        xa, xb = s * (LC / 2 - 0.14), s * (LC / 2 - 0.13)
        _riga(p, f'area{s}', min(xa, xb), -0.2, max(xa, xb), 0.2, zr, 'plastica_bianca')
        for t in (-1, 1):
            _riga(p, f'area_lato{s}{t}', min(s * LC / 2, xa), t * 0.2 - 0.005, max(s * LC / 2, xa), t * 0.2 + 0.005, zr, 'plastica_bianca')
    p.append(C.sfera('pallina', 0.017, (0.06, 0.05, ZC + 0.017), 'plastica_bianca', seg=10))
    # le stecche: x, squadra (-1 rossa, lato -Y; +1 blu, lato +Y), omini
    stecche = [(-0.525, -1, [0.0]), (-0.375, -1, [-0.12, 0.12]), (-0.225, 1, [-0.2, 0.0, 0.2]), (-0.075, -1, [-0.24, -0.12, 0.0, 0.12, 0.24]),
               (0.075, 1, [-0.24, -0.12, 0.0, 0.12, 0.24]), (0.225, -1, [-0.2, 0.0, 0.2]), (0.375, 1, [-0.12, 0.12]), (0.525, 1, [0.0])]
    for k, (x, sq, ys) in enumerate(stecche):
        ym = sq * (PB / 2 + 0.16)       # fine della manopola
        yp = -sq * (PB / 2 + 0.09)      # punta dall'altro lato
        p.append(_asta(f'stecca{k}', (x, yp, ZS), (x, sq * (PB / 2 + 0.03), ZS), 0.008, 'inox', seg=8))
        p.append(_asta(f'manopola{k}', (x, sq * (PB / 2 + 0.03), ZS), (x, ym, ZS), 0.017, 'plastica_nera', seg=10))
        p.append(C.cil(f'tampone{k}', 0.014, 0.012, (x, -sq * (PB / 2 + 0.006), ZS), 'gomma_nera', asse='Y', seg=8))
        mat = 'plastica_rossa' if sq < 0 else 'plastica_blu'
        for j, y in enumerate(ys):
            _omino(p, f'o{k}_{j}', x, y, mat)
    return C.unisci('M7_CalcioBalilla', p)


# ---------------------------------------------------------------- ping pong
LP, PP, HP = 1.83, 0.915, 0.76


def _ping_pong():
    p = []
    p.append(C.box_da('piano', (-LP / 2, -PP / 2, HP - 0.025), (LP / 2, PP / 2, HP), 'm7_ping', smussa=0.004, seg=1))
    b = 0.02
    for s in (-1, 1):
        y0, y1 = sorted((s * (PP / 2 - b), s * (PP / 2 - 0.004)))
        _riga(p, f'bordo_l{s}', -LP / 2 + 0.004, y0, LP / 2 - 0.004, y1, HP, 'plastica_bianca')
    for s in (-1, 1):
        x0, x1 = sorted((s * (LP / 2 - b), s * (LP / 2 - 0.004)))
        _riga(p, f'bordo_c{s}', x0, -PP / 2 + b, x1, PP / 2 - b, HP, 'plastica_bianca')
    _riga(p, 'mezzeria', -LP / 2 + b, -0.0015, -0.012, 0.0015, HP, 'plastica_bianca')
    _riga(p, 'mezzeria2', 0.012, -0.0015, LP / 2 - b, 0.0015, HP, 'plastica_bianca')
    # la fascia scura sotto il bordo, le gambe a cavalletto con le traverse
    for s in (-1, 1):
        p.append(C.box_da(f'fascia_l{s}', (-LP / 2 + 0.03, s * (PP / 2 - 0.03) - 0.012, HP - 0.075), (LP / 2 - 0.03, s * (PP / 2 - 0.03) + 0.012, HP - 0.025), 'm7_rete', smussa=0, seg=1))
    for sx in (-1, 1):
        x = sx * (LP / 2 - 0.22)
        for sy in (-1, 1):
            p.append(C.box_da(f'gamba{sx}{sy}', (x - 0.022, sy * 0.36 - 0.022, 0.03), (x + 0.022, sy * 0.36 + 0.022, HP - 0.025), 'ferro_scuro', smussa=0.004, seg=1))
            p.append(C.cil(f'ruota{sx}{sy}', 0.03, 0.022, (x, sy * 0.36, 0.03), 'gomma_nera', asse='X', seg=10))
        p.append(C.box_da(f'traversa{sx}', (x - 0.015, -0.36, 0.2), (x + 0.015, 0.36, 0.23), 'ferro_scuro', smussa=0.004, seg=1))
    p.append(C.box_da('trave', (-LP / 2 + 0.22, -0.015, 0.2), (LP / 2 - 0.22, 0.015, 0.23), 'ferro_scuro', smussa=0.004, seg=1))
    # la rete: i due paletti con il morsetto, il telo scuro con la fascia bianca in alto
    hr = 0.13
    for s in (-1, 1):
        y = s * (PP / 2 + 0.04)
        p.append(C.cil(f'paletto{s}', 0.009, hr + 0.01, (0, y, HP + (hr + 0.01) / 2), 'ferro_scuro', seg=8))
        p.append(C.box_da(f'morsetto{s}', (-0.025, y - s * 0.06 - 0.01, HP - 0.035), (0.025, y + 0.01, HP + 0.01), 'ferro_scuro', smussa=0.003, seg=1))
    p.append(C.box_da('rete', (-0.002, -PP / 2 - 0.035, HP + 0.004), (0.002, PP / 2 + 0.035, HP + hr - 0.012), 'm7_rete', smussa=0, seg=1))
    p.append(C.box_da('fascia_rete', (-0.0045, -PP / 2 - 0.035, HP + hr - 0.014), (0.0045, PP / 2 + 0.035, HP + hr), 'plastica_bianca', smussa=0.002, seg=1))
    p.append(C.sfera('pallina', 0.02, (0.45, 0.2, HP + 0.02), 'plastica_arancio', seg=10))
    return C.unisci('M7_PingPong', p)


def _racchetta():
    p = []
    # manico di legno lungo Z (origine al centro), poi la pala con le due gomme
    p.append(C.box('manico', (0.028, 0.024, 0.1), (0, 0, 0), 'legno_chiaro', smussa=0.008, seg=2))
    zc = 0.05 + 0.075
    pala = lambda nome, y0, y1, mat, r: C._oggetto(nome, C._cil(r, y1 - y0, 20), mat, (0, (y0 + y1) / 2, zc), (math.pi / 2, 0, 0), 0, 1)
    legno = pala('pala', -0.003, 0.003, 'legno_chiaro', 0.078)
    legno.scale = (1, 1.07, 1)
    # le gomme incollate sul legno (la faccia di dentro sulla sua, non dentro: z-fighting), spesse 2,5 mm
    rossa = pala('gomma_rossa', -0.0055, -0.003, 'm7_gomma_r', 0.075)
    rossa.scale = (1, 1.07, 1)
    nera = pala('gomma_nera', 0.003, 0.0055, 'plastica_nera', 0.075)
    nera.scale = (1, 1.07, 1)
    p += [legno, rossa, nera]
    # il collo fra manico e pala, spesso 16 mm: le sue facce restano 2,5 mm fuori da quelle delle gomme (±5,5 mm)
    p.append(C.box('collo', (0.034, 0.016, 0.03), (0, 0, 0.05), 'legno_chiaro', smussa=0.004, seg=1))
    return C.unisci('M7_Racchetta', p)


# ---------------------------------------------------------------- sui tavoli
def _damiera(p, L, scure, chiare, zc):
    """Tavoliere L × L con il bordo: le case chiare sono una lastra 2 mm sopra il legno (e 2 mm più larga delle case per
    lato), quelle scure sporgono di SU dalla lastra: niente facce a meno di 2 mm l'una dall'altra (z-fighting)."""
    p.append(C.box_da('tavoliere', (-L / 2, -L / 2, 0), (L / 2, L / 2, zc), 'm7_legno', smussa=0.004, seg=1))
    m = L * 0.45
    z = zc + 0.002
    p.append(C.box_da('case_chiare', (-m - 0.002, -m - 0.002, zc - 0.002), (m + 0.002, m + 0.002, z), chiare, smussa=0, seg=1))
    c = 2 * m / 8
    for i in range(8):
        for j in range(8):
            if (i + j) % 2 == 0:
                x, y = -m + c * (i + 0.5), -m + c * (j + 0.5)
                p.append(C.box_da(f'casa{i}{j}', (x - c / 2, y - c / 2, z - 0.002), (x + c / 2, y + c / 2, z + SU), scure, smussa=0, seg=1))
    return -m, c, z


def _scacchiera():
    p = []
    x0, c, z = _damiera(p, 0.40, 'm7_casa_s', 'm7_casa_c', 0.018)
    prof = {
        'p': [(0.0, 0), (0.011, 0), (0.011, 0.005), (0.006, 0.012), (0.0045, 0.024), (0.0075, 0.03), (0.0, 0.04)],
        't': [(0.0, 0), (0.013, 0), (0.013, 0.006), (0.008, 0.014), (0.008, 0.038), (0.011, 0.042), (0.011, 0.05), (0.0, 0.05)],
        'a': [(0.0, 0), (0.013, 0), (0.013, 0.006), (0.006, 0.016), (0.005, 0.04), (0.008, 0.05), (0.002, 0.062), (0.0, 0.064)],
        'r': [(0.0, 0), (0.014, 0), (0.014, 0.007), (0.007, 0.02), (0.006, 0.058), (0.011, 0.064), (0.004, 0.074), (0.0, 0.082)],
        'd': [(0.0, 0), (0.014, 0), (0.014, 0.007), (0.007, 0.02), (0.006, 0.052), (0.011, 0.06), (0.006, 0.066), (0.0, 0.074)],
    }
    bianchi = [(0, 0, 't'), (4, 0, 'r'), (5, 0, 't'), (2, 1, 'a'), (0, 1, 'p'), (1, 1, 'p'), (5, 1, 'p'), (6, 1, 'p'), (7, 2, 'p'),
               (3, 3, 'p'), (4, 3, 'p'), (2, 2, 'd')]
    neri = [(0, 7, 't'), (6, 7, 'r'), (5, 7, 't'), (2, 6, 'a'), (0, 6, 'p'), (1, 5, 'p'), (5, 6, 'p'), (6, 6, 'p'), (7, 6, 'p'),
            (3, 4, 'p'), (4, 5, 'a'), (3, 7, 'd')]
    for colore, pezzi in (('plastica_bianca', bianchi), ('plastica_nera', neri)):
        for k, (i, j, t) in enumerate(pezzi):
            x, y = x0 + c * (i + 0.5), x0 + c * (j + 0.5)
            p.append(C.tornio(f'{colore}{k}', [(r, z + h) for r, h in prof[t]], (x, y, 0), colore, seg=8))
    return C.unisci('M7_Scacchiera', p)


def _dama():
    p = []
    x0, c, z = _damiera(p, 0.40, 'm7_casa_s', 'm7_casa_c', 0.018)
    # pedine sulle case scure ((i + j) pari): bianche nelle prime tre file, nere nelle ultime tre, qualcuna già mangiata
    via = {(2, 2), (5, 5), (7, 7), (0, 0), (4, 6)}
    for j in list(range(3)) + list(range(5, 8)):
        for i in range(8):
            if (i + j) % 2 or (i, j) in via:
                continue
            x, y = x0 + c * (i + 0.5), x0 + c * (j + 0.5)
            mat = 'plastica_bianca' if j < 3 else 'm7_dorso'
            p.append(C.cil(f'pedina{i}{j}', 0.017, 0.008, (x, y, z + SU + 0.004), mat, seg=12))
    # due pedine avanzate in mezzo
    for k, (i, j, mat) in enumerate(((3, 3, 'plastica_bianca'), (4, 4, 'm7_dorso'))):
        x, y = x0 + c * (i + 0.5), x0 + c * (j + 0.5)
        p.append(C.cil(f'avanzata{k}', 0.017, 0.008, (x, y, z + SU + 0.004), mat, seg=12))
    return C.unisci('M7_Dama', p)


def _carta(p, pref, x, y, z, gradi, su, seme):
    """Carta napoletana (5,6 × 9,4 cm) spessa 3 mm: coperta (dorso rosso) o scoperta con il seme in rilievo."""
    W, L, S = 0.056, 0.094, 0.003
    r = math.radians(gradi)
    p.append(C.box(pref, (W, L, S), (x, y, z + S / 2), 'carta' if su else 'm7_dorso', smussa=0.0012, seg=1, rot=(0, 0, r)))
    if su:
        colori = {'coppe': 'plastica_rossa', 'denari': 'plastica_gialla', 'spade': 'm7_ping', 'bastoni': 'plastica_verde'}
        m = colori[seme]
        if seme == 'denari':
            p.append(C.cil(pref + '_seme', 0.013, 0.004, (x, y, z + S + SU - 0.002), m, seg=10))
        elif seme == 'coppe':
            p.append(C.tornio(pref + '_seme', [(0.0, z + S - 0.0015), (0.008, z + S - 0.0015), (0.013, z + S + SU)], (x, y, 0), m, seg=10))
        else:
            p.append(C.box(pref + '_seme', (0.007, 0.05, 0.004), (x, y, z + S + SU - 0.002), m, smussa=0, seg=1, rot=(0, 0, r + math.radians(30 if seme == 'spade' else -30))))
    return z + S


def _carte_tavolo():
    p = []
    # le quattro carte in tavola
    for k, (x, g, seme) in enumerate(((-0.1, -4, 'coppe'), (-0.035, 3, 'denari'), (0.03, -2, 'bastoni'), (0.095, 5, 'spade'))):
        _carta(p, f'tavola{k}', x, 0.0, 0.0, g, True, seme)
    # il mazzo coperto e due mazzetti di prese, uno per lato
    p.append(C.box_da('mazzo', (-0.2, -0.05, 0), (-0.144, 0.044, 0.012), 'carta', smussa=0.0015, seg=1))
    p.append(C.box_da('mazzo_dorso', (-0.2, -0.05, 0.012), (-0.144, 0.044, 0.015), 'm7_dorso', smussa=0.0012, seg=1))
    for s in (-1, 1):
        z = 0.0
        for k in range(3):
            z = _carta(p, f'presa{s}{k}', 0.175 + 0.004 * k, s * 0.075, z, s * 70 + 6 * k, False, '')
    return C.unisci('M7_CarteTavolo', p)


def _giornale(p, pref, x, y, z, gradi, L=0.30, W=0.42, sp=0.006):
    """Quotidiano piegato in due (30 × 42): la testata, il titolo, la foto e le colonne in rilievo."""
    parti = [C.box_da(pref, (-L / 2, -W / 2, 0), (L / 2, W / 2, sp), 'm7_giornale', smussa=0.002, seg=1)]
    def segno(nome, x0, y0, x1, y1, mat):
        parti.append(C.box_da(pref + nome, (x0, y0, sp - 0.0015), (x1, y1, sp + SU), mat, smussa=0, seg=1))
    segno('_testata', -L / 2 + 0.02, W / 2 - 0.055, L / 2 - 0.02, W / 2 - 0.02, 'inchiostro')
    segno('_titolo', -L / 2 + 0.02, W / 2 - 0.09, L / 2 - 0.05, W / 2 - 0.07, 'm7_righe')
    segno('_foto', -L / 2 + 0.02, W / 2 - 0.22, 0.02, W / 2 - 0.105, 'm7_foto')
    for k in range(9):
        yk = W / 2 - 0.11 - 0.012 * k
        segno(f'_riga_a{k}', 0.035, yk - 0.004, L / 2 - 0.02, yk, 'm7_righe')
    for c in range(3):
        xc = -L / 2 + 0.02 + 0.09 * c
        for k in range(10):
            yk = W / 2 - 0.235 - 0.016 * k
            segno(f'_riga{c}_{k}', xc, yk - 0.005, xc + 0.075, yk, 'm7_righe')
    bpy.context.view_layer.update()
    m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(gradi), 4, 'Z')
    for o in parti:
        o.matrix_world = m @ o.matrix_world
    p += parti
    return z + sp


def _giornali():
    p = []
    z = _giornale(p, 'g1', 0.0, 0.0, 0.0, 90)
    _giornale(p, 'g2', 0.03, 0.02, z, 82)
    return C.unisci('M7_Giornali', p)


def _riviste():
    p = []
    z = 0.0
    for k, (x, y, g, mat) in enumerate(((-0.06, 0.0, 12, 'm7_rivista3'), (0.0, -0.01, -4, 'm7_rivista2'), (0.07, 0.01, -18, 'm7_rivista1'))):
        L, W, sp = 0.21, 0.28, 0.004
        parti = [C.box_da(f'r{k}', (-L / 2, -W / 2, 0), (L / 2, W / 2, sp), mat, smussa=0.002, seg=1)]
        def segno(nome, x0, y0, x1, y1, m):
            parti.append(C.box_da(f'r{k}{nome}', (x0, y0, sp - 0.0015), (x1, y1, sp + SU), m, smussa=0, seg=1))
        segno('_testata', -L / 2 + 0.015, W / 2 - 0.05, L / 2 - 0.015, W / 2 - 0.015, 'plastica_bianca')
        segno('_foto', -L / 2 + 0.03, -W / 2 + 0.05, L / 2 - 0.03, W / 2 - 0.07, ('m7_foto', 'm7_campo', 'm7_casa_c')[k])
        segno('_strillo', -L / 2 + 0.015, -W / 2 + 0.015, 0.03, -W / 2 + 0.035, 'inchiostro')
        bpy.context.view_layer.update()
        m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(g), 4, 'Z')
        for o in parti:
            o.matrix_world = m @ o.matrix_world
        p += parti
        z += sp
    return C.unisci('M7_Riviste', p)


# ---------------------------------------------------------------- costruzione
def costruisci(contorno=True):
    C.collezione('M7 Sala comune')
    calcio = _calcio_balilla()
    ping = _ping_pong()
    racc = _racchetta()
    sopra = [_scacchiera(), _dama(), _carte_tavolo(), _giornali(), _riviste()]
    radici = [calcio, ping, racc] + sopra

    cont = []
    if contorno:
        cont += C.plastico(-2.0, -1.4, 3.0, 1.4, muri=('N',), alto=1.2)
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.manichino((2.9, 0.35, 0), alto=1.75))

    def posa():
        calcio.location = (-1.0, 0.0, 0)
        ping.location = (1.6, 0.0, 0)
        racc.location = (2.75, -0.8, 0.05)
        racc.rotation_euler = (math.radians(-90), 0, math.radians(20))
        for k, o in enumerate(sopra):
            o.location = (-1.6 + 0.55 * k, -1.05, 0)

    def posa_tavolo():
        posa()

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=25, quota=26, lente=50, posa=posa, inquadra=radici, margine=0.95, lato=(1600, 1100)),
                  dict(nome='tavolo', azimut=15, quota=40, lente=50, posa=posa_tavolo, inquadra=sopra, margine=0.94, lato=(1600, 800)),
                  dict(nome='calcio', azimut=30, quota=35, lente=50, posa=posa_tavolo, inquadra=[calcio], margine=0.92, lato=(1400, 1000))],
    }
