-- Labeaume en Musiques : modèle de données proposé (étude, décembre 2026)
-- Brouillon MySQL 8 / MariaDB, utf8mb4. Sert de support de discussion, pas de migration finale.
-- Vocabulaire : Événement = festival ou Quartiers de Saison ; Production = ce que LEM produit
-- (une ou plusieurs séances : résidence, concerts, ateliers…).
-- Convention : "participant" = un groupe OU une personne (participant_type + participant_id).

SET NAMES utf8mb4;

-- ============ Cadre temporel ============
CREATE TABLE evenement (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(255) NOT NULL,                       -- « Festival 2026 », « QS 2026-2027 »
  type ENUM('festival','quartiers_saison') NOT NULL,
  saison VARCHAR(20),                              -- « 2026-2027 »
  date_debut DATE, date_fin DATE,
  statut ENUM('preparation','en_cours','archivee') NOT NULL DEFAULT 'preparation'
);

CREATE TABLE jour (
  id INT AUTO_INCREMENT PRIMARY KEY,
  evenement_id INT NOT NULL,
  date DATE NOT NULL,
  libelle VARCHAR(255),                            -- « 1er week-end »
  ordre INT NOT NULL DEFAULT 0,
  UNIQUE KEY (evenement_id, date),
  FOREIGN KEY (evenement_id) REFERENCES evenement(id) ON DELETE CASCADE
);

CREATE TABLE moment (
  id INT AUTO_INCREMENT PRIMARY KEY,
  jour_id INT NOT NULL,
  nom VARCHAR(50) NOT NULL,                        -- matin, midi, aprem, soir
  heure_debut TIME, heure_fin TIME,
  ordre INT NOT NULL DEFAULT 0,
  FOREIGN KEY (jour_id) REFERENCES jour(id) ON DELETE CASCADE
);

-- ============ Annuaire et lieux ============
CREATE TABLE structure (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(255) NOT NULL,
  type ENUM('mairie','paroisse','agence','hebergement','traiteur','ecole','partenaire','autre') NOT NULL DEFAULT 'autre',
  adresse TEXT, telephone VARCHAR(50), email VARCHAR(255)
);

CREATE TABLE personne (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(255) NOT NULL, prenom VARCHAR(255),
  telephone VARCHAR(50), email VARCHAR(255),
  fonction VARCHAR(255),
  structure_id INT NULL,
  regime_alimentaire VARCHAR(255),
  est_equipe BOOLEAN NOT NULL DEFAULT FALSE,
  est_hebergeur BOOLEAN NOT NULL DEFAULT FALSE,
  FOREIGN KEY (structure_id) REFERENCES structure(id) ON DELETE SET NULL
);

CREATE TABLE lieu (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(255) NOT NULL,
  type ENUM('salle','eglise','plein_air','hebergement','cuisine','loge','restaurant','autre') NOT NULL DEFAULT 'autre',
  adresse TEXT, latitude DECIMAL(10,7), longitude DECIMAL(10,7), lien_carte VARCHAR(500),
  jauge INT,
  parent_id INT NULL,                              -- sous-lieu (Maison de Labeaume > salle du fond)
  structure_id INT NULL,                           -- gestionnaire (mairie, paroisse…)
  hebergeur_id INT NULL,                           -- hébergement chez l'habitant
  FOREIGN KEY (parent_id) REFERENCES lieu(id) ON DELETE SET NULL,
  FOREIGN KEY (structure_id) REFERENCES structure(id) ON DELETE SET NULL,
  FOREIGN KEY (hebergeur_id) REFERENCES personne(id) ON DELETE SET NULL
);

CREATE TABLE reservation_lieu (
  id INT AUTO_INCREMENT PRIMARY KEY,
  lieu_id INT NOT NULL, structure_id INT NULL, evenement_id INT NOT NULL,
  debut DATETIME, fin DATETIME,
  objet VARCHAR(255),                              -- concert, repli, cuisine, réunion
  statut ENUM('a_demander','demandee','validee_paroisse','signee_mairie','confirmee','refusee') NOT NULL DEFAULT 'a_demander',
  convention BOOLEAN NOT NULL DEFAULT FALSE,
  FOREIGN KEY (lieu_id) REFERENCES lieu(id),
  FOREIGN KEY (structure_id) REFERENCES structure(id) ON DELETE SET NULL,
  FOREIGN KEY (evenement_id) REFERENCES evenement(id) ON DELETE CASCADE
);

