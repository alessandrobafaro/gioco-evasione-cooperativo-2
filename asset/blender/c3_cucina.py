# C3 · Cucina: isola di cottura con la cappa grande, forno, lavello industriale, tavolo inox, frigo.
# Misure dalla pianta (Cucina e dispensa, h 3,20 m): isola 4,20 × 1,20 m con quattro fuochi, piastra e marmitta;
# cappa 4,60 × 1,60 m sopra l'isola, col condotto 0,80 × 0,60 m che sale dritto fino al soffitto (e oltre, al camino
# sul tetto basso: è una via di fuga); lavello 3,00 × 0,70 m con due vasche e lo sgocciolatoio; forno combinato
# 0,90 × 0,80 m (in pianta ce ne stanno due affiancati); tavolo di preparazione 2,30 × 0,70 m (due in fila fanno i
# 4,60 m della pianta); frigo armadio 0,70 × 0,80 m. Il davanti di tutti guarda -Y.
#
# Oggetti per il gioco (radici separate, tutte esportate nell'origine, a terra al centro dell'ingombro):
#   C3_IsolaCottura   fisso. Sotto il piano, sui due lati lunghi, quattro vani (due per lato, ognuno con un ripiano)
#                     chiusi da otto ante; un divisorio a metà profondità separa il lato -Y dal lato +Y.
#     C3_AntaIsola_1…4  ante del lato -Y (quello dei comandi), da sinistra (-X) a destra; C3_AntaIsola_5…8 quelle del
#                     lato +Y, sempre da -X a +X. Perno sull'asse delle cerniere, sullo spigolo di fuori dell'anta:
#                     le ante 1, 3, 5, 7 hanno la cerniera verso -X, le 2, 4, 6, 8 verso +X (si aprono a coppie).
#                     Lato -Y: 1 e 3 ruotano su Z da 0 a -110°, 2 e 4 da 0 a +110°.
#                     Lato +Y: 5 e 7 ruotano su Z da 0 a +110°, 6 e 8 da 0 a -110°.
#     C3_CoperchioMarmitta  coperchio a cupola della marmitta (ora cava, con il sugo dentro), perno sull'asse della
#                     cerniera dietro (x = +1,30, y = +0,345, z = +1,02): si apre ruotando su X da 0 a -100°.
#   C3_Cappa          origine a terra sotto il centro della cappa (si mette nello stesso punto dell'isola);
#                     cappa da 2,00 a 2,50 m, condotto fino a 3,20 m, aperto sotto: ci si arrampica dentro
#     C3_Sportello    sportello d'ispezione sul condotto (lato -Y), perno sulla cerniera a sinistra:
#                     si apre ruotando su Z da 0 a -110°
#   C3_Forno
#     C3_PortaForno   perno sulla cerniera a sinistra: si apre ruotando su Z da 0 a -110°
#   C3_Lavello        fisso
#   C3_Tavolo
#     C3_Cassetto     perno al centro del frontale: scorre lungo -Y da 0 a 0,40 m. Cassa aperta in alto, con
#                     il mestolo, la frusta e il rotolo della pellicola.
#   C3_Frigo
#     C3_PortaFrigo   perno sulla cerniera a sinistra: si apre ruotando su Z da 0 a -105°
import math
import bmesh
import comune as C

NOME = 'C3-cucina'
HP = 0.90                      # quota dei piani di lavoro
SOFFITTO = 3.20

C.colori({
    'c3_ghisa':    ('#2B2E33', 0.70, 0),
    'c3_piastra':  ('#4A4F57', 0.35, 0),
    'c3_fiamma':   ('#4C8FE0', 0.30, 2),
    'c3_tagliere': ('#F4F4EE', 0.60, 0),
    'c3_vetro_forno': ('#2D3B47', 0.10, 0),
    'c3_pomodoro': ('#D9442F', 0.45, 0),
})


def _piedini(p, xs, ys, z_ripiano=None, lato=0.04):
    """Gambe in tubo quadro con il piedino regolabile."""
    for x in xs:
        for y in ys:
            p.append(C.box_da(f'gamba{x:.2f}{y:.2f}', (x - lato / 2, y - lato / 2, 0.05), (x + lato / 2, y + lato / 2, HP - 0.04), 'inox', smussa=0.008, seg=1))
            p.append(C.cil(f'piedino{x:.2f}{y:.2f}', 0.022, 0.05, (x, y, 0.025), 'ferro_scuro', seg=8))


def _scava(ob, nome, dim, loc):
    """Vano cieco scavato in ob DOPO lo smusso: gli spigoli di fuori restano tondi, l'orlo del vano è vivo."""
    C.buca(ob, nome, dim, loc)
    ob.modifiers.move(0, len(ob.modifiers) - 1)
    return ob


def _manopola(nome, x, y, z, p, verso=-1):
    p.append(C.cil(nome, 0.028, 0.035, (x, y + verso * 0.017, z), 'plastica_nera', asse='Y', seg=10))
    p.append(C.box_da(nome + '_indice', (x - 0.005, y + verso * 0.036, z), (x + 0.005, y + verso * 0.03, z + 0.026), 'rosso_sicurezza', smussa=0))


# ---------------------------------------------------------------- isola di cottura
XM = 1.3                       # asse della marmitta
VANI_ISOLA = ((-2.01, -0.03), (0.03, 2.01))   # vani sotto il piano, per lato: x0, x1 (dietro una coppia di ante)


