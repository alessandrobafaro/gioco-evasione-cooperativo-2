# G3 · Lavanderia (sotterraneo sotto la mensa): lavatrice industriale, essiccatoio, tavolo per piegare, asse da stiro.
# In pianta: quattro lavatrici 1,10 × 1,10 m contro il muro ovest, tre essiccatoi 1,20 × 1,20 m, tavoli 3,00 × 1,20 m.
# È un kit: ogni pezzo è una radice a sé, esportata nell'origine (a terra, al centro dell'ingombro, davanti verso -Y).
#   G3_Lavatrice      1,10 × 1,10 m, h 1,45 m, in acciaio, con l'oblò davanti
#   G3_Sportello      figlio della lavatrice: lo sportello dell'oblò. Perno sull'asse della cerniera (verticale, a sinistra);
#                     ruota su Z da 0° (chiuso) a -115° (aperto, verso sinistra-davanti)
#   G3_Essiccatoio    1,20 × 1,20 m, h 1,90 m, bianco, con il tubo dei fumi che sale al soffitto (3,00 m)
#   G3_Tavolo         tavolo inox per piegare 3,00 × 1,20 m, h 0,90 m, con le pile di biancheria
#   G3_AsseDaStiro    asse da stiro 1,30 × 0,40 m, h 0,90 m, con il ferro
import math
import bpy, bmesh
import comune as C

NOME = 'G3-lavanderia'
LV = (1.0, 1.0, 1.42)        # corpo della lavatrice
OB = (0.0, 0.74)             # centro dell'oblò (x, z)
RO = 0.3                     # raggio dell'oblò
CERN = (OB[0] - RO - 0.07, -LV[1] / 2 - 0.07)   # asse della cerniera (x, y)

