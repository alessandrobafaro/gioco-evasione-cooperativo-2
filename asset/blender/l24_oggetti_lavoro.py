# L24 · Gli oggetti che i detenuti hanno in mano mentre lavorano e mangiano (li mostra il gioco, non si raccolgono):
# i vassoi della mensa nei quattro stati del pasto, piatti e pile di piatti, casse e cassette, attrezzi da cucina, da
# pulizia, da lavanderia e da falegname, libri, il carrello da spingere e il portavassoi vuoto della mensa.
# Il gioco li mette in mano alle persone della simulazione secondo gioco/dati/oggetti_in_mano.json (vedi
# ARCHITETTURA.md, «Gli oggetti in mano agli NPC»). SCALA: grandezza vera; il cibo è un po' più alto del vero, perché
# si legga da qualche metro. Pochi triangoli (sui tavoli della mensa ce ne sono ventiquattro insieme) e nessuna parte
# mobile: ogni oggetto è una mesh sola, che il gioco fonde in una superficie.
#
# Origini e orientamento (radici separate, tutte esportate nell'origine):
#   - le cose che si posano (vassoi, piatti, pile, casse, cesta, sacco, libri, listello, carrello, secchio, mocio,
#     scopa): origine a terra al centro dell'ingombro, il davanti verso -Y (per i vassoi: dove sta chi mangia, con il
#     pane, il bicchiere e le posate);
#   - gli attrezzi che si impugnano (mestolo, coltello, forchetta, martello): origine al centro dell'impugnatura,
#     manico lungo +Z con la testa in alto (in Godot +Y: «dritto in mano», vedi Personaggio.mano());
#   - quelli piatti (spugna, straccio, ferro, pialla, carta vetrata, tagliere): appoggiati sul piano XY, origine al
#     centro della faccia di sotto.
#
#   L24_VassoioPranzo_1..4     vassoio della mensa (45 × 33 cm) con il piatto fondo (pasta al sugo), il piatto piano
#                              (carne e piselli), il panino, il bicchiere d'acqua e le posate: 1 pieno, 2 a metà,
#                              3 quasi finito, 4 vuoto (sporco: macchie di sugo, briciole, tovagliolo appallottolato)
#   L24_VassoioColazione_1..4  lo stesso con la tazza di caffellatte, due fette di pane con la marmellata e la mela
#   L24_Piatto                 piatto piano pulito, Ø 24 cm (per le pile del banco)
#   L24_PiattoPieno            piatto fondo con la pasta al sugo (quello che il cuoco riempie al banco)
#   L24_PilaPiatti             sei piatti puliti impilati;  L24_PilaPiattiSporchi  sei piatti sporchi con gli avanzi
#   L24_PilaVassoiSporchi      quattro vassoi sporchi impilati
#   L24_Cassetta               cassetta di plastica verde con pomodori, carote e un cespo d'insalata (50 × 30 cm)
#   L24_Cassa                  scatolone di cartone col nastro e l'etichetta (48 × 34 × 30 cm)
#   L24_Pacco                  scatola piccola dello spaccio, col nastro rosso (26 × 19 × 14 cm)
#   L24_Pentola                casseruola d'acciaio con due maniglie e il coperchio, Ø 30 cm
#   L24_Mestolo, L24_Coltello, L24_Forchetta, L24_Martello   attrezzi da impugnare (vedi sopra)
#   L24_Tagliere               tagliere di legno con le verdure a pezzi e mezzo pomodoro
#   L24_Spugna, L24_Straccio   per lavare e per pulire l'isola
#   L24_SecchioRuote           secchio giallo dei pavimenti su quattro ruote, con lo strizzatore e l'acqua
#   L24_SecchioMocio           lo stesso con il mocio infilato nello strizzatore (quello che si spinge)
#   L24_Mocio                  mocio a frange col manico lungo 1,30 m (origine a terra sotto le frange)
#   L24_Scopa                  scopa da esterni col manico lungo 1,25 m (origine a terra sotto la spazzola)
#   L24_Sacco                  sacco della biancheria sporca, chiuso col laccio (alto 62 cm)
#   L24_Cesta                  cesta di plastica col bucato bagnato (55 × 38 cm)
#   L24_PilaLenzuola           lenzuola pulite piegate, cinque, bianche e azzurre (40 × 30 cm)
#   L24_Ferro                  ferro da stiro
#   L24_Libro, L24_PilaLibri, L24_LibroAperto
#   L24_Listello               listello d'abete 120 × 7 × 3,5 cm;  L24_PezzoFinito  cassetta di legno montata
#   L24_Pialla, L24_CartaVetrata
#   L24_Carrello               carrello a due ripiani da spingere (80 × 50 cm, maniglione sul lato +Y, cioè dietro)
#   L24_PortavassoiVuoto       il portavassoi della mensa (C11_Portavassoi) senza vassoi: il gioco ci infila quelli
#                              sporchi che ci sono davvero (la scorta «carrello» della simulazione). Stesse misure e
#                              stessa origine di C11_Portavassoi; le guide sono a 0,33 + k·0,18 m (k = 0..6).
import math
import bpy
import comune as C
import c2_banco_distribuzione as C2     # i colori del vassoio e del cibo del banco
import c11_carrelli_inox as C11         # ruote e maniglie del portavassoi

NOME = 'L24-oggetti-lavoro'

C.colori({
    'l24_pasta':      ('#EDC25E', 0.80, 0),
    'l24_caffelatte': ('#B98656', 0.60, 0),
    'l24_marmellata': ('#B8323A', 0.50, 0),
    'l24_acqua':      ('#9CCFE6', 0.20, 0),
    'l24_acqua_sporca': ('#7C979B', 0.30, 0),
    'l24_frange':     ('#E4DFD2', 0.95, 0),
    'l24_sacco':      ('#DCD8CC', 0.95, 0),
    'l24_nastro':     ('#B78F55', 0.60, 0),
    'l24_cassetta':   ('#3F8F5A', 0.45, 0),
    'l24_carta_vetrata': ('#A9824C', 0.95, 0),
    'l24_azzurrino':  ('#CFE2F0', 0.90, 0),
    'l24_briciole':   ('#C8955A', 0.90, 0),
    'l24_cesta':      ('#4C8FC9', 0.45, 0),
})

