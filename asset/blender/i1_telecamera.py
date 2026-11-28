# I1 · Telecamera di sorveglianza a muro (TVCC), del tipo "bullet" con il parasole.
# Due oggetti per il gioco:
#   I1_Staffa   origine sul muro, al centro della piastra; il muro è il piano y = 0 e la telecamera guarda verso +Y
#   I1_Testa    figlia della staffa, perno nello snodo: ruota su Z per brandeggiare e su X per inclinarsi
# Il LED rosso ha un materiale con luce propria: nel gioco si può far lampeggiare.
import math
import comune as C

NOME = 'I1-telecamera'
SN = (0, 0.17, 0.0)        # snodo


def costruisci(contorno=True, quota_muro=2.6):
    C.collezione('I1 Telecamera')
    p = []
    p.append(C.box('piastra', (0.12, 0.025, 0.17), (0, 0.0125, 0), 'plastica_grigia', smussa=0.02, seg=3))
    for x in (-0.038, 0.038):
        for z in (-0.06, 0.06):
            p.append(C.cil(f'vite{x}{z}', 0.009, 0.01, (x, 0.027, z), 'ferro_scuro', asse='Y', smussa=0.003))
    p.append(C.cil('braccio', 0.022, 0.16, (0, 0.095, -0.03), 'plastica_grigia', asse='Y', smussa=0.008))
    p.append(C.cil('gomito', 0.022, 0.06, (0, SN[1], -0.03 + 0.012), 'plastica_grigia', smussa=0.008))
    p.append(C.sfera('snodo', 0.03, SN, 'ferro_medio', seg=14))
    staffa = C.unisci('I1_Staffa', p, (0, 0, 0))

    q = []
    zc = SN[2] + 0.085          # asse del corpo
    yc = SN[1] + 0.05
    q.append(C.box('sella', (0.05, 0.07, 0.05), (0, SN[1] + 0.005, SN[2] + 0.035), 'plastica_grigia', smussa=0.012))
    q.append(C.box('corpo', (0.12, 0.30, 0.12), (0, yc, zc), 'plastica_bianca', smussa=0.04, seg=4))
    q.append(C.box('tappo', (0.10, 0.02, 0.10), (0, yc - 0.155, zc), 'plastica_grigia', smussa=0.02, seg=3))
    # parasole: tetto e due fianchi che sporgono davanti
    q.append(C.box('parasole', (0.15, 0.36, 0.016), (0, yc + 0.045, zc + 0.075), 'plastica_bianca', smussa=0.007, seg=3))
    for s in (-1, 1):
        q.append(C.box(f'parasole_fianco{s}', (0.012, 0.15, 0.06), (s * 0.069, yc + 0.15, zc + 0.045), 'plastica_bianca', smussa=0.005))
    # obiettivo: ghiera nera, vetro azzurro e pupilla scura
    yf = yc + 0.15
    q.append(C.cil('ghiera', 0.05, 0.03, (0, yf + 0.008, zc), 'lente', asse='Y', smussa=0.008, seg=24))
    q.append(C.sfera('vetro', 0.036, (0, yf + 0.024, zc), 'vetro_lente', seg=20, scala=(1, 0.35, 1)))
    q.append(C.sfera('pupilla', 0.016, (0, yf + 0.034, zc), 'lente', seg=14, scala=(1, 0.4, 1)))
    q.append(C.sfera('led', 0.009, (0.038, yf + 0.003, zc + 0.038), 'led_rosso', seg=10))
    # cavo che esce da dietro e scende nello snodo
    q.append(C.tubo('cavo', [(0, yc - 0.15, zc - 0.03), (0, yc - 0.19, zc - 0.07), (0, SN[1] - 0.04, SN[2] + 0.0), (0, SN[1] - 0.01, SN[2] - 0.012)], 0.007, 'gomma_nera'))
    testa = C.unisci('I1_Testa', q, SN)
    C.figlio(testa, staffa)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('muro', (-0.6, -0.2, quota_muro - 0.7), (0.6, 0, quota_muro + 0.45), 'intonaco', smussa=0.01))

    def posa():
        staffa.location.z = quota_muro       # solo per l'anteprima: si esporta con l'origine a zero
        testa.rotation_euler = (math.radians(-18), 0, math.radians(-38))

    return {
        'nome': NOME, 'radici': [staffa], 'contorno': cont, 'pezzi': {'testa': testa},
        'viste': [dict(nome='', azimut=98, quota=-6, lente=60, posa=posa, inquadra=[staffa, testa], margine=0.72, lato=(1100, 1000))],
    }
