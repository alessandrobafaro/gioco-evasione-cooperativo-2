# I7 · Elementi da soffitto che si ripetono: ventilatore a pale, aspiratore quadrato, plafoniera tonda, rilevatore di fumo.
# Le luci al neon sono I3_Neon, i condotti A19: qui c'è quello che mancava. Le parti che fanno luce hanno i materiali
# luminosi della palette (luce_neon, led_rosso), come in I3: nel gioco si accendono e si spengono cambiando quei materiali.
#
# CONVENZIONE PER GLI OGGETTI A SOFFITTO: origine sul piano del soffitto (z = 0 in Blender), al centro dell'oggetto;
# l'oggetto pende verso -Z. Nel .glb importato in Godot pende verso -Y: si mette con l'origine sulla faccia di sotto del
# solaio (a 3,20 m dal pavimento nei piani, a 3,00 m nel sotterraneo).
#
# Oggetti per il gioco (quattro radici, ognuna esportata nell'origine):
#   I7_VentolaPale      ventilatore a pale Ø 1,30 m: calotta, asta corta, motore bianco, cinque pale d'alluminio.
#                       Pende 0,60 m: con il soffitto a 3,20 il punto più basso è a 2,60 m (a 2,40 nel sotterraneo da 3,00).
#     I7_Pale           figlia: motore che gira, staffe e pale. Origine sull'asse verticale, in (0, 0, -0,44). Ruota su Z
#                       (in Godot su Y, stesso verso): positivo = antiorario visto dall'alto; acceso, circa 1 giro al secondo.
#   I7_Estrattore       aspiratore quadrato 0,50 × 0,50 m, alto 0,13, con la griglia a lamelle sotto (docce, bagni, cucina,
#                       locali tecnici). La cassa è vuota dentro: tra le lamelle si vede la girante.
#     I7_Girante        figlia: girante a sei pale Ø 0,36 m, origine sull'asse verticale in (0, 0, -0,07). Ruota su Z.
#   I7_Plafoniera       lampada tonda Ø 0,35 m, alta 0,11: base bianca, diffusore a cupola luminoso (luce_neon) con la
#                       ghiera. Nessuna parte mobile.
#   I7_RilevatoreFumo   rilevatore di fumo Ø 0,13 m, alto 0,05, con le feritoie e la spia rossa (led_rosso). Nessuna parte
#                       mobile.
import math
import bpy
import comune as C

NOME = 'I7-soffitto'


# ---------------------------------------------------------------- ventilatore a pale
R_PALE = 0.65                  # raggio delle pale (Ø 1,30)
Z_ROTORE = -0.44               # dove comincia la parte che gira


def _ventola():
    p = [C.tornio('calotta', [(0.075, 0.0), (0.075, -0.012), (0.05, -0.06), (0.0, -0.065)], (0, 0, 0), 'bianco_smalto', seg=14),
         C.cil('asta', 0.016, 0.32, (0, 0, -0.06 - 0.16), 'bianco_smalto', seg=10),
         C.tornio('coprimotore', [(0.03, -0.37), (0.1, -0.4), (0.115, -0.43), (0.112, Z_ROTORE + 0.004), (0.0, Z_ROTORE + 0.004)], (0, 0, 0),
                  'bianco_smalto', seg=16)]
    fisso = C.unisci('I7_VentolaPale', p, (0, 0, 0))

    q = [C.tornio('motore', [(0.0, Z_ROTORE), (0.118, Z_ROTORE), (0.12, -0.49), (0.11, -0.52), (0.06, -0.55), (0.03, -0.585), (0.0, -0.6)],
                  (0, 0, 0), 'plastica_grigia', seg=16),
         C.cil('fascia', 0.121, 0.012, (0, 0, -0.465), 'ferro_medio', seg=16)]
    zp = -0.5
    for k in range(5):
        a = 2 * math.pi * k / 5
        ca, sa = math.cos(a), math.sin(a)
        # staffa che esce dal motore e pala inclinata di 10°
        q.append(C.box(f'staffa{k}', (0.16, 0.035, 0.01), (0.17 * ca, 0.17 * sa, zp + 0.006), 'ferro_scuro', smussa=0.004, seg=1, rot=(0, 0, a)))
        r0 = 0.2
        q.append(C.box(f'pala{k}', (R_PALE - r0, 0.14, 0.012), ((R_PALE + r0) / 2 * ca, (R_PALE + r0) / 2 * sa, zp), 'alluminio', smussa=0.006, seg=1,
                       rot=(math.radians(10), 0, a)))
    pale = C.unisci('I7_Pale', q, (0, 0, Z_ROTORE))
    C.figlio(pale, fisso)
    return fisso, pale


# ---------------------------------------------------------------- aspiratore quadrato
LE, HE = 0.50, 0.13


