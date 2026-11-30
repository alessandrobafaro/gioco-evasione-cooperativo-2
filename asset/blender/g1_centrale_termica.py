# G1 · Centrale termica: caldaia, accumulo dell'acqua calda, vaso d'espansione, gruppo pompe e tubazioni.
# Sotterraneo sotto le docce, locale 10,60 × 5,60 m, h 3,00 m. In pianta: due caldaie 1,50 × 1,80 m contro il muro nord,
# due accumuli Ø 1,40 m e un vaso Ø 0,90 m, tubi che li collegano.
# È un kit: ogni pezzo è una radice a sé, esportata nell'origine (a terra, al centro dell'ingombro, davanti verso -Y).
#   G1_Caldaia          1,20 × 1,90 m, h 1,66 m (la canna fumaria sale fino al soffitto, 3,00 m)
#     G1_Portellone     figlio della caldaia: il portellone tondo davanti con il bruciatore rosso montato sopra (si apre
#                       con lui), i pomoli di chiusura e la spia della fiamma. Perno sull'asse delle cerniere, a destra
#                       (x = 0,56, y = -0,61), verticale. Ruota su Z da 0° (chiuso) a +100° (aperto: il bordo libero
#                       viene avanti verso -Y e va a destra). Dietro c'è la piastra con la bocca del focolare e i tubi
#                       di fumo; il tubo giallo del gas resta fisso (va staccato per aprire, come nella realtà).
#   G1_Accumulo         Ø 1,40 m, h 2,30 m (più il ritorno che sale sul fianco +X)
#   G1_VasoEspansione   Ø 0,84 m, h 1,35 m
#   G1_Pompe            due pompe di circolazione sullo stesso basamento, 1,40 × 0,60 m
#   G1_Tubazione        tratto dritto di 2,00 m lungo X (mandata rossa e ritorno blu), appeso al soffitto;
#                       origine a terra sotto il centro del tratto, i tratti si accostano ogni 2,00 m.
# Regola dei tubi: tutte le tubazioni corrono a quota ZT = 2,55 m, la mandata (rossa) a y = -0,14 e il ritorno (blu)
# a y = +0,14 dall'asse della fila. I tubi che salgono dalle macchine arrivano lì: messe in fila sullo stesso asse Y
# sotto i tratti di G1_Tubazione, tutto si collega da solo. Parte mobile: solo il portellone della caldaia.
import math
import bpy
from mathutils import Vector, Matrix
import comune as C

NOME = 'G1-centrale-termica'
ZT = 2.55            # quota dei tubi
YM, YR = -0.14, 0.14  # mandata e ritorno
RT = 0.065           # raggio dei tubi (un po' più grossi del vero)
SOFFITTO = 3.0

C.colori({'g1_fiamma': ('#FF9A2E', 0.30, 4)})


# ---------------------------------------------------------------- attrezzi di questo file
def _segmento(nome, a, b, r, mat, seg=12, smussa=0.0):
    """Cilindro dritto fra due punti allineati su un asse."""
    a, b = Vector(a), Vector(b)
    d = b - a
    asse = 'XYZ'[max(range(3), key=lambda i: abs(d[i]))]
    return C.cil(nome, r, d.length, tuple((a + b) / 2), mat, asse=asse, smussa=smussa, seg=seg)


def _orienta(parti, centro, asse):
    """Porta pezzi costruiti attorno all'origine con l'asse Z sull'asse voluto ('Z', '-Y' = verso il davanti, 'X')."""
    bpy.context.view_layer.update()
    R = {'Z': Matrix.Identity(4), '-Y': Matrix.Rotation(math.pi / 2, 4, 'X'), 'X': Matrix.Rotation(math.pi / 2, 4, 'Y')}[asse]
    M = Matrix.Translation(Vector(centro)) @ R
    for p in parti:
        p.matrix_world = M @ p.matrix_world


