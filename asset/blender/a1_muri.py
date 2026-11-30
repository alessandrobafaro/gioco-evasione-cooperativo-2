# A1 · Muri a moduli: il kit per costruire i livelli sulla griglia da 0,5 m.
# Spessori come nelle planimetrie: esterni 40 cm (E40), interni 20 cm (I20), tramezzi 10 cm (T10).
# Altezze nette: 3,20 m (piani), 3,00 m (sotterraneo), 4,50 m (baia di carico).
#
# CONVENZIONE, uguale per tutti i pezzi
#   - Origine a terra (z = 0 è il pavimento finito) sul NODO di partenza della griglia.
#   - Il pezzo corre lungo +X, da x = 0 a x = L. L è la lunghezza nominale da asse ad asse (0,5, 1, 2 m ...).
#   - Lo spessore è centrato sull'asse, come nelle piante: il muro va da y = -s/2 a y = +s/2.
#   - La faccia INTERNA (la stanza) guarda -Y. Nei muri esterni la faccia +Y è quella di fuori, in cemento;
#     interni e tramezzi hanno intonaco e zoccolo su tutte e due le facce.
#   - Lo zoccolo verde alto 1,20 m è una mano di pittura da 5 mm che sporge dalla faccia.
#   - Nei muri esterni la metà di fuori scende 30 cm sotto l'origine: copre la testa del solaio (A2, spesso 30 cm),
#     così i piani impilati ogni 3,50 m non lasciano fessure sulla facciata.
#   - Niente smussi: i pezzi si toccano testa contro testa senza solchi, e i dritti si possono allungare con la scala
#     lungo X per le misure fuori griglia delle piante (3,80, 4,40, 10,60 ...).
#
# COME SI MONTANO
#   - Fila dritta: un pezzo dopo l'altro, testa contro testa (la x = L del primo è la x = 0 del secondo).
#   - Angolo a L: tutti e due i muri arrivano fino all'asse del nodo. Resta scoperto solo lo spigolo vivo, un quadratino
#     di s/2 × s/2, che chiude il pezzo Angolo: va nel nodo con la stessa posizione e rotazione del muro che PARTE
#     da quel nodo. Muri esterni: Angolo per lo spigolo verso fuori (cemento), AngoloDentro per lo spigolo verso
#     la stanza (angoli rientranti, come quelli del cortile). Interni e tramezzi: il pilastrino è uguale su tutte le
#     facce, si ruota di 90° in 90° attorno al nodo finché non chiude lo spigolo.
#   - Incrocio a T o a croce: NON serve un pezzo. Il muro passante resta intero; quello che arriva si ferma sull'asse
#     del passante e ci entra per metà spessore: niente buchi, niente facce sovrapposte, niente zoccolo che sfarfalla.
#   - Terminale: testata di un muro che finisce libero, lunga s/2 (da x = -s/2 a 0). Va messo con la posizione e la
#     rotazione del muro che parte dalla testata (o ruotato di 180° in fondo al muro: è simmetrico). Solo I20 e T10.
#   - Vani: il foro è centrato nel pezzo, che è lungo quanto il foro più due spallette, arrotondato al mezzo metro.
#     Il foro di una porta comprende il telaio (luce 0,90 → foro 1,06 × 2,18, come per la porta della cella A3).
#     Porte e finestre (A3-A12) hanno l'origine a terra al centro del vano, sull'asse del muro: si mettono nel punto
#     (L/2, 0, 0) del pezzo con la stessa rotazione. Le misure (tabella VANI) le usano anche i file delle porte.
#     Le spallette sono di 22 cm (Porta090, Portone140) o meno (Porta120 7 cm, Cancello180 5 cm): se nel nodo accanto
#     arriva un altro muro, fra il vano e il nodo ci vuole un dritto, se no il telaio ci finisce dentro.
#     Le porte da 0,90 (A3, A5, A6, A7) sono fatte per il muro da 20: nel tramezzo T10 il telaio sporge 6 cm per parte.
#     Uscita di sicurezza (A8), finestre (A9), serranda (A11) e portone (A12) sono fatti per il muro esterno E40.
#
# Nomi: A1_<spessore>_<altezza in cm>_<pezzo>, per esempio A1_E40_320_Dritto200, A1_I20_300_Porta090.
import comune as C

