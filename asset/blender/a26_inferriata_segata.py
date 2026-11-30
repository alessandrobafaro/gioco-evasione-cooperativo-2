# A26 · Inferriata segata, per la via di fuga dalle finestre (degenza dell'infermeria, officina, celle).
# Le tre inferriate di A9 (Cella, Mensa, Ufficio) con tre sbarre tagliate in alto e in basso e i piatti orizzontali
# tagliati ai due lati: misure, cornice, zanche, sbarre e piatti sono quelli di A9. Ogni taglio è una fessura netta di
# 1,2 cm (più larga del vero) con una fascia di metallo vivo chiaro per parte; i tagli delle sbarre sono un po' storti,
# come fatti a mano con il seghetto.
#   Cella    1,00 × 1,10 m, 6 sbarre: tagliate la 2a, 3a e 4a da sinistra (guardando da dentro); varco 0,51 × 0,89 m
#   Mensa    2,00 × 0,70 m, 14 sbarre: tagliate la 6a, 7a e 8a; varco 0,45 × 0,55 m
#   Ufficio  1,50 × 1,40 m, 10 sbarre: tagliate la 4a, 5a e 6a; varco 0,47 × 1,17 m
#
# Oggetti per il gioco (tre radici, ognuna con l'origine dove sta l'inferriata in A9):
#   A26_<F>_Inferriata  origine al centro dell'inferriata, come A9_<F>_Inferriata, cioè nel punto
#                       (0, 0,13, z media del vano) del telaio A9_<F>_Telaio: si mette al posto di quella, con la
#                       stessa posizione. Cornice, zanche, sbarre intere, monconi delle sbarre e dei piatti tagliati.
#   A26_<F>_Pezzo       figlio dell'inferriata: le tre sbarre tagliate con il loro tratto di piatto. Origine al centro
#                       del pezzo. Si toglie tirandolo verso -Y (verso la stanza): passa dalla luce del telaio.
import math
import bpy, bmesh
import comune as C
import a1_muri as A1
import a9_finestre as A9

NOME = 'A26-inferriata-segata'

C.colori({
    'a26_metallo_vivo': ('#E8ECEF', 0.25, 0),
    'a26_limatura':     ('#D3D8DC', 0.60, 0),
})
MAT = ['ferro_scuro', 'a26_metallo_vivo']

YI = A9.YI          # piano dell'inferriata, come in A9
F = 0.04            # piatto della cornice (A9)
K = 0.012           # larghezza della fessura del taglio
V = 0.024           # fascia di metallo vivo per parte
PEND = (0.20, -0.14, 0.24, -0.22, 0.12, -0.18)   # pendenza dei tagli delle sbarre (dz/dx): tagli fatti a mano

# per ogni finestra, come in A9: vano di A1, numero di sbarre, quote dei piatti (dal davanzale), raggio delle sbarre;
# poi le sbarre tagliate e le quote dei due tagli (dal davanzale)
FINESTRE = {
    'Cella':   dict(vano='FinCella100', n=6, piatti=(0.36, 0.74), r=0.019, tagliate=(1, 2, 3), tagli=(0.10, 1.00)),
    'Mensa':   dict(vano='FinAlta200', n=14, piatti=(0.35,), r=0.017, tagliate=(5, 6, 7), tagli=(0.07, 0.63)),
    'Ufficio': dict(vano='FinUfficio150', n=10, piatti=(0.45, 0.95), r=0.017, tagliate=(3, 4, 5), tagli=(0.12, 1.30)),
}


def _ogg(nome, bm, smussa=0.0, seg=2):
    """Oggetto con i due materiali (ferro e metallo vivo): l'indice di ogni faccia è già nella bmesh."""
    ob = C._oggetto(nome, bm, MAT[0], (0, 0, 0), (0, 0, 0), smussa, seg)
    ob.data.materials.append(C.materiale(MAT[1]))
    return ob


def _sbarra(nome, x, r, quote, pend, mats, tappi, seg=10):
    """Sbarra tonda verticale in x, divisa dagli anelli alle quote date (a metà sbarra), ognuno inclinato con la sua
    pendenza (dz/dx); mats = materiale di ogni tratto, tappi = materiale delle due teste (1 = metallo vivo)."""
    bm = bmesh.new()
    anelli = []
    for q, s in zip(quote, pend):
        giro = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            dx, dy = r * math.cos(a), r * math.sin(a)
            giro.append(bm.verts.new((x + dx, YI + dy, q + s * dx)))
        anelli.append(giro)
    for t, (A, B) in enumerate(zip(anelli, anelli[1:])):
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((A[i], A[j], B[j], B[i])).material_index = mats[t]
    bm.faces.new(anelli[0][::-1]).material_index = tappi[0]
    bm.faces.new(anelli[-1]).material_index = tappi[1]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _ogg(nome, bm)


