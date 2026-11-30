# G7 · Gruppo elettrogeno diesel e cisterna del gasolio (sotterraneo, locale 8,40 × 10,00 m, h 3,00 m).
# In pianta: gruppo 4,00 × 1,80 m, cisterna Ø 2,00 m, un tubo fra le due. Il gruppo parte da solo quando manca la corrente
# e va fermato (fungo rosso d'emergenza sul quadretto) prima di staccare il quadro generale; la valvola sotto la
# cisterna chiude il gasolio a mano.
#
# Oggetti per il gioco (due radici, a terra, origine al centro dell'ingombro, davanti verso -Y):
#   G7_Gruppo       motore diesel giallo con radiatore (verso -X), alternatore (verso +X), quadretto di comando,
#                   marmitta appesa al soffitto; 4,00 × 1,50 m, h 3,00 m con il tubo di scarico.
#     G7_Sportello  figlio del gruppo: lo sportello del quadretto di comando, con il display, gli strumenti, le spie,
#                   la chiave d'avviamento e il fungo d'emergenza (tutti fusi nello sportello). Perno sull'asse delle
#                   cerniere, a sinistra (x = 0,894, y = -0,544), verticale. Ruota su Z da 0° (chiuso) a -110° (aperto:
#                   il bordo destro viene avanti). Dentro: piastra arancio con gli interruttori, il controllore e la
#                   morsettiera.
#   G7_Cisterna     cisterna verticale Ø 1,90 m, h 2,30 m, su un basamento di cemento; il tubo del gasolio esce
#                   davanti in basso, passa dalla valvola e scende nel pavimento.
#   G7_Volantino    figlio della cisterna: il volantino rosso della valvola, perno sull'asse dello stelo (lungo Y,
#                   guarda verso -Y). Ruota su Y; chiudere = due giri in senso orario visto da davanti (0° → +720°).
import math
import bpy
from mathutils import Vector, Matrix
import comune as C

NOME = 'G7-gruppo-elettrogeno'
SOFFITTO = 3.0
RC, HC = 0.95, 2.1               # cisterna
ZU = 0.5                         # quota del tubo d'uscita del gasolio
YV = -RC - 0.3                   # piano del tubo con la valvola
XV = -0.25                       # valvola
YW = YV - 0.24                   # volantino
QX, QY = 1.25, -0.42             # quadretto di comando del gruppo (centro in pianta, senza lo sportello)

C.colori({
    'g7_verde_cisterna': ('#5D7F4E', 0.55, 0),
    'g7_radiatore': ('#4A5059', 0.50, 0),
})


# ---------------------------------------------------------------- attrezzi di questo file
def _segmento(nome, a, b, r, mat, seg=12):
    a, b = Vector(a), Vector(b)
    d = b - a
    asse = 'XYZ'[max(range(3), key=lambda i: abs(d[i]))]
    return C.cil(nome, r, d.length, tuple((a + b) / 2), mat, asse=asse, seg=seg)


def _volantino(nome, R, centro, mat='rosso_sicurezza'):
    """Volantino a tre razze che guarda verso -Y (asse Y)."""
    q = [C.toro(nome + '_anello', R, R * 0.14, (0, 0, 0), mat, seg=22),
         C.cil(nome + '_mozzo', R * 0.24, R * 0.4, (0, 0, 0), mat, seg=10, smussa=0.005)]
    for k in range(3):
        a = math.pi / 2 + k * 2 * math.pi / 3
        q.append(C.box(f'{nome}_razza{k}', (R, R * 0.15, R * 0.11), (R / 2 * math.cos(a), R / 2 * math.sin(a), 0), mat, smussa=0, rot=(0, 0, a)))
    q.append(C.cil(nome + '_pomolo', R * 0.11, R * 0.45, (R, 0, R * 0.25), 'inchiostro', seg=8, smussa=0.004))
    bpy.context.view_layer.update()
    M = Matrix.Translation(Vector(centro)) @ Matrix.Rotation(math.pi / 2, 4, 'X')
    for o in q:
        o.matrix_world = M @ o.matrix_world
    return q


