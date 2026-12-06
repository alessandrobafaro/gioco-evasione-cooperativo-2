# P2 · Biblioteca: le cose del mestiere sui tavoli e attorno (scaffali, tavoli e banco del prestito sono E3, il
# carrello dei libri E4; lo schedario dei prestiti è già nel banco E3).
#
# Oggetti per il gioco (un kit: le radici sono esportate nell'origine; nessuna parte mobile):
#   P2_LampadaLettura  lampada da tavolo «da biblioteca»: base d'ottone 0,20 × 0,13 m, stelo, paralume verde a
#                      mezzo cilindro lungo 0,30 m con la luce sotto. Alta 0,40 m. Origine al centro della base, sotto;
#                      il davanti (dove sta chi legge) verso -Y.
#   P2_Giornali        portagiornali a pavimento di legno: due fiancate, tre bastoni con i quotidiani piegati a cavallo,
#                      0,62 × 0,38 m, alto 1,10 m. Origine a terra al centro, il davanti verso -Y.
#   P2_Giornale        un quotidiano aperto e ripiegato sul tavolo, 0,40 × 0,30 m. Origine al centro della faccia di sotto.
#   P2_Mappamondo      mappamondo da terra: globo Ø 0,44 m (mari azzurri, terre verdi e sabbia) inclinato sull'asse
#                      nel meridiano d'ottone, piede di legno a tre gambe. Alto 0,92 m. Origine a terra al centro.
#   P2_TimbroPrestiti  il timbro a manico col tampone d'inchiostro aperto e il blocchetto delle schede, sul banco del
#                      prestito: 0,24 × 0,12 m. Origine al centro della faccia di sotto.
import math
import bpy
import bmesh
from mathutils import Vector
import comune as C

NOME = 'P2-biblioteca'

C.colori({
    'p2_paralume': ('#2F7A4F', 0.35, 0),
    'p2_mare': ('#5E9FD0', 0.55, 0),
    'p2_terra': ('#7FB069', 0.80, 0),
    'p2_sabbia': ('#D9C27A', 0.80, 0),
    'p2_giornale': ('#E9E4D4', 0.90, 0),
    'p2_titoli': ('#4A4E55', 0.80, 0),
})


def asta(nome, p0, p1, r, mat, seg=8):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    ob = C._oggetto(nome, C._cil(r, d.length, seg), mat, (p0 + p1) / 2, (0, 0, 0), 0, 1)
    ob.rotation_mode = 'QUATERNION'
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    return ob