def _piatto(nome, xs, z, mats, tappi):
    """Piatto orizzontale come in A9 (5,2 × 4,4 cm), da xs[0] a xs[-1], diviso alle x intermedie."""
    bm = bmesh.new()
    y0, y1, z0, z1 = YI - 0.026, YI + 0.026, z - 0.022, z + 0.022
    anelli = [[bm.verts.new((x, y, zz)) for y, zz in ((y0, z0), (y1, z0), (y1, z1), (y0, z1))] for x in xs]
    for t, (A, B) in enumerate(zip(anelli, anelli[1:])):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((A[i], A[j], B[j], B[i])).material_index = mats[t]
    bm.faces.new(anelli[0][::-1]).material_index = tappi[0]
    bm.faces.new(anelli[-1]).material_index = tappi[1]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _ogg(nome, bm, smussa=0.007, seg=1)


def _inferriata(fin):
    d = FINESTRE[fin]
    w, z0, z1 = A1.VANI[d['vano']][:3]
    a, r, n = w / 2, d['r'], d['n']
    fisso, pezzo = [], []
    # cornice di piatto e zanche murate nelle spallette, come in A9
    for k, (q0, q1) in enumerate((((-a, z0), (-a + F, z1)), ((a - F, z0), (a, z1)), ((-a + F, z0), (a - F, z0 + F)), ((-a + F, z1 - F), (a - F, z1)))):
        fisso.append(C.box_da(f'cornice{k}', (q0[0], YI - 0.012, q0[1]), (q1[0], YI + 0.012, q1[1]), 'ferro_scuro', smussa=0.005))
    for s in (-1, 1):
        for z in (z0 + (z1 - z0) * 0.25, z0 + (z1 - z0) * 0.75):
            fisso.append(C.box_da(f'zanca{s}{z}', (s * a, YI - 0.01, z - 0.025), (s * (a + 0.04), YI + 0.01, z + 0.025), 'ferro_scuro', smussa=0.004))
    # sbarre: quelle tagliate lasciano due monconi fissi; il tratto in mezzo va nel pezzo
    passo = (w - 2 * F) / n
    xs = [-a + F + passo * (k + 0.5) for k in range(n)]
    za, zb = z0 + F - 0.01, z1 - F + 0.01
    tb, tt = z0 + d['tagli'][0], z0 + d['tagli'][1]
    for k, x in enumerate(xs):
        if k not in d['tagliate']:
            fisso.append(_sbarra(f'sbarra{k}', x, r, (za, zb), (0, 0), (0,), (0, 0)))
            continue
        sb, st = PEND[k % len(PEND)], PEND[(k + 3) % len(PEND)]
        b0, b1, t0, t1 = tb - K / 2, tb + K / 2, tt - K / 2, tt + K / 2
        fisso.append(_sbarra(f'moncone_b{k}', x, r, (za, b0 - V, b0), (0, sb, sb), (0, 1), (0, 1)))
        fisso.append(_sbarra(f'moncone_a{k}', x, r, (t1, t1 + V, zb), (st, st, 0), (1, 0), (1, 0)))
        pezzo.append(_sbarra(f'tratto{k}', x, r, (b1, b1 + V, t0 - V, t0), (sb, sb, st, st), (1, 0, 1), (1, 1)))
    # piatti tagliati vicino alla prima sbarra intera, da tutte e due le parti (resta un moncone di 2-3 cm)
    xl = xs[min(d['tagliate'])] - 0.7 * passo
    xr = xs[max(d['tagliate'])] + 0.7 * passo
    for q in d['piatti']:
        z = z0 + q
        fisso.append(_piatto(f'piatto_s{q}', (-a + F, xl - K / 2 - V, xl - K / 2), z, (0, 1), (0, 1)))
        fisso.append(_piatto(f'piatto_d{q}', (xr + K / 2, xr + K / 2 + V, a - F), z, (1, 0), (1, 0)))
        pezzo.append(_piatto(f'piatto_p{q}', (xl + K / 2, xl + K / 2 + V, xr - K / 2 - V, xr - K / 2), z, (1, 0, 1), (1, 1)))
    inf = C.unisci(f'A26_{fin}_Inferriata', fisso, (0, YI, (z0 + z1) / 2))
    pz = C.unisci(f'A26_{fin}_Pezzo', pezzo, ((xl + xr) / 2, YI, (tb + tt) / 2))
    C.figlio(pz, inf)
    return inf, pz, (xr - xl, tt - tb)