def _quadrante(nome, r, x, y, z, p, ago=-30):
    p.append(C.cil(nome + '_cassa', r, 0.025, (x, y - 0.0125, z), 'inchiostro', asse='Y', smussa=0.005, seg=14))
    p.append(C.cil(nome + '_faccia', r * 0.8, 0.005, (x, y - 0.027, z), 'bianco_smalto', asse='Y', seg=14))
    a = math.radians(ago + 90)
    p.append(C.box(nome + '_ago', (r * 0.75, 0.004, r * 0.13), (x + r * 0.28 * math.cos(a), y - 0.031, z + r * 0.28 * math.sin(a)), 'rosso_sicurezza', smussa=0, rot=(0, -a, 0)))


# ---------------------------------------------------------------- gruppo elettrogeno
def _gruppo():
    p = []
    L, W = 4.0, 1.5
    # basamento: due longheroni, traversi e supporti antivibranti
    for y in (-W / 2 + 0.08, W / 2 - 0.08):
        p.append(C.box_da(f'longherone{y}', (-L / 2, y - 0.08, 0), (L / 2, y + 0.08, 0.2), 'ferro_scuro', smussa=0.012))
    for x in (-L / 2 + 0.1, -0.6, 0.6, L / 2 - 0.1):
        p.append(C.box_da(f'traverso{x}', (x - 0.06, -W / 2 + 0.1, 0.04), (x + 0.06, W / 2 - 0.1, 0.18), 'ferro_scuro', smussa=0.01))
    for x in (-1.2, 0.2, 1.3):
        for y in (-0.42, 0.42):
            p.append(C.cil(f'antivibrante{x}{y}', 0.07, 0.08, (x, y, 0.24), 'gomma_nera', seg=12, smussa=0.012))
    p.append(C.box_da('vasca', (-1.75, -0.55, 0.2), (1.85, 0.55, 0.26), 'ferro_scuro', smussa=0.01))
    # radiatore verso -X con la griglia, il tappo e la ventola
    xr = -1.75
    p.append(C.box_da('radiatore', (xr - 0.18, -0.68, 0.26), (xr + 0.08, 0.68, 1.85), 'g7_radiatore', smussa=0.025, seg=2))
    for k in range(11):
        z = 0.42 + k * 0.12
        p.append(C.box_da(f'alette{k}', (xr - 0.19, -0.58, z), (xr - 0.17, 0.58, z + 0.05), 'ferro_medio', smussa=0))
    p.append(C.box_da('vaschetta', (xr - 0.16, -0.5, 1.85), (xr + 0.06, 0.5, 1.97), 'giallo_sicurezza', smussa=0.02))
    p.append(C.cil('tappo_radiatore', 0.06, 0.06, (xr - 0.05, 0, 2.0), 'ferro_medio', seg=12, smussa=0.01))
    p.append(C.cil('convogliatore', 0.6, 0.18, (xr + 0.17, 0, 1.0), 'giallo_sicurezza', asse='X', smussa=0.02, seg=24))
    p.append(C.toro('griglia_ventola', 0.5, 0.02, (xr + 0.27, 0, 1.0), 'ferro_scuro', rot=(0, math.pi / 2, 0), seg=18))
    p.append(C.toro('griglia_ventola2', 0.3, 0.018, (xr + 0.27, 0, 1.0), 'ferro_scuro', rot=(0, math.pi / 2, 0), seg=14))
    # motore: coppa, blocco, testate con i coperchi delle punterie, filtro dell'aria
    x0, x1 = -1.4, 0.45
    p.append(C.box_da('coppa', (x0 + 0.1, -0.32, 0.26), (x1 - 0.1, 0.32, 0.5), 'giallo_sicurezza', smussa=0.03, seg=2))
    p.append(C.box_da('blocco', (x0, -0.45, 0.48), (x1, 0.45, 1.2), 'giallo_sicurezza', smussa=0.04, seg=3))
    for k in range(6):
        x = x0 + 0.18 + k * (x1 - x0 - 0.36) / 5
        p.append(C.box_da(f'nervatura{k}', (x - 0.03, -0.47, 0.6), (x + 0.03, -0.44, 1.1), 'giallo_sicurezza', smussa=0.01, seg=1))
    for s in (-1, 1):
        p.append(C.box_da(f'testata{s}', (x0 + 0.05, s * 0.3 - 0.17, 1.2), (x1 - 0.05, s * 0.3 + 0.17, 1.36), 'giallo_sicurezza', smussa=0.03, seg=2))
        p.append(C.box_da(f'punterie{s}', (x0 + 0.1, s * 0.3 - 0.13, 1.36), (x1 - 0.1, s * 0.3 + 0.13, 1.47), 'rosso_sicurezza', smussa=0.04, seg=2))
        for k in range(3):
            x = x0 + 0.35 + k * 0.55
            p.append(C.cil(f'tappo_punterie{s}{k}', 0.025, 0.03, (x, s * 0.3, 1.485), 'ferro_medio', seg=8))
    p.append(C.cil('filtro_aria', 0.17, 0.62, (-0.05, -0.1, 1.72), 'ferro_scuro', asse='Y', smussa=0.03, seg=20))
    p.append(C.cil('filtro_coperchio', 0.18, 0.05, (-0.05, -0.43, 1.72), 'ferro_medio', asse='Y', smussa=0.012, seg=20))
    p.append(C.tubo('filtro_tubo', [(-0.05, 0.15, 1.6), (-0.1, 0.3, 1.5), (-0.4, 0.33, 1.4)], 0.07, 'gomma_nera', seg=10))
    for x in (-0.6, 0.5):
        p.append(_segmento(f'filtro_staffa{x}', (-0.05 + x * 0.2, -0.1, 1.47), (-0.05 + x * 0.2, -0.1, 1.56), 0.03, 'ferro_scuro', seg=8))
    # pulegge e cinghia davanti al motore
    for (y, z, r) in ((0, 0.62, 0.15), (0, 1.0, 0.11), (-0.28, 0.95, 0.08)):
        p.append(C.cil(f'puleggia{y}{z}', r, 0.06, (x0 - 0.04, y, z), 'ferro_medio', asse='X', smussa=0.01, seg=18))
    p.append(C.box('cinghia', (0.04, 0.05, 0.42), (x0 - 0.04, -0.02, 0.81), 'gomma_nera', smussa=0.012, rot=(math.radians(8), 0, 0)))
    # alternatore verso +X con le prese d'aria e la scatola dei morsetti
    xa0, xa1 = x1 + 0.05, 1.75
    p.append(C.cil('campana', 0.48, 0.16, (xa0 + 0.08, 0, 0.83), 'giallo_sicurezza', asse='X', smussa=0.02, seg=28))
    p.append(C.cil('alternatore', 0.52, xa1 - xa0 - 0.16, ((xa0 + xa1 + 0.16) / 2, 0, 0.83), 'giallo_sicurezza', asse='X', smussa=0.04, seg=28))
    p.append(C.cil('griglia_alt', 0.53, 0.18, (xa1 - 0.18, 0, 0.83), 'ferro_scuro', asse='X', seg=28))
    for k in range(5):
        p.append(C.box_da(f'presa_alt{k}', (xa1 - 0.26 + k * 0.0, -0.535, 0.62 + k * 0.1), (xa1 - 0.1, -0.5, 0.66 + k * 0.1), 'ferro_medio', smussa=0))
    p.append(C.box_da('piede_alt', (xa0 + 0.2, -0.4, 0.26), (xa1 - 0.1, 0.4, 0.45), 'giallo_sicurezza', smussa=0.02))
    p.append(C.box_da('morsettiera', (0.95, -0.3, 1.3), (1.55, 0.3, 1.58), 'giallo_sicurezza', smussa=0.03, seg=2))
    for k, y in enumerate((-0.15, 0, 0.15)):
        p.append(C.tubo(f'cavo{k}', [(1.3, y + 0.3, 1.45), (1.45, 0.75, 1.3), (1.6, 0.85, 0.6), (1.62, 0.86, 0.0)], 0.035, 'gomma_nera', seg=8))
    # quadretto di comando sul davanti dell'alternatore: cassetta vuota fatta di pannelli (lo sportello con i comandi
    # è a parte), dentro la piastra arancio con gli interruttori, il controllore e la morsettiera
    xq, yq = QX, QY
    for x in (xq - 0.25, xq + 0.25):
        p.append(_segmento(f'palo{x}', (x, yq + 0.12, 1.3), (x, yq + 0.12, 1.62), 0.025, 'ferro_scuro', seg=8))
    x0, x1, y0, y1, z0, z1, t = xq - 0.36, xq + 0.36, yq - 0.1, yq + 0.16, 1.6, 2.1, 0.02
    p.append(C.box_da('quadretto_retro', (x0, y1 - t, z0), (x1, y1, z1), 'ferro_scuro', smussa=0.012))
    p.append(C.box_da('quadretto_cielo', (x0, y0, z1 - t), (x1, y1, z1), 'ferro_scuro', smussa=0.012))
    p.append(C.box_da('quadretto_fondo', (x0, y0, z0), (x1, y1, z0 + t), 'ferro_scuro', smussa=0.012))
    for x in (x0, x1 - t):
        p.append(C.box_da(f'quadretto_fianco{x}', (x, y0, z0), (x + t, y1, z1), 'ferro_scuro', smussa=0.012))
    yp = y1 - t - 0.008
    p.append(C.box_da('quadretto_piastra', (x0 + 0.04, yp, z0 + 0.04), (x1 - 0.04, y1 - t, z1 - 0.04), 'arancio', smussa=0.004))
    p.append(C.box_da('quadretto_guida', (x0 + 0.06, yp - 0.008, 1.94), (x0 + 0.38, yp, 1.98), 'ferro_medio', smussa=0))
    for k in range(5):
        x = x0 + 0.09 + k * 0.06
        p.append(C.box_da(f'quadretto_interr{k}', (x - 0.025, yp - 0.075, 1.91), (x + 0.025, yp - 0.008, 2.01), 'plastica_bianca', smussa=0.004, seg=1))
        p.append(C.box_da(f'quadretto_levetta{k}', (x - 0.01, yp - 0.09, 1.96), (x + 0.01, yp - 0.075, 1.985), 'plastica_blu' if k else 'rosso_sicurezza', smussa=0))
    p.append(C.box_da('quadretto_controllore', (x0 + 0.44, yp - 0.09, 1.82), (x1 - 0.06, yp, 2.02), 'plastica_nera', smussa=0.01))
    p.append(C.box_da('quadretto_canalina', (x0 + 0.06, yp - 0.06, 1.74), (x1 - 0.06, yp, 1.8), 'plastica_grigia', smussa=0.006))
    for k in range(14):
        x = x0 + 0.08 + k * 0.04
        p.append(C.box_da(f'quadretto_morsetto{k}', (x - 0.016, yp - 0.05, 1.65), (x + 0.016, yp, 1.72), 'plastica_grigia' if k % 5 else 'giallo_sicurezza', smussa=0, seg=1))
    # batteria sul basamento
    p.append(C.box_da('batteria', (0.7, -0.74, 0.2), (1.12, -0.5, 0.45), 'plastica_nera', smussa=0.015))
    for x, m in ((0.78, 'rosso_sicurezza'), (1.04, 'inchiostro')):
        p.append(C.cil(f'polo{x}', 0.022, 0.04, (x, -0.62, 0.47), m, seg=10))
    # scarico: collettore dietro, tubo che sale alla marmitta appesa al soffitto
    xs = -0.9
    p.append(C.box_da('collettore', (x0 + 0.15, 0.45, 0.95), (x1 - 0.15, 0.55, 1.1), 'ruggine', smussa=0.02))
    p.append(C.cil('turbina', 0.16, 0.16, (xs, 0.6, 1.25), 'ruggine', smussa=0.02, seg=16))
    p.append(_segmento('scarico_su', (xs, 0.6, 1.3), (xs, 0.6, 2.25), 0.085, 'ruggine', seg=14))
    p.append(C.cil('soffietto', 0.1, 0.18, (xs, 0.6, 1.55), 'acciaio_zincato', seg=14))
    for z in (1.5, 1.6):
        p.append(C.cil(f'soffietto{z}', 0.108, 0.025, (xs, 0.6, z), 'acciaio_zincato', seg=14))
    p.append(C.sfera('curva_scarico', 0.1, (xs, 0.6, 2.4), 'ruggine', seg=12))
    p.append(C.cil('marmitta', 0.26, 1.3, (xs + 0.75, 0.6, 2.4), 'acciaio_zincato', asse='X', smussa=0.05, seg=22))
    for x in (xs + 0.3, xs + 1.2):
        p.append(C.cil(f'fascia{x}', 0.27, 0.05, (x, 0.6, 2.4), 'ferro_scuro', asse='X', seg=22))
        p.append(_segmento(f'pendino{x}', (x, 0.6, 2.66), (x, 0.6, SOFFITTO), 0.015, 'ferro_scuro', seg=6))
    p.append(_segmento('scarico_fuori', (xs + 1.4, 0.6, 2.4), (xs + 1.7, 0.6, 2.4), 0.08, 'ruggine', seg=14))
    p.append(C.sfera('curva_fuori', 0.095, (xs + 1.7, 0.6, 2.4), 'ruggine', seg=12))
    p.append(_segmento('scarico_soffitto', (xs + 1.7, 0.6, 2.4), (xs + 1.7, 0.6, SOFFITTO), 0.08, 'ruggine', seg=14))
    p.append(C.cil('rosone', 0.14, 0.02, (xs + 1.7, 0.6, SOFFITTO - 0.01), 'ferro_scuro', seg=14))
    # targa
    p.append(C.box_da('targa', (-0.85, -0.475, 0.75), (-0.35, -0.45, 0.92), 'targhetta', smussa=0.008))
    p.append(C.testo('targa_scritta', '500 kVA', 0.07, 0.004, (-0.6, -0.477, 0.835), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.0015))
    gruppo = C.unisci('G7_Gruppo', p, (0, 0, 0))

    # sportello del quadretto con i comandi: display, contagiri, termometro, spie, chiave d'avviamento, fungo
    q = []
    yf = yq - 0.12
    q.append(C.box_da('sportello', (x0, yf, z0), (x1, y0, z1), 'ferro_scuro', smussa=0.012))
    for z in (1.68, 2.02):
        q.append(C.cil(f'cerniera{z}', 0.012, 0.07, (x0 + 0.004, yf - 0.004, z), 'ferro_medio', seg=8))
    q.append(C.cil('serratura', 0.014, 0.012, (x1 - 0.04, yf - 0.006, 1.85), 'ferro_medio', asse='Y', seg=10))
    q.append(C.box_da('display', (xq - 0.28, yf - 0.006, 1.9), (xq + 0.02, yf, 2.03), 'schermo_acceso', smussa=0))
    _quadrante('contagiri', 0.06, xq + 0.12, yf, 1.96, q, ago=-40)
    _quadrante('temperatura', 0.06, xq + 0.27, yf, 1.96, q, ago=25)
    for k, m in enumerate(('led_verde', 'luce_gialla', 'led_rosso')):
        q.append(C.sfera(f'spia{k}', 0.018, (xq - 0.25 + k * 0.07, yf - 0.006, 1.8), m, seg=10))
    q.append(C.cil('chiave_blocco', 0.03, 0.02, (xq + 0.02, yf - 0.01, 1.78), 'ferro_medio', asse='Y', seg=12))
    q.append(C.box('chiave', (0.015, 0.03, 0.05), (xq + 0.02, yf - 0.03, 1.79), 'ottone', smussa=0.004))
    q.append(C.box_da('fungo_anello', (xq + 0.12, yf - 0.012, 1.66), (xq + 0.3, yf, 1.84), 'giallo_sicurezza', smussa=0.012))
    q.append(C.cil('fungo_gambo', 0.03, 0.04, (xq + 0.21, yf - 0.03, 1.75), 'rosso_sicurezza', asse='Y', seg=12))
    q.append(C.sfera('fungo', 0.065, (xq + 0.21, yf - 0.06, 1.75), 'rosso_sicurezza', seg=16, scala=(1, 0.55, 1)))
    sportello = C.unisci('G7_Sportello', q, (x0 + 0.004, yf - 0.004, 0))
    C.figlio(sportello, gruppo)
    return gruppo, sportello


