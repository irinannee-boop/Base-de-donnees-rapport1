
-- Pour chaque index : la requete visee, le plan SANS l'index, puis AVEC. Faire une capture des
-- colonnes "key" et "rows" de chaque EXPLAIN pour le rapport.
-- Les index sont crees dans 02_contraintes_triggers.sql. Si le plan "avec" choisit quand meme
-- un parcours complet (peu de lignes), lancer d'abord : ANALYZE TABLE client, document, article;
USE projet_devis_test;

-- Index 1 : idx_client_archive_nom_tel (recherche d'un client non archive par nom, EF-02)
EXPLAIN SELECT code, nom, num_tel FROM client IGNORE INDEX (idx_client_archive_nom_tel)
WHERE archive = FALSE AND nom LIKE 'Client%';
EXPLAIN SELECT code, nom, num_tel FROM client
WHERE archive = FALSE AND nom LIKE 'Client%';

-- Index 2 : idx_document_type_statut_date (devis en attente de reponse, tries par date : Q8, EF-15)
EXPLAIN SELECT iddoc, num, datecreation FROM document IGNORE INDEX (idx_document_type_statut_date)
WHERE type_doc = 'DEVIS' AND statut = 'envoye' ORDER BY datecreation;
EXPLAIN SELECT iddoc, num, datecreation FROM document
WHERE type_doc = 'DEVIS' AND statut = 'envoye' ORDER BY datecreation;

-- Index 3 : idx_article_famille_prix (catalogue d'une famille dans une fourchette de prix, EF-03)
EXPLAIN SELECT ref, designation, prix_unitaire_ht FROM article IGNORE INDEX (idx_article_famille_prix)
WHERE idfamille = 1 AND prix_unitaire_ht BETWEEN 10000 AND 60000;
EXPLAIN SELECT ref, designation, prix_unitaire_ht FROM article
WHERE idfamille = 1 AND prix_unitaire_ht BETWEEN 10000 AND 60000;