def _limatura(nome, x, y, z, r, k=0):
    """Mucchietto di limatura: una macchia schiacciata e qualche granello attorno (solo anteprima)."""
    out = [C.sfera(nome, r, (x, y, z), 'a26_limatura', seg=10, scala=(1, 0.75, 0.38))]
    for i in range(5):
        a = 1.3 * i + 0.7 * k
        d = r * (1.2 + 0.25 * (i % 3))
        out.append(C.box(f'{nome}_g{i}', (0.006, 0.004, 0.003), (x + d * math.cos(a), y + d * 0.8 * math.sin(a), z + 0.0015),
                         'a26_limatura', smussa=0, rot=(0, 0, a)))
    return out


def costruisci(contorno=True):
    C.collezione('A26 Inferriata segata')
    inf = {fin: _inferriata(fin) for fin in FINESTRE}
    radici = [inf[fin][0] for fin in FINESTRE]
    pezzo_c = inf['Cella'][1]

    cont, ante, sega = [], {}, None
    w, z0, z1 = A1.VANI['FinCella100'][:3]
    if contorno:
        C.collezione('Anteprima (non si esporta)')
        # la finestra della cella di A9 (senza la sua inferriata) nel muro esterno, con il pavimento della cella
        telaio, ante, inf9 = A9._cella()
        bpy.data.objects.remove(inf9)
        C.collezione('Anteprima (non si esporta)')
        cont += [telaio, ante['sx'], ante['dx']]
        cont.append(A1.parete('E40', 2.5, -0.85, 0.85, vano='FinCella100', nome='muro'))
        cont.append(C.box_da('pavimento', (-0.85, -0.95, -0.08), (0.85, -0.2, 0), 'pavimento', smussa=0.02))
        # limatura sul davanzale di fuori, sotto i tagli bassi
        d = FINESTRE['Cella']
        passo = (w - 2 * F) / d['n']
        for k in d['tagliate']:
            x = -w / 2 + F + passo * (k + 0.5)
            for j, (y, rr) in enumerate(((0.09, 0.026), (0.18, 0.036))):
                cont += _limatura(f'limatura{k}{j}', x + 0.012 * (k - 2), y, z0 + 0.015, rr, k + j)
            # un po' anche sul davanzale di dentro, accanto al seghetto
            cont += _limatura(f'limatura_dentro{k}', x + 0.03, -0.055 - 0.02 * (k % 2), z0 + 0.02, 0.022, k)
        # il seghetto di L3 posato sul davanzale di dentro
        import l3_attrezzi as L3
        sega, dz = L3._seghetto()
        sega.location = (0.12, -0.125, z0 + 0.02 + dz)
        sega.rotation_euler.z = math.radians(176)
        cont.append(sega)

    def posa():
        for fin in ('Mensa', 'Ufficio'):
            for o in [inf[fin][0], inf[fin][1]]:
                o.hide_render = True
        ante['sx'].rotation_euler.z = math.radians(-82)
        ante['dx'].rotation_euler.z = math.radians(78)
        # il pezzo appena tolto, appoggiato al muro sotto la finestra
        h = inf['Cella'][2][1] / 2
        t = math.radians(16)
        pezzo_c.location = (-0.06, -0.2 - h * math.sin(t) - 0.03, h * math.cos(t) + 0.03 * math.sin(t))
        pezzo_c.rotation_euler = (-t, 0, math.radians(3))

    mostra = [inf['Cella'][0], pezzo_c] + cont
    return {
        'nome': NOME, 'radici': radici, 'contorno': cont, 'pezzi': {fin: inf[fin][1] for fin in FINESTRE},
        'viste': [dict(nome='', azimut=22, quota=22, lente=50, posa=posa, inquadra=mostra, margine=0.95, lato=(1000, 1200))],
    }
