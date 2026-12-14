# Étude : modèle de données production et festival (Labeaume en Musiques)

Objectif : un outil unique pour gérer la production des Quartiers de Saison et du festival annuel.

## Contenu

- `etude/index.html` : page autonome (ouvrir dans un navigateur) avec le schéma entité-relation interactif, les principes, le mécanisme des notes, une maquette cliquable du générateur de feuilles de route et la correspondance avec l'existant.
- `etude/schema-propose.sql` : brouillon MySQL du modèle, support de discussion.

Version en ligne (privée) : https://claude.ai/artifact/LjX14dGftaPVgeRkJ22c5B

## Le modèle en bref

- **Événement** = le festival annuel ou une saison de Quartiers de Saison (un ensemble de productions), avec ses **Jours** découpés en **Moments** (matin, midi, aprem, soir).
- **Production** = ce que LEM produit, réunissant un ou plusieurs **Groupes** via une **Participation** (effectifs pros/amateurs, **Contrat**). Elle se décline en **Séances** de types variés (une résidence + 2 concerts = une production) dans des **Lieux** (avec repli et loge).
- Logistique rattachée à un *participant* (groupe ou personne) : **Séjour** (hébergement), **Repas** + **Convive** (régimes), **Trajet** (+ **Véhicule**, chauffeur).
- Annuaire unique : **Personne** (équipe, contacts, hébergeurs, bénévoles), **Structure** (mairies, paroisses, agences…), **Réservation de lieu**.
- Bénévoles repris du site actuel : **Bénévole**, **Poste** (+ **Équipe**), **Disponibilité**, **Préférence**, **Besoin**, **Affectation**.
- Pilotage : **Activité** (planning général par piste), **Action** (tâche sur n'importe quelle entité), **Modèle d'action** (rétroplanning J-6M … J+1).
- **Note** polymorphe : texte riche + **Pièces jointes**, attachée à une ou plusieurs entités (**Cible de note**), taguée (**Tag** typé poste / équipe / destination / thème). Les **Destinations** (FDR artistes, FDR bénévole, roadbook technique, fiche hébergeur, récap cuisine) assemblent les notes diffusables dont les tags et les cibles correspondent au destinataire.

## Sources étudiées

- Google Sheet « LEM Production Festival 2026 » et « QS 26-27 - Production »
- Dépôt `PxxBxx/festival-management` (site bénévoles : `schema.sql`, `roadbook_export.php`)
- Maquette de première étude : https://planning-bay-psi.vercel.app/
