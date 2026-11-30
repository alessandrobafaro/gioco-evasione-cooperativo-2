# L22 · I quattro pranzi nel frigorifero della sala ristoro degli agenti (F17), via di fuga 1: pasta al ragù, cotoletta e
# patate, insalata di riso con tonno e uova, tofu e burger vegetale. Quello del portiere vegano è il tofu: lì dentro si
# mette il lassativo. Si devono distinguere a colpo d'occhio: vaschette trasparenti uguali (come la schiscetta di L16),
# il cibo che si vede dai fianchi e dal coperchio trasparente, e il bordo del coperchio di un colore per pranzo
# (rosso il ragù, giallo la cotoletta, blu il riso, verde il tofu, con il bollino della foglia).
# Oggetti da raccogliere. SCALA: grandezza vera appena ingrandita (circa 1,1:1): vaschette 19 × 13 × 6,5 cm.
#
# Oggetti per il gioco (quattro radici, tutte esportate nell'origine):
#   L22_PranzoRagu, L22_PranzoCotoletta, L22_PranzoRiso, L22_PranzoTofu
#                       la vaschetta (vuota dentro, pareti da 4 mm) con il cibo fuso dentro; in piedi sul piano XY, lunga
#                       lungo X, origine al centro della base (z = 0 è dove poggia).
#     L22_CoperchioRagu, L22_CoperchioCotoletta, L22_CoperchioRiso, L22_CoperchioTofu
#                       figli: il coperchio a pressione con le quattro clip. Origine al centro della sua faccia di sotto,
#                       a z = 0,065 sopra la vaschetta. Si apre alzandolo lungo +Z (0 → 0,06 m) e poi togliendolo di lato.
# Nel frigo F17 i ripiani hanno il piano a z = 0,93, 1,23 e 1,52 e sono larghi 0,53 m: ci stanno due vaschette per
# ripiano, una accanto all'altra.
import math
import random
import bmesh
import comune as C

NOME = 'L22-pranzi-frigo'
W, D, H = 0.19, 0.13, 0.065            # vaschetta
T = 0.004                              # pareti

C.colori({
    'l22_trasparente': ('#DCE9EE', 0.20, 0, 0.22),
    'l22_ragu':        ('#A63A24', 0.60, 0),
    'l22_pasta':       ('#EDC064', 0.70, 0),
    'l22_basilico':    ('#3F9A45', 0.60, 0),
    'l22_grana':       ('#F6EBC4', 0.80, 0),
    'l22_impanatura':  ('#D99A45', 0.85, 0),
    'l22_crosta':      ('#B4702C', 0.85, 0),
    'l22_patata':      ('#F2C95B', 0.75, 0),
    'l22_limone':      ('#F5DC45', 0.60, 0),
    'l22_riso':        ('#F4ECD2', 0.85, 0),
    'l22_piselli':     ('#6CB24A', 0.60, 0),
    'l22_mais':        ('#F4C431', 0.60, 0),
    'l22_peperone':    ('#D9442F', 0.55, 0),
    'l22_oliva':       ('#2B2A2E', 0.40, 0),
    'l22_tonno':       ('#C9967A', 0.80, 0),
    'l22_albume':      ('#FBF8F0', 0.50, 0),
    'l22_tuorlo':      ('#F6B323', 0.50, 0),
    'l22_tofu':        ('#F3EEDB', 0.80, 0),
    'l22_burger':      ('#7A8640', 0.85, 0),
    'l22_griglia':     ('#4E3A22', 0.85, 0),
    'l22_carota':      ('#EE8A3C', 0.70, 0),
    'l22_insalata':    ('#7DBA4F', 0.80, 0),
    'l22_pomodoro':    ('#E0402F', 0.40, 0),
})


