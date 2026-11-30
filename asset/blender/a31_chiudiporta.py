# A31 · Chiudiporta a braccio con la guida, da montare sulla porta blindata A6 (via di fuga 1): la porta del gruppo
# elettrogeno "si richiude da sola". A6 non ce l'ha; questo pezzo si aggiunge senza rifarla e fa vedere perché la porta
# si chiude, e perché per tenerla aperta ci vuole il fermaporta (L20).
# Corpo argento sull'anta, in alto vicino alle cerniere, dalla parte verso cui la porta si apre (-Y); braccio piatto nero
# con il pattino che scorre nella guida d'alluminio fissata sulla cornice alta del telaio.
#
# Oggetti per il gioco (le coordinate sono quelle di A6: origine a terra al centro del vano, sull'asse del muro):
#   A31_Guida    la guida, fissa: va figlia di A6_Telaio con trasformazione nulla (o messa come A6_Telaio).
#   A31_Corpo    il corpo del chiudiporta. Origine sull'asse delle cerniere, come A6_Anta (x = -0,455, y = -0,105):
#                va figlio di A6_Anta con trasformazione nulla, così gira con l'anta.
#     A31_Braccio figlio del corpo: perno sull'asse del perno del corpo, in (0,10, -0,035) rispetto all'origine del
#                corpo, verticale. Ruota su Z (in Godot su Y, stesso verso) di un angolo ψ che dipende dall'apertura θ
#                dell'anta (θ = rotazione su Z di A6_Anta, da 0 a -100°), perché il pattino resti nella guida:
#                  Sx = 0,10·cos θ + 0,035·sin θ      Sy = 0,10·sin θ − 0,035·cos θ
#                  φ = asin((−0,0425 − Sy) / 0,30)       ψ = φ − θ
#                Valori pronti (θ → ψ): 0° → -1,4°; -15° → 18,3°; -30° → 37,2°; -45° → 55,2°; -60° → 71,8°;
#                -75° → 87,2°; -90° → 101,1°; -100° → 109,6°. A porta chiusa il braccio è a -1,4° (posa di riposo nel file).
#                (La funzione angolo_braccio() qui sotto fa lo stesso conto.)
import math
import comune as C

NOME = 'A31-chiudiporta'
PC = (-0.90 / 2 - 0.005, -0.105)       # asse delle cerniere di A6
A, CC = 0.10, 0.035                    # dove sta il perno del braccio sul corpo (lungo l'anta, davanti all'anta)
L = 0.30                               # lunghezza del braccio
YT = -0.0425                           # asse della guida, nel riferimento dell'anta (davanti alla cornice alta)
ZB = 2.195                             # quota del braccio

C.colori({'a31_argento': ('#C9CED3', 0.35, 0)})


def angolo_braccio(theta):
    """ψ in radianti (rotazione del braccio rispetto al corpo) per l'apertura θ dell'anta, in radianti."""
    sx = A * math.cos(theta) + CC * math.sin(theta)
    sy = A * math.sin(theta) - CC * math.cos(theta)
    phi = math.asin((YT - sy) / L)
    return phi - theta


def _guida():
    x0, x1 = PC[0] + 0.19, PC[0] + 0.47
    y0, y1 = PC[1] + YT - 0.0125, PC[1] - 0.025          # dalla cornice alta (y = -0,13) in avanti
    p = [C.box_da('guida', (x0, y0 - 0.006, 2.172), (x1, -0.13, 2.218), 'alluminio', smussa=0.006)]
    for x in (x0, x1):
        p.append(C.box_da(f'tappo{x}', (x - 0.006 if x == x0 else x - 0.012, y0 - 0.008, 2.168), (x + 0.012 if x == x0 else x + 0.006, -0.13, 2.222),
                          'plastica_nera', smussa=0.004))
    return C.unisci('A31_Guida', p, (0, 0, 0))


def _corpo():
    # tutto nel riferimento dell'anta chiusa: origine sull'asse delle cerniere, faccia -Y dell'anta a y = 0
    ox, oy = PC
    p = [C.box_da('corpo', (ox + 0.05, oy - 0.06, 1.99), (ox + 0.34, oy - 0.002, 2.07), 'a31_argento', smussa=0.018, seg=3),
         C.box_da('piastra', (ox + 0.04, oy - 0.006, 1.98), (ox + 0.35, oy, 2.08), 'ferro_medio', smussa=0.004),
         C.cil('perno', 0.009, 2.19 - 2.07, (ox + A, oy - CC, (2.07 + 2.19) / 2), 'ferro_scuro', seg=10),
         C.cil('regolazione', 0.008, 0.01, (ox + 0.3, oy - 0.03, 2.075), 'ottone', seg=8)]
    return C.unisci('A31_Corpo', p, (ox, oy, 0))


def _braccio():
    ox, oy = PC
    sx, sy = ox + A, oy - CC
    p = [C.box_da('braccio', (sx - 0.015, sy - 0.008, ZB - 0.011), (sx + L, sy + 0.008, ZB + 0.011), 'plastica_nera', smussa=0.006),
         C.cil('mozzo', 0.016, 0.03, (sx, sy, ZB), 'plastica_nera', seg=12, smussa=0.004),
         C.box_da('pattino', (sx + L - 0.02, sy - 0.012, 2.176), (sx + L + 0.02, sy + 0.012, 2.214), 'plastica_nera', smussa=0.005)]
    br = C.unisci('A31_Braccio', p, (sx, sy, 0))
    br.rotation_euler.z = angolo_braccio(0.0)
    return br


def costruisci(contorno=True):
    import a6_porta_blindata as A6
    C.collezione('A31 Chiudiporta')
    guida = _guida()
    corpo = _corpo()
    braccio = _braccio()
    C.figlio(braccio, corpo)

    cont, anta = [], None
    if contorno:
        # la porta A6 intera, solo per l'anteprima, con il corpo agganciato all'anta
        d = A6.costruisci(contorno=True)
        telaio = d['radici'][0]
        anta = [c for c in telaio.children if c.name == 'A6_Anta'][0]
        ant = C.collezione('Anteprima (non si esporta)')
        roba = [telaio, anta] + list(d['contorno'])
        for o in roba:
            for c in list(o.users_collection):
                c.objects.unlink(o)
            ant.objects.link(o)
        cont = roba

    def posa(gradi):
        def f():
            if anta is not None:
                t = math.radians(gradi)
                anta.rotation_euler.z = t
                # il corpo segue l'anta (nel gioco è suo figlio), il braccio si gira per restare nella guida
                corpo.location = (PC[0], PC[1], 0)
                corpo.rotation_euler.z = t
                braccio.rotation_euler.z = angolo_braccio(t)
        return f

    vista = [guida, corpo, braccio]
    return {
        'nome': NOME, 'radici': [guida, corpo], 'contorno': cont, 'pezzi': {'braccio': braccio},
        'viste': [dict(nome='', azimut=28, quota=8, lente=50, posa=posa(0), inquadra=vista + cont[:1], margine=0.9, lato=(1000, 1100)),
                  dict(nome='aperta', azimut=-35, quota=16, lente=50, posa=posa(-80), inquadra=vista + cont[:2], margine=0.9, lato=(1100, 1100))],
    }