def _volantino(nome, R, centro, asse, mat='rosso_sicurezza'):
    """Volantino a tre razze con il mozzo, attorno all'asse dato."""
    q = [C.toro(nome + '_anello', R, R * 0.16, (0, 0, 0), mat, seg=20),
         C.cil(nome + '_mozzo', R * 0.24, R * 0.4, (0, 0, 0), mat, seg=10, smussa=0.004)]
    for k in range(3):
        a = math.pi / 2 + k * 2 * math.pi / 3
        q.append(C.box(f'{nome}_razza{k}', (R, R * 0.16, R * 0.12), (R / 2 * math.cos(a), R / 2 * math.sin(a), 0), mat, smussa=0, rot=(0, 0, a)))
    _orienta(q, centro, asse)
    return q


def _quadrante(nome, r, x, y, z, parti, cassa='ferro_medio', ago=-35):
    """Manometro o termometro che guarda verso -Y; y è il piano su cui appoggia."""
    parti.append(C.cil(nome + '_cassa', r, 0.03, (x, y - 0.015, z), cassa, asse='Y', smussa=0.006, seg=16))
    parti.append(C.cil(nome + '_faccia', r * 0.8, 0.006, (x, y - 0.031, z), 'bianco_smalto', asse='Y', seg=16))
    a = math.radians(ago + 90)
    parti.append(C.box(nome + '_ago', (r * 0.75, 0.004, r * 0.12), (x + r * 0.28 * math.cos(a), y - 0.036, z + r * 0.28 * math.sin(a)), 'rosso_sicurezza', smussa=0, rot=(0, -a, 0)))


def _gomito(nome, p, mat):
    """Raccordo a sfera dove il tubo cambia direzione."""
    return C.sfera(nome, RT * 1.22, p, mat, seg=12)


def _risalita(nome, x, y, z0, mat, parti, gomito=True):
    """Tubo verticale da z0 fino alla fila dei tubi, con il manicotto dove si innesta."""
    parti.append(_segmento(nome, (x, y, z0), (x, y, ZT), RT, mat))
    parti.append(C.cil(nome + '_manicotto', RT * 1.25, 0.08, (x, y, ZT - RT - 0.05), mat, seg=12, smussa=0.006))
    if gomito:
        parti.append(_gomito(nome + '_gomito', (x, y, ZT), mat))


def _copia(o, padre=None):
    """Copia di un oggetto con tutti i figli (stessa mesh), solo per l'anteprima: [radice, figli...]."""
    c = o.copy()
    C.collezione('Anteprima (non si esporta)').objects.link(c)
    if padre is not None:
        c.parent = padre
        c.matrix_parent_inverse = o.matrix_parent_inverse.copy()     # assegnare il padre la azzera
    out = [c]
    for f in o.children:
        out += _copia(f, c)
    return out