NOME = 'A1-muri'
ZOC = 1.20          # altezza dello zoccolo dipinto
PEL = 0.005         # spessore della pittura dello zoccolo
SOL = 0.30          # spessore del solaio, coperto dalla metà esterna dei muri di facciata
SP = {'E40': 0.40, 'I20': 0.20, 'T10': 0.10}

# vano: (larghezza, quota bassa, quota alta, lunghezza del pezzo). È il FORO nel muro: per le porte è la luce netta più
# il telaio (8 cm per parte e 8 in alto, come la porta della cella A3), per finestre e serranda è la luce.
# Le porte e le finestre (A3-A12) prendono le misure da qui.
VANI = {
    'Porta090':      (1.06, 0.00, 2.18, 1.5),    # luce 0,90 × 2,10: A3 cella, A5, A6, A7
    'Porta120':      (1.36, 0.00, 2.18, 1.5),    # luce 1,20 × 2,10: A8 uscita di sicurezza, depositi
    'Portone140':    (1.56, 0.00, 2.68, 2.0),    # luce 1,40 × 2,60: A12 portone sulla strada
    'Cancello180':   (1.90, 0.00, 2.45, 2.0),    # luce 1,80 × 2,40, imbotte da 5 cm: A4 cancello scorrevole
    'FinCella100':   (1.00, 1.20, 2.30, 2.0),    # A9 finestra della cella (in pianta: da x+1,50 a x+2,50 della cella)
    'FinUfficio150': (1.50, 0.90, 2.30, 2.0),    # A9 finestra d'ufficio
    'FinAlta200':    (2.00, 2.10, 2.80, 2.5),    # A9 finestra alta della mensa
    'Vetro140':      (1.40, 1.00, 2.10, 2.0),    # A10 vetro blindato
    'Serranda400':   (4.00, 0.00, 3.60, 5.0),    # A11 serranda della baia: guide e cassonetto stanno sulla faccia
}

# il kit: (spessore, altezza, pezzo)
DRITTI = ('Dritto050', 'Dritto100', 'Dritto200')
KIT = (
    [('E40', 3.20, p) for p in DRITTI + ('Angolo', 'AngoloDentro', 'Porta090', 'Porta120', 'Portone140',
                                          'FinCella100', 'FinUfficio150', 'FinAlta200')]
    + [('I20', 3.20, p) for p in DRITTI + ('Angolo', 'Terminale', 'Porta090', 'Porta120', 'Cancello180', 'Vetro140')]
    + [('T10', 3.20, p) for p in DRITTI + ('Angolo', 'Terminale', 'Porta090')]
    # sotterraneo: niente finestre e niente porte sull'esterno
    + [('E40', 3.00, p) for p in DRITTI + ('Angolo',)]
    + [('I20', 3.00, p) for p in DRITTI + ('Angolo', 'Terminale', 'Porta090', 'Porta120', 'Cancello180')]
    # baia di carico: la serranda sulla strada, la porta della dispensa e il cancello interno
    + [('E40', 4.50, p) for p in DRITTI + ('Angolo', 'Serranda400')]
    + [('I20', 4.50, p) for p in DRITTI + ('Angolo', 'Porta120', 'Cancello180')]
)


def nome_pezzo(tipo, h, pezzo):
    return f'A1_{tipo}_{round(h * 100)}_{pezzo}'


