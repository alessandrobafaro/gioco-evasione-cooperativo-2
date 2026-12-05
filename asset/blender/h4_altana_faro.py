# H4 · Altana (torretta di guardia sugli angoli dei tetti alti, +7,00) con il faro sul tetto; più il faro da solo,
# su un piedistallo, come quello sul bordo del tetto dell'Ala D che guarda nel cortile.
# In pianta: altana 2,80 × 2,80 m negli angoli nord-ovest e sud-est.
#
# Oggetti per il gioco (a terra sul tetto, origine al centro dell'ingombro, davanti verso -Y):
#   H4_Altana     garitta 2,80 × 2,80 m su uno zoccolo di 0,45 m, vetrata su tutti i lati, porta e scalini dietro (+Y);
#                 h 3,50 m al tetto della garitta.
#     H4_Porta    figlia dell'altana: la porta blindata (0,91 × 2,13 m) con lo spioncino e le maniglie dai due lati.
#                 Perno sull'asse delle cerniere, a sinistra guardando da dentro (x = -0,48, y = +1,38, filo interno
#                 del muro); si apre verso dentro ruotando su Z da 0 a -100°.
#   H4_Faro       figlio dell'altana: la testa del faro (forcella e proiettore). Perno sull'asse del piedistallo,
#                 in cima (z = 3,92). Ruota su Z (360°, gira tutto); a riposo guarda verso -Y.
#   H4_Piedistallo  il faro da solo: piedistallo di 1,20 m con la scaletta; origine al piede.
#   H4_FaroPalo   figlio del piedistallo: la stessa testa, perno in cima al piedistallo (z = 1,20). Ruota su Z.
import math
import comune as C

NOME = 'H4-altana-faro'
A = 2.8               # lato della garitta
ZB = 0.45             # zoccolo (pavimento della garitta)
ZD = 1.15             # davanzale, sopra il pavimento
ZV = 2.35             # architrave delle vetrate, sopra il pavimento
ZT = ZB + 2.75        # sotto del tetto
ZF = ZT + 0.3 + 0.42  # perno del faro (cima del piedistallo sul tetto)

C.colori({'h4_dentro': ('#57606B', 0.80, 0)})


# ---------------------------------------------------------------- testa del faro
def _testa(nome, z):
    """Forcella girevole e proiettore che guarda verso -Y, con il perno in (0, 0, z)."""
    q = []
    q.append(C.cil('ralla', 0.2, 0.08, (0, 0, z + 0.04), 'ferro_scuro', smussa=0.015, seg=16))
    q.append(C.box_da('forcella_base', (-0.34, -0.1, z + 0.08), (0.34, 0.1, z + 0.16), 'ferro_scuro', smussa=0.02))
    zc = z + 0.48
    for s in (-1, 1):
        q.append(C.box_da(f'forcella{s}', (s * 0.34 - 0.04, -0.08, z + 0.08), (s * 0.34 + 0.04, 0.08, zc + 0.06), 'ferro_scuro', smussa=0.02))
        q.append(C.cil(f'perno{s}', 0.07, 0.05, (s * 0.34, 0, zc), 'ferro_medio', asse='X', smussa=0.01, seg=12))
        q.append(C.cil(f'manopola{s}', 0.04, 0.06, (s * 0.4, 0, zc), 'inchiostro', asse='X', seg=10))
    # proiettore: tamburo, anello e vetro acceso davanti, alette dietro, maniglia sopra
    q.append(C.cil('tamburo', 0.27, 0.5, (0, 0.02, zc), 'plastica_grigia', asse='Y', smussa=0.04, seg=24))
    q.append(C.cil('anello', 0.3, 0.08, (0, -0.25, zc), 'ferro_scuro', asse='Y', smussa=0.02, seg=24))
    q.append(C.sfera('vetro', 0.25, (0, -0.29, zc), 'luce_gialla', seg=18, scala=(1, 0.18, 1)))
    for k in range(3):
        q.append(C.box(f'griglia{k}', (0.5, 0.02, 0.02), (0, -0.33, zc - 0.12 + k * 0.12), 'ferro_scuro', smussa=0))
    q.append(C.cil('fondo', 0.22, 0.08, (0, 0.3, zc), 'ferro_scuro', asse='Y', smussa=0.02, seg=18))
    for k in range(3):
        q.append(C.cil(f'aletta{k}', 0.278, 0.03, (0, 0.13 + k * 0.065, zc), 'ferro_scuro', asse='Y', seg=24))
    q.append(C.tubo('maniglia', [(0, -0.1, zc + 0.26), (0, -0.08, zc + 0.36), (0, 0.12, zc + 0.36), (0, 0.14, zc + 0.26)], 0.018, 'inchiostro', seg=8))
    q.append(C.tubo('cavo', [(0.0, 0.33, zc - 0.05), (0.0, 0.4, zc - 0.25), (0.1, 0.2, z + 0.12)], 0.016, 'gomma_nera', seg=6))
    return C.unisci(nome, q, (0, 0, z))