-- ============ Artistique ============
CREATE TABLE groupe (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(255) NOT NULL,                       -- un artiste seul = un groupe d'une personne
  discipline VARCHAR(255),
  effectif_habituel INT,
  contact_principal_id INT NULL,
  FOREIGN KEY (contact_principal_id) REFERENCES personne(id) ON DELETE SET NULL
);

CREATE TABLE groupe_contact (
  groupe_id INT NOT NULL, personne_id INT NOT NULL,
  role VARCHAR(100),                               -- musicien, booker, admin, technicien son
  PRIMARY KEY (groupe_id, personne_id),
  FOREIGN KEY (groupe_id) REFERENCES groupe(id) ON DELETE CASCADE,
  FOREIGN KEY (personne_id) REFERENCES personne(id) ON DELETE CASCADE
);

-- Une production peut combiner plusieurs dates et plusieurs types (résidence + 2 concerts) :
-- les types sont portés par les séances.
CREATE TABLE production (
  id INT AUTO_INCREMENT PRIMARY KEY,
  evenement_id INT NOT NULL,
  titre VARCHAR(255) NOT NULL,
  nature VARCHAR(255),                             -- libellé libre (« création », « ciné-concert »…)
  programme TEXT, duree VARCHAR(50),
  referent_id INT NULL,
  statut ENUM('idee','option','confirme','annule') NOT NULL DEFAULT 'option',
  FOREIGN KEY (evenement_id) REFERENCES evenement(id) ON DELETE CASCADE,
  FOREIGN KEY (referent_id) REFERENCES personne(id) ON DELETE SET NULL
);

CREATE TABLE participation (
  id INT AUTO_INCREMENT PRIMARY KEY,
  production_id INT NOT NULL, groupe_id INT NOT NULL,
  role VARCHAR(255),
  pros_h INT DEFAULT 0, pros_f INT DEFAULT 0, pros_autre INT DEFAULT 0,
  amateurs_h INT DEFAULT 0, amateurs_f INT DEFAULT 0, amateurs_autre INT DEFAULT 0,
  besoins_techniques TEXT,
  UNIQUE KEY (production_id, groupe_id),
  FOREIGN KEY (production_id) REFERENCES production(id) ON DELETE CASCADE,
  FOREIGN KEY (groupe_id) REFERENCES groupe(id)
);

CREATE TABLE contrat (
  id INT AUTO_INCREMENT PRIMARY KEY,
  participation_id INT NOT NULL,
  type ENUM('cession','contrat_travail','convention','autre') NOT NULL,
  montant DECIMAL(10,2),
  statut ENUM('a_faire','envoye','signe','paye') NOT NULL DEFAULT 'a_faire',
  sacem BOOLEAN DEFAULT FALSE, sacd BOOLEAN DEFAULT FALSE, due_faite BOOLEAN DEFAULT FALSE,
  FOREIGN KEY (participation_id) REFERENCES participation(id) ON DELETE CASCADE
);

CREATE TABLE seance (
  id INT AUTO_INCREMENT PRIMARY KEY,
  production_id INT NOT NULL,
  type ENUM('concert','generale','repetition','atelier','scolaire','residence','rencontre','autre') NOT NULL,
  debut DATETIME NOT NULL, fin DATETIME,
  lieu_id INT NULL, lieu_repli_id INT NULL, loge_id INT NULL,
  jauge INT, gratuit BOOLEAN DEFAULT FALSE, tarif VARCHAR(100),
  statut ENUM('prevue','reportee','annulee') NOT NULL DEFAULT 'prevue',
  FOREIGN KEY (production_id) REFERENCES production(id) ON DELETE CASCADE,
  FOREIGN KEY (lieu_id) REFERENCES lieu(id) ON DELETE SET NULL,
  FOREIGN KEY (lieu_repli_id) REFERENCES lieu(id) ON DELETE SET NULL,
  FOREIGN KEY (loge_id) REFERENCES lieu(id) ON DELETE SET NULL
);

CREATE TABLE invitation (
  id INT AUTO_INCREMENT PRIMARY KEY,
  seance_id INT NOT NULL,
  participant_type ENUM('groupe','personne') NOT NULL, participant_id INT NOT NULL,
  nombre INT NOT NULL DEFAULT 2,
  regle VARCHAR(255),
  FOREIGN KEY (seance_id) REFERENCES seance(id) ON DELETE CASCADE
);

-- ============ Logistique ============
CREATE TABLE vehicule (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(255) NOT NULL, places INT, proprietaire VARCHAR(255)
);