def _isola():
    p = []
    a, b = 2.1, 0.6
    p.append(C.box_da('zoccolo', (-a + 0.05, -b + 0.06, 0), (a - 0.05, b - 0.06, 0.1), 'ferro_scuro', smussa=0.01, seg=1))
    mobile = C.box_da('mobile', (-a, -b, 0.1), (a, b, HP - 0.04), 'inox', smussa=0.012)
    # quattro vani dietro le ante (le ante sono a parte), con un ripiano ciascuno
    for s in (-1, 1):
        for xa, xb in VANI_ISOLA:
            _scava(mobile, f'vano{s}{xa:.2f}', (xb - xa, 0.65, 0.49), ((xa + xb) / 2, s * (0.05 + 0.325), 0.425))
            p.append(C.box_da(f'ripiano{s}{xa:.2f}', (xa, s * 0.05, 0.415), (xb, s * (b - 0.03), 0.43), 'acciaio_zincato', smussa=0.003, seg=1))
    p.append(mobile)
    p.append(C.box_da('piano', (-a - 0.02, -b - 0.02, HP - 0.04), (a + 0.02, b + 0.02, HP), 'inox', smussa=0.01))
    # nei vani: pentole e teglie davanti, casse e taniche dietro
    zv, zr = 0.18, 0.43
    for k, (x, y, r, h) in enumerate(((-1.6, -0.3, 0.17, 0.2), (-1.6, -0.3, 0.14, 0.14), (-0.75, -0.3, 0.15, 0.18))):
        z = zv + (0.2 if k == 1 else 0)
        p.append(C.cil(f'pentola{k}', r, h, (x, y, z + h / 2), 'inox', seg=16))
    for k in range(3):
        p.append(C.box_da(f'teglia{k}', (0.25, -0.5, zr + k * 0.03), (0.9, -0.12, zr + 0.025 + k * 0.03), 'acciaio_zincato', smussa=0.004, seg=1))
    p.append(C.box_da('colapasta', (1.25, -0.48, zv), (1.75, -0.12, zv + 0.16), 'alluminio', smussa=0.03, seg=2))
    p.append(C.box_da('cassa_dietro', (-1.8, 0.12, zv), (-1.2, 0.5, zv + 0.22), 'plastica_blu', smussa=0.012, seg=1))
    p.append(C.box_da('tanica', (0.4, 0.15, zr), (0.65, 0.45, zr + 0.24), 'plastica_bianca', smussa=0.02, seg=1))
    p.append(C.box_da('fascia_comandi', (-a, -b - 0.012, HP - 0.17), (a, -b + 0.01, HP - 0.06), 'acciaio_zincato', smussa=0.006, seg=1))
    # quattro fuochi: griglia di ghisa, bruciatore e fiamma blu accesa su uno
    for i, (x, y) in enumerate([(-1.6, -0.25), (-0.85, -0.25), (-1.6, 0.25), (-0.85, 0.25)]):
        z = HP + 0.005
        p.append(C.cil(f'bruciatore{i}', 0.09, 0.03, (x, y, z + 0.01), 'c3_ghisa', seg=12))
        p.append(C.cil(f'spartifiamma{i}', 0.06, 0.02, (x, y, z + 0.035), 'ferro_medio', seg=12))
        if i == 1:
            p.append(C.cil(f'fiamma{i}', 0.068, 0.02, (x, y, z + 0.05), 'c3_fiamma', r2=0.05, seg=12))
        for k in range(4):
            ang = math.radians(45 + 90 * k)
            p.append(C.box(f'razza{i}{k}', (0.2, 0.03, 0.03), (x + 0.12 * math.cos(ang), y + 0.12 * math.sin(ang), z + 0.06), 'c3_ghisa', smussa=0.006, seg=1, rot=(0, 0, ang)))
        for s in (-1, 1):
            p.append(C.box_da(f'griglia_x{i}{s}', (x - 0.33, y + s * 0.21 - 0.015, z), (x + 0.33, y + s * 0.21 + 0.015, z + 0.075), 'c3_ghisa', smussa=0.006, seg=1))
            p.append(C.box_da(f'griglia_y{i}{s}', (x + s * 0.3 - 0.015, y - 0.21, z), (x + s * 0.3 + 0.015, y + 0.21, z + 0.075), 'c3_ghisa', smussa=0.006, seg=1))
    # piastra (fry-top) con le sponde e il cassetto dei grassi
    p.append(C.box_da('piastra', (-0.2, -0.5, HP), (0.7, 0.5, HP + 0.03), 'c3_piastra', smussa=0.008))
    for s in (-1, 1):
        p.append(C.box_da(f'sponda{s}', (0.25 + s * 0.45 - 0.015, -0.5, HP), (0.25 + s * 0.45 + 0.015, 0.5, HP + 0.1), 'inox', smussa=0.006, seg=1))
    p.append(C.box_da('sponda_dietro', (-0.2, 0.47, HP), (0.7, 0.5, HP + 0.1), 'inox', smussa=0.006, seg=1))
    p.append(C.box_da('canalina', (-0.15, -0.5, HP + 0.03), (0.65, -0.44, HP + 0.04), 'ferro_scuro', smussa=0.004, seg=1))
    # marmitta: vasca tonda e cava col sugo dentro (il coperchio a cupola è a parte), il rubinetto di scarico e il volantino
    xm = XM
    p.append(C.tornio('marmitta', [(0, HP), (0.33, HP), (0.33, HP + 0.12), (0.305, HP + 0.12), (0.305, HP + 0.03), (0, HP + 0.03)],
                      (xm, 0, 0), 'inox', seg=24, smussa=0.006))
    p.append(C.cil('marmitta_sugo', 0.304, 0.02, (xm, 0, HP + 0.08), 'sugo', seg=24))
    p.append(C.box_da('marmitta_cerniera', (xm - 0.06, 0.32, HP + 0.09), (xm + 0.06, 0.36, HP + 0.125), 'inox', smussa=0.006, seg=1))
    p.append(C.cil('rubinetto', 0.025, 0.12, (xm, -b - 0.06, HP - 0.12), 'ottone', asse='Y', seg=10))
    p.append(C.cil('rubinetto_bocca', 0.022, 0.08, (xm, -b - 0.11, HP - 0.15), 'ottone', seg=10))
    p.append(C.toro('volantino', 0.07, 0.011, (xm + 0.32, -b - 0.04, HP - 0.11), 'plastica_nera', rot=(math.pi / 2, 0, 0), seg=14))
    p.append(C.cil('volantino_asse', 0.012, 0.05, (xm + 0.32, -b - 0.02, HP - 0.11), 'ferro_medio', asse='Y', seg=8))
    # manopole
    for i, x in enumerate((-1.75, -1.45, -1.0, -0.7, 0.1, 0.4, 0.95)):
        _manopola(f'manopola{i}', x, -b - 0.012, HP - 0.115, p)
    isola = C.unisci('C3_IsolaCottura', p, (0, 0, 0))

    # otto ante: quattro davanti (-Y) e quattro dietro (+Y), da -X a +X
    ante = []
    n = 0
    for s in (-1, 1):
        for k in range(4):
            xa = -a + 0.06 + k * (2 * a - 0.12) / 4
            xb = xa + (2 * a - 0.12) / 4 - 0.03
            q = [C.box_da('anta', (xa, s * b - 0.01, 0.15), (xb, s * b + 0.01, HP - 0.2), 'acciaio_zincato', smussa=0.008, seg=1)]
            xm_ = xb - 0.07 if k % 2 == 0 else xa + 0.07
            q.append(C.box_da('maniglia', (xm_ - 0.012, s * (b + 0.01), 0.4), (xm_ + 0.012, s * (b + 0.035), 0.56), 'ferro_scuro', smussa=0.006, seg=1))
            n += 1
            xc = xa if k % 2 == 0 else xb
            an = C.unisci(f'C3_AntaIsola_{n}', q, (xc, s * (b + 0.01), 0))
            C.figlio(an, isola)
            ante.append(an)

    # coperchio a cupola della marmitta, con la maniglia davanti
    r = []
    r.append(C.tornio('marmitta_coperchio', [(0.34, HP + 0.12), (0.34, HP + 0.14), (0.25, HP + 0.2), (0.0, HP + 0.22)], (xm, 0, 0), 'inox', seg=24))
    r.append(C.tubo('marmitta_maniglia', [(xm - 0.1, -0.22, HP + 0.17), (xm, -0.3, HP + 0.21), (xm + 0.1, -0.22, HP + 0.17)], 0.014, 'plastica_nera', seg=6))
    r.append(C.cil('cerniera_coperchio', 0.014, 0.1, (xm, 0.345, HP + 0.12), 'inox', asse='X', seg=8))
    coperchio = C.unisci('C3_CoperchioMarmitta', r, (xm, 0.345, HP + 0.12))
    C.figlio(coperchio, isola)
    return isola, ante, coperchio