# ---------------------------------------------------------------- vaschetta e coperchio
def _vaschetta(nome):
    """Vaschetta aperta in alto: una scatola con la faccia di sopra rientrata e scavata fino al fondo."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= W
        v.co.y *= D
        v.co.z = (v.co.z + 0.5) * H
    bm.faces.ensure_lookup_table()
    sopra = [f for f in bm.faces if f.normal.z > 0.9][0]
    ins = bmesh.ops.inset_region(bm, faces=[sopra], thickness=T, depth=0)
    r = bmesh.ops.extrude_face_region(bm, geom=[sopra])
    for e in r['geom']:
        if isinstance(e, bmesh.types.BMVert):
            e.co.z = T
    bmesh.ops.delete(bm, geom=[sopra], context='FACES')
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return C._oggetto(nome, bm, 'l22_trasparente', (0, 0, 0), (0, 0, 0), 0.005, 2)


def _coperchio(nome, colore, pref, bollino=False):
    q = []
    q.append(C.box_da(pref + 'lastra', (-W / 2 + 0.006, -D / 2 + 0.006, 0.0), (W / 2 - 0.006, D / 2 - 0.006, 0.006), 'l22_trasparente', smussa=0.002, seg=1))
    bordo = C.box_da(pref + 'bordo', (-W / 2 - 0.004, -D / 2 - 0.004, -0.004), (W / 2 + 0.004, D / 2 + 0.004, 0.012), colore, smussa=0.006, seg=2)
    C.buca(bordo, pref + 'bordo_foro', (W - 0.024, D - 0.024, 0.1), (0, 0, 0))
    q.append(bordo)
    for k, (q0, q1) in enumerate((((-0.025, -D / 2 - 0.011, -0.022), (0.025, -D / 2 - 0.003, 0.012)),
                                  ((-0.025, D / 2 + 0.003, -0.022), (0.025, D / 2 + 0.011, 0.012)),
                                  ((-W / 2 - 0.011, -0.022, -0.022), (-W / 2 - 0.003, 0.022, 0.012)),
                                  ((W / 2 + 0.003, -0.022, -0.022), (W / 2 + 0.011, 0.022, 0.012)))):
        q.append(C.box_da(f'{pref}clip{k}', q0, q1, colore, smussa=0.003, seg=1))
    if bollino:
        # bollino bianco con la foglia verde: "vegano"
        q.append(C.cil(pref + 'bollino', 0.022, 0.0016, (0.055, -0.025, 0.0068), 'plastica_bianca', seg=16))
        q.append(C.sfera(pref + 'foglia', 0.014, (0.055, -0.025, 0.008), 'plastica_verde', seg=10, scala=(1.0, 0.55, 0.12)))
        q.append(C.box(pref + 'nervo', (0.026, 0.002, 0.002), (0.055, -0.025, 0.0095), 'l22_basilico', smussa=0))
    return C.unisci(nome, q, (0, 0, 0))


def _fondo_cibo(pref, mat, alto):
    """Il cibo che riempie il fondo della vaschetta, fino a `alto`."""
    return C.box_da(pref + 'fondo', (-W / 2 + T + 0.002, -D / 2 + T + 0.002, T), (W / 2 - T - 0.002, D / 2 - T - 0.002, alto), mat, smussa=0.01, seg=2)


# ---------------------------------------------------------------- i quattro pranzi
def _ragu(p, rnd):
    p.append(_fondo_cibo('ragu_', 'l22_ragu', 0.032))
    for i in range(16):
        x = rnd.uniform(-W / 2 + 0.03, W / 2 - 0.03)
        y = rnd.uniform(-D / 2 + 0.025, D / 2 - 0.025)
        pe = C.cil(f'penna{i}', 0.0075, 0.036, (x, y, 0.036 + rnd.uniform(0, 0.012)), 'l22_pasta', asse='X', seg=6)
        pe.rotation_euler = (rnd.uniform(-0.3, 0.3), math.pi / 2 + rnd.uniform(-0.25, 0.25), rnd.uniform(0, math.pi))
        p.append(pe)
    for i in range(7):
        x = rnd.uniform(-W / 2 + 0.03, W / 2 - 0.03)
        y = rnd.uniform(-D / 2 + 0.025, D / 2 - 0.025)
        p.append(C.sfera(f'sugo{i}', 0.014, (x, y, 0.044), 'l22_ragu', seg=8, scala=(1.0, 0.9, 0.45)))
    p.append(C.sfera('basilico', 0.016, (0.02, 0.01, 0.054), 'l22_basilico', seg=8, scala=(1.0, 0.55, 0.2)))
    for i in range(6):
        p.append(C.box(f'grana{i}', (0.006, 0.006, 0.004), (rnd.uniform(-0.06, 0.06), rnd.uniform(-0.04, 0.04), 0.052), 'l22_grana', smussa=0,
                       rot=(0, 0, rnd.uniform(0, 3))))


def _cotoletta(p, rnd):
    # la cotoletta impanata, grande e un po' storta, a sinistra, con la fetta di limone sopra
    p.append(C.sfera('cotoletta', 0.05, (-0.03, -0.004, 0.02), 'l22_impanatura', seg=14, scala=(1.2, 0.85, 0.26)))
    p.append(C.sfera('cotoletta_coda', 0.03, (-0.002, 0.022, 0.021), 'l22_impanatura', seg=10, scala=(1.3, 0.8, 0.4)))
    for i in range(5):
        a = rnd.uniform(0, 2 * math.pi)
        r = rnd.uniform(0.0, 0.04)
        p.append(C.sfera(f'crosta{i}', 0.007, (-0.03 + r * math.cos(a), -0.004 + r * math.sin(a) * 0.75, 0.032), 'l22_crosta', seg=6, scala=(1, 1, 0.35)))
    p.append(C.cil('limone', 0.017, 0.005, (-0.04, -0.012, 0.035), 'l22_limone', seg=12))
    p.append(C.cil('limone_buccia', 0.019, 0.004, (-0.04, -0.012, 0.0335), 'plastica_bianca', seg=12))
    # le patatine fritte, ammucchiate a destra
    for i in range(10):
        x = 0.055 + rnd.uniform(-0.01, 0.01)
        y = rnd.uniform(-0.03, 0.03)
        z = 0.012 + (i % 3) * 0.01
        pa = C.box(f'patatina{i}', (0.042, 0.009, 0.009), (x, y, z), 'l22_patata', smussa=0.002, seg=1,
                   rot=(rnd.uniform(-0.2, 0.2), rnd.uniform(-0.25, 0.25), rnd.uniform(0.6, 2.5)))
        p.append(pa)
    for i in range(4):
        p.append(C.sfera(f'prezzemolo{i}', 0.004, (rnd.uniform(-0.06, -0.01), rnd.uniform(-0.035, 0.03), 0.033), 'l22_basilico', seg=6))


def _riso(p, rnd):
    p.append(_fondo_cibo('riso_', 'l22_riso', 0.036))
    for i in range(4):
        p.append(C.sfera(f'mucchio{i}', 0.02, (rnd.uniform(-0.07, 0.07), rnd.uniform(-0.04, 0.04), 0.036), 'l22_riso', seg=8, scala=(1, 1, 0.4)))
    # le uova sode tagliate a metà
    for i, (x, y) in enumerate(((-0.045, -0.02), (-0.012, 0.025))):
        p.append(C.sfera(f'albume{i}', 0.019, (x, y, 0.041), 'l22_albume', seg=10, scala=(1.25, 0.95, 0.42)))
        p.append(C.sfera(f'tuorlo{i}', 0.0105, (x, y, 0.047), 'l22_tuorlo', seg=10, scala=(1, 1, 0.45)))
    # il tonno a pezzi
    for i, (x, y) in enumerate(((0.035, -0.025), (0.06, 0.012), (0.03, 0.03), (0.015, -0.005))):
        p.append(C.box(f'tonno{i}', (0.022, 0.016, 0.012), (x, y, 0.044), 'l22_tonno', smussa=0.004, seg=1, rot=(0.2, -0.15, rnd.uniform(0, 3))))
    # piselli, mais, peperone e olive
    for nome, mat, n, forma in (('pisello', 'l22_piselli', 5, 's'), ('mais', 'l22_mais', 6, 'b'), ('peperone', 'l22_peperone', 5, 'b'),
                                ('oliva', 'l22_oliva', 3, 's')):
        for i in range(n):
            x, y = rnd.uniform(-0.08, 0.08), rnd.uniform(-0.045, 0.045)
            if forma == 's':
                p.append(C.sfera(f'{nome}{i}', 0.0055 if nome == 'pisello' else 0.0075, (x, y, 0.044), mat, seg=6))
            else:
                p.append(C.box(f'{nome}{i}', (0.009, 0.007, 0.006), (x, y, 0.043), mat, smussa=0.002, seg=1, rot=(0, 0, rnd.uniform(0, 3))))


def _tofu(p, rnd):
    # insalata sul fondo
    for i, (x, y) in enumerate(((-0.06, -0.025), (-0.06, 0.025), (0.06, 0.03), (0.065, -0.03), (0.0, 0.035))):
        p.append(C.sfera(f'foglia{i}', 0.026, (x, y, 0.014), 'l22_insalata', seg=8, scala=(1.0, 0.8, 0.35)))
    # il burger vegetale con le righe della griglia e i pezzetti di verdura
    xb = 0.035
    p.append(C.cil('burger', 0.037, 0.016, (xb, 0.0, 0.026), 'l22_burger', smussa=0.006, seg=16))
    for k in (-1, 0, 1):
        p.append(C.box(f'griglia{k}', (0.06 - 0.012 * abs(k), 0.005, 0.002), (xb, k * 0.015, 0.0345), 'l22_griglia', smussa=0, rot=(0, 0, 0.5)))
    for i in range(6):
        a = rnd.uniform(0, 2 * math.pi)
        r = rnd.uniform(0.01, 0.03)
        p.append(C.sfera(f'carota{i}', 0.003, (xb + r * math.cos(a), r * math.sin(a), 0.034), 'l22_carota' if i % 2 else 'l22_piselli', seg=6))
    # i cubetti di tofu
    for i, (x, y, z) in enumerate(((-0.055, -0.03, 0.022), (-0.03, -0.03, 0.022), (-0.055, -0.005, 0.022), (-0.03, -0.005, 0.022),
                                    (-0.055, 0.02, 0.022), (-0.03, 0.022, 0.022), (-0.042, -0.015, 0.045), (-0.04, 0.012, 0.045))):
        p.append(C.box(f'tofu{i}', (0.022, 0.022, 0.022), (x, y, z), 'l22_tofu', smussa=0.003, seg=1, rot=(0, 0, rnd.uniform(-0.2, 0.2))))
    # due pomodorini
    p.append(C.sfera('pomodoro0', 0.011, (0.015, 0.04, 0.03), 'l22_pomodoro', seg=10))
    p.append(C.sfera('pomodoro1', 0.011, (0.07, -0.042, 0.03), 'l22_pomodoro', seg=10))


PRANZI = (('Ragu', _ragu, 'plastica_rossa'), ('Cotoletta', _cotoletta, 'plastica_gialla'),
          ('Riso', _riso, 'plastica_blu'), ('Tofu', _tofu, 'plastica_verde'))


def costruisci(contorno=True):
    C.collezione('L22 Pranzi del frigo')
    radici, coperchi = [], []
    for k, (nome, cibo, colore) in enumerate(PRANZI):
        rnd = random.Random(11 + k)
        p = [_vaschetta(f'vaschetta_{nome}')]
        cibo(p, rnd)
        v = C.unisci(f'L22_Pranzo{nome}', p, (0, 0, 0))
        c = _coperchio(f'L22_Coperchio{nome}', colore, f'{nome}_', bollino=(nome == 'Tofu'))
        c.location = (0, 0, H)
        C.figlio(c, v)
        radici.append(v)
        coperchi.append(c)

    def posa(aperti):
        def f():
            for i, (v, c) in enumerate(zip(radici, coperchi)):
                v.location = ((i % 2) * 0.27 - 0.135, (i // 2) * 0.2 - 0.1, 0)
                v.rotation_euler.z = math.radians((-6, 4, 3, -5)[i])
                if aperti:
                    c.location = (0.0, 0.135, 0.012)
                    c.rotation_euler = (math.radians(-12), 0, 0)
                else:
                    c.location = (0, 0, H)
                    c.rotation_euler = (0, 0, 0)
        return f

    tutti = radici + coperchi
    return {
        'nome': NOME, 'radici': radici, 'contorno': [], 'pezzi': {c.name: c for c in coperchi},
        'viste': [dict(nome='', azimut=18, quota=34, lente=50, posa=posa(False), inquadra=tutti, margine=0.86, lato=(1200, 1000)),
                  dict(nome='aperti', azimut=18, quota=52, lente=50, posa=posa(True), inquadra=tutti, margine=0.86, lato=(1200, 1000))],
    }
