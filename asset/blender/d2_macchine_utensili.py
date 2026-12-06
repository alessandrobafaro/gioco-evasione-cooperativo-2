# D2 · Macchine utensili dell'officina: sega a nastro, trapano a colonna, mola su colonnina, morsa da banco.
# In pianta le due macchine grandi occupano 0,90 × 0,90 m ciascuna. Tutte verniciate di blu macchina, con i ripari
# gialli e il fungo rosso d'emergenza. Fanno rumore: coprono chi lavora di lima su una chiave.
#
# Oggetti per il gioco (radici separate, tutte esportate nell'origine, a terra al centro dell'ingombro; davanti -Y):
#   D2_SegaNastro   0,70 × 0,60 m, alta 1,83 m; piano di lavoro a 1,00 m. Fissa.
#     D2_SportelloSega  sportello del basamento (dietro c'è la ruota bassa), perno sull'asse delle cerniere a sinistra
#                    (x = -0,27, y = -0,266): si apre ruotando su Z da 0 a -110°
#     D2_CoperchioRuota coperchio tondo della ruota alta, perno sull'asse della cerniera a sinistra
#                    (x = -0,30, y = -0,05): si apre ruotando su Z da 0 a -110°
#   D2_Trapano      0,50 × 0,62 m, alto 1,72 m; tavola tonda a 0,75 m
#     D2_Leve       le tre leve dell'avanzamento, perno sul mozzo: ruotano su X (0 → +60° fa scendere il mandrino)
#     D2_Mandrino   canotto, mandrino e punta, origine in cima al canotto: scende lungo -Z da 0 a 0,12 m
#     D2_CoperchioPulegge  coperchio delle pulegge in cima alla testa, perno sull'asse delle cerniere dietro
#                    (y = +0,26, z = +1,58): si apre ruotando su X da 0 a -100° (si alza il davanti). Sotto: le due
#                    pulegge a gradini e la cinghia.
#   D2_Mola         mola doppia su colonnina, alta 1,10 m. Fissa.
#   D2_Morsa        morsa parallela da banco, 0,17 × 0,40 m, alta 0,21 m (si posa su un banco)
#     D2_GanasciaMorsa ganascia mobile con la vite e la leva a T, perno al centro della ganascia:
#                    si apre scorrendo lungo -Y da 0 a 0,12 m
import math
import comune as C

NOME = 'D2-macchine-utensili'

C.colori({
    'd2_vernice': ('#4C7BA6', 0.45, 0),
    'd2_scuro':   ('#3A6189', 0.45, 0),
    'd2_mola':    ('#7E7A74', 0.95, 0),
})


def _scava(ob, nome, dim, loc, cil=None):
    """Vano cieco in ob, scavato DOPO lo smusso (gli spigoli di fuori restano tondi, l'orlo del vano è vivo).
    cil = (raggio, lunghezza, asse) per un vano tondo; se no dim è il parallelepipedo."""
    if cil:
        t = C.cil(nome, cil[0], cil[1], loc, 'ferro_scuro', asse=cil[2], seg=24)
        t.hide_render = True
        t.display_type = 'WIRE'
        m = ob.modifiers.new('Vano', 'BOOLEAN')
        m.operation = 'DIFFERENCE'
        m.object = t
    else:
        C.buca(ob, nome, dim, loc)
        ob.modifiers.move(0, len(ob.modifiers) - 1)
    return ob


def _emergenza(x, y, z, p, nome='emergenza', verso=-1):
    """Fungo rosso su piastrina gialla, sulla faccia rivolta verso `verso` (-1 = -Y)."""
    p.append(C.box_da(nome + '_piastra', (x - 0.05, y, z - 0.05), (x + 0.05, y + verso * 0.012, z + 0.05), 'giallo_sicurezza', smussa=0.006, seg=1))
    p.append(C.cil(nome + '_gambo', 0.015, 0.03, (x, y + verso * 0.027, z), 'plastica_nera', asse='Y', seg=8))
    p.append(C.sfera(nome + '_fungo', 0.034, (x, y + verso * 0.045, z), 'rosso_sicurezza', seg=12, scala=(1, 0.6, 1)))