# ---------------------------------------------------------------- cappa
DX, DA, DB = 1.3, 0.40, 0.30   # condotto: centro in x, mezzi lati esterni


def _guscio(nome, a0, b0, a1, b1, z0, zm, z1, t, foro, mat):
    """Cappa a tramoggia, cava e aperta sotto, col foro del condotto in cima.
    (a0, b0) mezzi lati in basso fino a zm, (a1, b1) mezzi lati in cima a z1; t spessore; foro = (cx, cy, mezza_a, mezza_b)."""
    bm = bmesh.new()

    def anello(a, b, z, cx=0.0, cy=0.0):
        return [bm.verts.new((cx + x, cy + y, z)) for x, y in ((-a, -b), (a, -b), (a, b), (-a, b))]

    R0, R1, R2 = anello(a0, b0, z0), anello(a0, b0, zm), anello(a1, b1, z1)
    I0, I1, I2 = anello(a0 - t, b0 - t, z0), anello(a0 - t, b0 - t, zm), anello(a1 - t, b1 - t, z1 - t)
    cx, cy, fa, fb = foro
    F0, F1 = anello(fa, fb, z1, cx, cy), anello(fa, fb, z1 - t, cx, cy)
    for A, B in ((R0, R1), (R1, R2), (R2, F0), (F0, F1), (F1, I2), (I2, I1), (I1, I0), (I0, R0)):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0.012, 2)