LV, PV, HV = 0.45, 0.33, 0.022      # vassoio: lunghezza (X), profondità (Y), altezza del bordo


# ---------------------------------------------------------------- attrezzi di questo file
def B(nome, p0, p1, mat, rot=None):
    """Parallelepipedo senza smusso (costa 12 triangoli)."""
    b = C.box_da(nome, p0, p1, mat, smussa=0)
    if rot:
        b.rotation_euler = rot
    return b


def disco(nome, r, z, h, x, y, mat, seg=10, r2=None):
    return C.cil(nome, r, h, (x, y, z + h / 2), mat, seg=seg, r2=r2)


def palla(nome, r, x, y, z, mat, scala=(1, 1, 1), seg=8):
    return C.sfera(nome, r, (x, y, z), mat, seg=seg, scala=scala)


def cupola(nome, r, h, x, y, z0, mat, seg=10):
    """Mucchietto a cupola appoggiato in z0 (niente che sporga sotto il piatto)."""
    prof = [(0, z0), (r, z0), (r * 0.88, z0 + h * 0.45), (r * 0.55, z0 + h * 0.85), (0, z0 + h)]
    return C.tornio(nome, prof, (x, y, 0), mat, seg=seg)


def fondi(nome, parti, perno=(0, 0, 0)):
    return C.unisci(nome, parti, perno)


def vassoio(p, z0=0.0, x=0.0, y=0.0, mat='c2_vassoio', rot=0.0):
    """Vassoio aperto: fondo e quattro sponde (60 triangoli)."""
    s = 0.012
    a, b = LV / 2, PV / 2
    parti = [B('v_fondo', (-a, -b, z0), (a, b, z0 + 0.008), mat),
             B('v_sponda_n', (-a, b - s, z0), (a, b, z0 + HV), mat),
             B('v_sponda_s', (-a, -b, z0), (a, -b + s, z0 + HV), mat),
             B('v_sponda_e', (a - s, -b, z0), (a, b, z0 + HV), mat),
             B('v_sponda_w', (-a, -b, z0), (-a + s, b, z0 + HV), mat)]
    for o in parti:
        if rot:
            o.location.rotate(__import__('mathutils').Euler((0, 0, rot)))
            o.rotation_euler.z += rot
        o.location.x += x
        o.location.y += y
    p += parti


def piatto(nome, x, y, z, r=0.11, fondo=False, mat='ceramica', seg=12):
    """Piatto piano o fondo (tornio, pochi lati)."""
    if fondo:
        prof = [(0, z), (0.055, z), (r * 0.95, z + 0.035), (r, z + 0.04), (r * 0.9, z + 0.036), (0.05, z + 0.01), (0, z + 0.01)]
    else:
        prof = [(0, z), (0.07, z), (r * 0.95, z + 0.016), (r, z + 0.02), (r * 0.9, z + 0.017), (0.065, z + 0.006), (0, z + 0.006)]
    return C.tornio(nome, prof, (x, y, 0), mat, seg=seg)


def bicchiere(p, nome, x, y, z, livello):
    """Bicchiere di plastica: un tronco di cono, con l'acqua dentro a `livello` (0–1) vista dall'alto."""
    h = 0.095
    p.append(C.tornio(nome, [(0.026, z), (0.036, z + h), (0.031, z + h), (0.022, z + 0.008), (0, z + 0.008)], (x, y, 0), 'plastica_bianca', seg=10))
    if livello > 0:
        zl = z + 0.01 + (h - 0.02) * livello
        p.append(disco(nome + '_acqua', 0.023 + 0.011 * livello, zl - 0.004, 0.004, x, y, 'l24_acqua', seg=10))


def posate(p, nome, x, y, z, ang=0.0):
    p.append(B(nome + '_forchetta', (x - 0.085, y - 0.008, z), (x + 0.085, y + 0.008, z + 0.006), 'inox', rot=(0, 0, ang)))
    p.append(B(nome + '_coltello', (x - 0.085, y - 0.034, z), (x + 0.085, y - 0.02, z + 0.006), 'inox', rot=(0, 0, ang)))


# ---------------------------------------------------------------- vassoi della mensa
def vassoio_pranzo(stato):
    """stato: 1 pieno, 2 a metà, 3 quasi finito, 4 vuoto."""
    p = []
    vassoio(p)
    z = 0.008
    xf, xp, yb = -0.105, 0.11, 0.04          # piatto fondo, piatto piano, fila di dietro
    p.append(piatto('fondo', xf, yb, z, r=0.105, fondo=True))
    p.append(piatto('piano', xp, yb, z, r=0.105))
    k = {1: 1.0, 2: 0.6, 3: 0.28, 4: 0.0}[stato]
    if k > 0:
        # pasta al sugo: un mucchio giallo (cala col pasto) con il sugo rosso in cima
        rp = 0.082 * (0.35 + 0.65 * k)
        hp = rp * (0.55 + 0.35 * k)
        p.append(cupola('pasta', rp, hp, xf, yb, z + 0.01, 'l24_pasta'))
        rs = rp * 0.6
        p.append(cupola('sugo', rs, 0.018 * (0.5 + 0.5 * k), xf + 0.006, yb - 0.004, z + 0.01 + hp * 0.78, 'sugo', seg=8))
        # carne e piselli
        if stato <= 2:
            p.append(palla('carne', 0.05 * (0.55 + 0.45 * k), xp + 0.025, yb + 0.02, z + 0.03, 'c2_carne', scala=(1.3, 0.9, 0.5)))
        p.append(palla('piselli', 0.042 * (0.4 + 0.6 * k), xp - 0.035, yb - 0.03, z + 0.016, 'c2_verdure', scala=(1.1, 1, 0.5)))
    else:
        # avanzi: il sugo strisciato sui piatti, la forchetta nel piatto, il tovagliolo appallottolato
        p.append(palla('macchia_fondo', 0.04, xf + 0.02, yb + 0.01, z + 0.012, 'sugo', scala=(1.5, 0.8, 0.08), seg=8))
        p.append(palla('macchia_piano', 0.03, xp - 0.02, yb + 0.01, z + 0.007, 'c2_carne', scala=(1.4, 0.8, 0.1), seg=8))
        p.append(palla('tovagliolo', 0.032, xp + 0.04, yb - 0.04, z + 0.03, 'carta', scala=(1.2, 1.0, 0.8), seg=6))
    # panino davanti a sinistra
    if stato == 1:
        p.append(palla('panino', 0.05, -0.15, -0.1, z + 0.028, 'pane', scala=(1.35, 1.0, 0.7)))
    elif stato == 2:
        p.append(palla('panino', 0.042, -0.155, -0.1, z + 0.022, 'pane', scala=(1.0, 1.0, 0.65)))
    else:
        p.append(palla('briciole', 0.02, -0.15, -0.105, z + 0.004, 'l24_briciole', scala=(1.6, 1.0, 0.25), seg=6))
    bicchiere(p, 'bicchiere', 0.165, -0.105, z, {1: 1.0, 2: 0.6, 3: 0.25, 4: 0.0}[stato])
    if stato < 4:
        posate(p, 'posate', 0.0, -0.1, z)
    else:
        p.append(B('forchetta_nel_piatto', (xp - 0.07, yb - 0.008, z + 0.02), (xp + 0.08, yb + 0.008, z + 0.026), 'inox', rot=(0, 0, 0.4)))
    return fondi(f'L24_VassoioPranzo_{stato}', p)