# ---------------------------------------------------------------- caldaia
def _caldaia():
    p = []
    R, zc = 0.6, 0.84                  # corpo cilindrico sdraiato lungo Y
    y0, y1 = -0.56, 0.66
    p.append(C.box_da('basamento', (-0.6, -0.62, 0), (0.6, 0.9, 0.1), 'ferro_scuro', smussa=0.015))
    for y in (-0.32, 0.42):
        p.append(C.box_da(f'sella{y}', (-0.46, y - 0.08, 0.1), (0.46, y + 0.08, zc - 0.4), 'ferro_scuro', smussa=0.012))
    p.append(C.cil('corpo', R, y1 - y0, (0, (y0 + y1) / 2, zc), 'grigio_armadio', asse='Y', smussa=0.035, seg=32))
    for y in (-0.26, 0.05, 0.36):
        p.append(C.cil(f'fascia{y}', R + 0.014, 0.05, (0, y, zc), 'ferro_scuro', asse='Y', seg=32))
    # cassa fumi dietro e canna fumaria fino al soffitto
    p.append(C.box_da('cassa_fumi', (-0.4, y1 - 0.02, zc - 0.42), (0.4, 0.92, zc + 0.5), 'ferro_scuro', smussa=0.04, seg=3))
    p.append(C.cil('canna', 0.15, SOFFITTO - (zc + 0.45), (0, 0.79, (SOFFITTO + zc + 0.45) / 2), 'acciaio_zincato', seg=18))
    for z in (zc + 0.62, 2.3):
        p.append(C.cil(f'canna_anello{z}', 0.168, 0.05, (0, 0.79, z), 'ferro_scuro', seg=18, smussa=0.008))
    # dietro il portellone: piastra tubiera con la bocca del focolare e le due file dei tubi di fumo
    yq0 = y0 - 0.002
    p.append(C.cil('piastra', R - 0.05, 0.006, (0, yq0, zc), 'ferro_scuro', asse='Y', seg=32))
    p.append(C.cil('focolare_flangia', 0.3, 0.008, (0.05, yq0 - 0.004, zc - 0.08), 'ferro_medio', asse='Y', seg=24))
    p.append(C.cil('focolare', 0.25, 0.008, (0.05, yq0 - 0.008, zc - 0.08), 'lente', asse='Y', seg=24))
    for z, xs in ((zc + 0.3, (-0.3, -0.2, -0.1, 0.0, 0.1, 0.2, 0.3)), (zc + 0.41, (-0.2, -0.1, 0.0, 0.1, 0.2))):
        for x in xs:
            p.append(C.cil(f'tubo_fumo{x}{z}', 0.03, 0.006, (x, yq0 - 0.005, z), 'lente', asse='Y', seg=8))
    # cerniere: il perno fisso con le due alette saldate al corpo (il portellone ha le sue boccole)
    yp = y0 - 0.05
    xc = R - 0.04
    for z in (zc - 0.3, zc + 0.3):
        p.append(C.cil(f'cerniera_perno{z}', 0.014, 0.2, (xc, yp, z), 'ferro_medio', seg=8))
        for s in (-1, 1):
            p.append(C.box_da(f'cerniera_aletta{z}{s}', (xc - 0.07, yp - 0.03, z + s * 0.0625 - 0.0125), (xc + 0.03, y0 + 0.03, z + s * 0.0625 + 0.0125), 'ferro_medio', smussa=0.006))
    # il gas arriva da terra con un tubo giallo fino al bruciatore (che sta sul portellone)
    yb0, yb1 = yp - 0.05, yp - 0.38
    p.append(C.tubo('gas', [(-0.13, yb1 + 0.1, zc - 0.2), (-0.3, yb1 + 0.12, zc - 0.28), (-0.42, yb1 + 0.2, 0.3), (-0.42, yb1 + 0.25, 0.1)], 0.028, 'giallo_sicurezza', seg=8))
    p.append(C.box_da('gas_valvola', (-0.47, yb1 + 0.18, 0.36), (-0.37, yb1 + 0.28, 0.46), 'giallo_sicurezza', smussa=0.012))
    # quadretto di comando sopra il davanti: due quadranti, due spie e un pulsante
    zq = zc + R - 0.08
    p.append(C.box_da('quadretto', (-0.32, -0.5, zq), (0.32, -0.3, zq + 0.3), 'bianco_smalto', smussa=0.02, seg=3))
    _quadrante('termometro', 0.065, -0.17, -0.5, zq + 0.16, p, ago=20)
    _quadrante('manometro', 0.065, 0.0, -0.5, zq + 0.16, p, ago=-40)
    p.append(C.sfera('spia_verde', 0.022, (0.15, -0.505, zq + 0.2), 'led_verde', seg=10))
    p.append(C.sfera('spia_rossa', 0.022, (0.23, -0.505, zq + 0.2), 'led_rosso', seg=10))
    p.append(C.cil('pulsante', 0.03, 0.03, (0.19, -0.51, zq + 0.09), 'inchiostro', asse='Y', smussa=0.006, seg=12))
    # valvola di sicurezza in ottone e tubi che salgono alla fila
    p.append(C.cil('valvola_sic', 0.04, 0.14, (-0.3, 0.3, zc + R + 0.03), 'ottone', smussa=0.01, seg=12))
    p.append(C.box('valvola_sic_leva', (0.14, 0.02, 0.02), (-0.24, 0.3, zc + R + 0.11), 'ottone', smussa=0.004))
    _risalita('mandata', 0.25, YM, zc + R - 0.05, 'rosso_sicurezza', p)
    _risalita('ritorno', -0.25, YR, zc + R - 0.05, 'plastica_blu', p)
    for (x, y, m) in ((0.25, YM, 'rosso_sicurezza'), (-0.25, YR, 'plastica_blu')):
        p.append(C.cil(f'attacco{x}', RT * 1.6, 0.06, (x, y, zc + R - 0.01), m, seg=14, smussa=0.008))
    caldaia = C.unisci('G1_Caldaia', p, (0, 0, 0))

    # portellone (parte mobile): disco con le boccole delle cerniere, i pomoli di chiusura, la spia della fiamma,
    # il tappo di refrattario dietro e il bruciatore montato davanti (scatola rossa con il ventilatore e il motorino)
    q = []
    q.append(C.cil('portellone', R - 0.03, 0.1, (0, yp, zc), 'ferro_scuro', asse='Y', smussa=0.02, seg=32))
    q.append(C.cil('refrattario', 0.24, 0.05, (0.05, y0 + 0.02, zc - 0.08), 'cemento', asse='Y', smussa=0.012, seg=20))
    for z in (zc - 0.3, zc + 0.3):
        q.append(C.cil(f'cerniera{z}', 0.035, 0.1, (xc, yp, z), 'ferro_medio', smussa=0.006, seg=10))
        q.append(C.box_da(f'cerniera_braccio{z}', (xc - 0.12, yp - 0.025, z - 0.03), (xc - 0.02, yp + 0.025, z + 0.03), 'ferro_medio', smussa=0.008))
    for a in (45, 135, 225, 315):
        x, z = 0.46 * math.cos(math.radians(a)), zc + 0.46 * math.sin(math.radians(a))
        q.append(C.cil(f'pomolo{a}', 0.025, 0.06, (x, yp - 0.07, z), 'ferro_medio', asse='Y', seg=10))
        q.append(C.sfera(f'pomolo_testa{a}', 0.036, (x, yp - 0.1, z), 'ferro_medio', seg=10))
    q.append(C.cil('spia_ghiera', 0.06, 0.04, (-0.2, yp - 0.06, zc + 0.17), 'ferro_medio', asse='Y', smussa=0.008, seg=14))
    q.append(C.cil('spia', 0.04, 0.02, (-0.2, yp - 0.08, zc + 0.17), 'g1_fiamma', asse='Y', seg=14))
    q.append(C.cil('boccaglio', 0.09, 0.06, (0.05, yb0 - 0.03, zc - 0.08), 'ferro_medio', asse='Y', seg=14))
    q.append(C.box_da('bruciatore', (-0.13, yb1, zc - 0.3), (0.25, yb0 - 0.05, zc + 0.12), 'rosso_sicurezza', smussa=0.06, seg=3))
    q.append(C.cil('ventola', 0.15, 0.06, (0.27, (yb0 + yb1) / 2 - 0.02, zc - 0.09), 'ferro_medio', asse='X', smussa=0.012, seg=20))
    for k in range(3):
        q.append(C.box(f'griglia{k}', (0.012, 0.2, 0.025), (0.305, (yb0 + yb1) / 2 - 0.02, zc - 0.15 + k * 0.06), 'ferro_scuro', smussa=0))
    q.append(C.cil('motorino', 0.075, 0.16, (0.04, (yb0 + yb1) / 2, zc + 0.2), 'ferro_medio', smussa=0.012, seg=14))
    portellone = C.unisci('G1_Portellone', q, (xc, yp, 0))
    C.figlio(portellone, caldaia)
    return caldaia, portellone