def _cappa():
    p = []
    z0, zm, z1 = 2.0, 2.18, 2.5
    t = 0.03
    p.append(_guscio('cappa', 2.3, 0.8, 2.05, 0.5, z0, zm, z1, t, (DX, 0, DA - 0.03, DB - 0.03), 'inox'))
    # orlo arrotolato in basso e canalina raccogli-grassi dentro
    for s in (-1, 1):
        p.append(C.box_da(f'orlo_x{s}', (-2.32, s * 0.8 - 0.022, z0 - 0.02), (2.32, s * 0.8 + 0.022, z0 + 0.03), 'inox', smussa=0.012, seg=2))
        p.append(C.box_da(f'orlo_y{s}', (s * 2.3 - 0.022, -0.8, z0 - 0.02), (s * 2.3 + 0.022, 0.8, z0 + 0.03), 'inox', smussa=0.012, seg=2))
        # filtri a labirinto sulle pareti lunghe interne
        for k in range(6):
            x = -1.9 + k * 0.76
            p.append(C.box_da(f'filtro{s}{k}', (x - 0.34, s * (0.8 - t) - s * 0.03, zm - 0.12), (x + 0.34, s * (0.8 - t), zm + 0.02), 'alluminio', smussa=0.006, seg=1))
        # plafoniere
        p.append(C.box_da(f'lampada{s}', (-1.2, s * 0.45 - 0.07, z1 - 0.07), (0.6, s * 0.45 + 0.07, z1 - t), 'luce_neon', smussa=0.01, seg=1))
    # tiranti al soffitto
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'tirante{sx}{sy}', 0.012, SOFFITTO - z1 + 0.02, (sx * 1.85, sy * 0.38, (z1 + SOFFITTO) / 2), 'ferro_medio', seg=8))
            p.append(C.cil(f'rosone{sx}{sy}', 0.05, 0.02, (sx * 1.85, sy * 0.38, SOFFITTO - 0.01), 'ferro_medio', seg=10))
    # condotto: tubo rettangolare cavo dalla cappa al soffitto, con il collare e la botola d'ispezione davanti
    zs = 2.86                    # centro dello sportello
    cond = C.box_da('condotto', (DX - DA, -DB, z1 - 0.01), (DX + DA, DB, SOFFITTO), 'acciaio_zincato', smussa=0.01, seg=1)
    C.buca(cond, 'condotto_vuoto', (2 * DA - 0.06, 2 * DB - 0.06, 2.0), (DX, 0, SOFFITTO))
    C.buca(cond, 'condotto_botola', (0.4, 0.2, 0.34), (DX, -DB, zs))
    p.append(cond)
    for z in (z1 + 0.03, SOFFITTO - 0.05):
        p.append(C.box_da(f'collare{z}', (DX - DA - 0.025, -DB - 0.025, z - 0.03), (DX + DA + 0.025, DB + 0.025, z + 0.03), 'acciaio_zincato', smussa=0.008, seg=1))
    for s in (-1, 1):
        p.append(C.box_da(f'cornice_botola{s}', (DX + s * 0.22 - 0.02, -DB - 0.012, zs - 0.21), (DX + s * 0.22 + 0.02, -DB, zs + 0.21), 'ferro_medio', smussa=0.005, seg=1))
    cappa = C.unisci('C3_Cappa', p, (0, 0, 0))

    q = []
    y = -DB - 0.012
    q.append(C.box_da('sportello', (DX - 0.205, y - 0.022, zs - 0.19), (DX + 0.205, y, zs + 0.19), 'acciaio_zincato', smussa=0.008, seg=2))
    for z in (zs - 0.12, zs + 0.12):
        q.append(C.box_da(f'cerniera_sp{z}', (DX - 0.225, y - 0.03, z - 0.03), (DX - 0.18, y, z + 0.03), 'ferro_scuro', smussa=0.005, seg=1))
        q.append(C.box_da(f'galletto{z}', (DX + 0.12, y - 0.045, z - 0.012), (DX + 0.19, y - 0.022, z + 0.012), 'ferro_scuro', smussa=0.006, seg=1))
    q.append(C.box_da('presa', (DX + 0.05, y - 0.06, zs - 0.06), (DX + 0.08, y - 0.022, zs + 0.06), 'ferro_scuro', smussa=0.008, seg=1))
    q.append(C.box_da('cartellino', (DX - 0.12, y - 0.026, zs + 0.02), (DX + 0.02, y - 0.022, zs + 0.1), 'giallo_sicurezza', smussa=0.003, seg=1))
    sportello = C.unisci('C3_Sportello', q, (DX - 0.205, y - 0.011, 0))
    C.figlio(sportello, cappa)
    return cappa, sportello


