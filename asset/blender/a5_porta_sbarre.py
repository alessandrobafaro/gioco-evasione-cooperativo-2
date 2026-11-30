# A5 · Porta a battente a sbarre, con telaio: biblioteca, armeria, locali dove si deve vedere dentro.
# Luce 0,90 × 2,10 m in un muro da 20 cm (pezzo A1 Porta090, foro 1,06 × 2,18, lo stesso della cella A3).
# Più pesante del cancello della cella: grata a maglia con i piatti orizzontali, pannello in lamiera in basso,
# serratura con la maniglia a leva da tutte e due le parti, tre cerniere a bandella e la battuta nel telaio.
#
# Oggetti per il gioco:
#   A5_Telaio   origine a terra al centro del vano, sull'asse del muro (come A3)
#   A5_Anta     figlia del telaio, perno sull'asse delle cerniere (a sinistra guardando da -Y).
#               Si apre verso -Y ruotando su Z da 0 a -100°.
import math
import comune as C
import a1_muri as A1

NOME = 'A5-porta-sbarre'
LV, HV = 0.90, 2.10
FW, FH = A1.VANI['Porta090'][0], A1.VANI['Porta090'][2]
FERRO = 'ferro_scuro'
YA0, YA1 = -0.10, -0.05          # spessore dell'anta, a filo della faccia -Y
PC = (-LV / 2 + 0.005, -0.10)    # asse delle cerniere
CERN = (0.25, 1.05, 1.85)


def _telaio():
    p = []
    a, b = LV / 2, FW / 2
    for s in (-1, 1):
        p.append(C.box_da(f'stipite{s}', (s * a, -0.112, 0), (s * b, 0.112, FH), FERRO, smussa=0.01))
        for f in (-1, 1):
            y0, y1 = sorted((f * 0.105, f * 0.13))
            p.append(C.box_da(f'cornice{s}{f}', (s * b, y0, 0), (s * (b + 0.04), y1, FH + 0.04), FERRO, smussa=0.008))
        # battuta: listello contro cui chiude l'anta
        p.append(C.box_da(f'battuta{s}', (s * a, YA1, 0.02), (s * (a - 0.025), YA1 + 0.03, HV), FERRO, smussa=0.005))
    p.append(C.box_da('architrave', (-b, -0.112, HV), (b, 0.112, FH), FERRO, smussa=0.01))
    p.append(C.box_da('battuta_alta', (-a, YA1, HV - 0.025), (a, YA1 + 0.03, HV), FERRO, smussa=0.005))
    for f in (-1, 1):
        y0, y1 = sorted((f * 0.105, f * 0.13))
        p.append(C.box_da(f'cornice_alta{f}', (-b - 0.04, y0, FH), (b + 0.04, y1, FH + 0.04), FERRO, smussa=0.008))
    p.append(C.box_da('soglia', (-a, -0.10, 0), (a, 0.10, 0.012), 'ferro_medio', smussa=0.004))
    # metà fisse delle cerniere, con la bandella sullo stipite
    for z in CERN:
        p.append(C.cil(f'cern{z}', 0.022, 0.07, (PC[0], PC[1] - 0.012, z + 0.035), FERRO, smussa=0.006))
        p.append(C.box_da(f'bandella_f{z}', (-b + 0.01, PC[1] - 0.02, z + 0.005), (PC[0], PC[1] - 0.004, z + 0.065), FERRO, smussa=0.004))
    # scatola del riscontro, sullo stipite della serratura
    p.append(C.box_da('riscontro', (a - 0.01, YA1 - 0.012, 0.98), (a + 0.05, YA1 + 0.03, 1.18), 'ferro_medio', smussa=0.006))
    return C.unisci('A5_Telaio', p, (0, 0, 0))