def _blocco(nome, x0, x1, y0, y1, z0, z1, mat, vani=()):
    """Parallelepipedo senza smussi, forato dai vani [(xa, xb, za, zb), ...]."""
    ob = C.box_da(nome, (x0, y0, z0), (x1, y1, z1), mat, smussa=0)
    for i, (xa, xb, za, zb) in enumerate(vani):
        # il taglio sborda dove il vano tocca i bordi del blocco, così non ci sono facce complanari
        xa = xa - 0.02 if xa <= x0 + 1e-6 else xa
        xb = xb + 0.02 if xb >= x1 - 1e-6 else xb
        za = za - 0.5 if za <= z0 + 1e-6 else za
        if xb <= x0 or xa >= x1 or zb <= z0 or za >= z1:
            continue
        C.buca(ob, f'{nome}_vano{i}', (xb - xa, (y1 - y0) + 0.2, zb - za), ((xa + xb) / 2, (y0 + y1) / 2, (za + zb) / 2))
    return ob


def _muro(nome, tipo, h, L, vano=None, x0=0.0, perno=None, xc=None, vani=None, piede=True):
    """Tratto di muro da x0 a x0 + L, con il vano (larghezza, z0, z1) centrato in xc (di solito a metà);
    oppure con più vani: vani = [(xc, (larghezza, z0, z1)), ...]."""
    s = SP[tipo]
    x1 = x0 + L
    if vani is None:
        vani = [(x0 + L / 2 if xc is None else xc, vano)] if vano else []
    v = [(c - w[0] / 2, c + w[0] / 2, w[1], w[2]) for c, w in vani]
    p = []
    if tipo == 'E40':
        p.append(_blocco('dentro', x0, x1, -s / 2, 0, 0, h, 'intonaco', v))
        p.append(_blocco('fuori', x0, x1, 0, s / 2, -SOL if piede else 0, h, 'cemento', v))
        facce = (-1,)
    else:
        p.append(_blocco('anima', x0, x1, -s / 2, s / 2, 0, h, 'intonaco', v))
        facce = (-1, 1)
    for f in facce:
        y0, y1 = (-s / 2 - PEL, -s / 2) if f < 0 else (s / 2, s / 2 + PEL)
        p.append(_blocco(f'zoccolo{f}', x0, x1, y0, y1, 0, ZOC, 'zoccolo', v))
    return C.unisci(nome, p, perno or (x0, 0, 0))


def _angolo(nome, tipo, h, dentro=False):
    """Pilastrino s/2 × s/2 che chiude lo spigolo vivo di un angolo a L (vedi in testa)."""
    s = SP[tipo]
    a = s / 2
    p = []
    if tipo == 'E40' and not dentro:
        p.append(C.box_da('spigolo', (-a, 0, -SOL), (0, a, h), 'cemento', smussa=0))
    else:
        # spigolo verso la stanza: nei muri esterni sta dalla parte -Y, negli altri dalla parte +Y
        sy = -1 if tipo == 'E40' else 1
        ya, yb = sorted((0, sy * a))
        p.append(C.box_da('spigolo', (-a, ya, 0), (0, yb, h), 'intonaco', smussa=0))
        yz = sy * a
        p.append(C.box_da('zoccolo_y', (-a - PEL, yz, 0), (0, yz + sy * PEL, ZOC), 'zoccolo', smussa=0))
        p.append(C.box_da('zoccolo_x', (-a - PEL, ya, 0), (-a, yb, ZOC), 'zoccolo', smussa=0))
    return C.unisci(nome, p, (0, 0, 0))


def _terminale(nome, tipo, h):
    """Testata di un muro che finisce libero: da x = -s/2 a 0, con lo zoccolo che gira sulla testa."""
    s = SP[tipo]
    a = s / 2
    p = [C.box_da('testa', (-a, -a, 0), (0, a, h), 'intonaco', smussa=0)]
    for f in (-1, 1):
        y0, y1 = (-a - PEL, -a) if f < 0 else (a, a + PEL)
        p.append(C.box_da(f'zoccolo{f}', (-a - PEL, y0, 0), (0, y1, ZOC), 'zoccolo', smussa=0))
    p.append(C.box_da('zoccolo_testa', (-a - PEL, -a, 0), (-a, a, ZOC), 'zoccolo', smussa=0))
    return C.unisci(nome, p, (0, 0, 0))