# ---------------------------------------------------------------- forno combinato su supporto
def _forno():
    p = []
    a, b = 0.45, 0.4
    zb, zt = 0.72, 1.74          # corpo del forno
    # supporto con le guide per le teglie
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.box_da(f'zampa{sx}{sy}', (sx * (a - 0.03) - 0.02, sy * (b - 0.05) - 0.02, 0.04), (sx * (a - 0.03) + 0.02, sy * (b - 0.05) + 0.02, zb), 'inox', smussa=0.006, seg=1))
            p.append(C.cil(f'piede{sx}{sy}', 0.022, 0.04, (sx * (a - 0.03), sy * (b - 0.05), 0.02), 'ferro_scuro', seg=8))
        for k in range(5):
            z = 0.2 + k * 0.1
            p.append(C.box_da(f'guida{sx}{k}', (sx * (a - 0.03) - 0.018, -b + 0.05, z), (sx * (a - 0.03) + 0.018 - sx * 0.02, b - 0.05, z + 0.012), 'inox', smussa=0.003, seg=1))
    p.append(C.box_da('ripiano_basso', (-a + 0.01, -b + 0.03, 0.12), (a - 0.01, b - 0.03, 0.14), 'inox', smussa=0.005, seg=1))
    for k, z in enumerate((0.312, 0.512)):
        p.append(C.box_da(f'teglia{k}', (-a + 0.06, -b + 0.08, z), (a - 0.06, b - 0.1, z + 0.04), 'inox', smussa=0.006, seg=1))
    p.append(C.box_da('pane_teglia', (-a + 0.1, -b + 0.12, 0.352), (a - 0.1, b - 0.14, 0.38), 'pane', smussa=0.012, seg=2))
    # corpo cavo con la camera di cottura e le griglie
    corpo = C.box_da('corpo', (-a, -b, zb), (a, b, zt), 'inox', smussa=0.015)
    C.buca(corpo, 'camera', (0.56, 0.7, 0.72), (-0.08, -b, (zb + zt) / 2 - 0.02))
    p.append(corpo)
    for k in range(4):
        p.append(C.box_da(f'griglia{k}', (-0.35, -b + 0.06, zb + 0.22 + k * 0.15), (0.19, b - 0.1, zb + 0.23 + k * 0.15), 'ferro_medio', smussa=0.002, seg=1))
    # quadro comandi a destra: display, manopole, spia
    xc = a - 0.1
    p.append(C.box_da('quadro', (xc - 0.085, -b - 0.012, zb + 0.08), (xc + 0.085, -b + 0.005, zt - 0.06), 'plastica_nera', smussa=0.008, seg=1))
    p.append(C.box_da('display', (xc - 0.06, -b - 0.016, zt - 0.24), (xc + 0.06, -b - 0.01, zt - 0.14), 'schermo_acceso', smussa=0.003, seg=1))
    for k, z in enumerate((zt - 0.38, zt - 0.56)):
        p.append(C.cil(f'manopola{k}', 0.04, 0.04, (xc, -b - 0.03, z), 'acciaio_anello', asse='Y', seg=14))
        p.append(C.box_da(f'manopola_segno{k}', (xc - 0.006, -b - 0.052, z), (xc + 0.006, -b - 0.046, z + 0.035), 'inchiostro', smussa=0))
    p.append(C.sfera('spia', 0.014, (xc, -b - 0.012, zb + 0.2), 'led_verde', seg=8))
    # camino di sfiato sul tetto
    p.append(C.cil('sfiato', 0.04, 0.1, (0.25, 0.25, zt + 0.05), 'inox', seg=10))
    forno = C.unisci('C3_Forno', p, (0, 0, 0))

    q = []
    x0, x1, y = -a + 0.005, a - 0.2, -b - 0.004
    porta = C.box_da('porta', (x0, y - 0.05, zb + 0.03), (x1, y, zt - 0.03), 'inox', smussa=0.015, seg=2)
    q.append(porta)
    q.append(C.box_da('oblo', (x0 + 0.07, y - 0.056, zb + 0.12), (x1 - 0.07, y - 0.044, zt - 0.12), 'c3_vetro_forno', smussa=0.02, seg=2))
    q.append(C.box_da('riflesso', (x0 + 0.12, y - 0.06, zt - 0.32), (x0 + 0.16, y - 0.055, zt - 0.17), 'vetro', smussa=0.004, seg=1))
    q.append(C.box_da('maniglia_porta', (x1 - 0.06, y - 0.11, zb + 0.3), (x1 - 0.03, y - 0.05, zt - 0.3), 'ferro_scuro', smussa=0.012, seg=2))
    for z in (zb + 0.33, zt - 0.33):
        q.append(C.box_da(f'attacco{z}', (x1 - 0.06, y - 0.08, z - 0.02), (x1 - 0.03, y - 0.05, z + 0.02), 'ferro_scuro', smussa=0.005, seg=1))
    porta_forno = C.unisci('C3_PortaForno', q, (x0, y - 0.025, 0))
    C.figlio(porta_forno, forno)
    return forno, porta_forno