def vassoio_colazione(stato):
    p = []
    vassoio(p)
    z = 0.008
    # tazza di caffellatte, dietro a destra
    xt, yt = 0.12, 0.05
    p.append(C.tornio('tazza', [(0.035, z), (0.045, z + 0.01), (0.048, z + 0.085), (0.043, z + 0.085), (0.04, z + 0.012), (0, z + 0.012)], (xt, yt, 0), 'bianco_smalto', seg=12))
    p.append(B('tazza_manico', (xt + 0.045, yt - 0.008, z + 0.025), (xt + 0.072, yt + 0.008, z + 0.07), 'bianco_smalto'))
    liv = {1: 0.9, 2: 0.55, 3: 0.2, 4: 0.0}[stato]
    if liv > 0:
        p.append(disco('caffellatte', 0.041, z + 0.012 + 0.065 * liv, 0.004, xt, yt, 'l24_caffelatte', seg=12))
    else:
        p.append(disco('fondo_tazza', 0.038, z + 0.012, 0.003, xt, yt, 'l24_briciole', seg=10))
    # fette di pane con la marmellata
    fette = {1: 2, 2: 1, 3: 0, 4: 0}[stato]
    for k in range(fette):
        x, y = -0.12 + 0.03 * k, 0.04 - 0.02 * k
        p.append(B(f'fetta{k}', (x - 0.06, y - 0.045, z + 0.012 * k), (x + 0.06, y + 0.045, z + 0.012 * k + 0.014), 'pane', rot=(0, 0, 0.25 * k)))
        p.append(B(f'marmellata{k}', (x - 0.045, y - 0.032, z + 0.012 * k + 0.014), (x + 0.045, y + 0.032, z + 0.012 * k + 0.018), 'l24_marmellata', rot=(0, 0, 0.25 * k)))
    if fette == 0:
        p.append(palla('briciole', 0.03, -0.11, 0.03, z + 0.004, 'l24_briciole', scala=(1.6, 1.0, 0.2), seg=6))
    # la mela davanti a sinistra (alla fine resta il torsolo)
    if stato <= 2:
        p.append(palla('mela', 0.04, -0.14, -0.1, z + 0.038, 'c2_mela', seg=10))
        p.append(B('picciolo', (-0.143, -0.103, z + 0.07), (-0.137, -0.097, z + 0.09), 'legno_scuro'))
    else:
        p.append(C.tornio('torsolo', [(0.022, z), (0.012, z + 0.02), (0.022, z + 0.045), (0, z + 0.05)], (-0.14, -0.1, 0), 'pane', seg=8))
    # bicchiere di succo e cucchiaino
    bicchiere(p, 'bicchiere', 0.165, -0.105, z, {1: 1.0, 2: 0.7, 3: 0.3, 4: 0.0}[stato])
    p.append(B('cucchiaino', (-0.06, -0.11, z), (0.07, -0.1, z + 0.005), 'inox'))
    if stato == 4:
        p.append(palla('tovagliolo', 0.032, 0.0, 0.03, z + 0.03, 'carta', scala=(1.2, 1.0, 0.8), seg=6))
    return fondi(f'L24_VassoioColazione_{stato}', p)


# ---------------------------------------------------------------- piatti e pile
def piatto_solo():
    return fondi('L24_Piatto', [piatto('piatto', 0, 0, 0, r=0.12, seg=12)])


def piatto_pieno():
    p = [piatto('fondo', 0, 0, 0, r=0.11, fondo=True)]
    p.append(cupola('pasta', 0.08, 0.07, 0, 0, 0.01, 'l24_pasta'))
    p.append(cupola('sugo', 0.048, 0.02, 0.006, -0.004, 0.064, 'sugo', seg=8))
    return fondi('L24_PiattoPieno', p)


def pila_piatti(nome, n, sporchi):
    p = []
    for k in range(n):
        p.append(piatto(f'p{k}', 0.004 * ((k * 3) % 3 - 1), 0.003 * ((k * 5) % 3 - 1), k * 0.019, r=0.12, seg=12))
    zt = n * 0.019
    if sporchi:
        p.append(disco('macchia', 0.07, zt + 0.004, 0.003, 0.01, 0.0, 'sugo', seg=8))
        p.append(palla('avanzo', 0.04, -0.03, 0.02, zt + 0.012, 'l24_pasta', scala=(1.2, 1, 0.4), seg=6))
        p.append(B('forchetta', (-0.08, -0.05, zt + 0.005), (0.07, -0.035, zt + 0.011), 'inox', rot=(0, 0, 0.3)))
    return fondi(nome, p)


