# M3 · Personaggi non giocanti: sei figure del personale e dei visitatori, ognuna leggibile dagli abiti, figurine-
# giocattolo come i detenuti (vedi personaggi.py), ognuna con la sua espressione fissa.
#   Medico       camice bianco aperto, stetoscopio al collo, badge, camicia azzurra e cravatta blu; tranquillo (1,62 m)
#   CapoDArte    capo d'arte dell'officina: grembiule di cuoio a pettorina, camicia di jeans con le maniche
#                arrotolate, occhiali da lavoro alzati sulla fronte, scarponi; burbero                    (1,60 m)
#   Impiegato    camicia bianca, gilet bordeaux, cravatta, occhialini tondi, badge al collo; stanco      (1,55 m)
#   Direttore    completo grigio scuro con giacca e cravatta rossa, pochette, capelli grigi pettinati con la
#                riga; altezzoso                                                                         (1,66 m)
#   Tecnico      tecnico esterno: tuta arancione con bande rifrangenti, cappellino, borsa degli attrezzi
#                a tracolla, scarponi; allegro                                                           (1,64 m)
#   Visitatrice  visitatrice (una madre o una moglie in visita): maglia lilla, cardigan color cammello,
#                caschetto, orecchini, borsa rossa a tracolla; preoccupata                               (1,52 m)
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
        altezza=1.62, corporatura='media', pelle='pelle_3', capelli=('corti', 'capelli_neri'),
        faccia=dict(espressione='tranquillo', naso='lungo', mascella=0.16),
        abiti=dict(
            sopra=dict(colore='m_azzurro_divisa', maniche='lunghe', collo='colletto', orlo='dentro'),
            sotto=dict(colore='stoffa_grigia'),
            cintura='m_cuoio_nero', cravatta='m_blu_cravatta',
            giacca=dict(tipo='camice', colore='m_camice'),
            scarpe=dict(colore='m_cuoio_nero', tipo='scarpe'),
        ), accessori=['stetoscopio', 'badge']),
    'M3_CapoDArte': dict(
        altezza=1.60, corporatura='robusta', pelle='pelle_1', capelli=('corti', 'capelli_castani'),
        faccia=dict(espressione='burbero', barba='corta', naso='grosso', mascella=0.06),
        abiti=dict(
            sopra=dict(colore='m_jeans', maniche='gomito', collo='colletto', orlo='dentro', bottoni=4, tasca='due'),
            sotto=dict(colore='m_grigio_tuta'),
            grembiule=dict(tipo='pettorina', colore='similpelle'),
            scarpe=dict(colore='m_cuoio', tipo='scarponi'),
        ), accessori=['occhiali_lavoro']),
    'M3_Impiegato': dict(
        altezza=1.55, corporatura='magra', pelle='pelle_1', capelli=('calvo', 'capelli_castani'),
        faccia=dict(espressione='stanco', occhiali='tondi', naso='piccolo', mascella=0.20),
        abiti=dict(
            sopra=dict(colore='m_camicia_bianca', maniche='lunghe', collo='colletto', orlo='dentro'),
            sotto=dict(colore='m_grigio_completo'),
            cintura='m_cuoio_nero', cravatta='m_blu_cravatta',
            giacca=dict(tipo='gilet', colore='m_bordeaux'),
            scarpe=dict(colore='m_cuoio_nero', tipo='scarpe'),
        ), accessori=['badge_collo']),
    'M3_Direttore': dict(
        altezza=1.66, corporatura='media', pelle='pelle_1', capelli=('pettinati', 'capelli_grigi'),
        faccia=dict(espressione='altezzoso', naso='lungo', mascella=0.16),
        abiti=dict(
            sopra=dict(colore='m_camicia_bianca', maniche='lunghe', collo='colletto', orlo='dentro'),
            sotto=dict(colore='m_grigio_completo'),
            cravatta='stoffa_rossa',
            giacca=dict(tipo='giacca', colore='m_grigio_completo', pochette='m_camicia_bianca'),
            scarpe=dict(colore='m_cuoio_nero', tipo='scarpe'),
        ), accessori=[]),
    'M3_Tecnico': dict(
        altezza=1.64, corporatura='robusta', pelle='pelle_2', capelli=('corti', 'capelli_castani'),
        faccia=dict(espressione='allegro', barba='pizzetto', naso='tondo', mascella=0.10),
        abiti=dict(
            sopra=dict(colore='m_arancio_tuta', maniche='lunghe', collo='colletto', orlo='dentro', zip=True, tasca='due',
                       bande='m_rifrangente'),
            sotto=dict(colore='m_arancio_tuta', bande='m_rifrangente'),
            scarpe=dict(colore='m_cuoio', tipo='scarponi'),
            cappello=('baseball', 'm_tela_attrezzi'),
        ), accessori=['borsa_attrezzi']),
    'M3_Visitatrice': dict(
        altezza=1.52, corporatura='donna', pelle='pelle_2', capelli=('caschetto', 'capelli_castani'),
        faccia=dict(espressione='preoccupato', occhi='grandi', ciglia=True, sopracciglia_sottili=True, naso='piccolo',
                    labbra='m_rossetto', mascella=0.22),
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
        cont = C.plastico(-6.8, -1.3, 6.8, 0.7, muri=('N',), alto=2.6)

    def posa():
        C.in_fila(tutti, spazio=0.08)

    return {
        'nome': NOME, 'radici': tutti, 'contorno': cont, 'fbx': True,
        'viste': [dict(nome='', azimut=14, quota=7, lente=60, posa=posa, inquadra=tutti, margine=0.95, lato=(2400, 780))],
    }
