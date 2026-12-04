# M1 · I quattro detenuti giocabili, ognuno in abiti propri e nei quattro travestimenti (lavorante, cuoco, agente,
# medico): 4 × 5 = 20 modelli. In Italia i detenuti vestono abiti propri: ognuno ha un colore dominante, una sagoma,
# una testa, una faccia con la sua espressione fissa e un segno suo, che restano riconoscibili anche sotto i
# travestimenti (taglia, pelle, capelli, barba, occhiali, baffi). Sono figurine-giocattolo (vedi personaggi.py):
# testa grande e tonda, corpo a fagiolo, gambe corte. I nomi dei giocatori sono i loro colori:
#   Rosso    grosso e largo (1,68), testa rasata e barba nera, arrabbiato; felpa rossa col cappuccio, pantaloni della
#            tuta grigi
#   Giallo   lungo e secco (1,70), ricci castani e occhiali neri squadrati, preoccupato; maglietta gialla, jeans
#   Azzurro  basso e tondo (1,45, testa al 41 %), baffi e capelli grigi, coppola, furbo; camicia azzurra a maniche corte,
#            pantaloni beige
#   Verde    medio (1,58), capelli afro e berretto di lana arancione, allegro; giacca della tuta verde con la zip, tuta nera
# Travestimenti: lavorante (casacca e pantaloni grigi della divisa da lavoro), cuoco (giacca doppiopetto, cappello,
# grembiule), agente (la stessa divisa di M2), medico (camice e stetoscopio sopra gli abiti propri). Il cappello
# proprio (coppola, berretto) si toglie sotto i travestimenti.
#
# Oggetti per il gioco: M1_<Colore>_<Abito>, es. M1_Rosso_Propri, M1_Rosso_Lavorante, M1_Rosso_Cuoco,
# M1_Rosso_Agente, M1_Rosso_Medico. Ognuno è una mesh sola in T-pose per l'auto-rig di Mixamo, con l'origine a
# terra fra i piedi, e guarda verso -Y; tutti nell'origine. Nessuna parte mobile. Ognuno è esportato anche da solo
# in modelli/personaggi/<nome>.fbx. Il corpo lo costruisce personaggi.py.
import os
import bpy
import comune as C
import personaggi as P

NOME = 'M1-detenuti'

GIOCATORI = {
    'Rosso': dict(
        corpo=dict(altezza=1.68, corporatura='robusta', pelle='pelle_2', capelli=('rasati', 'm_rasato'),
                   faccia=dict(espressione='arrabbiato', barba='piena', peli='capelli_neri', naso='grosso', bocca='ghigno',
                               mascella=0.02)),
        propri=dict(
            sopra=dict(colore='m_rosso', maniche='lunghe', collo='cappuccio', fascia=True, tasca='marsupio'),
            sotto=dict(colore='m_grigio_tuta', tipo='tuta'),
            scarpe=dict(colore='m_nero_tuta', tipo='ginnastica', suola='m_suola', lacci='m_suola'),
        ), accessori=[]),
    'Giallo': dict(
        corpo=dict(altezza=1.70, corporatura='magra', pelle='pelle_1', capelli=('ricci', 'capelli_castani'),
                   faccia=dict(espressione='preoccupato', occhiali='quadri', naso='lungo', mascella=0.20)),
        propri=dict(
            sopra=dict(colore='m_giallo', maniche='corte', collo='giro', orlo='fuori'),
            sotto=dict(colore='m_jeans', orlo_colore='m_jeans'),
            scarpe=dict(colore='m_cuoio', tipo='ginnastica', suola='m_suola'),
        ), accessori=['orologio']),
    'Azzurro': dict(
        corpo=dict(altezza=1.45, corporatura='tonda', pelle='pelle_3', capelli=('calvo', 'capelli_grigi'),
                   faccia=dict(espressione='furbo', baffi='folti', naso='grosso', mascella=0.04)),
        propri=dict(
            sopra=dict(colore='m_azzurro', maniche='corte', collo='colletto', orlo='fuori', bottoni=4, tasca='petto'),
            sotto=dict(colore='m_beige'),
            cintura='m_cuoio',
            scarpe=dict(colore='m_cuoio', tipo='scarpe'),
            cappello='coppola',
        ), accessori=[]),
    'Verde': dict(
        corpo=dict(altezza=1.58, corporatura='media', pelle='pelle_4', capelli=('afro', 'capelli_neri'),
                   faccia=dict(espressione='allegro', naso='tondo', mascella=0.12)),
        propri=dict(
            sopra=dict(colore='m_verde', maniche='lunghe', collo='zip', zip=True, zip_colore='m_suola', fascia=True,
                       fascia_colore='m_nero_tuta', polsini='m_nero_tuta', righe='m_suola'),
            sotto=dict(colore='m_nero_tuta', tipo='tuta', riga='m_suola'),
            scarpe=dict(colore='m_suola', tipo='ginnastica', suola='m_nero_tuta', lacci='m_nero_tuta'),
            cappello=('lana', 'm_lana_arancio'),
        ), accessori=[]),
}