def _piedistallo(p, z0, alto, r=0.16):
    p.append(C.box_da('piede', (-0.3, -0.3, z0), (0.3, 0.3, z0 + 0.06), 'ferro_scuro', smussa=0.012))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'bullone{sx}{sy}', 0.022, 0.04, (sx * 0.22, sy * 0.22, z0 + 0.08), 'ferro_medio', seg=6))
    p.append(C.cil('colonna', r, alto - 0.12, (0, 0, z0 + 0.06 + (alto - 0.12) / 2), 'verde_blindo', seg=18, smussa=0.02))
    p.append(C.cil('flangia', r + 0.05, 0.06, (0, 0, z0 + alto - 0.03), 'ferro_scuro', seg=18, smussa=0.012))


# ---------------------------------------------------------------- altana
def _altana():
    p = []
    a = A / 2
    t = 0.2                       # spessore dei muri
    zf = ZB                       # pavimento
    p.append(C.box_da('zoccolo', (-a, -a, 0), (a, a, ZB), 'cemento_scuro', smussa=0.02))
    # muretti sotto le vetrate (la porta sul lato +Y)
    p.append(C.box_da('muro_davanti', (-a, -a, zf), (a, -a + t, zf + ZD), 'intonaco', smussa=0.015))
    for s in (-1, 1):
        p.append(C.box_da(f'muro_fianco{s}', (s * a - (t if s > 0 else 0), -a, zf), (s * a + (0 if s > 0 else t), a, zf + ZD), 'intonaco', smussa=0.015))
    p.append(C.box_da('muro_dietro_sx', (-a, a - t, zf), (-0.5, a, zf + ZV), 'intonaco', smussa=0.015))
    p.append(C.box_da('muro_dietro_dx', (0.45, a - t, zf), (a, a, zf + ZD), 'intonaco', smussa=0.015))
    p.append(C.box_da('fascia_verde', (-a - 0.005, -a - 0.005, zf + 0.1), (a + 0.005, a + 0.005, zf + 0.5), 'zoccolo', smussa=0.004))
    # davanzali, montanti d'angolo e di mezzo, architrave
    for nome, q0, q1 in (('davanti', (-a - 0.04, -a - 0.04), (a + 0.04, -a + t)), ('sx', (-a - 0.04, -a - 0.04), (-a + t, a + 0.04)),
                         ('dx', (a - t, -a - 0.04), (a + 0.04, a + 0.04)), ('dietro', (0.45, a - t), (a + 0.04, a + 0.04))):
        p.append(C.box_da(f'davanzale_{nome}', (q0[0], q0[1], zf + ZD), (q1[0], q1[1], zf + ZD + 0.06), 'cemento', smussa=0.012))
    for sx in (-1, 1):
        for sy in (-1, 1):
            # gli angoli cominciano 3 mm sotto i davanzali: dove sporgono dal muro i due fondi stavano sullo stesso piano
            p.append(C.box_da(f'angolo{sx}{sy}', (sx * a - 0.1, sy * a - 0.1, zf + ZD - 0.003), (sx * a + 0.1, sy * a + 0.1, zf + ZV), 'intonaco', smussa=0.015))
    for x in (-a / 3, a / 3):
        p.append(C.box_da(f'montante_d{x}', (x - 0.04, -a, zf + ZD), (x + 0.04, -a + 0.08, zf + ZV), 'ferro_scuro', smussa=0.01))
    for s in (-1, 1):
        for y in (-a / 3, a / 3):
            p.append(C.box_da(f'montante_f{s}{y}', (s * a - 0.04, y - 0.04, zf + ZD), (s * a + 0.04, y + 0.04, zf + ZV), 'ferro_scuro', smussa=0.01))
    p.append(C.box_da('montante_dietro', (0.45, a - 0.08, zf + ZD), (0.53, a, zf + ZV), 'ferro_scuro', smussa=0.01))
    p.append(C.box_da('architrave', (-a, -a, zf + ZV), (a, a, ZT), 'intonaco', smussa=0.015))
    # vetrate blindate: entrano 1 cm nel davanzale, nell'architrave, negli angoli e nel montante; con gli orli sulle
    # facce dei pezzi opachi, il bordo del vetro (che si vede da tutte e due le parti) si contendeva i pixel con loro
    g = 0.03
    e = 0.01
    p.append(C.box_da('vetro_davanti', (-a + 0.1 - e, -a + 0.03, zf + ZD + 0.06 - e), (a - 0.1 + e, -a + 0.03 + g, zf + ZV + e), 'vetro_blindato', smussa=0))
    for s in (-1, 1):
        p.append(C.box_da(f'vetro_fianco{s}', (s * (a - 0.045) - g / 2, -a + 0.1 - e, zf + ZD + 0.06 - e), (s * (a - 0.045) + g / 2, a - 0.1 + e, zf + ZV + e), 'vetro_blindato', smussa=0))
    p.append(C.box_da('vetro_dietro', (0.53 - e, a - 0.06, zf + ZD + 0.06 - e), (a - 0.1 + e, a - 0.03, zf + ZV + e), 'vetro_blindato', smussa=0))
    # dentro: pareti scure, banco con il telefono e lo sgabello
    p.append(C.box_da('pavimento', (-a + t, -a + t, zf - 0.02), (a - t, a - t, zf + 0.005), 'h4_dentro', smussa=0))
    p.append(C.box_da('soffitto', (-a + t, -a + t, zf + ZV - 0.01), (a - t, a - t, zf + ZV), 'h4_dentro', smussa=0))
    p.append(C.box_da('banco', (-a + t, -a + t, zf + 0.95), (a - t, -a + t + 0.45, zf + 1.0), 'legno_chiaro', smussa=0.01))
    p.append(C.box_da('banco_fianco', (-a + t, -a + t, zf), (-a + t + 0.05, -a + t + 0.45, zf + 0.95), 'legno_chiaro', smussa=0.01))
    p.append(C.box_da('telefono', (-0.7, -a + t + 0.1, zf + 1.0), (-0.48, -a + t + 0.28, zf + 1.08), 'plastica_nera', smussa=0.015))
    p.append(C.box_da('radio', (0.3, -a + t + 0.12, zf + 1.0), (0.62, -a + t + 0.32, zf + 1.12), 'ferro_scuro', smussa=0.012))
    p.append(C.cil('sgabello', 0.18, 0.05, (0.1, -0.3, zf + 0.68), 'plastica_rossa', seg=14, smussa=0.012))
    p.append(C.cil('sgabello_gamba', 0.03, 0.65, (0.1, -0.3, zf + 0.33), 'ferro_medio', seg=8))
    p.append(C.cil('sgabello_piede', 0.18, 0.03, (0.1, -0.3, zf + 0.02), 'ferro_medio', seg=14))
    # porta blindata dietro con gli scalini (la porta è un oggetto a parte, vedi sotto)
    p.append(C.box_da('porta_telaio_su', (-0.52, a, zf + 2.15), (0.47, a + 0.05, zf + 2.22), 'ferro_scuro', smussa=0.008))
    for x in (-0.52, 0.43):
        p.append(C.box_da(f'porta_telaio{x}', (x, a, zf), (x + 0.04, a + 0.05, zf + 2.2), 'ferro_scuro', smussa=0.008))
    for z in (zf + 0.3, zf + 1.85):
        p.append(C.cil(f'cardine{z}', 0.022, 0.1, (-0.48, a - 0.02, z), 'ferro_scuro', seg=10))
    for k in range(2):
        p.append(C.box_da(f'scalino{k}', (-0.55, a + 0.0, 0), (0.5, a + 0.32 * (2 - k), ZB * (k + 1) / 3), 'cemento', smussa=0.012))
    # tetto con il gocciolatoio, piedistallo e faro
    p.append(C.box_da('tetto', (-a - 0.25, -a - 0.25, ZT), (a + 0.25, a + 0.25, ZT + 0.22), 'cemento', smussa=0.025))
    p.append(C.box_da('tetto_bordo', (-a - 0.27, -a - 0.27, ZT + 0.16), (a + 0.27, a + 0.27, ZT + 0.3), 'cemento_scuro', smussa=0.02))
    _piedistallo(p, ZT + 0.3, ZF - ZT - 0.3)
    p.append(C.cil('lampeggiante_base', 0.07, 0.06, (a - 0.05, -a + 0.05, ZT + 0.33), 'ferro_scuro', seg=10))
    p.append(C.sfera('lampeggiante', 0.07, (a - 0.05, -a + 0.05, ZT + 0.4), 'luce_gialla', seg=12, scala=(1, 1, 1.3)))
    # numero dell'altana
    p.append(C.testo('numero', 'A1', 0.32, 0.01, (0, -a - 0.255, ZT + 0.11), (math.pi / 2, 0, 0), 'inchiostro', grassetto=0.004))
    altana = C.unisci('H4_Altana', p, (0, 0, 0))
    faro = _testa('H4_Faro', ZF)
    C.figlio(faro, altana)
    # la porta: si apre verso dentro, sulle cerniere a sinistra (x = -0,48, filo interno)
    q = [C.box_da('porta', (-0.48, a - 0.02, zf + 0.02), (0.43, a + 0.03, zf + 2.15), 'verde_blindo', smussa=0.012)]
    # il vetro dello spioncino entra 2,4 mm nella porta: col retro sulla faccia della porta, verde e vetro sfarfallavano
    q.append(C.box_da('spioncino', (-0.2, a + 0.03 - 0.0024, zf + 1.5), (0.15, a + 0.04, zf + 1.8), 'vetro_blindato', smussa=0.005))
    q.append(C.box_da('maniglia', (0.25, a + 0.03, zf + 1.0), (0.37, a + 0.08, zf + 1.05), 'ferro_medio', smussa=0.01))
    q.append(C.box_da('maniglia_dentro', (0.25, a - 0.07, zf + 1.0), (0.37, a - 0.02, zf + 1.05), 'ferro_medio', smussa=0.01))
    for z in (zf + 0.42, zf + 1.73):
        q.append(C.cil(f'cerniera{z}', 0.022, 0.12, (-0.48, a - 0.02, z), 'ferro_scuro', seg=10))
    porta = C.unisci('H4_Porta', q, (-0.48, a - 0.02, 0))
    C.figlio(porta, altana)
    return altana, faro, porta