def pezzo(tipo, h, nome_p, nome=None):
    """Costruisce un pezzo del kit e lo restituisce (origine nel nodo di partenza)."""
    nome = nome or nome_pezzo(tipo, h, nome_p)
    if nome_p.startswith('Dritto'):
        return _muro(nome, tipo, h, int(nome_p[6:]) / 100)
    if nome_p in ('Angolo', 'AngoloDentro'):
        return _angolo(nome, tipo, h, dentro=nome_p == 'AngoloDentro')
    if nome_p == 'Terminale':
        return _terminale(nome, tipo, h)
    w, za, zb, L = VANI[nome_p]
    return _muro(nome, tipo, h, L, (w, za, zb))


def parete(tipo, h, x0, x1, vano=None, nome='parete', vani=None):
    """Muro da x0 a x1 con il vano (nome della tabella VANI, o (larghezza, z0, z1)) centrato in x = 0, oppure con più
    vani: vani = [(x del centro, nome o misure), ...]. Per le anteprime di porte e finestre: è fatto come i pezzi
    del kit, ma tutto d'un pezzo (niente giunti) e senza il piede sotto il pavimento. Origine in (0, 0, 0)."""
    mis = lambda v: VANI[v][:3] if isinstance(v, str) else v
    lista = [(c, mis(v)) for c, v in vani] if vani else ([(0.0, mis(vano))] if vano else [])
    return _muro(nome, tipo, h, x1 - x0, None, x0, (0, 0, 0), vani=lista, piede=False)


def _fila(oggetti, y, x0=0.0, spazio=0.35):
    """Mette i pezzi in fila lungo X a partire da x0 (per le anteprime)."""
    import bpy
    bpy.context.view_layer.update()
    x = x0
    for o in oggetti:
        pts = C._punti([o])
        a = min(p.x for p in pts) - o.location.x
        b = max(p.x for p in pts) - o.location.x
        o.location = (x - a, y, 0)
        x += (b - a) + spazio
    return x - spazio