def _lampada():
    p = []
    p.append(C.box('base', (0.20, 0.13, 0.03), (0, 0.01, 0.015), 'ottone', smussa=0.01, seg=2))
    p.append(C.cil('stelo', 0.008, 0.30, (0, 0.04, 0.18), 'ottone', seg=8))
    p.append(C.cil('interruttore', 0.010, 0.04, (0.03, 0.04, 0.30), 'ottone', asse='X', seg=8))
    # paralume: mezzo cilindro aperto sotto (un guscio con i due tappi), girato lungo X
    bm = bmesh.new()
    R, L, n = 0.075, 0.30, 10
    davanti, dietro = [], []
    for i in range(n + 1):
        a = math.pi * i / n
        davanti.append(bm.verts.new((-L / 2, R * math.cos(a), R * math.sin(a) * 0.75)))
        dietro.append(bm.verts.new((L / 2, R * math.cos(a), R * math.sin(a) * 0.75)))
    for i in range(n):
        bm.faces.new((davanti[i], dietro[i], dietro[i + 1], davanti[i + 1]))
    bm.faces.new(davanti)
    bm.faces.new(list(reversed(dietro)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.004)
    p.append(C._oggetto('paralume', bm, 'p2_paralume', (0, -0.01, 0.33), (0, 0, 0), 0, 1))
    p.append(C.box('luce', (0.26, 0.10, 0.006), (0, -0.01, 0.333), 'luce_gialla', smussa=0))
    return C.unisci('P2_LampadaLettura', p)


def _giornale_piegato(nome, x, y, z, mat_titolo, giro=0.0):
    """Un quotidiano piegato a cavallo di un bastone: due falde e la testata."""
    p = []
    for s in (-1, 1):
        p.append(C.box(f'{nome}falda{s}', (0.27, 0.008, 0.30), (x, y + 0.016 * s, z - 0.15), 'p2_giornale', smussa=0.002, seg=1,
                       rot=(math.radians(3 * s), 0, math.radians(giro))))
    p.append(C.box(f'{nome}testata', (0.20, 0.004, 0.035), (x, y - 0.0235, z - 0.05), mat_titolo, smussa=0,
                   rot=(math.radians(-3), 0, math.radians(giro))))
    return p


def _giornali():
    p = []
    W, D, H = 0.62, 0.38, 1.10
    for s in (-1, 1):
        x = (W / 2 - 0.015) * s
        p.append(C.box(f'fianco{s}', (0.03, D, 0.05), (x, 0, 0.025), 'legno_scuro', smussa=0.008, seg=1))
        p.append(C.box(f'ritto{s}', (0.03, 0.04, H), (x, 0, H / 2), 'legno_scuro', smussa=0.008, seg=1))
    p.append(C.box('ripiano', (W - 0.06, D - 0.06, 0.018), (0, 0, 0.12), 'legno_chiaro', smussa=0.004, seg=1))
    for i, z in enumerate((0.62, 0.84, 1.06)):
        yb = (-0.12, 0.0, 0.12)[i]               # i bastoni scalati: davanti il più basso, dietro il più alto
        p.append(C.cil(f'bastone{i}', 0.011, W - 0.03, (0, yb, z), 'legno_chiaro', asse='X', seg=8))
        p += _giornale_piegato(f'g{i}', (-0.14, -0.14, 0.05)[i], yb, z - 0.012, ('p2_titoli', 'rosso_sicurezza', 'p2_titoli')[i], (2, -3, 1)[i])
        if i < 2:
            p += _giornale_piegato(f'h{i}', (0.145, 0.145)[i], yb, z - 0.012, ('rosso_sicurezza', 'p2_titoli')[i], (-2, 3)[i])
    # riviste sul ripiano
    # una accanto all'altra (sovrapposte sullo stesso piano si contenderebbero i pixel)
    p.append(C.box('rivista1', (0.24, 0.30, 0.012), (-0.13, 0, 0.135), 'cartella_azzurra', smussa=0.002, seg=1, rot=(0, 0, math.radians(4))))
    p.append(C.box('rivista2', (0.21, 0.28, 0.012), (0.14, 0.01, 0.135), 'arancio', smussa=0.002, seg=1, rot=(0, 0, math.radians(-6))))
    return C.unisci('P2_Giornali', p)


def _giornale():
    p = []
    p.append(C.box('foglio', (0.40, 0.30, 0.004), (0, 0, 0.002), 'p2_giornale', smussa=0.001, seg=1))
    p.append(C.box('piega', (0.40, 0.14, 0.004), (0, 0.075, 0.006), 'p2_giornale', smussa=0.001, seg=1))
    p.append(C.box('testata', (0.30, 0.04, 0.0035), (0, 0.11, 0.0098), 'p2_titoli', smussa=0))
    for k in range(3):
        p.append(C.box(f'colonna{k}', (0.10, 0.10, 0.0035), (-0.13 + 0.13 * k, -0.07, 0.0058), 'p2_titoli' if k == 1 else 'carta', smussa=0))
    return C.unisci('P2_Giornale', p)


def _mappamondo():
    p = []
    R = 0.22
    zc = 0.70
    # piede: tre gambe e il fusto, il perno d'ottone
    for k in range(3):
        a = math.radians(90 + 120 * k)
        p.append(asta(f'gamba{k}', (0, 0, 0.34), (0.20 * math.cos(a), 0.20 * math.sin(a), 0.0), 0.016, 'legno_scuro', seg=8))
        p.append(C.cil(f'piedino{k}', 0.022, 0.02, (0.20 * math.cos(a), 0.20 * math.sin(a), 0.01), 'legno_scuro', seg=8))
    p.append(C.cil('fusto', 0.03, 0.12, (0, 0, 0.38), 'legno_scuro', seg=10))
    p.append(C.cil('perno', 0.012, 0.05, (0, 0, 0.46), 'ottone', seg=8))
    # meridiano: anello d'ottone inclinato come l'asse (23,5°)
    inc = math.radians(23.5)
    p.append(C._oggetto('meridiano', C._toro(R + 0.02, 0.008, 24, 5), 'ottone', (0, 0, zc), (math.pi / 2, inc, 0), 0, 1))
    # globo: una sfera sola, le facce delle terre con un altro colore (niente pezzi sovrapposti)
    terre = (((-0.35, 0.75), 0.55, 1), ((0.35, 0.25), 0.45, 2), ((0.5, -0.35), 0.40, 1), ((2.2, 0.55), 0.62, 1),
             ((1.6, 0.15), 0.35, 2), ((-1.7, 0.6), 0.5, 1), ((-1.3, -0.5), 0.38, 1), ((2.55, -0.45), 0.30, 2))
    asse = Vector((math.sin(inc), 0, math.cos(inc)))
    bm = C._sfera(R, 22, 14)
    for f in bm.faces:
        d = f.calc_center_median().normalized()
        # coordinate geografiche rispetto all'asse inclinato
        lat = math.asin(max(-1.0, min(1.0, d.dot(asse))))
        e = (d - asse * d.dot(asse))
        lon = math.atan2(e.y, e.x * math.cos(inc) - e.z * math.sin(inc)) if e.length > 1e-6 else 0.0
        for (lo, la), r, m in terre:
            dist = math.acos(max(-1.0, min(1.0, math.sin(lat) * math.sin(la) + math.cos(lat) * math.cos(la) * math.cos(lon - lo))))
            if dist < r * (0.8 + 0.25 * math.sin(5 * lon + 3 * lat)):
                f.material_index = m
                break
    globo = C._oggetto('globo', bm, 'p2_mare', (0, 0, zc), (0, 0, 0), 0, 1)
    globo.data.materials.append(C.materiale('p2_terra'))
    globo.data.materials.append(C.materiale('p2_sabbia'))
    p.append(globo)
    return C.unisci('P2_Mappamondo', p)


def _timbro():
    p = []
    # tampone aperto
    p.append(C.box('tampone', (0.11, 0.07, 0.014), (-0.06, 0.0, 0.007), 'plastica_nera', smussa=0.004, seg=1))
    p.append(C.box('inchiostro', (0.095, 0.055, 0.004), (-0.06, 0.0, 0.0145), 'cartella_rossa', smussa=0))
    p.append(C.box('coperchio', (0.11, 0.008, 0.07), (-0.06, 0.038, 0.045), 'plastica_nera', smussa=0.003, seg=1, rot=(math.radians(-10), 0, 0)))
    # timbro a manico
    p.append(C.box('piede', (0.06, 0.035, 0.022), (0.04, -0.015, 0.011), 'legno_chiaro', smussa=0.004, seg=1))
    p.append(C.cil('collo', 0.008, 0.035, (0.04, -0.015, 0.04), 'legno_scuro', seg=8))
    p.append(C.sfera('pomo', 0.018, (0.04, -0.015, 0.066), 'legno_scuro', seg=10, scala=(1, 1, 0.8)))
    # blocchetto di schede
    p.append(C.box('schede', (0.075, 0.105, 0.016), (0.095, 0.015, 0.008), 'carta', smussa=0.002, seg=1, rot=(0, 0, math.radians(8))))
    return C.unisci('P2_TimbroPrestiti', p)


def costruisci(contorno=True):
    C.collezione('P2 Biblioteca')
    radici = [_lampada(), _giornali(), _giornale(), _mappamondo(), _timbro()]
    lampada, giornali, giornale, mappamondo, timbro = radici
    cont = []
    if contorno:
        cont = C.plastico(-1.5, -1.0, 1.5, 0.0, muri=('N',), alto=1.6)
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('tavolo', (-0.15, -0.95, 0.70), (1.45, -0.35, 0.75), 'legno_chiaro', smussa=0.01))
        C.collezione('P2 Biblioteca')

    def posa():
        giornali.location = (-1.0, -0.25, 0)
        mappamondo.location = (-0.35, -0.45, 0)
        lampada.location = (0.25, -0.45, 0.75)
        giornale.location = (0.8, -0.7, 0.75)
        giornale.rotation_euler.z = math.radians(-15)
        timbro.location = (1.2, -0.6, 0.75)
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [dict(nome='', azimut=22, quota=20, lente=45, posa=posa, inquadra=radici, margine=0.9, lato=(1300, 900))],
    }