def pila_vassoi_sporchi():
    p = []
    for k in range(4):
        vassoio(p, z0=k * 0.024, x=0.006 * (k % 2), y=-0.006 * (k % 2), rot=math.radians((k % 3 - 1) * 3))
    zt = 4 * 0.024
    p.append(piatto('piatto', -0.1, 0.03, zt, r=0.1))
    p.append(disco('macchia', 0.05, zt + 0.007, 0.003, -0.1, 0.03, 'sugo', seg=8))
    p.append(palla('tovagliolo', 0.032, 0.09, -0.04, zt + 0.025, 'carta', scala=(1.2, 1.0, 0.8), seg=6))
    p.append(C.cil('bicchiere', 0.03, 0.09, (0.12, 0.06, zt + 0.03), 'plastica_bianca', asse='X', seg=8, r2=0.036))
    return fondi('L24_PilaVassoiSporchi', p)


# ---------------------------------------------------------------- casse, cassette, pacchi
def cassetta():
    p = []
    a, b, h, s = 0.25, 0.15, 0.22, 0.012
    p += [B('fondo', (-a, -b, 0), (a, b, 0.015), 'l24_cassetta'),
          B('lato_n', (-a, b - s, 0), (a, b, h), 'l24_cassetta'), B('lato_s', (-a, -b, 0), (a, -b + s, h), 'l24_cassetta'),
          B('lato_e', (a - s, -b, 0), (a, b, h), 'l24_cassetta'), B('lato_w', (-a, -b, 0), (-a + s, b, h), 'l24_cassetta')]
    # le maniglie: due fessure scure sui lati corti
    for sx in (-1, 1):
        p.append(B(f'maniglia{sx}', (sx * a - 0.002, -0.05, h - 0.06), (sx * a + 0.002 * sx, 0.05, h - 0.035), 'gomma_nera'))
    # pomodori, carote, un cespo d'insalata che spuntano
    for k, (x, y) in enumerate(((-0.16, -0.07), (-0.09, -0.06), (-0.15, 0.03), (-0.07, 0.05))):
        p.append(palla(f'pomodoro{k}', 0.045, x, y, h - 0.02, 'sugo', seg=8))
    p.append(palla('insalata', 0.1, 0.1, 0.0, h - 0.03, 'c2_verdure', scala=(1.0, 0.9, 0.7), seg=8))
    for k in range(3):
        p.append(C.cil(f'carota{k}', 0.018, 0.2, (-0.02 + 0.02 * k, -0.06 + 0.06 * k, h - 0.01), 'arancio', asse='X', seg=6, r2=0.004))
    return fondi('L24_Cassetta', p)


def cassa():
    a, b, h = 0.24, 0.17, 0.30
    p = [B('scatola', (-a, -b, 0), (a, b, h), 'cartone'),
         B('nastro', (-0.035, -b - 0.002, h - 0.001), (0.035, b + 0.002, h + 0.002), 'l24_nastro'),
         B('nastro_davanti', (-0.035, -b - 0.003, h - 0.08), (0.035, -b, h), 'l24_nastro'),
         B('etichetta', (-0.16, -b - 0.003, 0.08), (0.04, -b, 0.17), 'carta'),
         B('riga1', (-0.145, -b - 0.004, 0.14), (0.02, -b - 0.003, 0.15), 'inchiostro'),
         B('riga2', (-0.145, -b - 0.004, 0.11), (-0.03, -b - 0.003, 0.12), 'inchiostro')]
    return fondi('L24_Cassa', p)


def pacco():
    a, b, h = 0.13, 0.095, 0.14
    p = [B('scatola', (-a, -b, 0), (a, b, h), 'cartone'),
         B('nastro', (-0.022, -b - 0.002, h - 0.001), (0.022, b + 0.002, h + 0.002), 'rosso_sicurezza'),
         B('nastro_l', (-a - 0.002, -0.022, h - 0.001), (a + 0.002, 0.022, h + 0.002), 'rosso_sicurezza'),
         B('etichetta', (-0.08, -b - 0.003, 0.04), (0.08, -b, 0.1), 'carta')]
    return fondi('L24_Pacco', p)


# ---------------------------------------------------------------- cucina
def pentola():
    r, h = 0.15, 0.15
    p = [C.tornio('corpo', [(0, 0), (r - 0.01, 0), (r, 0.01), (r, h), (r + 0.008, h + 0.004), (r - 0.006, h + 0.004), (0, h - 0.02)], (0, 0, 0), 'inox', seg=14),
         C.tornio('coperchio', [(r + 0.006, h + 0.004), (r - 0.01, h + 0.02), (0.05, h + 0.045), (0, h + 0.048)], (0, 0, 0), 'inox', seg=14),
         C.cil('pomolo', 0.02, 0.025, (0, 0, h + 0.06), 'plastica_nera', seg=8)]
    for s in (-1, 1):
        p.append(B(f'maniglia{s}', (s * r, -0.035, h - 0.045), (s * (r + 0.045), 0.035, h - 0.025), 'plastica_nera'))
    return fondi('L24_Pentola', p)


def mestolo():
    p = [B('manico', (-0.009, -0.004, -0.06), (0.009, 0.004, 0.26), 'inox'),
         C.tornio('coppa', [(0, 0.24), (0.04, 0.245), (0.05, 0.27), (0.045, 0.275), (0, 0.255)], (0, 0.02, 0), 'inox', seg=10),
         B('impugnatura', (-0.012, -0.007, -0.07), (0.012, 0.007, 0.06), 'plastica_nera')]
    return fondi('L24_Mestolo', p)