# ---------------------------------------------------------------- lavello industriale
def _lavello():
    p = []
    a, b = 1.5, 0.35
    vasche = (-0.9, -0.0)        # centri delle due vasche (0,80 × 0,52 m, profonde 0,30 m)
    piano = C.box_da('piano', (-a, -b, HP - 0.04), (a, b, HP), 'inox', smussa=0.01)
    for k, x in enumerate(vasche):
        C.buca(piano, f'foro{k}', (0.8, 0.52, 0.2), (x, -0.02, HP))
    p.append(piano)
    p.append(C.box_da('bordo', (-a, -b - 0.012, HP - 0.1), (a, -b + 0.01, HP), 'inox', smussa=0.008, seg=1))
    p.append(C.box_da('alzatina', (-a, b - 0.04, HP - 0.01), (a, b, HP + 0.12), 'inox', smussa=0.01, seg=2))
    for k, x in enumerate(vasche):
        v = C.box_da(f'vasca{k}', (x - 0.41, -0.29, HP - 0.34), (x + 0.41, 0.25, HP - 0.01), 'inox', smussa=0.01, seg=1)
        C.buca(v, f'vasca_vuoto{k}', (0.8, 0.52, 0.4), (x, -0.02, HP - 0.32 + 0.2))
        p.append(v)
        p.append(C.cil(f'piletta{k}', 0.035, 0.01, (x, -0.02, HP - 0.315), 'ferro_scuro', seg=10))
    # sgocciolatoio a righe
    for k in range(7):
        x = 0.55 + k * 0.12
        p.append(C.box_da(f'riga{k}', (x - 0.02, -0.25, HP), (x + 0.02, 0.22, HP + 0.008), 'acciaio_zincato', smussa=0.003, seg=1))
    # gambe e ripiano sotto
    _piedini(p, (-a + 0.06, 0.25, a - 0.06), (-b + 0.06, b - 0.06))
    p.append(C.box_da('ripiano', (-a + 0.04, -b + 0.04, 0.17), (a - 0.04, b - 0.04, 0.2), 'inox', smussa=0.006, seg=1))
    # doccione con la molla sulla prima vasca
    xd = vasche[0]
    yd = b - 0.09
    p.append(C.cil('doccione_attacco', 0.03, 0.08, (xd, yd, HP + 0.08), 'acciaio_anello', seg=10))
    p.append(C.cil('doccione_colonna', 0.016, 0.95, (xd, yd, HP + 0.55), 'acciaio_anello', seg=10))
    for s in (-1, 1):
        p.append(C.cil(f'miscelatore{s}', 0.016, 0.1, (xd + s * 0.07, yd, HP + 0.26), 'acciaio_anello', asse='X', seg=8))
        p.append(C.cil(f'leva_doccione{s}', 0.022, 0.03, (xd + s * 0.12, yd, HP + 0.26), 'rosso_sicurezza' if s < 0 else 'plastica_blu', asse='X', seg=8))
    p.append(C.cil('staffa_muro', 0.014, 0.1, (xd, yd + 0.05, HP + 0.95), 'acciaio_anello', asse='Y', seg=8))
    p.append(C.tubo('braccio', [(xd, yd, HP + 1.03), (xd, yd - 0.06, HP + 1.08), (xd, yd - 0.2, HP + 1.0)], 0.014, 'acciaio_anello', seg=6))
    prof = []
    for k in range(13):
        prof.append((0.032 if k % 2 == 0 else 0.024, -0.03 * k))
    p.append(C.tornio('molla', prof[::-1], (xd, yd - 0.2, HP + 0.98), 'acciaio_anello', seg=10))
    p.append(C.cil('tubo_flessibile', 0.012, 0.3, (xd, yd - 0.2, HP + 0.62), 'gomma_nera', seg=8))
    p.append(C.cil('pistola', 0.03, 0.12, (xd, yd - 0.2, HP + 0.43), 'plastica_blu', seg=10, r2=0.024))
    # rubinetto a collo di cigno sulla seconda vasca
    xr = vasche[1]
    p.append(C.cil('rubinetto_base', 0.03, 0.06, (xr, yd, HP + 0.15), 'acciaio_anello', seg=10))
    p.append(C.tubo('collo', [(xr, yd, HP + 0.17), (xr, yd, HP + 0.42), (xr, yd - 0.12, HP + 0.5), (xr, yd - 0.24, HP + 0.36)], 0.016, 'acciaio_anello', seg=6))
    return C.unisci('C3_Lavello', p, (0, 0, 0))


