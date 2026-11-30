# A18 · Botola a pavimento e tombino del cortile: i due ingressi del cunicolo impianti (A20).
#   Botola (portineria e locale del gruppo elettrogeno): luce 0,80 × 0,80 m, telaio a filo pavimento, coperchio in
#   lamiera striata incernierato su un lato, con l'anello a scomparsa per sollevarlo. Sotto, il collare del pozzo
#   (scende 0,60 m: il resto è il pozzetto del cunicolo).
#   Tombino (cortile passeggi): chiusino quadro in ghisa 0,80 × 0,80 con la grata rotonda Ø 0,65 a feritoie,
#   posato in una cornice di cemento; sotto, il collare del pozzetto a pioli (A20_Pozzetto, luce 0,70 × 0,70).
#
# Oggetti per il gioco (origine a filo pavimento, al centro del foro):
#   A18_Botola             telaio e collare
#     A18_BotolaCoperchio  figlio; perno sull'asse delle cerniere (lato +Y: y = +0,42, z = -0,005). Si apre ruotando su X
#                          da 0 a -105° (si alza il lato davanti, quello con l'anello).
#   A18_Tombino            chiusino, cornice e collare
#     A18_Grata            figlio; origine al centro, a filo pavimento. Non ha cerniere: si solleva su Z (0 → +0,06)
#                          e poi si fa scivolare di lato.
import math
import bmesh
import comune as C

NOME = 'A18-botola-tombino'
LB = 0.80                    # luce della botola
RT = 0.30                    # raggio del foro del tombino
RG = 0.325                   # raggio della grata


def anello(nome, r0, r1, z0, z1, mat, seg=24):
    """Corona circolare piena fra i raggi r0 e r1, da z0 a z1 (asse Z)."""
    bm = bmesh.new()
    giri = []
    for r, z in ((r0, z0), (r1, z0), (r1, z1), (r0, z1)):
        giri.append([bm.verts.new((r * math.cos(2 * math.pi * i / seg), r * math.sin(2 * math.pi * i / seg), z)) for i in range(seg)])
    for k in range(4):
        A, B = giri[k], giri[(k + 1) % 4]
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1)


def buca_tonda(ob, nome, r, z0, z1, seg=32):
    """Fora ob con un cilindro verticale (come C.buca, ma tondo)."""
    t = C.cil(nome, r, z1 - z0, (0, 0, (z0 + z1) / 2), 'ferro_scuro', seg=seg)
    t.hide_render = True
    t.display_type = 'WIRE'
    m = ob.modifiers.new('Foro', 'BOOLEAN')
    m.operation = 'DIFFERENCE'
    m.object = t
    ob.modifiers.move(len(ob.modifiers) - 1, 0)
    return t


def collare(pref, luce, fondo, p, mat='cemento_scuro', sp=0.08):
    """Quattro pareti del pozzo sotto il foro quadrato."""
    a = luce / 2
    for nome, q0, q1 in (('n', (-a - sp, a), (a + sp, a + sp)), ('s', (-a - sp, -a - sp), (a + sp, -a)),
                         ('e', (a, -a), (a + sp, a)), ('w', (-a - sp, -a), (-a, a))):
        p.append(C.box_da(f'{pref}_{nome}', (q0[0], q0[1], fondo), (q1[0], q1[1], -0.02), mat, smussa=0.006))


def _botola():
    p = []
    a, t = LB / 2, 0.06
    # telaio ad angolare, a filo pavimento, con le zanche
    for nome, q0, q1 in (('n', (-a - t, a), (a + t, a + t)), ('s', (-a - t, -a - t), (a + t, -a)),
                         ('e', (a, -a), (a + t, a)), ('w', (-a - t, -a), (-a, a))):
        p.append(C.box_da(f'telaio_{nome}', (q0[0], q0[1], -0.06), (q1[0], q1[1], 0.0), 'ferro_scuro', smussa=0.006))
    collare('collare', LB + 0.12, -0.60, p)
    # metà fisse delle cerniere
    for x in (-0.24, 0.24):
        for dx in (-0.05, 0.05):
            p.append(C.cil(f'cern{x}{dx}', 0.018, 0.04, (x + dx, a + 0.02, -0.005), 'ferro_scuro', asse='X'))
    telaio = C.unisci('A18_Botola', p)

    q = []
    s = a - 0.008
    q.append(C.box_da('lamiera', (-s, -s, -0.03), (s, s, -0.002), 'ferro_medio', smussa=0.006))
    # bugne della lamiera striata
    n = 6
    for i in range(n):
        for j in range(n):
            x = -s + (i + 0.5) * 2 * s / n
            y = -s + (j + 0.5) * 2 * s / n
            if abs(x) < 0.12 and y < -s + 0.3:
                continue          # lì c'è la tasca dell'anello
            ang = math.radians(45 if (i + j) % 2 else -45)
            q.append(C.box(f'bugna{i}_{j}', (0.06, 0.016, 0.006), (x, y, -0.002), 'ferro_medio', smussa=0, rot=(0, 0, ang)))
    # tasca con l'anello per sollevarla
    yt = -s + 0.15
    q.append(C.box_da('tasca', (-0.09, yt - 0.06, -0.034), (0.09, yt + 0.06, -0.0005), 'ferro_scuro', smussa=0.01))
    q.append(C.cil('perno_anello', 0.012, 0.13, (0, yt + 0.035, -0.012), 'ferro_scuro', asse='X'))
    q.append(C.toro('anello', 0.045, 0.009, (0, yt - 0.01, -0.01), 'acciaio_anello', schiaccia=1.0, seg=18, rot=(0, 0, 0)))
    # metà mobili delle cerniere, con le bandelle sotto
    for x in (-0.24, 0.24):
        q.append(C.cil(f'cern{x}', 0.018, 0.055, (x, a + 0.02, -0.005), 'ferro_scuro', asse='X'))
        q.append(C.box_da(f'bandella{x}', (x - 0.025, a - 0.12, -0.012), (x + 0.025, a + 0.02, 0.0), 'ferro_scuro', smussa=0.003))
    cop = C.unisci('A18_BotolaCoperchio', q, (0, a + 0.02, -0.005))
    C.figlio(cop, telaio)
    return telaio, cop