CREATE TABLE trajet (
  id INT AUTO_INCREMENT PRIMARY KEY,
  evenement_id INT NOT NULL,
  participant_type ENUM('groupe','personne') NOT NULL, participant_id INT NOT NULL,
  sens ENUM('arrivee','depart','run') NOT NULL,
  mode ENUM('train','avion','voiture_asso','voiture_pretee','autonome','minibus','autre') NOT NULL,
  depart_lieu VARCHAR(255), depart_heure DATETIME,
  arrivee_lieu VARCHAR(255), arrivee_heure DATETIME,
  reference VARCHAR(100),                          -- n° de train / vol
  nb_personnes INT,
  chauffeur_id INT NULL, vehicule_id INT NULL,
  remboursement_km BOOLEAN DEFAULT FALSE,
  FOREIGN KEY (evenement_id) REFERENCES evenement(id) ON DELETE CASCADE,
  FOREIGN KEY (chauffeur_id) REFERENCES personne(id) ON DELETE SET NULL,
  FOREIGN KEY (vehicule_id) REFERENCES vehicule(id) ON DELETE SET NULL
);

CREATE TABLE sejour (
  id INT AUTO_INCREMENT PRIMARY KEY,
  evenement_id INT NOT NULL,
  participant_type ENUM('groupe','personne') NOT NULL, participant_id INT NOT NULL,
  lieu_id INT NOT NULL,
  arrivee DATE NOT NULL, depart DATE NOT NULL,     -- nuitées = arrivee .. depart - 1
  nb_personnes INT NOT NULL DEFAULT 1,
  chambres VARCHAR(255), petit_dejeuner VARCHAR(255),
  statut ENUM('a_trouver','option','reserve','confirme') NOT NULL DEFAULT 'a_trouver',
  FOREIGN KEY (evenement_id) REFERENCES evenement(id) ON DELETE CASCADE,
  FOREIGN KEY (lieu_id) REFERENCES lieu(id)
);

CREATE TABLE repas (
  id INT AUTO_INCREMENT PRIMARY KEY,
  moment_id INT NOT NULL,                          -- midi ou soir d'un jour
  lieu_id INT NULL,
  mode ENUM('benevoles','restaurant','traiteur','foodtruck','autonomie','choristes') NOT NULL,
  prestataire_id INT NULL,
  heure TIME,
  FOREIGN KEY (moment_id) REFERENCES moment(id) ON DELETE CASCADE,
  FOREIGN KEY (lieu_id) REFERENCES lieu(id) ON DELETE SET NULL,
  FOREIGN KEY (prestataire_id) REFERENCES structure(id) ON DELETE SET NULL
);

CREATE TABLE convive (
  id INT AUTO_INCREMENT PRIMARY KEY,
  repas_id INT NOT NULL,
  participant_type ENUM('groupe','personne','categorie') NOT NULL,
  participant_id INT NULL,
  categorie ENUM('artistes','technique','equipe','benevoles') NULL,
  nombre INT NOT NULL DEFAULT 1,
  regimes JSON,                                    -- {"vegetarien":2,"sans_gluten":1}
  a_emporter BOOLEAN DEFAULT FALSE,
  a_regler BOOLEAN DEFAULT FALSE,
  FOREIGN KEY (repas_id) REFERENCES repas(id) ON DELETE CASCADE
);

-- ============ Bénévoles (reprise du site actuel) ============
CREATE TABLE equipe (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(255) NOT NULL,                       -- cuisine, accueil public, accueil artistes, technique, buvette, runs
  referent_id INT NULL,
  FOREIGN KEY (referent_id) REFERENCES personne(id) ON DELETE SET NULL
);

CREATE TABLE poste (
  id INT AUTO_INCREMENT PRIMARY KEY,
  evenement_id INT NOT NULL, equipe_id INT NULL,
  nom VARCHAR(255) NOT NULL, ordre INT NOT NULL DEFAULT 0,
  global BOOLEAN NOT NULL DEFAULT FALSE,
  FOREIGN KEY (evenement_id) REFERENCES evenement(id) ON DELETE CASCADE,
  FOREIGN KEY (equipe_id) REFERENCES equipe(id) ON DELETE SET NULL
);

CREATE TABLE benevole (
  id INT AUTO_INCREMENT PRIMARY KEY,
  personne_id INT NOT NULL, evenement_id INT NOT NULL,
  statut VARCHAR(50), commentaire TEXT,
  UNIQUE KEY (personne_id, evenement_id),
  FOREIGN KEY (personne_id) REFERENCES personne(id) ON DELETE CASCADE,
  FOREIGN KEY (evenement_id) REFERENCES evenement(id) ON DELETE CASCADE
);