def _pulsantiera(x, y, z, p, nome='pulsantiera'):
    p.append(C.box_da(nome, (x - 0.06, y - 0.05, z - 0.09), (x + 0.06, y, z + 0.09), 'plastica_grigia', smussa=0.012, seg=1))
    p.append(C.cil(nome + '_verde', 0.018, 0.02, (x, y - 0.058, z + 0.045), 'plastica_verde', asse='Y', seg=10))
    _emergenza(x, y - 0.05, z - 0.03, p, nome + '_emergenza')


# ---------------------------------------------------------------- sega a nastro
def _sega():
    p = []
    # basamento con lo sportello della ruota bassa, piedini, motore dietro
    base = C.box_da('basamento', (-0.33, -0.26, 0.05), (0.33, 0.26, 0.92), 'd2_vernice', smussa=0.03, seg=2)
    _scava(base, 'basamento_vano', (0.41, 0.5, 0.52), (-0.045, -0.3 + 0.25, 0.58))
    p.append(base)
    p.append(C.box_da('zoccolo', (-0.35, -0.28, 0), (0.35, 0.28, 0.06), 'd2_scuro', smussa=0.012, seg=1))
    # nel basamento: la ruota bassa con il mozzo, l'oliatore e lo scopino
    p.append(C.cil('ruota_bassa_gomma', 0.19, 0.03, (-0.04, 0.0, 0.58), 'gomma_nera', asse='Y', seg=20))
    p.append(C.cil('ruota_bassa', 0.17, 0.045, (-0.04, -0.005, 0.58), 'ferro_medio', asse='Y', smussa=0.008, seg=20))
    p.append(C.cil('ruota_bassa_mozzo', 0.035, 0.08, (-0.04, -0.02, 0.58), 'ferro_scuro', asse='Y', seg=10))
    p.append(C.cil('oliatore', 0.035, 0.07, (0.08, -0.17, 0.355), 'giallo_sicurezza', seg=10))
    p.append(C.cil('oliatore_becco', 0.006, 0.08, (0.08, -0.17, 0.43), 'ferro_scuro', seg=6))
    p.append(C.box_da('scopino', (-0.2, -0.2, 0.32), (-0.05, -0.16, 0.345), 'legno_chiaro', smussa=0.006, seg=1))
    # cerniere fisse dello sportello e del coperchio della ruota alta
    for z in (0.38, 0.78):
        p.append(C.cil(f'cerniera_sp{z}', 0.009, 0.05, (-0.272, -0.268, z), 'ferro_scuro', seg=8))
    p.append(C.cil('motore', 0.11, 0.26, (0.05, 0.36, 0.35), 'd2_scuro', asse='Y', smussa=0.02, seg=14))
    p.append(C.box_da('carter_cinghia', (-0.12, 0.26, 0.25), (0.22, 0.3, 0.7), 'giallo_sicurezza', smussa=0.02, seg=2))
    # colonna a destra e testa con la ruota alta
    p.append(C.box_da('colonna', (0.14, -0.1, 0.9), (0.3, 0.12, 1.45), 'd2_vernice', smussa=0.03, seg=2))
    # tamburo della ruota alta: la parte di dietro è fissa e cava, il davanti è il coperchio (a parte)
    tamburo = C.cil('testa', 0.3, 0.16, (0.0, 0.03, 1.5), 'd2_vernice', asse='Y', smussa=0.04, seg=24)
    _scava(tamburo, 'testa_vano', None, (0.0, -0.06, 1.5), cil=(0.265, 0.26, 'Y'))
    p.append(tamburo)
    p.append(C.cil('ruota_alta_gomma', 0.24, 0.03, (0.0, 0.02, 1.5), 'gomma_nera', asse='Y', seg=20))
    p.append(C.cil('ruota_alta', 0.22, 0.045, (0.0, 0.015, 1.5), 'ferro_medio', asse='Y', smussa=0.008, seg=20))
    p.append(C.cil('ruota_alta_mozzo', 0.035, 0.08, (0.0, 0.0, 1.5), 'ferro_scuro', asse='Y', seg=10))
    p.append(C.cil('tendinastro', 0.02, 0.1, (0.0, 0.0, 1.83), 'plastica_nera', seg=10))
    p.append(C.sfera('tendinastro_pomo', 0.035, (0.0, 0.0, 1.88), 'plastica_nera', seg=10))
    # piano di lavoro, guida parallela, lama, guardalama giallo
    xl = -0.18
    p.append(C.box_da('supporto_piano', (xl - 0.1, -0.12, 0.92), (xl + 0.1, 0.08, 0.98), 'ferro_scuro', smussa=0.012, seg=1))
    p.append(C.box_da('piano', (xl - 0.26, -0.3, 0.98), (xl + 0.26, 0.2, 1.015), 'ferro_medio', smussa=0.008, seg=1))
    p.append(C.box_da('fessura', (xl - 0.002, -0.3, 1.012), (xl + 0.004, -0.05, 1.017), 'ferro_scuro', smussa=0))
    p.append(C.box_da('guida', (xl + 0.1, -0.3, 1.015), (xl + 0.14, 0.2, 1.07), 'ferro_scuro', smussa=0.006, seg=1))
    p.append(C.box_da('lama', (xl - 0.002, -0.07, 1.015), (xl + 0.004, -0.045, 1.24), 'acciaio_anello', smussa=0))
    p.append(C.box_da('guardalama', (xl - 0.03, -0.08, 1.12), (xl + 0.03, -0.0, 1.27), 'giallo_sicurezza', smussa=0.008, seg=1))
    p.append(C.box_da('guidalama', (xl - 0.035, -0.09, 1.08), (xl + 0.035, -0.02, 1.12), 'ferro_scuro', smussa=0.006, seg=1))
    _pulsantiera(0.22, -0.1, 1.15, p)
    sega = C.unisci('D2_SegaNastro', p, (0, 0, 0))

    # sportello del basamento
    q = []
    q.append(C.box_da('sportello_basso', (-0.27, -0.272, 0.3), (0.18, -0.26, 0.86), 'd2_vernice', smussa=0.012, seg=2))
    q.append(C.box_da('maniglia_basso', (0.12, -0.29, 0.52), (0.15, -0.272, 0.64), 'ferro_scuro', smussa=0.006, seg=1))
    for z in (0.33, 0.83):
        q.append(C.cil(f'cerniera{z}', 0.009, 0.05, (-0.272, -0.268, z), 'ferro_scuro', seg=8))
    sportello = C.unisci('D2_SportelloSega', q, (-0.27, -0.266, 0))
    C.figlio(sportello, sega)

    # coperchio della ruota alta, con il bordo scuro e il pomolo di chiusura
    r = []
    r.append(C.cil('coperchio', 0.3, 0.06, (0.0, -0.08, 1.5), 'd2_vernice', asse='Y', smussa=0.04, seg=24))
    r.append(C.toro('testa_bordo', 0.255, 0.012, (0.0, -0.115, 1.5), 'd2_scuro', rot=(math.pi / 2, 0, 0), seg=24))
    r.append(C.cil('pomolo', 0.025, 0.04, (0.18, -0.12, 1.5), 'plastica_nera', asse='Y', seg=10))
    for z in (1.38, 1.62):
        r.append(C.box_da(f'cerniera_cop{z}', (-0.315, -0.1, z - 0.03), (-0.27, -0.05, z + 0.03), 'd2_scuro', smussa=0.006, seg=1))
    coperchio = C.unisci('D2_CoperchioRuota', r, (-0.3, -0.05, 0))
    C.figlio(coperchio, sega)
    return sega, sportello, coperchio