# ---------------------------------------------------------------- tavolo di preparazione
def _tavolo():
    p = []
    a, b = 1.15, 0.35
    p.append(C.box_da('piano', (-a, -b, HP - 0.04), (a, b, HP), 'inox', smussa=0.01))
    p.append(C.box_da('alzatina', (-a, b - 0.04, HP - 0.01), (a, b, HP + 0.1), 'inox', smussa=0.01, seg=2))
    p.append(C.box_da('fascia', (-a + 0.02, -b - 0.005, HP - 0.16), (a - 0.02, -b + 0.04, HP - 0.04), 'inox', smussa=0.006, seg=1))
    p.append(C.box_da('vano_cassetto', (0.3, -b - 0.008, HP - 0.15), (0.9, -b + 0.0, HP - 0.05), 'ferro_scuro', smussa=0.002, seg=1))
    _piedini(p, (-a + 0.05, 0.0, a - 0.05), (-b + 0.05, b - 0.05))
    p.append(C.box_da('ripiano', (-a + 0.03, -b + 0.03, 0.2), (a - 0.03, b - 0.03, 0.23), 'inox', smussa=0.006, seg=1))
    # sul piano: il tagliere con un paio di pomodori, e sotto una pila di teglie
    p.append(C.box_da('tagliere', (-0.75, -0.25, HP), (-0.2, 0.1, HP + 0.025), 'c3_tagliere', smussa=0.008, seg=1))
    for k, (x, y) in enumerate(((-0.6, -0.05), (-0.48, 0.02), (-0.35, -0.12))):
        p.append(C.sfera(f'pomodoro{k}', 0.04, (x, y, HP + 0.06), 'c3_pomodoro', seg=8, scala=(1, 1, 0.85)))
    for k in range(4):
        p.append(C.box_da(f'teglia{k}', (-0.95 + k * 0.004, -0.25, 0.23 + k * 0.035), (-0.3 + k * 0.004, 0.25, 0.26 + k * 0.035), 'acciaio_zincato', smussa=0.006, seg=1))
    tavolo = C.unisci('C3_Tavolo', p, (0, 0, 0))

    q = []
    q.append(C.box_da('frontale', (0.31, -b - 0.03, HP - 0.145), (0.89, -b - 0.008, HP - 0.055), 'inox', smussa=0.008, seg=2))
    # cassa aperta in alto: fondo e tre sponde; dentro il mestolo, la frusta e il rotolo della pellicola
    zf, zs, yr = HP - 0.14, HP - 0.07, b - 0.08
    q.append(C.box_da('cassa_fondo', (0.33, -b - 0.008, zf), (0.87, yr, zf + 0.008), 'acciaio_zincato', smussa=0.002, seg=1))
    for nome, x0, x1, y0 in (('cassa_sx', 0.33, 0.34, -b - 0.008), ('cassa_dx', 0.86, 0.87, -b - 0.008), ('cassa_retro', 0.33, 0.87, yr - 0.01)):
        q.append(C.box_da(nome, (x0, y0, zf), (x1, yr, zs), 'acciaio_zincato', smussa=0.002, seg=1))
    zi = zf + 0.008
    q.append(C.cil('mestolo_manico', 0.008, 0.32, (0.45, -0.1, zi + 0.012), 'inox', asse='Y', seg=8))
    q.append(C.cil('mestolo_coppa', 0.05, 0.035, (0.45, 0.1, zi + 0.0175), 'inox', seg=12))
    q.append(C.cil('frusta_manico', 0.012, 0.12, (0.6, -0.2, zi + 0.012), 'plastica_nera', asse='Y', seg=8))
    q.append(C.cil('frusta', 0.03, 0.2, (0.6, -0.04, zi + 0.03), 'acciaio_anello', asse='Y', seg=8, r2=0.008))
    q.append(C.cil('pellicola', 0.03, 0.34, (0.78, -0.05, zi + 0.03), 'c3_tagliere', asse='Y', seg=10))
    q.append(C.box_da('maniglia_cassetto', (0.5, -b - 0.05, HP - 0.115), (0.7, -b - 0.03, HP - 0.085), 'ferro_scuro', smussa=0.008, seg=1))
    cassetto = C.unisci('C3_Cassetto', q, (0.6, -b - 0.019, HP - 0.1))
    C.figlio(cassetto, tavolo)
    return tavolo, cassetto


# ---------------------------------------------------------------- frigo armadio
def _frigo():
    p = []
    a, b = 0.35, 0.4
    z0, z1 = 0.12, 2.05
    corpo = C.box_da('corpo', (-a, -b + 0.06, z0), (a, b, z1), 'inox', smussa=0.015)
    C.buca(corpo, 'cella', (2 * a - 0.08, 0.8, 1.66), (0, -b, 0.17 + 0.83))
    p.append(corpo)
    # testata coi comandi: display verde col termometro
    p.append(C.box_da('testata', (-a, -b, z1 - 0.15), (a, -b + 0.07, z1), 'inox', smussa=0.012, seg=2))
    p.append(C.box_da('pannello', (-0.2, -b - 0.008, z1 - 0.12), (0.2, -b + 0.01, z1 - 0.03), 'plastica_nera', smussa=0.006, seg=1))
    p.append(C.box_da('display', (-0.15, -b - 0.012, z1 - 0.1), (0.0, -b, z1 - 0.05), 'schermo_verde', smussa=0.003, seg=1))
    p.append(C.sfera('tasto', 0.014, (0.08, -b - 0.008, z1 - 0.075), 'plastica_blu', seg=8))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'piede{sx}{sy}', 0.025, z0, (sx * (a - 0.05), sy * (b - 0.08), z0 / 2), 'ferro_scuro', seg=8))
    # dentro: ripiani a griglia con vaschette e bottiglie
    for k in range(4):
        z = 0.42 + k * 0.38
        p.append(C.box_da(f'ripiano{k}', (-a + 0.05, -b + 0.12, z - 0.012), (a - 0.05, b - 0.06, z), 'ferro_medio', smussa=0.004, seg=1))
    roba = [('plastica_bianca', -0.15, 0.42, 0.25, 0.15), ('cartella_rossa', 0.12, 0.42, 0.2, 0.1), ('plastica_bianca', 0.0, 0.8, 0.5, 0.12),
            ('plastica_verde', -0.14, 1.18, 0.22, 0.18), ('plastica_gialla', 0.13, 1.18, 0.22, 0.12), ('plastica_bianca', -0.1, 1.56, 0.3, 0.1)]
    for k, (mat, x, z, w, h) in enumerate(roba):
        p.append(C.box_da(f'vaschetta{k}', (x - w / 2, -b + 0.18, z), (x + w / 2, b - 0.1, z + h), mat, smussa=0.012, seg=1))
    for k in range(3):
        p.append(C.cil(f'bottiglia{k}', 0.035, 0.22, (0.13 + (k - 1) * 0.0, -b + 0.2 + k * 0.1, 1.56 + 0.11), 'plastica_bianca', seg=8))
    frigo = C.unisci('C3_Frigo', p, (0, 0, 0))

    q = []
    y = -b + 0.06
    q.append(C.box_da('porta', (-a, y - 0.07, z0 + 0.03), (a, y, z1 - 0.155), 'inox', smussa=0.018, seg=2))
    q.append(C.box_da('guarnizione', (-a + 0.03, y - 0.002, z0 + 0.06), (a - 0.03, y + 0.008, z1 - 0.185), 'gomma_nera', smussa=0.006, seg=1))
    q.append(C.box_da('controporta', (-a + 0.065, y, z0 + 0.095), (a - 0.065, y + 0.03, z1 - 0.22), 'plastica_bianca', smussa=0.012, seg=1))
    q.append(C.box_da('maniglia_frigo', (a - 0.085, y - 0.12, 0.95), (a - 0.05, y - 0.08, 1.55), 'ferro_scuro', smussa=0.014, seg=2))
    for z in (0.98, 1.52):
        q.append(C.box_da(f'attacco{z}', (a - 0.085, y - 0.095, z - 0.02), (a - 0.05, y - 0.07, z + 0.02), 'ferro_scuro', smussa=0.005, seg=1))
    for z in (z0 + 0.15, z1 - 0.3):
        q.append(C.box_da(f'cerniera{z}', (-a - 0.01, y - 0.085, z - 0.04), (-a + 0.03, y - 0.03, z + 0.04), 'ferro_scuro', smussa=0.006, seg=1))
    q.append(C.box_da('etichetta', (-0.12, y - 0.074, 1.6), (0.12, y - 0.07, 1.72), 'targhetta', smussa=0.004, seg=1))
    q.append(C.testo('scritta', '+4°C', 0.07, 0.004, (0, y - 0.076, 1.66), (math.pi / 2, 0, 0), 'plastica_blu', grassetto=0.001))
    porta_frigo = C.unisci('C3_PortaFrigo', q, (-a + 0.01, y - 0.035, 0))
    C.figlio(porta_frigo, frigo)
    return frigo, porta_frigo