CREATE TABLE disponibilite (
  benevole_id INT NOT NULL, moment_id INT NOT NULL,
  statut TINYINT NOT NULL DEFAULT 0, commentaire TEXT,
  PRIMARY KEY (benevole_id, moment_id),
  FOREIGN KEY (benevole_id) REFERENCES benevole(id) ON DELETE CASCADE,
  FOREIGN KEY (moment_id) REFERENCES moment(id) ON DELETE CASCADE
);

CREATE TABLE preference (
  benevole_id INT NOT NULL, poste_id INT NOT NULL,
  niveau TINYINT NOT NULL DEFAULT 0,
  PRIMARY KEY (benevole_id, poste_id),
  FOREIGN KEY (benevole_id) REFERENCES benevole(id) ON DELETE CASCADE,
  FOREIGN KEY (poste_id) REFERENCES poste(id) ON DELETE CASCADE
);

CREATE TABLE besoin (
  id INT AUTO_INCREMENT PRIMARY KEY,
  poste_id INT NOT NULL, moment_id INT NOT NULL, seance_id INT NULL,
  nombre TINYINT NOT NULL DEFAULT 0,
  UNIQUE KEY (poste_id, moment_id, seance_id),
  FOREIGN KEY (poste_id) REFERENCES poste(id) ON DELETE CASCADE,
  FOREIGN KEY (moment_id) REFERENCES moment(id) ON DELETE CASCADE,
  FOREIGN KEY (seance_id) REFERENCES seance(id) ON DELETE CASCADE
);

CREATE TABLE affectation (
  id INT AUTO_INCREMENT PRIMARY KEY,
  benevole_id INT NOT NULL, poste_id INT NOT NULL, moment_id INT NOT NULL, seance_id INT NULL,
  chef_equipe BOOLEAN NOT NULL DEFAULT FALSE,
  UNIQUE KEY (benevole_id, moment_id),
  FOREIGN KEY (benevole_id) REFERENCES benevole(id) ON DELETE CASCADE,
  FOREIGN KEY (poste_id) REFERENCES poste(id) ON DELETE CASCADE,
  FOREIGN KEY (moment_id) REFERENCES moment(id) ON DELETE CASCADE,
  FOREIGN KEY (seance_id) REFERENCES seance(id) ON DELETE SET NULL
);

-- ============ Pilotage ============
CREATE TABLE activite (
  id INT AUTO_INCREMENT PRIMARY KEY,
  evenement_id INT NOT NULL,
  libelle VARCHAR(500) NOT NULL,
  debut DATETIME NOT NULL, fin DATETIME,
  piste VARCHAR(100),                              -- prog, technique, prod, billetterie, ou nom de groupe
  lieu_id INT NULL, responsable_id INT NULL, seance_id INT NULL, trajet_id INT NULL,
  FOREIGN KEY (evenement_id) REFERENCES evenement(id) ON DELETE CASCADE,
  FOREIGN KEY (lieu_id) REFERENCES lieu(id) ON DELETE SET NULL,
  FOREIGN KEY (responsable_id) REFERENCES personne(id) ON DELETE SET NULL,
  FOREIGN KEY (seance_id) REFERENCES seance(id) ON DELETE SET NULL,
  FOREIGN KEY (trajet_id) REFERENCES trajet(id) ON DELETE SET NULL
);

CREATE TABLE modele_action (
  id INT AUTO_INCREMENT PRIMARY KEY,
  domaine VARCHAR(100) NOT NULL,                   -- relations artistes, hébergement, lieux, SACEM, bénévoles, technique
  libelle VARCHAR(500) NOT NULL,
  decalage_jours INT NOT NULL,                     -- J-6M = -180, J-15 = -15, J+1 = 1
  type_seance VARCHAR(50) NULL
);

CREATE TABLE action (
  id INT AUTO_INCREMENT PRIMARY KEY,
  evenement_id INT NOT NULL,
  titre VARCHAR(500) NOT NULL, domaine VARCHAR(100),
  cible_type VARCHAR(50) NULL, cible_id INT NULL,  -- polymorphe, comme les notes
  responsable_id INT NULL, echeance DATE,
  statut ENUM('a_faire','en_cours','fait','abandonne') NOT NULL DEFAULT 'a_faire',
  modele_id INT NULL,
  FOREIGN KEY (evenement_id) REFERENCES evenement(id) ON DELETE CASCADE,
  FOREIGN KEY (responsable_id) REFERENCES personne(id) ON DELETE SET NULL,
  FOREIGN KEY (modele_id) REFERENCES modele_action(id) ON DELETE SET NULL,
  KEY (cible_type, cible_id)
);