# ---------------------------------------------------------------- trapano a colonna
def _trapano():
    p = []
    yc = 0.14                      # asse della colonna
    p.append(C.box_da('base', (-0.25, -0.31, 0), (0.25, 0.31, 0.07), 'd2_vernice', smussa=0.02, seg=2))
    for k in (-1, 1):
        p.append(C.box_da(f'cava{k}', (k * 0.07 - 0.012, -0.25, 0.068), (k * 0.07 + 0.012, 0.0, 0.072), 'ferro_scuro', smussa=0))
    p.append(C.cil('colonna', 0.045, 1.5, (0, yc, 0.8), 'acciaio_anello', seg=14))
    p.append(C.cil('piede_colonna', 0.075, 0.06, (0, yc, 0.1), 'd2_vernice', smussa=0.01, seg=14))
    # tavola tonda sul braccio, con la manovella della cremagliera
    zt = 0.75
    p.append(C.cil('collare', 0.07, 0.12, (0, yc, zt - 0.08), 'd2_vernice', smussa=0.01, seg=14))
    p.append(C.box_da('braccio', (-0.05, yc - 0.22, zt - 0.11), (0.05, yc, zt - 0.03), 'd2_vernice', smussa=0.015, seg=1))
    p.append(C.cil('tavola', 0.18, 0.04, (0, -0.08, zt), 'ferro_medio', smussa=0.008, seg=20))
    p.append(C.cil('tavola_foro', 0.03, 0.042, (0, -0.08, zt), 'ferro_scuro', seg=10))
    p.append(C.cil('manovella_asse', 0.012, 0.1, (0.11, yc, zt - 0.08), 'ferro_medio', asse='X', seg=8))
    p.append(C.cil('manovella', 0.015, 0.06, (0.16, yc - 0.03, zt - 0.11), 'plastica_nera', seg=8))
    # testa con il motore dietro e il coperchio delle pulegge
    zh = 1.42
    p.append(C.box_da('testa', (-0.13, -0.2, zh - 0.12), (0.13, yc + 0.08, zh + 0.16), 'd2_vernice', smussa=0.04, seg=2))
    # sotto il coperchio (a parte): le due pulegge a gradini e la cinghia
    prof = [(0, 0), (0.06, 0), (0.06, 0.02), (0.05, 0.02), (0.05, 0.04), (0.04, 0.04), (0.04, 0.06), (0, 0.06)]
    yp = (-0.06, 0.13)
    for k, y in enumerate(yp):
        p.append(C.tornio(f'puleggia{k}', prof if k == 0 else [(r, 0.06 - z) for r, z in reversed(prof)], (0, y, zh + 0.16), 'ferro_medio', seg=16))
        p.append(C.cil(f'puleggia_dado{k}', 0.018, 0.02, (0, y, zh + 0.23), 'ferro_scuro', seg=6))
    for sx in (-1, 1):
        p.append(C.box_da(f'cinghia{sx}', (sx * 0.05 - 0.005, yp[0], zh + 0.185), (sx * 0.05 + 0.005, yp[1], zh + 0.215), 'gomma_nera', smussa=0))
    for x in (-0.07, 0.07):
        p.append(C.cil(f'cerniera_cop{x}', 0.01, 0.05, (x, yc + 0.12, zh + 0.16), 'd2_scuro', asse='X', seg=8))
    p.append(C.cil('motore', 0.09, 0.26, (0, yc + 0.2, zh + 0.04), 'd2_scuro', smussa=0.02, seg=14))
    p.append(C.box_da('targa_motore', (-0.05, yc + 0.288, zh), (0.05, yc + 0.292, zh + 0.08), 'targhetta', smussa=0))
    p.append(C.cil('mozzo_leve_sede', 0.04, 0.04, (0.15, -0.06, zh), 'd2_scuro', asse='X', seg=12))
    # pulsantiera e schermo trasparente del mandrino
    p.append(C.box_da('pulsantiera', (-0.1, -0.24, zh - 0.02), (0.02, -0.2, zh + 0.12), 'plastica_grigia', smussa=0.01, seg=1))
    p.append(C.cil('pulsante_verde', 0.016, 0.02, (-0.07, -0.25, zh + 0.07), 'plastica_verde', asse='Y', seg=10))
    _emergenza(-0.02, -0.24, zh + 0.02, p, 'emergenza_t')
    p.append(C.box_da('schermo_braccio', (0.08, -0.22, zh - 0.17), (0.1, -0.12, zh - 0.12), 'giallo_sicurezza', smussa=0.004, seg=1))
    p.append(C.box_da('schermo', (-0.07, -0.23, zh - 0.32), (0.1, -0.22, zh - 0.15), 'vetro', smussa=0.006, seg=1))
    p.append(C.box_da('schermo_orlo', (-0.075, -0.234, zh - 0.155), (0.105, -0.218, zh - 0.135), 'giallo_sicurezza', smussa=0.004, seg=1))
    trapano = C.unisci('D2_Trapano', p, (0, 0, 0))

    # leve a stella
    q = []
    xh = 0.19
    q.append(C.cil('mozzo', 0.035, 0.05, (xh, -0.06, zh), 'ferro_scuro', asse='X', smussa=0.006, seg=12))
    for k in range(3):
        a = math.radians(90 + 120 * k)
        lv = 0.2
        q.append(C.cil(f'leva{k}', 0.01, lv, (xh + 0.02, -0.06 + math.cos(a) * lv / 2, zh + math.sin(a) * lv / 2), 'acciaio_anello', seg=8))
        q[-1].rotation_euler = (a - math.pi / 2, 0, 0)
        q.append(C.sfera(f'pomo{k}', 0.025, (xh + 0.02, -0.06 + math.cos(a) * lv, zh + math.sin(a) * lv), 'plastica_nera', seg=10))
    leve = C.unisci('D2_Leve', q, (xh, -0.06, zh))

    # canotto, mandrino e punta
    r = []
    zm = zh - 0.12
    r.append(C.cil('canotto', 0.035, 0.08, (0, -0.06, zm - 0.04), 'acciaio_anello', seg=12))
    r.append(C.cil('mandrino', 0.04, 0.08, (0, -0.06, zm - 0.12), 'ferro_medio', r2=0.03, seg=12))
    r.append(C.cil('punta', 0.006, 0.12, (0, -0.06, zm - 0.22), 'ferro_scuro', seg=6))
    mandrino = C.unisci('D2_Mandrino', r, (0, -0.06, zm))
    C.figlio(leve, trapano)
    C.figlio(mandrino, trapano)

    # coperchio delle pulegge: guscio cavo sotto, cerniere dietro
    cop = C.box_da('coperchio_pulegge', (-0.14, -0.22, zh + 0.16), (0.14, yc + 0.12, zh + 0.28), 'd2_vernice', smussa=0.05, seg=3)
    _scava(cop, 'coperchio_vano', (0.25, 0.45, 0.2), (0, (yc + 0.12 - 0.22) / 2, zh + 0.15))
    s_ = [cop]
    for x in (-0.11, 0.11):
        s_.append(C.cil(f'cerniera{x}', 0.01, 0.05, (x, yc + 0.12, zh + 0.16), 'd2_scuro', asse='X', seg=8))
    coperchio = C.unisci('D2_CoperchioPulegge', s_, (0, yc + 0.12, zh + 0.16))
    C.figlio(coperchio, trapano)
    return trapano, leve, mandrino, coperchio