def _estrattore():
    a = LE / 2
    t = 0.015
    p = [C.box_da('piastra', (-a, -a, -0.012), (a, a, 0.0), 'bianco_smalto', smussa=0.006)]
    # cassa: quattro fianchi (vuota dentro)
    for nome, q0, q1 in (('n', (-a, a - t), (a, a)), ('s', (-a, -a), (a, -a + t)), ('e', (a - t, -a + t), (a, a - t)), ('w', (-a, -a + t), (-a + t, a - t))):
        p.append(C.box_da('fianco_' + nome, (q0[0], q0[1], -HE + 0.02), (q1[0], q1[1], -0.012), 'bianco_smalto', smussa=0.008, seg=1))
    # interno scuro sopra la girante, e il motorino
    p.append(C.box_da('fondo', (-a + t, -a + t, -0.02), (a - t, a - t, -0.012), 'ferro_scuro', smussa=0))
    p.append(C.cil('motorino', 0.05, 0.045, (0, 0, -0.04), 'ferro_scuro', seg=12))
    # cornice della griglia e lamelle
    for nome, q0, q1 in (('n', (-a, a - 0.04), (a, a)), ('s', (-a, -a), (a, -a + 0.04)), ('e', (a - 0.04, -a + 0.04), (a, a - 0.04)),
                         ('w', (-a, -a + 0.04), (-a + 0.04, a - 0.04))):
        p.append(C.box_da('cornice_' + nome, (q0[0], q0[1], -HE), (q1[0], q1[1], -HE + 0.02), 'plastica_bianca', smussa=0.008, seg=1))
    n = 7
    for k in range(n):
        y = -a + 0.04 + (LE - 0.08) * (k + 0.5) / n
        p.append(C.box(f'lamella{k}', (LE - 0.08, 0.012, 0.03), (0, y, -HE + 0.012), 'plastica_bianca', smussa=0, rot=(math.radians(35), 0, 0)))
    fisso = C.unisci('I7_Estrattore', p, (0, 0, 0))

    zg = -0.07
    q = [C.cil('mozzo', 0.04, 0.035, (0, 0, zg), 'plastica_grigia', smussa=0.008, seg=12)]
    for k in range(6):
        a6 = 2 * math.pi * k / 6
        q.append(C.box(f'pala{k}', (0.14, 0.06, 0.006), (0.11 * math.cos(a6), 0.11 * math.sin(a6), zg), 'plastica_grigia', smussa=0, seg=1,
                       rot=(math.radians(28), 0, a6)))
    girante = C.unisci('I7_Girante', q, (0, 0, zg))
    C.figlio(girante, fisso)
    return fisso, girante


# ---------------------------------------------------------------- plafoniera tonda
def _plafoniera():
    p = [C.tornio('base', [(0.0, 0.0), (0.175, 0.0), (0.175, -0.02), (0.16, -0.032), (0.0, -0.032)], (0, 0, 0), 'bianco_smalto', seg=24),
         C.tornio('diffusore', [(0.145, -0.03), (0.143, -0.06), (0.125, -0.09), (0.08, -0.105), (0.0, -0.11)], (0, 0, 0), 'luce_neon', seg=24),
         C.toro('ghiera', 0.148, 0.008, (0, 0, -0.032), 'ferro_medio', seg=24)]
    return C.unisci('I7_Plafoniera', p, (0, 0, 0))


# ---------------------------------------------------------------- rilevatore di fumo
def _rilevatore():
    p = [C.tornio('corpo', [(0.0, 0.0), (0.065, 0.0), (0.065, -0.02), (0.058, -0.03), (0.04, -0.038), (0.0, -0.04)], (0, 0, 0), 'plastica_bianca', seg=20),
         C.cil('camera', 0.032, 0.012, (0, 0, -0.044), 'plastica_bianca', smussa=0.004, seg=16)]
    # feritoie tutt'intorno alla camera
    for k in range(8):
        a = 2 * math.pi * k / 8
        p.append(C.box(f'feritoia{k}', (0.016, 0.005, 0.008), (0.033 * math.cos(a), 0.033 * math.sin(a), -0.044), 'plastica_grigia', smussa=0, rot=(0, 0, a)))
    p.append(C.sfera('spia', 0.006, (0.05, 0.0, -0.026), 'led_rosso', seg=8))
    return C.unisci('I7_RilevatoreFumo', p, (0, 0, 0))


def costruisci(contorno=True):
    C.collezione('I7 Soffitto')
    ventola, pale = _ventola()
    estr, girante = _estrattore()
    plaf = _plafoniera()
    fumo = _rilevatore()
    radici = [ventola, estr, plaf, fumo]
    ZC = 3.2                      # soffitto dell'anteprima

    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('soffitto', (-2.0, -1.0, ZC), (2.2, 1.0, ZC + 0.12), 'intonaco', smussa=0.01))
        cont.append(C.manichino((-1.0, -0.15, 0)))                  # sotto la ventola: 1,75 m contro 2,60
        cont += C.plastico(-2.0, -1.0, 2.2, 1.0, muri=())        # il pavimento, per la vista con la sagoma

    def posa():
        C.in_fila(radici, spazio=0.35)
        for o in radici:
            o.location.z = ZC
            o.location.y = 0.0
        pale.rotation_euler.z = math.radians(14)
        girante.rotation_euler.z = math.radians(10)

    tutti = radici + [pale, girante]
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont, 'pezzi': {'pale': pale, 'girante': girante},
        'viste': [dict(nome='', azimut=18, quota=-22, lente=50, posa=posa, inquadra=tutti, margine=0.93, lato=(1400, 800)),
                  dict(nome='scala', azimut=12, quota=4, lente=40, posa=posa, inquadra=tutti + cont[1:], margine=0.93, lato=(1400, 1000))],
    }