# ---------------------------------------------------------------- accumulo e vaso d'espansione
def _serbatoio(nome, R, z0, H, mat, fasce, parti):
    """Fusto verticale con i fondi bombati, su tre gambe."""
    t = z0 + H
    prof = [(0, z0), (R * 0.55, z0 + 0.02), (R * 0.86, z0 + R * 0.12), (R, z0 + R * 0.28),
            (R, t - R * 0.28), (R * 0.86, t - R * 0.12), (R * 0.55, t - 0.02), (0, t)]
    parti.append(C.tornio(nome + '_fusto', prof, (0, 0, 0), mat, seg=32))
    for z in fasce:
        parti.append(C.cil(f'{nome}_fascia{z}', R + 0.012, 0.05, (0, 0, z), 'ferro_medio', seg=32))
    for k in range(3):
        a = math.radians(90 + 120 * k)
        x, y = R * 0.62 * math.cos(a), R * 0.62 * math.sin(a)
        parti.append(C.box_da(f'{nome}_gamba{k}', (x - 0.035, y - 0.035, 0.012), (x + 0.035, y + 0.035, z0 + 0.06), 'ferro_scuro', smussa=0.01))
        parti.append(C.box_da(f'{nome}_piede{k}', (x - 0.07, y - 0.07, 0), (x + 0.07, y + 0.07, 0.015), 'ferro_scuro', smussa=0.004))