# ---------------------------------------------------------------- cisterna del gasolio
def _cisterna():
    p = []
    zb = 0.15
    p.append(C.box_da('basamento', (-RC - 0.12, -RC - 0.12, 0), (RC + 0.12, RC + 0.12, zb), 'cemento', smussa=0.02))
    for k in range(4):
        a = math.radians(45 + 90 * k)
        x, y = RC * 0.7 * math.cos(a), RC * 0.7 * math.sin(a)
        p.append(C.box_da(f'piede{k}', (x - 0.06, y - 0.06, zb), (x + 0.06, y + 0.06, zb + 0.18), 'ferro_scuro', smussa=0.01))
    z0, t = zb + 0.15, zb + 0.15 + HC
    prof = [(0, z0), (RC * 0.7, z0 + 0.01), (RC * 0.93, z0 + 0.05), (RC, z0 + 0.14), (RC, t - 0.14), (RC * 0.93, t - 0.05), (RC * 0.7, t - 0.01), (0, t + 0.04)]
    p.append(C.tornio('fusto', prof, (0, 0, 0), 'g7_verde_cisterna', seg=36))
    for z in (z0 + 0.6, t - 0.6):
        p.append(C.cil(f'fascia{z}', RC + 0.012, 0.05, (0, 0, z), 'ferro_scuro', seg=36))
    # passo d'uomo, sfiato a collo d'oca, bocchettone di carico, indicatore di livello
    p.append(C.cil('passo', 0.3, 0.12, (0, 0.1, t + 0.06), 'g7_verde_cisterna', smussa=0.015, seg=20))
    p.append(C.cil('passo_coperchio', 0.33, 0.04, (0, 0.1, t + 0.14), 'ferro_scuro', smussa=0.01, seg=20))
    for k in range(8):
        a = 2 * math.pi * k / 8
        p.append(C.cil(f'bullone{k}', 0.02, 0.03, (0.28 * math.cos(a), 0.1 + 0.28 * math.sin(a), t + 0.17), 'ferro_medio', seg=6))
    p.append(_segmento('sfiato', (0.55, 0.45, t - 0.1), (0.55, 0.45, t + 0.45), 0.035, 'ferro_scuro', seg=10))
    p.append(C.tubo('sfiato_curva', [(0.55, 0.45, t + 0.45), (0.55, 0.38, t + 0.55), (0.55, 0.3, t + 0.45)], 0.035, 'ferro_scuro', seg=8))
    p.append(_segmento('carico', (-0.5, 0.35, t - 0.1), (-0.5, 0.35, t + 0.22), 0.05, 'ferro_scuro', seg=12))
    p.append(C.cil('carico_tappo', 0.07, 0.06, (-0.5, 0.35, t + 0.24), 'rosso_sicurezza', smussa=0.012, seg=12))
    p.append(C.cil('livello', 0.1, 0.08, (-0.45, -0.4, t + 0.02), 'ferro_scuro', smussa=0.01, seg=16))
    p.append(C.cil('livello_vetro', 0.08, 0.01, (-0.45, -0.4, t + 0.065), 'bianco_smalto', seg=16))
    p.append(C.box('livello_ago', (0.11, 0.012, 0.005), (-0.43, -0.39, t + 0.072), 'rosso_sicurezza', smussa=0, rot=(0, 0, 0.5)))
    # cartello GASOLIO e etichetta di pericolo (fiamma generica)
    yc = -RC + 0.03
    p.append(C.box_da('cartello', (-0.42, yc - 0.035, 1.42), (0.42, yc + 0.02, 1.68), 'rosso_sicurezza', smussa=0.012))
    p.append(C.testo('cartello_scritta', 'GASOLIO', 0.15, 0.006, (0, yc - 0.038, 1.55), (math.pi / 2, 0, 0), 'bianco_smalto', grassetto=0.004))
    p.append(C.box_da('pericolo', (-0.13, yc - 0.035, 0.98), (0.13, yc + 0.02, 1.24), 'bianco_smalto', smussa=0.008, seg=1))
    p.append(C.box('pericolo_rombo', (0.17, 0.01, 0.17), (0, yc - 0.038, 1.11), 'rosso_sicurezza', smussa=0, rot=(0, math.radians(45), 0)))
    p.append(C.box('pericolo_dentro', (0.13, 0.01, 0.13), (0, yc - 0.042, 1.11), 'bianco_smalto', smussa=0, rot=(0, math.radians(45), 0)))
    p.append(C.sfera('fiamma', 0.035, (0, yc - 0.048, 1.1), 'inchiostro', seg=10, scala=(0.8, 0.3, 1.4)))
    # tubo del gasolio: esce davanti in basso, va avanti, passa dalla valvola e scende nel pavimento
    r = 0.035
    p.append(C.cil('uscita_flangia', 0.07, 0.04, (0, -RC + 0.01, ZU), 'ferro_scuro', asse='Y', smussa=0.008, seg=14))
    p.append(_segmento('uscita', (0, -RC + 0.02, ZU), (0, YV, ZU), r, 'ferro_scuro'))
    p.append(C.sfera('curva1', r * 1.35, (0, YV, ZU), 'ferro_scuro', seg=12))
    xg = -0.75
    p.append(_segmento('verso_gruppo', (0, YV, ZU), (xg, YV, ZU), r, 'ferro_scuro'))
    p.append(C.sfera('curva2', r * 1.35, (xg, YV, ZU), 'ferro_scuro', seg=12))
    p.append(_segmento('giu', (xg, YV, ZU), (xg, YV, 0), r, 'ferro_scuro'))
    p.append(C.cil('rosone', 0.07, 0.015, (xg, YV, 0.0075), 'ferro_medio', seg=12))
    p.append(_segmento('staffa', (xg, YV, 0.25), (xg, YV + 0.25, 0.25), 0.015, 'ferro_scuro', seg=6))
    # valvola: corpo, castello e stelo verso il davanti
    p.append(C.cil('valvola_corpo', 0.075, 0.18, (XV, YV, ZU), 'ottone', asse='X', smussa=0.015, seg=16))
    for s in (-1, 1):
        p.append(C.cil(f'valvola_dado{s}', 0.055, 0.04, (XV + s * 0.11, YV, ZU), 'ottone', asse='X', seg=6))
    p.append(_segmento('valvola_castello', (XV, YV - 0.05, ZU), (XV, YV - 0.15, ZU), 0.045, 'ottone', seg=12))
    p.append(C.cil('valvola_premistoppa', 0.03, 0.04, (XV, YV - 0.17, ZU), 'ottone', asse='Y', seg=6))
    p.append(_segmento('valvola_stelo', (XV, YV - 0.18, ZU), (XV, YW + 0.01, ZU), 0.012, 'ferro_medio', seg=8))
    p.append(C.box_da('valvola_targhetta', (XV - 0.07, YV - 0.006, ZU + 0.11), (XV + 0.07, YV + 0.004, ZU + 0.17), 'giallo_sicurezza', smussa=0.004))
    cisterna = C.unisci('G7_Cisterna', p, (0, 0, 0))

    vol = C.unisci('G7_Volantino', _volantino('volantino', 0.13, (XV, YW, ZU)), (XV, YW, ZU))
    C.figlio(vol, cisterna)
    return cisterna, vol