def _anta():
    p = []
    x0, x1 = -LV / 2 + 0.008, LV / 2 - 0.008
    z0, z1 = 0.02, HV - 0.01
    ya, yb = YA0, YA1
    ym = (ya + yb) / 2
    t = 0.055
    for nome, xa, xb in (('sx', x0, x0 + t), ('dx', x1 - t, x1)):
        p.append(C.box_da(f'montante_{nome}', (xa, ya, z0), (xb, yb, z1), FERRO, smussa=0.01))
    for z in (z0, z1 - t):
        p.append(C.box_da(f'traverso{z}', (x0 + t, ya, z), (x1 - t, yb, z + t), FERRO, smussa=0.01))
    # pannello in lamiera in basso, con la sua cornice
    zp = 0.42
    p.append(C.box_da('pannello', (x0 + t, ym - 0.008, z0 + t), (x1 - t, ym + 0.008, zp), 'ferro_medio', smussa=0.005))
    p.append(C.box_da('traverso_pannello', (x0 + t, ya, zp), (x1 - t, yb, zp + 0.05), FERRO, smussa=0.01))
    # grata: sbarre tonde verticali e piatti orizzontali che le attraversano
    n = 7
    for k in range(n):
        x = x0 + t + (x1 - x0 - 2 * t) * (k + 0.5) / n
        p.append(C.cil(f'sbarra{k}', 0.016, z1 - t - zp - 0.05 + 0.02, (x, ym, (zp + 0.05 + z1 - t) / 2), FERRO, seg=10))
    for z in (0.80, 1.20, 1.60):
        p.append(C.box_da(f'piatto{z}', (x0 + t, ym - 0.022, z), (x1 - t, ym + 0.022, z + 0.04), FERRO, smussa=0.007))
    # serratura con la maniglia a leva su tutte e due le facce
    xs0, xs1 = x1 - 0.17, x1 - 0.01
    p.append(C.box_da('serratura', (xs0, ya - 0.022, 0.92), (xs1, yb + 0.022, 1.20), 'ferro_medio', smussa=0.012, seg=3))
    xm = xs0 + 0.06
    for s, yf in ((-1, ya - 0.022), (1, yb + 0.022)):
        p.append(C.cil(f'rosetta{s}', 0.024, 0.012, (xm, yf + s * 0.006, 1.10), 'ferro_scuro', asse='Y', smussa=0.004))
        p.append(C.cil(f'perno_leva{s}', 0.01, 0.04, (xm, yf + s * 0.025, 1.10), 'ferro_scuro', asse='Y'))
        p.append(C.box_da(f'leva{s}', (xm - 0.13, yf + s * 0.035 - 0.012, 1.088), (xm + 0.012, yf + s * 0.035 + 0.012, 1.112), 'ferro_scuro', smussa=0.008))
        p.append(C.cil(f'toppa{s}', 0.013, 0.008, (xm, yf + s * 0.002, 0.99), 'inchiostro', asse='Y'))
        p.append(C.box(f'toppa_fessura{s}', (0.01, 0.008, 0.03), (xm, yf + s * 0.002, 0.968), 'inchiostro', smussa=0))
    # metà mobili delle cerniere e le loro bandelle sull'anta
    for z in CERN:
        p.append(C.cil(f'cern_m{z}', 0.022, 0.075, (PC[0], PC[1] - 0.012, z + 0.07 + 0.0375), FERRO, smussa=0.006))
        p.append(C.box_da(f'bandella{z}', (PC[0], ya - 0.012, z + 0.075), (x0 + 0.28, ya, z + 0.14), FERRO, smussa=0.005))
    return C.unisci('A5_Anta', p, (PC[0], PC[1], 0))


def costruisci(contorno=True):
    C.collezione('A5 Porta a sbarre')
    telaio = _telaio()
    anta = _anta()
    C.figlio(anta, telaio)

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('pavimento', (-1.5, -1.6, -0.08), (1.5, 1.2, 0), 'pavimento', smussa=0.02))
        cont.append(A1.parete('I20', 2.75, -1.5, 1.5, 'Porta090', nome='muro'))
        # dentro: uno scaffale di libri, per far vedere che attraverso le sbarre si guarda nella stanza
        cont.append(C.box_da('scaffale_fondo', (-1.0, 0.86, 0), (0.7, 0.9, 1.95), 'legno_chiaro', smussa=0.01))
        for x in (-1.0, 0.66):
            cont.append(C.box_da(f'scaffale_fianco{x}', (x, 0.55, 0), (x + 0.04, 0.9, 1.95), 'legno_chiaro', smussa=0.01))
        for k, z in enumerate((0.05, 0.52, 0.99, 1.46)):
            cont.append(C.box_da(f'ripiano{k}', (-0.96, 0.55, z), (0.66, 0.86, z + 0.035), 'legno_scuro', smussa=0.008))
            for j in range(10):
                x = -0.93 + j * 0.155
                col = ('cartella_rossa', 'cartella_azzurra', 'cartella_gialla', 'stoffa_verde', 'carta')[(j + 2 * k) % 5]
                cont.append(C.box_da(f'libro{k}{j}', (x, 0.62, z + 0.035), (x + 0.12, 0.84, z + 0.035 + 0.32 - 0.04 * ((j * 7 + k) % 3)), col, smussa=0.01))

    def posa(gradi):
        def f():
            anta.rotation_euler.z = math.radians(gradi)
        return f

    tutti = [telaio, anta] + cont[:2]
    return {
        'nome': NOME, 'radici': [telaio], 'contorno': cont, 'pezzi': {'anta': anta},
        'viste': [
            dict(nome='chiusa', azimut=28, quota=12, lente=50, posa=posa(0), inquadra=tutti, margine=0.94, lato=(1000, 1100)),
            dict(nome='aperta', azimut=34, quota=13, lente=50, posa=posa(-80), inquadra=tutti, margine=0.94, lato=(1000, 1100)),
        ],
    }