def _accumulo():
    p = []
    R, z0, H = 0.7, 0.22, 2.08
    _serbatoio('acc', R, z0, H, 'bianco_smalto', (0.62, 1.32, 1.95), p)
    # passo d'uomo con i bulloni, targhetta, termometro
    p.append(C.cil('passo', 0.23, 0.12, (0, -R + 0.04, 0.95), 'ferro_medio', asse='Y', smussa=0.012, seg=24))
    for k in range(8):
        a = 2 * math.pi * k / 8
        p.append(C.cil(f'bullone{k}', 0.02, 0.03, (0.18 * math.cos(a), -R - 0.03, 0.95 + 0.18 * math.sin(a)), 'ferro_scuro', asse='Y', seg=8))
    p.append(C.box_da('targa', (-0.16, -R - 0.012, 1.48), (0.16, -R + 0.02, 1.66), 'targhetta', smussa=0.008))
    p.append(C.testo('targa_scritta', '2000 L', 0.08, 0.006, (0, -R - 0.016, 1.57), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.002))
    _quadrante('term', 0.07, 0.3, -R * 0.93, 1.75, p, ago=40)
    # mandata dall'alto, ritorno che entra di lato in basso e sale lungo il fianco
    _risalita('mandata', 0, YM, z0 + H - 0.08, 'rosso_sicurezza', p)
    xr = R + 0.12
    p.append(_segmento('ritorno_entrata', (R - 0.06, YR, 0.5), (xr, YR, 0.5), RT, 'plastica_blu'))
    p.append(C.cil('ritorno_flangia', RT * 1.7, 0.04, (R + 0.01, YR, 0.5), 'plastica_blu', asse='X', seg=14, smussa=0.006))
    p.append(_gomito('ritorno_curva', (xr, YR, 0.5), 'plastica_blu'))
    _risalita('ritorno', xr, YR, 0.5, 'plastica_blu', p)
    # staffa che tiene il tubo al fusto
    p.append(C.box_da('staffa', (R - 0.04, YR - 0.025, 1.5), (xr, YR + 0.025, 1.54), 'ferro_scuro', smussa=0.006))
    return C.unisci('G1_Accumulo', p, (0, 0, 0))