def _faro_da_solo():
    p = []
    h = 1.2
    _piedistallo(p, 0.0, h, r=0.14)
    # scaletta di tre pioli sul retro per arrivare alla testa
    for x in (-0.15, 0.15):
        p.append(C.cil(f'staggio{x}', 0.016, 1.0, (x, 0.24, 0.5), 'ferro_medio', seg=8))
    for k in range(3):
        p.append(C.cil(f'piolo{k}', 0.014, 0.3, (0, 0.24, 0.25 + k * 0.28), 'ferro_medio', asse='X', seg=8))
    p.append(C.box_da('staffa', (-0.03, 0.1, 0.85), (0.03, 0.24, 0.89), 'ferro_medio', smussa=0.006))
    p.append(C.box_da('cassetta', (0.15, -0.08, 0.35), (0.32, 0.08, 0.6), 'plastica_grigia', smussa=0.015))
    ped = C.unisci('H4_Piedistallo', p, (0, 0, 0))
    faro = _testa('H4_FaroPalo', h)
    C.figlio(faro, ped)
    return ped, faro


def costruisci(contorno=True):
    C.collezione('H4 Altana e faro')
    altana, faro, porta = _altana()
    ped, faro2 = _faro_da_solo()

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('tetto', (-2.2, -2.6, -0.12), (4.6, 2.2, 0), 'cemento_scuro', smussa=0.02))
        cont.append(C.box_da('parapetto_N', (-2.45, 2.2, -0.12), (4.6, 2.45, 0.9), 'intonaco', smussa=0.01))
        cont.append(C.box_da('parapetto_W', (-2.45, -2.6, -0.12), (-2.2, 2.45, 0.9), 'intonaco', smussa=0.01))
        for nome, q0, q1 in (('N', (-2.5, 2.15), (4.6, 2.5)), ('W', (-2.5, -2.6), (-2.15, 2.5))):
            cont.append(C.box_da(f'copertina_{nome}', (q0[0], q0[1], 0.9), (q1[0], q1[1], 0.96), 'cemento', smussa=0.01))

    def posa():
        altana.location = (-0.6, 0.6, 0)
        faro.rotation_euler.z = math.radians(-30)
        ped.location = (3.4, -1.4, 0)
        faro2.rotation_euler.z = math.radians(25)

    def posa_aperto():
        # l'altana da dietro, con la porta aperta verso dentro; il parapetto nord coprirebbe gli scalini
        posa()
        porta.rotation_euler.z = math.radians(-100)
        for o in cont:
            if o.name.endswith('_N'):
                o.hide_render = True

    return {
        'nome': NOME, 'radici': [altana, ped], 'contorno': cont, 'pezzi': {'faro': faro, 'faro_palo': faro2, 'porta': porta},
        'viste': [dict(nome='', azimut=30, quota=16, lente=45, posa=posa, inquadra=[altana, faro, ped, faro2, porta] + cont, margine=0.95, lato=(1200, 1100)),
                  dict(nome='aperto', azimut=158, quota=20, lente=45, posa=posa_aperto, inquadra=[altana, faro, porta], margine=0.9, lato=(1100, 1100))],
    }