def coltello():
    p = [B('manico', (-0.013, -0.009, -0.055), (0.013, 0.009, 0.06), 'plastica_nera')]
    lama = [(-0.004, 0.06), (0.03, 0.06), (0.032, 0.12), (0.02, 0.2), (0.004, 0.24), (-0.004, 0.235)]
    # lama piatta nel piano XZ, sottile su Y
    import bmesh
    bm = bmesh.new()
    va = [bm.verts.new((x, -0.002, z)) for x, z in lama]
    vb = [bm.verts.new((x, 0.002, z)) for x, z in lama]
    bm.faces.new(va)
    bm.faces.new(list(reversed(vb)))
    for i in range(len(lama)):
        j = (i + 1) % len(lama)
        bm.faces.new((va[i], va[j], vb[j], vb[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    p.append(C._oggetto('lama', bm, 'inox', (0, 0, 0), (0, 0, 0), 0, 1))
    return fondi('L24_Coltello', p)


def forchetta():
    p = [B('manico', (-0.008, -0.003, -0.07), (0.008, 0.003, 0.07), 'inox'),
         B('testa', (-0.014, -0.003, 0.07), (0.014, 0.003, 0.1), 'inox')]
    for k in range(3):
        x = -0.01 + 0.01 * k
        p.append(B(f'rebbio{k}', (x - 0.0025, -0.003, 0.1), (x + 0.0025, 0.003, 0.135), 'inox'))
    return fondi('L24_Forchetta', p)


def tagliere():
    p = [B('asse', (-0.19, -0.13, 0), (0.19, 0.13, 0.022), 'legno_chiaro'),
         B('foro', (0.15, -0.02, 0.0225), (0.175, 0.02, 0.023), 'legno_scuro')]
    for k in range(6):
        x, y = -0.12 + 0.035 * (k % 3), -0.05 + 0.05 * (k // 3)
        p.append(B(f'pezzo{k}', (x - 0.014, y - 0.014, 0.022), (x + 0.014, y + 0.014, 0.046), 'c2_verdure' if k % 2 else 'arancio', rot=(0, 0, 0.3 * k)))
    p.append(C.tornio('pomodoro', [(0.04, 0.022), (0.035, 0.045), (0.0, 0.05)], (0.06, 0.03, 0), 'sugo', seg=10))
    p.append(B('carota', (0.0, -0.09, 0.022), (0.15, -0.06, 0.045), 'arancio'))
    return fondi('L24_Tagliere', p)


def spugna():
    p = [B('giallo', (-0.05, -0.035, 0), (0.05, 0.035, 0.025), 'plastica_gialla'),
         B('verde', (-0.05, -0.035, 0.025), (0.05, 0.035, 0.035), 'plastica_verde')]
    return fondi('L24_Spugna', p)


def straccio():
    p = [C.box('panno', (0.2, 0.14, 0.025), (0, 0, 0.0125), 'stoffa_blu', smussa=0.01, seg=1),
         palla('piega', 0.04, 0.06, 0.02, 0.025, 'stoffa_blu', scala=(1.4, 1, 0.5), seg=6)]
    return fondi('L24_Straccio', p)


# ---------------------------------------------------------------- pulizie
def _secchio(p):
    a, b, h = 0.2, 0.16, 0.3
    zb = 0.07
    p.append(C.box('vasca', (2 * a, 2 * b, h), (0, 0, zb + h / 2), 'plastica_gialla', smussa=0.03, seg=1))
    p.append(B('acqua', (-a + 0.02, -b + 0.02, zb + h - 0.004), (a - 0.12, b - 0.02, zb + h + 0.002), 'l24_acqua_sporca'))
    # strizzatore sul lato +X, con la leva
    p.append(B('strizzatore', (a - 0.14, -b - 0.01, zb + h - 0.03), (a + 0.01, b + 0.01, zb + h + 0.12), 'plastica_grigia'))
    p.append(B('fessura', (a - 0.12, -b + 0.02, zb + h + 0.119), (a - 0.03, b - 0.02, zb + h + 0.121), 'gomma_nera'))
    p.append(B('leva', (a - 0.04, -0.02, zb + h + 0.1), (a + 0.02, 0.02, zb + h + 0.42), 'plastica_grigia', rot=(0, math.radians(-20), 0)))
    # quattro ruote
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'ruota{sx}{sy}', 0.03, 0.025, (sx * (a - 0.04), sy * (b - 0.03), 0.03), 'gomma_nera', asse='Y', seg=8))
            p.append(B(f'perno{sx}{sy}', (sx * (a - 0.04) - 0.012, sy * (b - 0.03) - 0.012, 0.03), (sx * (a - 0.04) + 0.012, sy * (b - 0.03) + 0.012, zb + 0.01), 'ferro_medio'))
    # manico di filo
    p.append(B('manico', (-0.01, -b - 0.012, zb + h - 0.02), (0.01, b + 0.012, zb + h + 0.004), 'ferro_medio'))


def _mocio(p, inclina=0.0, x=0.0, y=0.0, z=0.0):
    """Mocio con le frange a terra in (x, y, z), manico lungo +Z inclinato di `inclina` attorno a Y."""
    parti = [C.cil('frange', 0.1, 0.12, (0, 0, 0.06), 'l24_frange', seg=8, r2=0.06),
             C.cil('ghiera', 0.03, 0.05, (0, 0, 0.13), 'plastica_blu', seg=8),
             C.cil('manico', 0.012, 1.2, (0, 0, 0.13 + 0.6), 'alluminio', seg=6),
             C.cil('pomolo', 0.018, 0.08, (0, 0, 1.33 - 0.04), 'plastica_blu', seg=6)]
    for k in range(5):
        a = 2 * math.pi * k / 5
        parti.append(C.cil(f'ciocca{k}', 0.025, 0.1, (0.1 * math.cos(a), 0.1 * math.sin(a), 0.04), 'l24_frange', seg=5))
    for o in parti:
        rot = __import__('mathutils').Euler((0, inclina, 0))
        o.location.rotate(rot)
        o.rotation_euler.y += inclina
        o.location += __import__('mathutils').Vector((x, y, z))
    p += parti


def secchio_ruote():
    p = []
    _secchio(p)
    return fondi('L24_SecchioRuote', p)


def secchio_mocio():
    p = []
    _secchio(p)
    _mocio(p, inclina=math.radians(-12), x=0.1, y=0.0, z=0.2)
    return fondi('L24_SecchioMocio', p)


def mocio():
    p = []
    _mocio(p)
    return fondi('L24_Mocio', p)


def scopa():
    p = [B('dorso', (-0.16, -0.03, 0.05), (0.16, 0.03, 0.09), 'plastica_rossa'),
         B('setole', (-0.15, -0.025, 0.0), (0.15, 0.025, 0.05), 'gomma_nera'),
         C.cil('manico', 0.012, 1.2, (0, 0, 0.09 + 0.6), 'legno_chiaro', seg=6),
         C.cil('tappo', 0.015, 0.04, (0, 0, 1.29 + 0.02), 'plastica_rossa', seg=6)]
    return fondi('L24_Scopa', p)


# ---------------------------------------------------------------- lavanderia
def sacco():
    prof = [(0.0, 0.0), (0.15, 0.0), (0.21, 0.08), (0.23, 0.25), (0.2, 0.44), (0.12, 0.53), (0.05, 0.56), (0.06, 0.6), (0.0, 0.62)]
    p = [C.tornio('sacco', prof, (0, 0, 0), 'l24_sacco', seg=10),
         C.toro('laccio', 0.055, 0.009, (0, 0, 0.555), 'stoffa_blu', seg=10),
         palla('nodo', 0.022, 0.06, -0.02, 0.56, 'stoffa_blu', seg=6)]
    return fondi('L24_Sacco', p)


def cesta():
    a, b, h, s = 0.27, 0.19, 0.26, 0.015
    p = [B('fondo', (-a + 0.02, -b + 0.02, 0), (a - 0.02, b - 0.02, 0.02), 'l24_cesta'),
         B('lato_n', (-a, b - s, 0), (a, b, h), 'l24_cesta'), B('lato_s', (-a, -b, 0), (a, -b + s, h), 'l24_cesta'),
         B('lato_e', (a - s, -b, 0), (a, b, h), 'l24_cesta'), B('lato_w', (-a, -b, 0), (-a + s, b, h), 'l24_cesta')]
    for sx in (-1, 1):
        p.append(B(f'maniglia{sx}', (sx * a - 0.003 * sx, -0.07, h - 0.06), (sx * (a + 0.004), 0.07, h - 0.03), 'gomma_nera'))
    for k, (x, y, r, m) in enumerate(((-0.12, -0.05, 0.11, 'lenzuolo'), (0.06, 0.04, 0.12, 'stoffa_blu'), (0.14, -0.08, 0.08, 'l24_azzurrino'),
                                      (-0.08, 0.08, 0.09, 'stoffa_grigia'))):
        p.append(palla(f'panno{k}', r, x, y, h - 0.03, m, scala=(1.2, 0.9, 0.55), seg=8))
    return fondi('L24_Cesta', p)


def pila_lenzuola():
    p = []
    for k in range(5):
        m = 'lenzuolo' if k % 2 == 0 else 'l24_azzurrino'
        dx, dy = 0.006 * ((k * 2) % 3 - 1), 0.005 * ((k * 5) % 3 - 1)
        p.append(C.box(f'telo{k}', (0.4, 0.3, 0.038), (dx, dy, 0.019 + k * 0.04), m, smussa=0.012, seg=1))
    return fondi('L24_PilaLenzuola', p)


def ferro():
    import bmesh
    # suola a punta (verso +X), corpo azzurro, manico sopra; origine sotto la suola, al centro
    pts = [(-0.11, -0.06), (0.05, -0.06), (0.12, 0.0), (0.05, 0.06), (-0.11, 0.06)]
    parti = []
    for nome, z0, z1, mat, k in (('suola', 0.0, 0.015, 'inox', 1.0), ('corpo', 0.015, 0.06, 'plastica_blu', 0.94)):
        bm = bmesh.new()
        vb = [bm.verts.new((x * k, y * k, z0)) for x, y in pts]
        vt = [bm.verts.new((x * k * 0.92, y * k * 0.92, z1)) for x, y in pts]
        bm.faces.new(vb)
        bm.faces.new(list(reversed(vt)))
        for i in range(len(pts)):
            j = (i + 1) % len(pts)
            bm.faces.new((vb[i], vb[j], vt[j], vt[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        parti.append(C._oggetto(nome, bm, mat, (0, 0, 0), (0, 0, 0), 0, 1))
    parti += [B('manico', (-0.09, -0.012, 0.1), (0.04, 0.012, 0.125), 'plastica_nera'),
              B('ritto_d', (-0.09, -0.012, 0.055), (-0.07, 0.012, 0.11), 'plastica_nera'),
              B('ritto_a', (0.03, -0.012, 0.055), (0.06, 0.012, 0.11), 'plastica_nera')]
    return fondi('L24_Ferro', parti)


# ---------------------------------------------------------------- biblioteca
def _libro(p, nome, x, y, z, w, d, h, mat, rot=0.0):
    p.append(B(nome + '_copertina', (x - w / 2, y - d / 2, z), (x + w / 2, y + d / 2, z + h), mat, rot=(0, 0, rot)))
    p.append(B(nome + '_pagine', (x - w / 2 + 0.006, y - d / 2 - 0.002, z + 0.004), (x + w / 2 - 0.004, y + d / 2 - 0.008, z + h - 0.004), 'carta', rot=(0, 0, rot)))


def libro():
    p = []
    _libro(p, 'l', 0, 0, 0, 0.22, 0.15, 0.035, 'cartella_rossa')
    return fondi('L24_Libro', p)


def pila_libri():
    p = []
    z = 0.0
    for k, (w, d, h, m) in enumerate(((0.24, 0.17, 0.04, 'cartella_azzurra'), (0.22, 0.15, 0.03, 'cartella_rossa'),
                                      (0.23, 0.16, 0.045, 'stoffa_verde'), (0.2, 0.14, 0.03, 'cartella_gialla'), (0.21, 0.15, 0.035, 'blu_letto'))):
        _libro(p, f'l{k}', 0.005 * (k % 2), -0.004 * (k % 3), z, w, d, h, m, rot=math.radians((k % 3 - 1) * 4))
        z += h
    return fondi('L24_PilaLibri', p)


def libro_aperto():
    p = [B('copertina', (-0.17, -0.12, 0), (0.17, 0.12, 0.006), 'cartella_azzurra'),
         C.box('pagine_s', (0.155, 0.22, 0.02), (-0.08, 0, 0.016), 'carta', smussa=0.008, seg=1),
         C.box('pagine_d', (0.155, 0.22, 0.02), (0.08, 0, 0.016), 'carta', smussa=0.008, seg=1)]
    for k in range(4):
        for s in (-1, 1):
            p.append(B(f'riga{k}{s}', (s * 0.08 - 0.055, -0.06 + 0.035 * k, 0.026), (s * 0.08 + 0.055, -0.056 + 0.035 * k, 0.0265), 'inchiostro'))
    return fondi('L24_LibroAperto', p)


# ---------------------------------------------------------------- officina
def listello():
    return fondi('L24_Listello', [B('legno', (-0.6, -0.035, 0), (0.6, 0.035, 0.035), 'legno_chiaro'),
                                  B('testa_a', (-0.601, -0.034, 0.001), (-0.598, 0.034, 0.034), 'compensato'),
                                  B('testa_b', (0.598, -0.034, 0.001), (0.601, 0.034, 0.034), 'compensato')])


def pezzo_finito():
    a, b, h, s = 0.21, 0.14, 0.18, 0.018
    p = [B('fondo', (-a, -b, 0), (a, b, s), 'compensato'),
         B('lato_n', (-a, b - s, 0), (a, b, h), 'legno_chiaro'), B('lato_s', (-a, -b, 0), (a, -b + s, h), 'legno_chiaro'),
         B('lato_e', (a - s, -b, 0), (a, b, h + 0.04), 'legno_scuro'), B('lato_w', (-a, -b, 0), (-a + s, b, h + 0.04), 'legno_scuro')]
    p.append(C.cil('maniglia', 0.012, 2 * a, (0, 0, h + 0.03), 'legno_scuro', asse='X', seg=6))
    return fondi('L24_PezzoFinito', p)


def martello():
    p = [B('manico', (-0.013, -0.009, -0.07), (0.013, 0.009, 0.23), 'legno_chiaro'),
         B('testa', (-0.055, -0.016, 0.2), (0.06, 0.016, 0.24), 'ferro_scuro'),
         B('penna', (-0.075, -0.012, 0.205), (-0.055, 0.012, 0.235), 'ferro_scuro')]
    return fondi('L24_Martello', p)


def pialla():
    p = [B('ceppo', (-0.12, -0.035, 0), (0.12, 0.035, 0.055), 'legno_scuro'),
         B('ferro', (-0.01, -0.03, 0.055), (0.02, 0.03, 0.08), 'ferro_medio', rot=(0, math.radians(-30), 0)),
         C.cil('pomolo', 0.02, 0.04, (0.085, 0, 0.075), 'legno_chiaro', seg=8),
         B('impugnatura', (-0.11, -0.012, 0.055), (-0.05, 0.012, 0.11), 'legno_chiaro')]
    return fondi('L24_Pialla', p)


def carta_vetrata():
    p = [B('tassello', (-0.06, -0.035, 0.004), (0.06, 0.035, 0.04), 'legno_chiaro'),
         B('carta', (-0.062, -0.037, 0), (0.062, 0.037, 0.004), 'l24_carta_vetrata')]
    return fondi('L24_CartaVetrata', p)


# ---------------------------------------------------------------- carrello da spingere
def carrello():
    a, b = 0.38, 0.24          # mezza lunghezza (X) e mezza larghezza (Y)
    p = []
    for z in (0.22, 0.62):
        p.append(B(f'ripiano{z}', (-a, -b, z), (a, b, z + 0.025), 'inox'))
        p.append(B(f'sponda_n{z}', (-a, b - 0.01, z), (a, b, z + 0.06), 'inox'))
        p.append(B(f'sponda_s{z}', (-a, -b, z), (a, -b + 0.01, z + 0.06), 'inox'))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.append(C.cil(f'montante{sx}{sy}', 0.014, 0.62, (sx * (a - 0.02), sy * (b - 0.02), 0.08 + 0.31), 'inox', seg=6))
            p.append(C.cil(f'ruota{sx}{sy}', 0.04, 0.03, (sx * (a - 0.05), sy * (b - 0.04), 0.04), 'gomma_nera', asse='X', seg=8))
    # maniglione dietro (+Y), all'altezza delle mani di chi spinge
    for sx in (-1, 1):
        p.append(C.cil(f'ritto{sx}', 0.012, 0.24, (sx * (a - 0.06), b + 0.03, 0.76), 'inox', seg=6))
    p.append(C.cil('maniglione', 0.018, 2 * a - 0.08, (0, b + 0.03, 0.87), 'plastica_nera', asse='X', seg=8))
    return fondi('L24_Carrello', p)


# ---------------------------------------------------------------- portavassoi vuoto (C11 senza i vassoi)
def portavassoi_vuoto():
    p = []
    CI, TP = 0.50, 0.025
    W = 2 * CI + 3 * TP
    D = 0.74
    x0 = -W / 2
    zb, zt = 0.20, 1.62
    xf = [x0 + TP / 2, 0.0, -x0 - TP / 2]
    p.append(C.box_da('fondo', (x0, -D / 2, zb - 0.05), (-x0, D / 2, zb), 'inox', smussa=0.008))
    for i, x in enumerate(xf):
        p.append(C.box_da(f'fiancata{i}', (x - TP / 2, -D / 2, zb), (x + TP / 2, D / 2, zt), 'inox', smussa=0.008, seg=1))
        for s in (-1, 1):
            p.append(C.cil(f'bordo{i}{s}', 0.016, zt - zb, (x, s * D / 2, (zb + zt) / 2), 'inox', seg=8))
    p.append(C.box_da('cielo', (x0 - 0.01, -D / 2 - 0.01, zt), (-x0 + 0.01, D / 2 + 0.01, zt + 0.025), 'inox', smussa=0.008))
    for s in (-1, 1):
        p.append(C.box_da(f'sponda_l{s}', (x0 - 0.01, s * (D / 2 + 0.01) - 0.012, zt + 0.02), (-x0 + 0.01, s * (D / 2 + 0.01) + 0.012, zt + 0.06), 'inox', smussa=0.006, seg=1))
        p.append(C.box_da(f'sponda_c{s}', (s * (-x0 + 0.01) - 0.012, -D / 2, zt + 0.02), (s * (-x0 + 0.01) + 0.012, D / 2, zt + 0.06), 'inox', smussa=0.006, seg=1))
    for k in range(7):
        z = 0.33 + k * 0.18
        for i, x in enumerate(xf):
            xa, xb = (x + TP / 2, x + TP / 2 + 0.022) if i == 0 else ((x - TP / 2 - 0.022, x - TP / 2) if i == 2 else (x - TP / 2 - 0.022, x + TP / 2 + 0.022))
            p.append(C.box_da(f'guida{k}{i}', (xa, -D / 2 + 0.01, z - 0.012), (xb, D / 2 - 0.01, z), 'acciaio_zincato', smussa=0))
    zc = zt + 0.025
    xb = x0 + 0.33
    p.append(C.box_da('bacinella', (xb - 0.25, -0.17, zc), (xb + 0.25, 0.17, zc + 0.13), 'plastica_grigia', smussa=0.02, seg=2))
    p.append(C.box_da('bacinella_acqua', (xb - 0.22, -0.14, zc + 0.12), (xb + 0.22, 0.14, zc + 0.135), 'c11_avanzi', smussa=0))
    xb2 = -x0 - 0.2
    p.append(C.tornio('bicchieri', [(0.032, zc), (0.04, zc + 0.02), (0.042, zc + 0.24), (0.044, zc + 0.26), (0.0, zc + 0.26)], (xb2, 0.05, 0), 'plastica_bianca', seg=10))
    for sx in (-1, 1):
        for sy in (-1, 1):
            C11._ruota(f'r{sx}{sy}', sx * (W / 2 - 0.07), sy * (D / 2 - 0.08), 0.05, zb - 0.05, p, fissa=sx > 0)
            p.append(C.cil(f'paracolpi{sx}{sy}', 0.035, 0.06, (sx * (W / 2 - 0.005), sy * (D / 2 - 0.005), zb - 0.025), 'gomma_nera', seg=10))
    xm = -x0 + 0.12
    for z in (0.9, 1.2):
        for sy in (-1, 1):
            p.append(C.cil(f'staffa{z}{sy}', 0.014, 0.12, (-x0 + 0.06, sy * 0.24, z), 'inox', asse='X', seg=8))
    for sy in (-1, 1):
        p.append(C.cil(f'montante_maniglia{sy}', 0.016, 0.36, (xm, sy * 0.24, 1.05), 'inox', seg=8))
    p.append(C11._tubo('maniglia', [(xm, -0.24, 1.2), (xm + 0.012, 0.0, 1.21), (xm, 0.24, 1.2)], 0.018, 'inox'))
    p.append(C.cil('impugnatura', 0.024, 0.34, (xm + 0.005, 0, 1.205), 'plastica_nera', asse='Y', seg=10))
    # stessa origine di C11_Portavassoi: centro dell'ingombro in X (i vassoi non sporgono di lato); in Y i vassoi
    # sporgono davanti e dietro quasi uguali, il centro resta a 0
    bpy.context.view_layer.update()
    pts = C._punti(p)
    cx = (min(v.x for v in pts) + max(v.x for v in pts)) / 2
    ob = C.unisci('L24_PortavassoiVuoto', p, (cx, 0, 0))
    ob.location = (0, 0, 0)
    return ob


# ---------------------------------------------------------------- costruzione
def costruisci(contorno=True):
    C.collezione('L24 Oggetti del lavoro')
    file_mensa = [vassoio_pranzo(k) for k in (1, 2, 3, 4)] + [vassoio_colazione(k) for k in (1, 2, 3, 4)]
    file_cucina = [piatto_solo(), piatto_pieno(), pila_piatti('L24_PilaPiatti', 6, False), pila_piatti('L24_PilaPiattiSporchi', 6, True),
                   pila_vassoi_sporchi(), cassetta(), cassa(), pacco(), pentola(), tagliere(), mestolo(), coltello(), forchetta(),
                   spugna(), straccio()]
    file_lavori = [secchio_ruote(), secchio_mocio(), mocio(), scopa(), sacco(), cesta(), pila_lenzuola(), ferro(), libro(),
                   pila_libri(), libro_aperto(), listello(), pezzo_finito(), martello(), pialla(), carta_vetrata(), carrello()]
    vuoto = portavassoi_vuoto()
    radici = file_mensa + file_cucina + file_lavori + [vuoto]

    def posa():
        for fila, y in ((file_mensa, 1.2), (file_cucina, 0.4), (file_lavori, -0.9)):
            C.in_fila(fila, spazio=0.12, y=y)
        vuoto.location = (0.0, 2.6, 0.0)

    return {
        'nome': NOME, 'radici': radici, 'contorno': [],
        'viste': [dict(nome='', azimut=20, quota=38, lente=50, posa=posa, inquadra=radici, margine=0.95, lato=(1800, 1300)),
                  dict(nome='vassoi', azimut=10, quota=45, lente=50, posa=posa, inquadra=file_mensa, margine=0.95, lato=(1800, 900)),
                  dict(nome='cucina', azimut=15, quota=35, lente=50, posa=posa, inquadra=file_cucina, margine=0.95, lato=(1800, 900)),
                  dict(nome='lavori', azimut=15, quota=30, lente=50, posa=posa, inquadra=file_lavori, margine=0.95, lato=(1800, 900))],
    }