def _vaso():
    p = []
    R, z0, H = 0.42, 0.2, 1.15
    _serbatoio('vaso', R, z0, H, 'rosso_sicurezza', (0.55, 1.05), p)
    p.append(C.box_da('targa', (-0.12, -R - 0.012, 0.72), (0.12, -R + 0.03, 0.88), 'targhetta', smussa=0.008))
    p.append(C.testo('targa_scritta', '500 L', 0.06, 0.006, (0, -R - 0.016, 0.8), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0015))
    _risalita('attacco', 0, YR, z0 + H - 0.05, 'plastica_blu', p)
    _quadrante('mano', 0.06, 0.0, YR - RT, 1.75, p, ago=-20)
    return C.unisci('G1_VasoEspansione', p, (0, 0, 0))


# ---------------------------------------------------------------- pompe
def _pompe():
    p = []
    p.append(C.box_da('basamento', (-0.7, -0.3, 0), (0.7, 0.3, 0.12), 'ferro_scuro', smussa=0.015))
    zn = 0.33                 # asse delle bocche, che corrono lungo X
    for i, xp in enumerate((-0.34, 0.34)):
        xm, xr = xp + 0.22, xp - 0.22          # dove salgono la mandata e il ritorno
        p.append(C.box_da(f'piedistallo{i}', (xp - 0.1, -0.1, 0.12), (xp + 0.1, 0.1, 0.22), 'ferro_scuro', smussa=0.01))
        p.append(C.cil(f'chiocciola{i}', 0.15, 0.22, (xp, 0, zn), 'ferro_scuro', smussa=0.025, seg=18))
        p.append(_segmento(f'bocche{i}', (xr, 0, zn), (xm, 0, zn), RT, 'ferro_scuro'))
        for x in (xp - 0.17, xp + 0.17):
            p.append(C.cil(f'flangia{i}{x}', RT * 1.6, 0.03, (x, 0, zn), 'ferro_medio', asse='X', seg=14, smussa=0.005))
        p.append(C.cil(f'lanterna{i}', 0.08, 0.06, (xp, 0, 0.47), 'ferro_medio', seg=12))
        p.append(C.cil(f'motore{i}', 0.155, 0.34, (xp, 0, 0.67), 'verde_istituto', smussa=0.03, seg=20))
        for z in (0.6, 0.7):
            p.append(C.cil(f'aletta{i}{z}', 0.165, 0.02, (xp, 0, z), 'verde_istituto', seg=20))
        p.append(C.cil(f'copriventola{i}', 0.14, 0.08, (xp, 0, 0.88), 'ferro_medio', smussa=0.025, seg=20))
        p.append(C.box_da(f'morsettiera{i}', (xp - 0.07, -0.2, 0.6), (xp + 0.07, -0.13, 0.72), 'verde_istituto', smussa=0.015))
        # mandata: esce a destra, viene avanti e sale, con la saracinesca e il manometro
        p.append(_gomito(f'gm{i}', (xm, 0, zn), 'rosso_sicurezza'))
        p.append(_segmento(f'mandata_avanti{i}', (xm, 0, zn), (xm, YM, zn), RT, 'rosso_sicurezza'))
        p.append(_gomito(f'gm2{i}', (xm, YM, zn), 'rosso_sicurezza'))
        _risalita(f'mandata{i}', xm, YM, zn, 'rosso_sicurezza', p)
        p.append(C.cil(f'saracinesca{i}', 0.095, 0.16, (xm, YM, 1.25), 'ferro_scuro', smussa=0.015, seg=14))
        p.append(_segmento(f'stelo{i}', (xm, YM - 0.08, 1.25), (xm, YM - 0.2, 1.25), 0.014, 'ferro_medio', seg=8))
        p += _volantino(f'volantino{i}', 0.1, (xm, YM - 0.21, 1.25), '-Y')
        _quadrante(f'manometro{i}', 0.06, xm, YM - RT, 0.85, p, ago=-30 + 50 * i)
        # ritorno: entra a sinistra, da dietro, con la valvola di ritegno
        p.append(_gomito(f'gr{i}', (xr, 0, zn), 'plastica_blu'))
        p.append(_segmento(f'ritorno_dietro{i}', (xr, 0, zn), (xr, YR, zn), RT, 'plastica_blu'))
        p.append(_gomito(f'gr2{i}', (xr, YR, zn), 'plastica_blu'))
        _risalita(f'ritorno{i}', xr, YR, zn, 'plastica_blu', p)
        p.append(C.box(f'ritegno{i}', (0.15, 0.15, 0.16), (xr, YR, 1.25), 'ferro_scuro', smussa=0.03, seg=2))
    return C.unisci('G1_Pompe', p, (0, 0, 0))