def costruisci(contorno=True):
    C.collezione('G7 Gruppo elettrogeno')
    gruppo, sportello = _gruppo()
    cisterna, vol = _cisterna()

    cont = []
    if contorno:
        cont = C.plastico(-2.7, -2.2, 4.35, 1.25, muri=('N', 'W'), alto=3.0)
        # solo per inquadrare da vicino il quadretto aperto: una scatola invisibile attorno
        C.collezione('Anteprima (non si esporta)')
        riquadro = C.box_da('riquadro_quadretto', (QX - 0.75, QY - 0.75, 1.25), (QX + 0.55, QY + 0.2, 2.25), 'pavimento', smussa=0)
        riquadro.hide_render = True
        cont.append(riquadro)
        centro = riquadro.location.copy()

    def posa(aperto=False):
        def f():
            gruppo.location = (-0.45, 0.2, 0)
            cisterna.location = (3.15, 0.1, 0)
            sportello.rotation_euler.z = math.radians(-110 if aperto else 0)
            if contorno:
                riquadro.location = centro + gruppo.location
        return f

    tutti = [gruppo, cisterna, vol, sportello]
    return {
        'nome': NOME, 'radici': [gruppo, cisterna], 'contorno': cont, 'pezzi': {'volantino': vol, 'sportello': sportello},
        'viste': [dict(nome='', azimut=24, quota=18, lente=45, posa=posa(), inquadra=tutti + cont[:-1], margine=0.95, lato=(1400, 1000)),
                  dict(nome='aperto', azimut=16, quota=14, lente=50, posa=posa(True), inquadra=[sportello] + cont[-1:], margine=0.9, lato=(1000, 1000))],
    }