# ---------------------------------------------------------------- mola
def _mola():
    p = []
    p.append(C.cil('basamento', 0.2, 0.03, (0, 0, 0.015), 'd2_scuro', smussa=0.008, seg=16))
    for k in range(4):
        a = math.radians(45 + 90 * k)
        p.append(C.cil(f'bullone{k}', 0.014, 0.02, (0.15 * math.cos(a), 0.15 * math.sin(a), 0.035), 'ferro_medio', seg=6))
    p.append(C.cil('colonnina', 0.05, 0.82, (0, 0, 0.44), 'd2_vernice', seg=14))
    p.append(C.box_da('piastra', (-0.16, -0.12, 0.85), (0.16, 0.12, 0.88), 'd2_scuro', smussa=0.008, seg=1))
    zr = 0.99
    p.append(C.box_da('piede_motore', (-0.1, -0.08, 0.88), (0.1, 0.08, 0.93), 'd2_vernice', smussa=0.012, seg=1))
    p.append(C.cil('motore', 0.09, 0.24, (0, 0, zr), 'd2_vernice', asse='X', smussa=0.025, seg=16))
    p.append(C.box_da('interruttore', (-0.04, -0.105, 0.89), (0.04, -0.08, 0.93), 'plastica_nera', smussa=0.005, seg=1))
    p.append(C.box_da('levetta', (-0.008, -0.125, 0.905), (0.008, -0.105, 0.925), 'rosso_sicurezza', smussa=0))
    for s in (-1, 1):
        x = s * 0.19
        # mola (una grigia per sgrossare, una bianca per affilare), flangia, carter aperto davanti
        p.append(C.cil(f'mola{s}', 0.1, 0.032, (x, 0, zr), 'd2_mola' if s < 0 else 'plastica_bianca', asse='X', smussa=0.004, seg=16))
        p.append(C.cil(f'flangia{s}', 0.035, 0.04, (x, 0, zr), 'ferro_medio', asse='X', seg=10))
        p.append(C.cil(f'albero{s}', 0.015, 0.08, (s * 0.14, 0, zr), 'ferro_medio', asse='X', seg=8))
        carter = C.cil(f'carter{s}', 0.125, 0.07, (x, 0, zr), 'd2_vernice', asse='X', smussa=0.012, seg=16)
        C.buca(carter, f'carter_vuoto{s}', (0.05, 0.24, 0.24), (x, 0, zr))
        C.buca(carter, f'carter_bocca{s}', (0.2, 0.2, 0.16), (x, -0.13, zr - 0.04))
        p.append(carter)
        # poggiautensile e paraocchi trasparente
        p.append(C.box_da(f'poggia{s}', (x - 0.035, -0.15, zr - 0.06), (x + 0.035, -0.105, zr - 0.05), 'ferro_medio', smussa=0.004, seg=1))
        p.append(C.box_da(f'poggia_staffa{s}', (x + s * 0.03, -0.12, zr - 0.12), (x + s * 0.045, -0.06, zr - 0.05), 'ferro_medio', smussa=0.003, seg=1))
        p.append(C.box(f'paraocchi{s}', (0.09, 0.006, 0.08), (x, -0.13, zr + 0.1), 'vetro', smussa=0.004, seg=1, rot=(math.radians(30), 0, 0)))
        p.append(C.box_da(f'paraocchi_staffa{s}', (x - 0.006, -0.11, zr + 0.06), (x + 0.006, -0.05, zr + 0.13), 'ferro_medio', smussa=0.002, seg=1))
    # barattolo dell'acqua per raffreddare i pezzi
    p.append(C.cil('barattolo', 0.045, 0.09, (0.09, 0.075, 0.925), 'acciaio_zincato', seg=12))
    # l'acqua comincia 5 mm sopra il fondo del barattolo: con il fondo sulla piastra, le due facce stavano schiena contro
    # schiena sullo stesso piano
    p.append(C.cil('acqua', 0.04, 0.087, (0.09, 0.075, 0.9285), 'acqua', seg=12))
    return C.unisci('D2_Mola', p, (0, 0, 0))