C.colori({
    'g3_cestello': ('#5B6470', 0.40, 0),
    'g3_telo_asse': ('#9CC3D9', 0.95, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
def _lastra(nome, punti, z0, spessore, mat, smussa=0.0, seg=2):
    """Lastra con il contorno dato nel piano XY [(x, y), ...], da z0 a z0 + spessore."""
    bm = bmesh.new()
    giu = [bm.verts.new((x, y, z0)) for x, y in punti]
    su = [bm.verts.new((x, y, z0 + spessore)) for x, y in punti]
    bm.faces.new(list(reversed(giu)))
    bm.faces.new(su)
    n = len(punti)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((giu[i], giu[j], su[j], su[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), smussa, seg)


def _oblo(nome, x, y, z, r, p, panni='stoffa_blu'):
    """Cestello scuro con la biancheria dentro, visto attraverso il vetro (il vetro sta nello sportello)."""
    p.append(C.cil(nome + '_fondo', r, 0.02, (x, y + 0.01, z), 'g3_cestello', asse='Y', seg=24))
    p.append(C.cil(nome + '_bocca', r + 0.03, 0.02, (x, y - 0.005, z), 'gomma_nera', asse='Y', seg=24, smussa=0.006))
    # biancheria ammucchiata in basso nel cestello
    p.append(C.sfera(nome + '_panni1', r * 0.5, (x - r * 0.25, y + 0.02, z - r * 0.48), panni, seg=12, scala=(1.2, 0.4, 0.75)))
    p.append(C.sfera(nome + '_panni2', r * 0.42, (x + r * 0.3, y + 0.015, z - r * 0.5), 'stoffa_arancio', seg=12, scala=(1.1, 0.4, 0.7)))


# ---------------------------------------------------------------- lavatrice
def _lavatrice():
    p = []
    w, d, h = LV
    yf = -d / 2
    p.append(C.box_da('zoccolo', (-w / 2 + 0.03, yf + 0.03, 0), (w / 2 - 0.03, d / 2 - 0.03, 0.1), 'ferro_scuro', smussa=0.012))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'piede{sx}{sy}', 0.04, 0.03, (sx * (w / 2 - 0.08), sy * (d / 2 - 0.08), 0.015), 'gomma_nera', seg=10))
    p.append(C.box_da('corpo', (-w / 2, yf, 0.1), (w / 2, d / 2, h), 'inox', smussa=0.035, seg=3))
    # fronte: cornice dell'oblò e cestello
    p.append(C.cil('cornice', RO + 0.07, 0.03, (OB[0], yf - 0.01, OB[1]), 'acciaio_anello', asse='Y', smussa=0.01, seg=28))
    _oblo('oblo', OB[0], yf - 0.02, OB[1], RO - 0.02, p)
    # cassetto del detersivo e quadro comandi in alto
    p.append(C.box_da('quadro', (-w / 2 + 0.03, yf - 0.03, 1.13), (w / 2 - 0.03, yf + 0.02, 1.37), 'plastica_grigia', smussa=0.02, seg=3))
    p.append(C.box_da('display', (-0.34, yf - 0.036, 1.25), (-0.1, yf - 0.03, 1.33), 'schermo_acceso', smussa=0))
    for k, m in enumerate(('plastica_verde', 'plastica_gialla', 'plastica_blu')):
        p.append(C.cil(f'tasto{k}', 0.022, 0.02, (-0.31 + k * 0.08, yf - 0.035, 1.18), m, asse='Y', smussa=0.005, seg=10))
    p.append(C.cil('manopola', 0.055, 0.04, (0.07, yf - 0.045, 1.25), 'plastica_nera', asse='Y', smussa=0.012, seg=16))
    p.append(C.box('manopola_segno', (0.012, 0.01, 0.045), (0.07, yf - 0.068, 1.275), 'bianco_smalto', smussa=0))
    p.append(C.box_da('emergenza_base', (0.2, yf - 0.04, 1.18), (0.32, yf - 0.03, 1.3), 'giallo_sicurezza', smussa=0.008))
    p.append(C.cil('emergenza', 0.04, 0.04, (0.26, yf - 0.055, 1.24), 'rosso_sicurezza', asse='Y', smussa=0.015, seg=14))
    p.append(C.box_da('cassetto', (-w / 2 + 0.06, yf - 0.02, h + 0.0), (-0.05, yf + 0.25, h + 0.06), 'plastica_grigia', smussa=0.015))
    p.append(C.box_da('cassetto_presa', (-0.33, yf - 0.035, h + 0.015), (-0.17, yf - 0.02, h + 0.045), 'plastica_nera', smussa=0.006))
    # cerniera fissa dello sportello
    for z in (OB[1] - 0.17, OB[1] + 0.17):
        p.append(C.box_da(f'cerniera{z}', (CERN[0] - 0.03, yf - 0.04, z - 0.05), (CERN[0] + 0.05, yf, z + 0.05), 'ferro_medio', smussa=0.01))
    # targa con il carico e tubo di scarico dietro
    p.append(C.box_da('targa', (0.2, yf - 0.006, 0.18), (0.42, yf, 0.27), 'targhetta', smussa=0.006))
    p.append(C.testo('targa_scritta', '25 kg', 0.05, 0.004, (0.31, yf - 0.008, 0.225), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0015))
    p.append(C.tubo('scarico', [(0.3, d / 2 - 0.02, 0.3), (0.32, d / 2 + 0.06, 0.2), (0.34, d / 2 + 0.07, 0.02)], 0.03, 'gomma_nera', seg=8))
    corpo = C.unisci('G3_Lavatrice', p, (0, 0, 0))

    # sportello: anello con la maniglia, vetro bombato
    q = []
    y = yf - 0.06
    q.append(C.toro('anello', RO + 0.02, 0.045, (OB[0], y, OB[1]), 'inox', rot=(math.pi / 2, 0, 0), schiaccia=0.8, seg=32))
    q.append(C.cil('anello_fondo', RO + 0.05, 0.03, (OB[0], y + 0.02, OB[1]), 'acciaio_anello', asse='Y', smussa=0.01, seg=32))
    q.append(C.sfera('vetro', RO, (OB[0], y - 0.0, OB[1]), 'vetro', seg=24, scala=(1, 0.22, 1)))
    q.append(C.box_da('braccio_cerniera', (CERN[0] - 0.02, y - 0.02, OB[1] - 0.04), (OB[0] - RO + 0.02, y + 0.02, OB[1] + 0.04), 'ferro_medio', smussa=0.01))
    q.append(C.cil('perno', 0.02, 0.44, (CERN[0], CERN[1], OB[1]), 'ferro_medio', seg=10))
    q.append(C.box_da('maniglia', (OB[0] + RO - 0.01, y - 0.07, OB[1] - 0.12), (OB[0] + RO + 0.06, y - 0.01, OB[1] + 0.12), 'plastica_nera', smussa=0.02, seg=3))
    sportello = C.unisci('G3_Sportello', q, (CERN[0], CERN[1], 0))
    C.figlio(sportello, corpo)
    return corpo, sportello


# ---------------------------------------------------------------- essiccatoio
def _essiccatoio():
    p = []
    w, d, h = 1.2, 1.2, 1.9
    yf = -d / 2
    zo, ro = 0.95, 0.36
    p.append(C.box_da('zoccolo', (-w / 2 + 0.03, yf + 0.03, 0), (w / 2 - 0.03, d / 2 - 0.03, 0.08), 'ferro_scuro', smussa=0.012))
    p.append(C.box_da('corpo', (-w / 2, yf, 0.08), (w / 2, d / 2, h), 'bianco_smalto', smussa=0.035, seg=3))
    # fronte inox con l'oblò grande
    p.append(C.box_da('fronte', (-w / 2 + 0.05, yf - 0.02, 0.42), (w / 2 - 0.05, yf + 0.01, 1.52), 'inox', smussa=0.02, seg=2))
    _oblo('oblo', 0, yf - 0.035, zo, ro, p, panni='stoffa_verde')
    p.append(C.toro('anello', ro + 0.02, 0.045, (0, yf - 0.07, zo), 'inox', rot=(math.pi / 2, 0, 0), schiaccia=0.8, seg=32))
    p.append(C.cil('anello_fondo', ro + 0.06, 0.03, (0, yf - 0.045, zo), 'acciaio_anello', asse='Y', smussa=0.01, seg=32))
    p.append(C.sfera('vetro', ro, (0, yf - 0.07, zo), 'vetro', seg=24, scala=(1, 0.2, 1)))
    p.append(C.box_da('maniglia', (ro + 0.02, yf - 0.13, zo - 0.13), (ro + 0.09, yf - 0.06, zo + 0.13), 'plastica_nera', smussa=0.02, seg=3))
    for z in (zo - 0.2, zo + 0.2):
        p.append(C.box_da(f'cerniera{z}', (-ro - 0.12, yf - 0.06, z - 0.05), (-ro - 0.04, yf - 0.02, z + 0.05), 'ferro_medio', smussa=0.01))
    # cassetto del filtro con le feritoie
    p.append(C.box_da('filtro', (-w / 2 + 0.1, yf - 0.03, 0.14), (w / 2 - 0.1, yf + 0.01, 0.36), 'plastica_grigia', smussa=0.015))
    for k in range(4):
        p.append(C.box_da(f'feritoia{k}', (-0.32, yf - 0.036, 0.18 + k * 0.042), (0.32, yf - 0.03, 0.2 + k * 0.042), 'ferro_scuro', smussa=0))
    # quadro comandi in alto
    p.append(C.box_da('quadro', (-w / 2 + 0.05, yf - 0.03, 1.58), (w / 2 - 0.05, yf + 0.01, 1.84), 'plastica_grigia', smussa=0.02, seg=3))
    p.append(C.box_da('display', (-0.4, yf - 0.036, 1.68), (-0.12, yf - 0.03, 1.78), 'schermo_acceso', smussa=0))
    p.append(C.cil('manopola', 0.06, 0.04, (0.08, yf - 0.045, 1.71), 'plastica_nera', asse='Y', smussa=0.012, seg=16))
    p.append(C.box('manopola_segno', (0.012, 0.01, 0.05), (0.08, yf - 0.068, 1.74), 'bianco_smalto', smussa=0))
    for k, m in enumerate(('led_verde', 'arancio')):
        p.append(C.sfera(f'spia{k}', 0.02, (0.28 + k * 0.1, yf - 0.035, 1.74), m, seg=10))
    p.append(C.box_da('emergenza_base', (0.25, yf - 0.04, 1.6), (0.37, yf - 0.03, 1.69), 'giallo_sicurezza', smussa=0.008))
    p.append(C.cil('emergenza', 0.035, 0.04, (0.31, yf - 0.055, 1.645), 'rosso_sicurezza', asse='Y', smussa=0.012, seg=14))
    # tubo flessibile dei fumi che sale al soffitto
    p.append(C.cil('raccordo', 0.16, 0.08, (0, 0.25, h + 0.04), 'acciaio_zincato', smussa=0.01, seg=18))
    p.append(C.cil('tubo_fumi', 0.13, 3.0 - h - 0.08, (0, 0.25, (3.0 + h + 0.08) / 2), 'alluminio', seg=18))
    for z in [h + 0.16 + k * 0.1 for k in range(9)]:
        p.append(C.cil(f'anello{z}', 0.138, 0.03, (0, 0.25, z), 'alluminio', smussa=0.01, seg=18))
    return C.unisci('G3_Essiccatoio', p, (0, 0, 0))


# ---------------------------------------------------------------- tavolo per piegare
def _pila(nome, x, y, z, larg, prof, n, colori, p, alto=0.045, giro=0.0):
    """Pila di capi piegati: ogni capo è un cuscinetto arrotondato."""
    for k in range(n):
        m = colori[k % len(colori)]
        p.append(C.box(f'{nome}{k}', (larg, prof, alto), (x + 0.008 * ((k * 7) % 3 - 1), y + 0.006 * ((k * 5) % 3 - 1), z + alto / 2 + k * alto * 0.96), m,
                       smussa=alto * 0.42, seg=3, rot=(0, 0, giro + math.radians(((k * 11) % 5 - 2) * 1.2))))


def _tavolo():
    p = []
    L, P, H = 3.0, 1.2, 0.9
    p.append(C.box_da('piano', (-L / 2, -P / 2, H - 0.04), (L / 2, P / 2, H), 'inox', smussa=0.012))
    p.append(C.box_da('bordo', (-L / 2 + 0.02, -P / 2 + 0.02, H - 0.1), (L / 2 - 0.02, P / 2 - 0.02, H - 0.04), 'inox', smussa=0.008))
    p.append(C.box_da('ripiano', (-L / 2 + 0.06, -P / 2 + 0.06, 0.2), (L / 2 - 0.06, P / 2 - 0.06, 0.23), 'inox', smussa=0.008))
    for x in (-L / 2 + 0.06, 0, L / 2 - 0.06):
        for y in (-P / 2 + 0.06, P / 2 - 0.06):
            p.append(C.box_da(f'gamba{x}{y}', (x - 0.025, y - 0.025, 0.03), (x + 0.025, y + 0.025, H - 0.1), 'inox', smussa=0.008))
            p.append(C.cil(f'piede{x}{y}', 0.03, 0.03, (x, y, 0.015), 'gomma_nera', seg=10))
    # pile di lenzuola, asciugamani e divise
    _pila('lenzuola', -1.0, 0.15, H, 0.5, 0.36, 7, ['lenzuolo'], p)
    _pila('asciugamani', -0.35, 0.2, H, 0.4, 0.3, 6, ['azzurro', 'lenzuolo'], p, alto=0.055)
    _pila('divise', 0.35, 0.1, H, 0.42, 0.34, 5, ['stoffa_blu'], p)
    _pila('divise_cuoco', 0.95, 0.18, H, 0.42, 0.34, 4, ['bianco_smalto', 'stoffa_grigia'], p)
    p.append(C.box('lenzuolo_aperto', (0.9, 0.7, 0.02), (-0.2, -0.28, H + 0.01), 'lenzuolo', smussa=0.008, rot=(0, 0, math.radians(-4))))
    _pila('scorta', -0.6, 0, 0.23, 0.6, 0.45, 5, ['lenzuolo', 'azzurro'], p, alto=0.06)
    _pila('scorta2', 0.5, 0, 0.23, 0.6, 0.45, 4, ['stoffa_grigia'], p, alto=0.06)
    return C.unisci('G3_Tavolo', p, (0, 0, 0))


# ---------------------------------------------------------------- asse da stiro con il ferro
def _contorno_asse(L, mezza, nas):
    """Contorno dell'asse: lato dritto verso -X, punta arrotondata verso +X."""
    pts = []
    x0, xn = -L / 2, L / 2 - nas
    for k in range(13):
        t = k / 12
        x = xn + nas * t
        pts.append((x, -mezza * math.sqrt(max(0.0, 1 - t ** 2)) ** 0.9))
    sopra = [(x, -y) for x, y in reversed(pts[:-1])]
    return [(x0, -mezza)] + pts[:-1] + [(L / 2, 0)] + sopra + [(x0, mezza)]


def _asse():
    p = []
    L, mezza, H = 1.3, 0.2, 0.88
    p.append(_lastra('telaio', _contorno_asse(L - 0.03, mezza - 0.015, 0.5), H - 0.05, 0.03, 'ferro_medio', smussa=0.008))
    p.append(_lastra('telo', _contorno_asse(L, mezza, 0.52), H - 0.025, 0.04, 'g3_telo_asse', smussa=0.016, seg=3))
    # appoggio del ferro, sul lato dritto
    p.append(_lastra('appoggio', [(-L / 2 - 0.22, -0.13), (-L / 2 + 0.01, -0.15), (-L / 2 + 0.01, 0.15), (-L / 2 - 0.22, 0.13)], H - 0.035, 0.02, 'ferro_medio', smussa=0.006))
    for y in (-0.08, 0.08):
        p.append(C.box_da(f'gommino{y}', (-L / 2 - 0.18, y - 0.03, H - 0.018), (-L / 2 - 0.04, y + 0.03, H - 0.005), 'gomma_nera', smussa=0.004))
    # gambe a forbice: due telai a U che si incrociano
    for nome, xa, xb in (('gamba_a', -0.42, 0.3), ('gamba_b', 0.22, -0.48)):
        for y in (-0.14, 0.14):
            p.append(C.tubo(f'{nome}{y}', [(xa, y, H - 0.06), (xb, y, 0.03)], 0.014, 'ferro_medio', seg=8))
        p.append(C.cil(f'{nome}_traverso', 0.014, 0.3, (xb, 0, 0.03), 'ferro_medio', asse='Y', seg=8))
        for y in (-0.15, 0.15):
            p.append(C.cil(f'{nome}_piede{y}', 0.022, 0.06, (xb, y, 0.025), 'gomma_nera', asse='Y', smussa=0.008, seg=10))
    p.append(C.cil('snodo', 0.02, 0.32, (-0.105, 0, H / 2 + 0.03), 'ferro_scuro', asse='Y', seg=10))
    # ferro da stiro sull'appoggio, con il filo
    xf, zf = -L / 2 - 0.1, H - 0.015
    piastra = [(xf - 0.11, -0.065), (xf + 0.06, -0.065), (xf + 0.15, 0), (xf + 0.06, 0.065), (xf - 0.11, 0.065)]
    p.append(_lastra('ferro_piastra', piastra, zf, 0.02, 'inox', smussa=0.006))
    corpo = [(x + (0.01 if x < xf else -0.012), y * 0.85) for x, y in piastra]
    p.append(_lastra('ferro_corpo', corpo, zf + 0.02, 0.06, 'plastica_bianca', smussa=0.025, seg=3))
    p.append(C.box('ferro_fascia', (0.2, 0.08, 0.02), (xf + 0.01, 0, zf + 0.075), 'plastica_blu', smussa=0.008))
    p.append(C.tubo('ferro_manico', [(xf - 0.08, 0, zf + 0.08), (xf - 0.06, 0, zf + 0.15), (xf + 0.06, 0, zf + 0.15), (xf + 0.1, 0, zf + 0.08)], 0.018, 'plastica_blu', seg=8))
    p.append(C.tubo('filo', [(xf - 0.11, 0, zf + 0.05), (xf - 0.22, 0.04, zf - 0.05), (xf - 0.24, 0.12, 0.5), (xf - 0.2, 0.25, 0.01)], 0.007, 'gomma_nera', seg=6))
    return C.unisci('G3_AsseDaStiro', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('G3 Lavanderia')
    lavatrice, sportello = _lavatrice()
    essiccatoio = _essiccatoio()
    tavolo = _tavolo()
    asse = _asse()
    radici = [lavatrice, essiccatoio, tavolo, asse]

    cont = []
    if contorno:
        cont = C.plastico(-3.4, -3.0, 2.9, 0.0, muri=('N', 'W'), alto=3.0)

    def posa(aperto=False):
        def f():
            lavatrice.location = (-2.65, -0.6, 0)
            essiccatoio.location = (-1.25, -0.65, 0)
            tavolo.location = (1.2, -1.1, 0)
            asse.location = (-0.75, -2.3, 0)
            asse.rotation_euler.z = math.radians(12)
            sportello.rotation_euler.z = math.radians(-115 if aperto else 0)
        return f

    tutti = radici + [sportello]
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont, 'pezzi': {'sportello': sportello},
        'viste': [
            dict(nome='', azimut=30, quota=22, lente=45, posa=posa(), inquadra=tutti + cont, margine=0.95, lato=(1400, 1000)),
            dict(nome='lavatrice-aperta', azimut=26, quota=14, lente=50, posa=posa(True), inquadra=[lavatrice, sportello], margine=0.86, lato=(1000, 1000)),
        ],
    }