def costruisci(contorno=True):
    C.collezione('A1 Muri a moduli')
    pezzi = {}
    for tipo, h, p in KIT:
        pezzi[(tipo, h, p)] = pezzo(tipo, h, p)
    radici = list(pezzi.values())

    cont = []
    mont = []
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        cont.append(C.box_da('pavimento_kit', (-0.5, -0.5, -0.08), (0.5, 0.5, 0), 'pavimento', smussa=0))
        # montaggio d'esempio: angolo di un'ala con una cella, un corridoio e un ripostiglio
        def metti(tipo, h, p, x, y, rz=0):
            ob = pezzo(tipo, h, p, nome=f'mont_{tipo}_{p}_{len(mont)}')
            ob.location = (x, y, 0)
            ob.rotation_euler.z = rz
            mont.append(ob)
            return ob
        import math
        q = math.pi / 2
        H = 3.20
        # facciata nord (E40) lungo +X a y = 5, interno verso -Y: angolo esterno a (0, 5)
        for x, p in ((0, 'Dritto050'), (0.5, 'FinCella100'), (2.5, 'Dritto100'), (3.5, 'FinUfficio150'),
                     (5.5, 'Dritto050'), (6, 'Dritto100')):
            metti('E40', H, p, x, 5)
        metti('E40', H, 'Angolo', 0, 5)
        # facciata ovest (E40) da (0, 0) a (0, 5) lungo +Y: la stanza sta a +X, cioè a -Y del pezzo ruotato
        for y, p in ((0, 'Dritto100'), (1, 'Porta120'), (2.5, 'Dritto200'), (4.5, 'Dritto050')):
            metti('E40', H, p, 0, y, q)
        # muro interno (I20) a T sulla facciata nord, da (3.5, 5) verso -Y, che finisce libero a (3.5, 2)
        for y, p in ((5, 'Dritto050'), (4.5, 'Porta090'), (3.5, 'Dritto100'), (2.5, 'Dritto050')):
            metti('I20', H, p, 3.5, y, -q)
        metti('I20', H, 'Terminale', 3.5, 2, q)
        # tramezzo (T10) a T sulla facciata, da (6, 5) verso -Y fino a (6, 3), poi ad angolo verso +X
        metti('T10', H, 'Dritto100', 6, 5, -q)
        metti('T10', H, 'Dritto100', 6, 4, -q)
        metti('T10', H, 'Dritto100', 6, 3)
        metti('T10', H, 'Angolo', 6, 3, q)
        cont += mont
        cont.append(C.box_da('pavimento_mont', (-1.0, -0.6, -0.08), (7.6, 6.0, 0), 'pavimento', smussa=0.02))
        # porte e finestre vere nei vani del montaggio (A7, A8, A9): si mettono nel punto (L/2, 0, 0) del pezzo
        import importlib
        def nel_vano(radice, x, y, rz, L):
            radice.location = (x + math.cos(rz) * L / 2, y + math.sin(rz) * L / 2, 0)
            radice.rotation_euler.z = rz
        a7 = importlib.import_module('a7_porte_ufficio').costruisci(contorno=False)
        a8 = importlib.import_module('a8_uscita_sicurezza').costruisci(contorno=False)
        a9 = importlib.import_module('a9_finestre').costruisci(contorno=False)
        C.collezione('Anteprima (non si esporta)')
        cella, mensa, ufficio = a9['radici']
        nel_vano(cella, 0.5, 5, 0, VANI['FinCella100'][3])
        nel_vano(ufficio, 3.5, 5, 0, VANI['FinUfficio150'][3])
        nel_vano(a8['radici'][0], 0, 1, q, VANI['Porta120'][3])
        nel_vano(a7['radici'][0], 3.5, 4.5, -q, VANI['Porta090'][3])
        a7['pezzi']['anta_legno'].rotation_euler.z = math.radians(-60)
        aperture = [cella, ufficio, a8['radici'][0], a7['radici'][0]]
        nascoste = [mensa, a7['radici'][1]]
        for o in nascoste:
            for c in [o] + list(o.children_recursive):
                c.hide_render = True
        for o in aperture:
            cont += [o] + list(o.children_recursive)

    def mostra(catalogo, montaggio):
        for o in radici:
            o.hide_render = not catalogo
        for o in cont[1:]:
            o.hide_render = not montaggio
        cont[0].hide_render = not catalogo

    def posa_kit(altezze):
        def f():
            mostra(True, False)
            for o in radici:
                o.location = (0, -50, 0)
                o.hide_render = True
            y = 0
            for h in altezze:
                for tipo in ('E40', 'I20', 'T10'):
                    fila = [pezzi[k] for k in pezzi if k[0] == tipo and k[1] == h]
                    if not fila:
                        continue
                    for o in fila:
                        o.hide_render = False
                    _fila(fila, y)
                    y += 4.6
            # il plastico sotto le file, con un margine
            vis = [o for o in radici if not o.hide_render]
            import bpy
            bpy.context.view_layer.update()
            pts = C._punti(vis)
            x0, x1 = min(p.x for p in pts) - 0.6, max(p.x for p in pts) + 0.6
            y0, y1 = min(p.y for p in pts) - 1.2, max(p.y for p in pts) + 0.8
            cont[0].location = ((x0 + x1) / 2, (y0 + y1) / 2, 0)
            cont[0].scale = (x1 - x0, y1 - y0, 1)
        return f

    def posa_montaggio():
        mostra(False, True)

    def visibili(altezze):
        return [pezzi[k] for k in pezzi if k[1] in altezze]

    return {
        'nome': NOME, 'radici': radici, 'contorno': cont,
        'viste': [
            dict(nome='kit-320', azimut=16, quota=34, lente=50, posa=posa_kit((3.20,)), inquadra=visibili((3.20,)),
                 margine=0.95, lato=(1600, 1000)),
            dict(nome='kit-300-450', azimut=16, quota=34, lente=50, posa=posa_kit((3.00, 4.50)), inquadra=visibili((3.00, 4.50)),
                 margine=0.95, lato=(1600, 1000)),
            dict(nome='montaggio', azimut=32, quota=44, lente=50, posa=posa_montaggio, inquadra=mont,
                 margine=0.92, lato=(1400, 1100)),
        ],
    }