# ---------------------------------------------------------------- morsa
def _morsa():
    p = []
    p.append(C.cil('girevole', 0.085, 0.035, (0, 0.03, 0.0175), 'd2_scuro', smussa=0.006, seg=16))
    for s in (-1, 1):
        p.append(C.box_da(f'orecchia{s}', (s * 0.1 - 0.025, 0.0, 0), (s * 0.1 + 0.025, 0.06, 0.02), 'd2_scuro', smussa=0.006, seg=1))
        p.append(C.cil(f'vite_banco{s}', 0.012, 0.02, (s * 0.1, 0.03, 0.025), 'ferro_medio', seg=6))
    p.append(C.box_da('corpo', (-0.085, 0.0, 0.035), (0.085, 0.13, 0.19), 'd2_vernice', smussa=0.02, seg=2))
    p.append(C.box_da('incudine', (-0.06, 0.08, 0.19), (0.06, 0.15, 0.215), 'ferro_medio', smussa=0.008, seg=1))
    p.append(C.box_da('guida', (-0.04, -0.12, 0.05), (0.04, 0.01, 0.1), 'd2_scuro', smussa=0.008, seg=1))
    p.append(C.box_da('piastra_fissa', (-0.085, -0.012, 0.135), (0.085, 0.0, 0.205), 'ferro_medio', smussa=0.003, seg=1))
    for k in range(3):
        p.append(C.box_da(f'rigatura_f{k}', (-0.083, -0.014, 0.15 + k * 0.018), (0.083, -0.011, 0.155 + k * 0.018), 'ferro_scuro', smussa=0))
    morsa = C.unisci('D2_Morsa', p, (0, 0, 0))

    q = []
    yg = -0.06
    q.append(C.box_da('ganascia', (-0.085, yg - 0.05, 0.1), (0.085, -0.025, 0.205), 'd2_vernice', smussa=0.018, seg=2))
    q.append(C.box_da('piastra_mobile', (-0.085, -0.025, 0.135), (0.085, -0.013, 0.205), 'ferro_medio', smussa=0.003, seg=1))
    for k in range(3):
        q.append(C.box_da(f'rigatura_m{k}', (-0.083, -0.014, 0.15 + k * 0.018), (0.083, -0.011, 0.155 + k * 0.018), 'ferro_scuro', smussa=0))
    q.append(C.box_da('slitta', (-0.035, -0.11, 0.055), (0.035, 0.11, 0.1), 'd2_vernice', smussa=0.008, seg=1))
    q.append(C.cil('vite', 0.014, 0.12, (0, yg - 0.1, 0.13), 'acciaio_anello', asse='Y', seg=10))
    q.append(C.cil('testa_vite', 0.025, 0.04, (0, yg - 0.17, 0.13), 'ferro_medio', asse='Y', seg=10))
    q.append(C.cil('leva', 0.01, 0.22, (0.03, yg - 0.17, 0.13), 'acciaio_anello', asse='X', seg=8))
    for s in (-1, 1):
        q.append(C.sfera(f'pomo{s}', 0.016, (0.03 + s * 0.11, yg - 0.17, 0.13), 'acciaio_anello', seg=8))
    ganascia = C.unisci('D2_GanasciaMorsa', q, (0, yg - 0.0125, 0.15))
    C.figlio(ganascia, morsa)
    return morsa, ganascia