def costruisci(contorno=True):
    C.collezione('C3 Cucina')
    isola, ante, coperchio = _isola()
    cappa, sportello = _cappa()
    forno, porta_forno = _forno()
    lavello = _lavello()
    tavolo, cassetto = _tavolo()
    frigo, porta_frigo = _frigo()

    cont_isola, cont_muro = [], []
    if contorno:
        cont_isola = C.plastico(-2.9, -1.3, 2.9, 1.3, muri=('N', 'W'), alto=SOFFITTO, zoccolo=1.2)
        # parete attrezzata: frigo, forno, lavello e tavolo in fila contro il muro N
        cont_muro = C.plastico(-3.4, -1.1, 3.95, 1.0, muri=('N', 'W'), alto=2.4, zoccolo=1.2)

    yc0 = cassetto.location.y

    def posa_isola():
        for o, loc in ((forno, (-50, 0, 0)), (lavello, (-50, 4, 0)), (tavolo, (-50, 8, 0)), (frigo, (-50, 12, 0))):
            o.location = loc
        for o in cont_muro:
            o.hide_render = True
        for o in cont_isola:
            o.hide_render = False
        isola.location = cappa.location = (0, 0, 0)
        sportello.rotation_euler.z = math.radians(-100)

    def posa_muro():
        for o in cont_isola:
            o.hide_render = True
        for o in cont_muro:
            o.hide_render = False
        isola.location = cappa.location = (-50, -20, 0)
        frigo.location = (-3.0, 1.0 - 0.41, 0)
        forno.location = (-2.1, 1.0 - 0.41, 0)
        lavello.location = (-0.05, 1.0 - 0.35, 0)
        tavolo.location = (2.7, 1.0 - 0.35, 0)
        porta_forno.rotation_euler.z = math.radians(-40)
        porta_frigo.rotation_euler.z = math.radians(-88)
        cassetto.location.y = yc0 - 0.3

    def posa_aperto():
        posa_isola()
        cappa.location = (-50, -20, 0)          # tolta, per guardare dall'alto dentro i vani
        for an, g in zip(ante, (-105, 100, 0, 95, 0, 0, 0, 0)):
            an.rotation_euler.z = math.radians(g)
        coperchio.rotation_euler.x = math.radians(-100)

    return {
        'nome': NOME, 'radici': [isola, cappa, forno, lavello, tavolo, frigo], 'contorno': cont_isola + cont_muro,
        'pezzi': {'sportello': sportello, 'porta_forno': porta_forno, 'cassetto': cassetto, 'porta_frigo': porta_frigo,
                  'coperchio_marmitta': coperchio, **{f'anta_isola_{k + 1}': an for k, an in enumerate(ante)}},
        'viste': [
            dict(nome='isola', azimut=30, quota=16, lente=45, posa=posa_isola, inquadra=[isola, cappa] + cont_isola, margine=0.95, lato=(1200, 1100)),
            dict(nome='parete', azimut=26, quota=20, lente=45, posa=posa_muro, inquadra=[forno, lavello, tavolo, frigo] + cont_muro, margine=0.96, lato=(1500, 900)),
            dict(nome='aperto', azimut=24, quota=30, lente=45, posa=posa_aperto, inquadra=[isola, coperchio] + ante, margine=0.92, lato=(1400, 1000)),
        ],
    }