ABITI = ('Propri', 'Lavorante', 'Cuoco', 'Agente', 'Medico')


def _abiti(g, tipo):
    """Abiti e accessori del giocatore g nel travestimento tipo."""
    propri = g['propri']
    if tipo == 'Propri':
        return dict(propri), list(g['accessori'])
    if tipo == 'Lavorante':
        return dict(
            sopra=dict(colore='m_lavorante', maniche='corte', collo='colletto', orlo='fuori', bottoni=4, tasca='petto'),
            sotto=dict(colore='m_lavorante_scuro'),
            scarpe=dict(colore='m_cuoio_nero', tipo='scarponi'),
        ), []
    if tipo == 'Cuoco':
        return dict(
            sopra=dict(colore='m_bianco_stoffa', maniche='lunghe', collo='coreana', orlo='fuori', bottoni='doppio',
                       bottoni_colore='m_quadri_cuoco'),
            sotto=dict(colore='m_quadri_cuoco'),
            grembiule=dict(tipo='vita', colore='m_bianco_stoffa'),
            scarpe=dict(colore='m_cuoio_nero', tipo='zoccoli'),
            cappello='cuoco',
        ), []
    if tipo == 'Agente':
        return P.abiti_agente()
    # medico: camice e stetoscopio sopra gli abiti propri, senza cappello; il cappuccio sparisce sotto il camice
    ab = dict(propri)
    ab.pop('cappello', None)
    sopra = dict(ab['sopra'])
    if sopra.get('collo') == 'cappuccio':
        sopra['collo'] = 'giro'
    sopra.pop('fascia', None)
    sopra.pop('tasca', None)
    sopra['orlo'] = 'dentro'
    ab['sopra'] = sopra
    ab['giacca'] = dict(tipo='camice', colore='m_camice')
    return ab, ['stetoscopio', 'badge']


def costruisci(contorno=True):
    C.collezione('M1 Detenuti')
    os.makedirs(os.path.join(C.DIR_MODELLI, 'personaggi'), exist_ok=True)
    tutti = {}
    for colore, g in GIOCATORI.items():
        for tipo in ABITI:
            abiti, acc = _abiti(g, tipo)
            nome = f'M1_{colore}_{tipo}'
            tutti[nome] = P.personaggio(nome, abiti=abiti, accessori=acc, **g['corpo'])
    for nome, ob in tutti.items():
        C.esporta_fbx('personaggi/' + nome, [ob])

    propri = [tutti[f'M1_{c}_Propri'] for c in GIOCATORI]
    varianti = [tutti[f'M1_Rosso_{t}'] for t in ABITI]

    cont = []
    if contorno:
        cont = C.plastico(-6.2, -1.3, 6.2, 0.7, muri=('N',), alto=2.6)

    def mostra(quali, spazio):
        for o in tutti.values():
            o.hide_render = o not in quali
            o.location = (0, 0, 0)
        C.in_fila(quali, spazio=spazio)

    def griglia():
        # tutti e venti: una riga per giocatore, una colonna per abito; i muri del plastico qui non servono
        for c in cont:
            c.hide_render = True
        for r, colore in enumerate(GIOCATORI):
            for c, tipo in enumerate(ABITI):
                o = tutti[f'M1_{colore}_{tipo}']
                o.hide_render = False
                o.location = ((c - 2) * 1.95, r * 2.4, 0)

    return {
        'nome': NOME, 'radici': list(tutti.values()), 'contorno': cont, 'fbx': True,
        'viste': [
            dict(nome='propri', azimut=14, quota=7, lente=60, posa=lambda: mostra(propri, 0.12), inquadra=propri,
                 margine=0.94, lato=(2000, 820)),
            dict(nome='travestimenti', azimut=14, quota=7, lente=60, posa=lambda: mostra(varianti, 0.08), inquadra=varianti,
                 margine=0.94, lato=(2200, 760)),
            dict(nome='tutti', azimut=8, quota=20, lente=60, posa=griglia, inquadra=list(tutti.values()),
                 margine=0.95, lato=(2000, 1500)),
        ],
    }