# ---------------------------------------------------------------- tratto di tubazione
def _tubazione(L=2.0):
    p = []
    for y, m in ((YM, 'rosso_sicurezza'), (YR, 'plastica_blu')):
        p.append(C.cil(f'tubo{y}', RT, L, (0, y, ZT), m, asse='X', seg=14))
        for s in (-1, 1):
            p.append(C.cil(f'flangia{y}{s}', RT * 1.55, 0.03, (s * (L / 2 - 0.015), y, ZT), m, asse='X', smussa=0.006, seg=14))
        # fascetta del pendino
        p.append(C.toro(f'collare{y}', RT + 0.008, 0.01, (0, y, ZT), 'ferro_scuro', rot=(0, math.pi / 2, 0), seg=16))
    # pendino a trapezio: profilato sotto i tubi, due tiranti e le piastre al soffitto
    zp = ZT - RT - 0.02
    p.append(C.box_da('profilato', (-0.03, -0.32, zp - 0.05), (0.03, 0.32, zp), 'acciaio_zincato', smussa=0.008))
    for y in (-0.27, 0.27):
        p.append(C.cil(f'tirante{y}', 0.011, SOFFITTO - zp, (0, y, (SOFFITTO + zp) / 2), 'acciaio_zincato', seg=8))
        p.append(C.box_da(f'piastra{y}', (-0.05, y - 0.05, SOFFITTO - 0.02), (0.05, y + 0.05, SOFFITTO), 'acciaio_zincato', smussa=0.004))
        p.append(C.cil(f'dado{y}', 0.02, 0.025, (0, y, zp - 0.06), 'ferro_scuro', seg=6))
    return C.unisci('G1_Tubazione', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('G1 Centrale termica')
    caldaia, portellone = _caldaia()
    accumulo = _accumulo()
    vaso = _vaso()
    pompe = _pompe()
    tubo = _tubazione()
    radici = [caldaia, accumulo, vaso, pompe, tubo]

    # copie solo per l'anteprima: la seconda caldaia e gli altri tratti di tubo
    cont, copie = [], []
    if contorno:
        cont = C.plastico(-5.0, -1.7, 3.6, 1.0, muri=('N', 'W'), alto=3.0)
        C.collezione('Anteprima (non si esporta)')
        for o, x in ((caldaia, -2.3), (tubo, -2.0), (tubo, 0.0), (tubo, 2.0)):
            cc = _copia(o)
            cc[0].location.x = x
            copie += cc

    def posa(aperto=False):
        def f():
            caldaia.location.x = -4.05
            tubo.location.x = -4.0
            pompe.location.x = -0.75
            accumulo.location.x = 0.95
            vaso.location.x = 2.75
            portellone.rotation_euler.z = math.radians(100 if aperto else 0)
            for o in cont:                       # da davanti a sinistra il muro ovest coprirebbe la caldaia
                if o.name.startswith(('muro_W', 'zoccolo_W')):
                    o.hide_render = aperto
        return f

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont + copie, 'pezzi': {'portellone': portellone},
        'viste': [dict(nome='', azimut=26, quota=20, lente=45, posa=posa(), inquadra=radici + copie + cont, margine=0.95, lato=(1500, 1000)),
                  dict(nome='aperto', azimut=-28, quota=14, lente=50, posa=posa(True), inquadra=[caldaia, portellone], margine=0.9, lato=(1100, 1000))],
    }