def costruisci(contorno=True):
    C.collezione('D2 Macchine utensili')
    sega, sportello, coperchio_ruota = _sega()
    trapano, leve, mandrino, coperchio_pulegge = _trapano()
    mola = _mola()
    morsa, ganascia = _morsa()

    cont = []
    if contorno:
        cont = C.plastico(-2.0, -0.95, 2.05, 0.65, muri=('N', 'W'), alto=2.3, zoccolo=1.2)
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('banchetto', (1.15, -0.3, 0), (1.85, 0.3, 0.8), 'grigio_armadio', smussa=0.02, seg=2))
        cont.append(C.box_da('banchetto_piano', (1.12, -0.33, 0.8), (1.88, 0.33, 0.84), 'legno_chiaro', smussa=0.01, seg=1))

    yg0 = ganascia.location.y
    zm0 = mandrino.location.z

    def posa():
        sega.location = (-1.45, 0.25, 0)
        trapano.location = (-0.45, 0.25, 0)
        mola.location = (0.45, 0.05, 0)
        morsa.location = (1.5, 0.0, 0.84)
        ganascia.location.y = yg0 - 0.05
        leve.rotation_euler.x = math.radians(30)
        mandrino.location.z = zm0 - 0.05

    def posa_aperto():
        posa()
        sportello.rotation_euler.z = math.radians(-105)
        coperchio_ruota.rotation_euler.z = math.radians(-100)
        coperchio_pulegge.rotation_euler.x = math.radians(-95)

    mobili = [sportello, coperchio_ruota, coperchio_pulegge]
    tutti = [sega, trapano, leve, mandrino, mola, morsa, ganascia] + mobili + cont
    return {
        'nome': NOME, 'radici': [sega, trapano, mola, morsa], 'contorno': cont,
        'pezzi': {'leve': leve, 'mandrino': mandrino, 'ganascia_morsa': ganascia, 'sportello_sega': sportello,
                  'coperchio_ruota': coperchio_ruota, 'coperchio_pulegge': coperchio_pulegge},
        'viste': [dict(nome='', azimut=24, quota=16, lente=45, posa=posa, inquadra=tutti, margine=0.95, lato=(1400, 1000)),
                  dict(nome='aperto', azimut=26, quota=24, lente=45, posa=posa_aperto, inquadra=[sega, trapano, leve, mandrino] + mobili,
                       margine=0.92, lato=(1200, 1100))],
    }