def _tombino():
    p = []
    A = 0.40
    # cornice di cemento attorno al chiusino
    for nome, q0, q1 in (('n', (-0.55, A), (0.55, 0.55)), ('s', (-0.55, -0.55), (0.55, -A)),
                         ('e', (A, -A), (0.55, A)), ('w', (-0.55, -A), (-A, A))):
        p.append(C.box_da(f'cornice_{nome}', (q0[0], q0[1], -0.12), (q1[0], q1[1], 0.004), 'cemento', smussa=0.01))
    # chiusino quadro in ghisa con il foro tondo e la battuta della grata
    piastra = C.box_da('chiusino', (-A, -A, -0.07), (A, A, 0.0), 'ferro_scuro', smussa=0.008)
    buca_tonda(piastra, 'foro_grata', RG + 0.004, -0.045, 0.1)
    buca_tonda(piastra, 'foro', RT, -0.3, 0.1)
    p.append(piastra)
    # nervature in rilievo sul chiusino (quattro spigoli)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.box(f'nervatura{sx}{sy}', (0.09, 0.02, 0.006), (sx * 0.31, sy * 0.31, 0.0), 'ferro_scuro', smussa=0, rot=(0, 0, math.radians(45 * sx * sy))))
    collare('collare', 0.70, -0.50, p)
    tomb = C.unisci('A18_Tombino', p)

    q = []
    q.append(anello('orlo', RG - 0.05, RG, -0.04, 0.0, 'ferro_scuro', seg=28))
    n = 9
    for i in range(n):
        x = -RG + 0.05 + (i + 0.5) * (2 * RG - 0.1) / n
        if abs(x) < 0.02:
            continue
        L = 2 * math.sqrt(max(0.0, (RG - 0.03) ** 2 - x * x))
        q.append(C.box(f'sbarra{i}', (0.026, L, 0.04), (x, 0, -0.02), 'ferro_scuro', smussa=0.004))
    q.append(C.box('costola', (2 * RG - 0.06, 0.04, 0.036), (0, 0, -0.022), 'ferro_scuro', smussa=0.004))
    q.append(C.box('costola_y', (0.04, 2 * RG - 0.06, 0.036), (0, 0, -0.022), 'ferro_scuro', smussa=0.004))
    for sx in (-1, 1):
        q.append(C.box(f'presa{sx}', (0.05, 0.03, 0.01), (sx * (RG - 0.03), 0, -0.002), 'ferro_medio', smussa=0.003))
    grata = C.unisci('A18_Grata', q)
    C.figlio(grata, tomb)
    return tomb, grata


def costruisci(contorno=True):
    C.collezione('A18 Botola e tombino')
    botola, cop = _botola()
    tomb, grata = _tombino()

    Q = 0.9                  # il pavimento dell'anteprima è alzato (sotto lo zero non si vede niente)
    cont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        pav = C.box_da('pavimento_portineria', (-3.0, -1.8, 0), (-0.06, 1.8, Q), 'linoleum', smussa=0.02)
        C.buca(pav, 'foro_b', (LB + 0.28, LB + 0.28, 3), (-1.1, 0, Q))
        cort = C.box_da('cortile', (0.06, -1.8, 0), (3.2, 1.8, Q), 'asfalto', smussa=0.02)
        C.buca(cort, 'foro_t', (1.1, 1.1, 3), (1.2, 0, Q))
        cont += [pav, cort]
        cont.append(C.box_da('buio_b', (-1.6, -0.5, 0.02), (-0.6, 0.5, 0.06), 'lente', smussa=0))
        cont.append(C.box_da('buio_t', (0.75, -0.45, 0.02), (1.65, 0.45, 0.06), 'lente', smussa=0))

    def posa():
        botola.location = (-1.1, 0, Q)
        tomb.location = (1.2, 0, Q)
        cop.rotation_euler.x = math.radians(-72)
        grata.location = (0.22, -0.30, 0.045)
        grata.rotation_euler = (math.radians(-6), 0, math.radians(20))

    return {
        'nome': NOME, 'radici': [botola, tomb], 'contorno': cont, 'pezzi': {'coperchio': cop, 'grata': grata},
        'viste': [dict(nome='', azimut=18, quota=38, lente=50, posa=posa, inquadra=[botola, tomb, cop, grata], margine=0.72, lato=(1300, 900))],
    }