-- ============ Notes ============
CREATE TABLE destination (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nom VARCHAR(255) NOT NULL,                       -- FDR artistes, FDR bénévole, roadbook technique, fiche hébergeur, récap cuisine
  audience ENUM('groupe','benevole','technique','hebergeur','equipe','public') NOT NULL,
  sections JSON, format VARCHAR(50)
);

CREATE TABLE tag (
  id INT AUTO_INCREMENT PRIMARY KEY,
  libelle VARCHAR(100) NOT NULL,
  categorie ENUM('poste','equipe','destination','theme') NOT NULL,
  ref_type VARCHAR(50) NULL, ref_id INT NULL,      -- → poste / equipe / destination
  couleur VARCHAR(20),
  UNIQUE KEY (categorie, libelle)
);

CREATE TABLE note (
  id INT AUTO_INCREMENT PRIMARY KEY,
  evenement_id INT NULL,
  titre VARCHAR(255),
  contenu_json JSON,                               -- document de l'éditeur riche (TipTap / ProseMirror)
  contenu_html MEDIUMTEXT,                         -- rendu pour PDF / feuilles de route
  auteur_id INT NULL,
  visibilite ENUM('interne','diffusable') NOT NULL DEFAULT 'interne',
  epinglee BOOLEAN NOT NULL DEFAULT FALSE, ordre INT NOT NULL DEFAULT 0,
  valide_du DATE NULL, valide_au DATE NULL,
  cree_le DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  modifie_le DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (evenement_id) REFERENCES evenement(id) ON DELETE CASCADE,
  FOREIGN KEY (auteur_id) REFERENCES personne(id) ON DELETE SET NULL
);

CREATE TABLE note_cible (
  note_id INT NOT NULL,
  cible_type VARCHAR(50) NOT NULL,                 -- 'seance', 'lieu', 'groupe', 'sejour', 'repas', 'trajet', 'jour', 'moment'…
  cible_id INT NOT NULL,
  principale BOOLEAN NOT NULL DEFAULT TRUE,
  PRIMARY KEY (note_id, cible_type, cible_id),
  KEY (cible_type, cible_id),
  FOREIGN KEY (note_id) REFERENCES note(id) ON DELETE CASCADE
);

CREATE TABLE note_tag (
  note_id INT NOT NULL, tag_id INT NOT NULL,
  PRIMARY KEY (note_id, tag_id),
  FOREIGN KEY (note_id) REFERENCES note(id) ON DELETE CASCADE,
  FOREIGN KEY (tag_id) REFERENCES tag(id) ON DELETE CASCADE
);

CREATE TABLE piece_jointe (
  id INT AUTO_INCREMENT PRIMARY KEY,
  note_id INT NOT NULL,
  fichier VARCHAR(500) NOT NULL, mime VARCHAR(100), taille INT,
  legende VARCHAR(255), ordre INT NOT NULL DEFAULT 0,
  inline BOOLEAN NOT NULL DEFAULT FALSE,           -- image insérée dans le texte riche
  FOREIGN KEY (note_id) REFERENCES note(id) ON DELETE CASCADE
);

-- Exemple : notes d'une feuille de route bénévole pour le poste :poste et la destination :dest,
-- limitées au périmètre des affectations du bénévole :b.
-- SELECT DISTINCT n.* FROM note n
-- JOIN note_tag nt ON nt.note_id = n.id
-- JOIN tag t ON t.id = nt.tag_id
-- JOIN note_cible nc ON nc.note_id = n.id
-- WHERE n.visibilite = 'diffusable'
--   AND EXISTS (SELECT 1 FROM note_tag x JOIN tag y ON y.id = x.tag_id
--               WHERE x.note_id = n.id AND y.categorie = 'destination' AND y.ref_id = :dest)
--   AND (t.categorie <> 'poste' OR t.ref_id IN (SELECT poste_id FROM affectation WHERE benevole_id = :b)
--        OR t.libelle = 'Tous les postes')
--   AND ( (nc.cible_type = 'evenement' AND nc.cible_id = :evenement)
--      OR (nc.cible_type = 'moment' AND nc.cible_id IN (SELECT moment_id FROM affectation WHERE benevole_id = :b))
--      OR (nc.cible_type = 'seance' AND nc.cible_id IN (...séances des moments affectés...))
--      OR ... );
