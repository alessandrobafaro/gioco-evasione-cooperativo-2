# M3 · Personaggi non giocanti: sei figure del personale e dei visitatori, ognuna leggibile dagli abiti.
#   Medico       camice bianco aperto, stetoscopio al collo, badge, camicia azzurra e cravatta blu      (1,76 m)
#   CapoDArte    capo d'arte dell'officina: grembiule di cuoio a pettorina, camicia di jeans con le maniche
#                arrotolate, occhiali da lavoro alzati sulla fronte, scarponi                          (1,78 m)
#   Impiegato    camicia bianca, gilet bordeaux, cravatta, occhialini tondi, badge al collo            (1,70 m)
#   Direttore    completo grigio scuro con giacca e cravatta rossa, pochette, capelli grigi pettinati    (1,82 m)
#   Tecnico      tecnico esterno: tuta arancione con bande rifrangenti, cappellino, borsa degli attrezzi
#                a tracolla, scarponi                                                                  (1,78 m)
#   Visitatrice  visitatrice (una madre o una moglie in visita): maglia lilla, cardigan color cammello,
#                caschetto, orecchini, borsa rossa a tracolla                                         (1,66 m)
#
# Oggetti per il gioco: M3_Medico, M3_CapoDArte, M3_Impiegato, M3_Direttore, M3_Tecnico, M3_Visitatrice.
# Ognuno è una mesh sola in T-pose per l'auto-rig di Mixamo, con l'origine a terra fra i piedi, e guarda verso -Y;
# tutti nell'origine. Nessuna parte mobile. Ognuno è esportato anche da solo in modelli/personaggi/<nome>.fbx.
# Il corpo lo costruisce personaggi.py.
import os
import comune as C
import personaggi as P

NOME = 'M3-personaggi-non-giocanti'

PERSONAGGI = {
    'M3_Medico': dict(
        altezza=1.76, corporatura='media', pelle='pelle_3', capelli=('corti', 'capelli_neri'),
        faccia=dict(barba='corta', sopracciglia='normali', naso='lungo', bocca='sorriso', mascella=0.16),
        abiti=dict(
            sopra=dict(colore='m_azzurro_divisa', maniche='lunghe', collo='colletto', orlo='dentro'),
            sotto=dict(colore='stoffa_grigia'),
            cintura='m_cuoio_nero', cravatta='m_blu_cravatta',
            giacca=dict(tipo='camice', colore='m_camice'),
            scarpe=dict(colore='m_cuoio_nero', tipo='scarpe'),
        ), accessori=['stetoscopio', 'badge']),
    'M3_CapoDArte': dict(
        altezza=1.78, corporatura='robusta', pelle='pelle_1', capelli=('corti', 'capelli_castani'),
        faccia=dict(barba='corta', sopracciglia='folte', naso='grosso', bocca='seria', mascella=0.1),
        abiti=dict(
            sopra=dict(colore='m_jeans', maniche='gomito', collo='colletto', orlo='dentro', bottoni=4, tasca='due'),
            sotto=dict(colore='m_grigio_tuta'),
            grembiule=dict(tipo='pettorina', colore='similpelle'),
            scarpe=dict(colore='m_cuoio', tipo='scarponi'),
        ), accessori=['occhiali_lavoro']),
    'M3_Impiegato': dict(
        altezza=1.70, corporatura='magra', pelle='pelle_1', capelli=('calvo', 'capelli_castani'),
        faccia=dict(occhiali='tondi', sopracciglia='preoccupate', naso='piccolo', bocca='perplessa', mascella=0.22),
        abiti=dict(
            sopra=dict(colore='m_camicia_bianca', maniche='lunghe', collo='colletto', orlo='dentro'),
            sotto=dict(colore='m_grigio_completo'),
            cintura='m_cuoio_nero', cravatta='m_blu_cravatta',
            giacca=dict(tipo='gilet', colore='m_bordeaux'),
            scarpe=dict(colore='m_cuoio_nero', tipo='scarpe'),
        ), accessori=['badge_collo']),
    'M3_Direttore': dict(
        altezza=1.82, corporatura='media', pelle='pelle_1', capelli=('pettinati', 'capelli_grigi'),
        faccia=dict(sopracciglia='folte', naso='lungo', bocca='seria', mascella=0.1),
        abiti=dict(
            sopra=dict(colore='m_camicia_bianca', maniche='lunghe', collo='colletto', orlo='dentro'),
            sotto=dict(colore='m_grigio_completo'),
            cravatta='stoffa_rossa',
            giacca=dict(tipo='giacca', colore='m_grigio_completo', pochette='m_camicia_bianca'),
            scarpe=dict(colore='m_cuoio_nero', tipo='scarpe'),
        ), accessori=[]),
    'M3_Tecnico': dict(
        altezza=1.78, corporatura='robusta', pelle='pelle_2', capelli=('corti', 'capelli_castani'),
        faccia=dict(barba='pizzetto', sopracciglia='normali', naso='tondo', bocca='contento', mascella=0.14),
        abiti=dict(
            sopra=dict(colore='m_arancio_tuta', maniche='lunghe', collo='colletto', orlo='dentro', zip=True, tasca='due',
                       bande='m_rifrangente'),
            sotto=dict(colore='m_arancio_tuta', bande='m_rifrangente'),
            scarpe=dict(colore='m_cuoio', tipo='scarponi'),
            cappello=('baseball', 'm_tela_attrezzi'),
        ), accessori=['borsa_attrezzi']),
    'M3_Visitatrice': dict(
        altezza=1.66, corporatura='donna', pelle='pelle_2', capelli=('caschetto', 'capelli_castani'),
        faccia=dict(occhi='grandi', sopracciglia='sottili', naso='piccolo', bocca='sorriso', labbra='m_rossetto', mascella=0.26),
        abiti=dict(
            sopra=dict(colore='m_lilla', maniche='lunghe', collo='giro', orlo='fuori'),
            sotto=dict(colore='m_blu_scuro'),
            giacca=dict(tipo='cardigan', colore='m_cammello', bottoni_colore='m_cuoio'),
            scarpe=dict(colore='m_borsa_rossa', tipo='scarpe'),
        ), accessori=['borsa', 'orecchini']),
}


def costruisci(contorno=True):
    C.collezione('M3 Personaggi non giocanti')
    os.makedirs(os.path.join(C.DIR_MODELLI, 'personaggi'), exist_ok=True)
    tutti = [P.personaggio(nome, **dati) for nome, dati in PERSONAGGI.items()]
    for ob in tutti:
        C.esporta_fbx('personaggi/' + ob.name, [ob])

    cont = []
    if contorno:
        cont = C.plastico(-6.0, -1.2, 6.0, 0.7, muri=('N',), alto=2.6)

    def posa():
        C.in_fila(tutti, spazio=0.08)

    return {
        'nome': NOME, 'radici': tutti, 'contorno': cont, 'fbx': True,
        'viste': [dict(nome='', azimut=14, quota=7, lente=60, posa=posa, inquadra=tutti, margine=0.95, lato=(2400, 780))],
    }
