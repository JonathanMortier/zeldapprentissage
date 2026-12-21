# Plan de création — Jeu d'aventure éducatif en vue isométrique

> Document de travail — version 1 (21/12/2026)
> Nom de code provisoire : **« Les Gardiens du Savoir »**

---

## 1. Vision

Un jeu d'action-aventure en vue isométrique (exploration, donjons, objets à débloquer, petits combats non violents) dans lequel **apprendre est le moteur de la progression**. Les énigmes ne sont pas des quiz plaqués sur le jeu : elles *sont* les portes, les mécanismes et les clés du monde.

Le contenu s'adapte à l'âge et au niveau scolaire de l'enfant, en suivant le **programme officiel de l'Éducation nationale** (cycles 1 à 4).

**Trois promesses :**
1. **Un vrai jeu d'abord** : l'enfant doit avoir envie d'y jouer même sans l'aspect scolaire.
2. **Des apprentissages alignés sur le programme**, que les parents (et enseignants) peuvent suivre.
3. **Une ouverture culturelle** : patrimoine, arts, sciences, histoire, découvertes du monde.

> Le genre s'inspire des grands jeux d'aventure, mais l'univers, les personnages, la musique et le style graphique doivent être **100 % originaux** (aucun nom, personnage ou élément visuel repris d'une licence existante).

---

## 2. Public cible et adaptation par âge

| Cycle | Classes | Âge | Particularités de jeu |
|---|---|---|---|
| Cycle 1 | Maternelle (PS-GS) | 3-6 ans | Aucune lecture requise, tout est oral et visuel. Pas de combat, pas d'échec punitif. Sessions de 10-15 min. |
| Cycle 2 | CP, CE1, CE2 | 6-9 ans | Lecture progressive (voix off systématique au début). Énigmes courtes. Combats très simples. |
| Cycle 3 | CM1, CM2, 6e | 9-12 ans | Cœur de cible. Donjons plus longs, énigmes en plusieurs étapes, quêtes annexes. |
| Cycle 4 | 5e, 4e, 3e | 12-15 ans | Énigmes complexes (logique, algèbre, sciences), récit plus mature, plus d'autonomie. |

**Recommandation** : commencer par le **cycle 3 (CM1-CM2)**, le public le plus à l'aise avec un jeu d'aventure et pour qui le programme se prête bien aux énigmes. Étendre ensuite vers le cycle 2, puis le cycle 4. Le cycle 1 demande un game design très différent (à traiter en dernier, éventuellement comme un mode à part).

**Comment l'âge est pris en compte :**
- À la création du profil, le parent indique la **classe** de l'enfant → choix du « socle » de contenus.
- Ensuite, un **moteur adaptatif** ajuste la difficulté par compétence (un enfant peut être en avance en calcul et en difficulté en orthographe).
- Le monde reste le même pour tous ; ce sont les énigmes, les textes et l'aide qui changent.

---

## 3. Univers et histoire (proposition)

**Le monde : l'archipel de Lumen.** Un ensemble d'îles reliées par des ponts de lumière. Le **Grand Livre**, qui contenait tout le savoir du monde, a été déchiré par une créature, **l'Oubli**, qui se nourrit de ce que les gens ne savent plus. Les pages se sont dispersées sur les îles, et sans elles, le monde perd ses couleurs et ses mécanismes s'arrêtent.

**Le héros / l'héroïne** : un·e jeune apprenti·e personnalisable (fille ou garçon, apparence au choix), accompagné·e d'un **compagnon guide** — par exemple une petite chouette-lanterne nommée **Plume** — qui donne des indices, lit les textes à voix haute et fait les rappels de leçon.

**Boucle narrative** : chaque île correspond à un domaine du savoir. Retrouver les pages d'une île rend ses couleurs au monde et débloque un nouveau pouvoir.

| Île / région | Discipline principale | Pouvoir débloqué (exemple) |
|---|---|---|
| Le Village des Mots | Français (lecture, grammaire, orthographe, vocabulaire) | La **Plume magique** : écrire des mots qui deviennent des objets (un « pont », une « échelle »…) |
| Les Montagnes des Nombres | Mathématiques (calcul, géométrie, mesures) | Le **Compas** : tracer des formes pour activer des mécanismes |
| La Forêt Vivante | Sciences, vivant, matière, énergie | La **Loupe** : observer et révéler l'invisible |
| La Cité du Temps | Histoire | Le **Sablier** : voyager entre deux époques d'un même lieu |
| Le Port des Cartes | Géographie | La **Boussole** : s'orienter, lire des cartes, se déplacer avec les coordonnées |
| L'Île aux Langues | Anglais (langue vivante) | Le **Coquillage** : parler avec les créatures étrangères |
| Le Théâtre des Arts | Arts plastiques, musique, patrimoine | La **Flûte** : rejouer des mélodies, ouvrir des passages |
| Le Conseil des Sages (fil rouge) | EMC (vivre ensemble, citoyenneté) | Choix moraux dans les quêtes, médiation entre personnages |

Les pouvoirs servent **à la fois** à l'exploration (comme dans tout jeu d'aventure) et à résoudre les énigmes éducatives : c'est ce qui lie le jeu et l'apprentissage.

---

## 4. Gameplay

### 4.1 Boucle de jeu principale
1. **Explorer** l'île (vue isométrique, déplacement libre, PNJ, coffres, secrets).
2. **Rencontrer un obstacle** (porte scellée, pont cassé, PNJ bloqué).
3. **Résoudre l'énigme** liée au programme → récompense immédiate (le monde réagit visuellement).
4. **Entrer dans le donjon** de l'île : une série d'énigmes de difficulté croissante + un « gardien » final.
5. **Récupérer la page du Grand Livre** → nouveau pouvoir + fiche de connaissances débloquée.
6. **Revenir** dans les zones déjà visitées avec le nouveau pouvoir pour accéder à des secrets (révision espacée déguisée).

### 4.2 Types d'énigmes intégrées au monde (exemples)

**Mathématiques**
- *Le pont à poids* : placer des blocs de valeurs pour atteindre exactement le nombre gravé (additions, multiplications, fractions).
- *Les dalles géométriques* : marcher uniquement sur les triangles rectangles, les multiples de 7…
- *Le marchand* : rendre la monnaie juste (calcul mental, décimaux).
- *Le cadran solaire* : lecture de l'heure, durées.
- *La porte symétrique* : compléter une figure par symétrie axiale.

**Français**
- *Le grimoire abîmé* : remettre dans l'ordre les morceaux d'une phrase pour reformer un sort.
- *La serrure des accords* : choisir la bonne terminaison (sujet-verbe, nom-adjectif).
- *Le PNJ qui a perdu la mémoire* : lire un court texte et répondre à des questions de compréhension pour l'aider.
- *Le dictionnaire vivant* : trouver le synonyme / l'antonyme / l'intrus.
- *La Plume magique* : orthographier correctement un mot pour le faire apparaître.

**Sciences**
- *La serre* : associer chaque plante à ses besoins (eau, lumière), observer la germination.
- *Le circuit* : brancher un circuit électrique simple pour ouvrir une porte.
- *Les états de l'eau* : geler un lac pour le traverser, faire fondre un mur de glace.
- *La chaîne alimentaire* : reconstituer qui mange qui pour calmer une créature.

**Histoire / géographie**
- *Le Sablier* : visiter un château au Moyen Âge puis à la Renaissance et repérer ce qui a changé.
- *La frise chronologique* : ranger des objets/événements dans le bon ordre pour ouvrir un coffre.
- *La carte au trésor* : se repérer avec une légende, une échelle, des points cardinaux.

**Anglais**
- Dialogues avec des créatures qui ne parlent qu'anglais (couleurs, nombres, consignes simples, vocabulaire du quotidien), avec audio natif.

### 4.3 Règles de design des énigmes
- **Pas de « Game Over »** sur une erreur : l'erreur déclenche une **aide graduée** (indice de Plume → rappel de la leçon → exemple résolu → solution guidée).
- **Une énigme = une compétence** du programme, clairement identifiée (taggée dans les données).
- **Variantes générées** : chaque énigme a des paramètres aléatoires (nombres, mots) pour qu'on ne puisse pas apprendre la réponse par cœur et pour la rejouer en révision.
- **Durée courte** : 30 secondes à 3 minutes par énigme.
- **Feedback positif** et explicatif (« Bravo ! 7 × 8 = 56, car 7 × 8 = 7 × 10 − 7 × 2 »).

### 4.4 Combat et action
- Combats simples et **non violents** : les « ombres de l'Oubli » sont dissipées par la lumière (pas de sang, pas de mort).
- Le combat sert surtout de **respiration** entre deux énigmes. Option « mode sans combat » pour les plus jeunes ou sur demande des parents.
- Les « boss » combinent action et savoir (ex : le gardien pose une question à chaque phase, la bonne réponse le rend vulnérable).

### 4.5 Progression et récompenses
- **Pages du Grand Livre** (progression principale).
- **Fragments de cristal** (monnaie) pour personnaliser le héros, sa maison, son compagnon.
- **Le Musée / Carnet de découvertes** : collection de fiches culturelles débloquées (voir §5).
- **Badges de compétences** visibles par l'enfant (« Maître des tables de 7 », « Expert du passé composé »).
- Pas de microtransactions, pas de « loot box », pas de publicité.

---

## 5. Contenu culturel

Les infos culturelles doivent être **découvertes**, pas imposées :

- **Objets à inspecter** dans le décor (une statue, un tableau, un instrument) → courte fiche illustrée + voix off (20-40 s).
- **PNJ « personnages historiques ou inspirés de métiers »** : un bâtisseur de cathédrale, une exploratrice, un savant… qui racontent une anecdote et donnent une mini-quête.
- **Le Musée** (dans le village central) : chaque fiche découverte y est exposée. L'enfant peut le visiter et faire visiter à ses parents.
- **Thèmes** : patrimoine français et mondial (monuments, régions), grands artistes et œuvres (peinture, musique, littérature jeunesse), inventions et découvertes scientifiques, faune et flore, fêtes et traditions du monde, langue française (origine des mots, expressions).
- **Question bonus** facultative après une fiche (récompense en cristaux) pour ancrer la mémorisation.

Toutes les fiches doivent être **relues par une personne qualifiée** (enseignant ou spécialiste) avant publication.

---

## 6. Ancrage dans le programme scolaire

### 6.1 Référentiel de compétences
- Construire une **base de données de compétences** à partir des programmes officiels (Bulletin officiel, repères annuels de progression et attendus de fin d'année publiés sur eduscol).
- Chaque compétence a : un identifiant, un cycle, une classe, une discipline, un intitulé, des prérequis.
  - Exemple : `MATH-C3-CM1-FRAC-01` — « Comprendre et utiliser des fractions simples », prérequis `MATH-C2-CE2-NUM-04`.
- Chaque énigme est liée à **une ou plusieurs compétences**.

### 6.2 Moteur adaptatif
- Pour chaque compétence, le jeu tient un **niveau de maîtrise** (ex. de 0 à 100) mis à jour à chaque réponse (justesse, temps, indices utilisés).
- Il choisit les énigmes dans une zone de difficulté « juste au-dessus » du niveau actuel.
- **Révision espacée** : les compétences acquises reviennent de temps en temps (coffres secrets, défis du jour) pour être consolidées.
- Si une compétence de base manque, le jeu propose automatiquement des énigmes sur son **prérequis**.

### 6.3 Calendrier scolaire (option)
- Le parent peut indiquer « en ce moment en classe : les fractions » pour que le jeu mette l'accent dessus.
- Plus tard : un **mode enseignant** pour aligner le jeu sur la progression de la classe.

---

## 7. Espace parents (et enseignants)

- **Création des profils** (plusieurs enfants par compte), classe, options (combat, temps de jeu).
- **Tableau de bord** : temps de jeu, compétences travaillées, points forts, points à renforcer, présentés par discipline et en lien avec le programme.
- **Contrôle du temps d'écran** : durée maximale par session/jour, fin de session « douce » (le jeu trouve un point d'arrêt naturel).
- **Accès protégé** (code parent ou petite opération à résoudre, adaptée aux adultes).

---

## 8. Accessibilité et inclusion

- **Voix off** sur tous les textes (indispensable pour cycles 1-2 et pour les enfants dyslexiques).
- **Police adaptée** à la dyslexie (option), taille de texte réglable, contraste élevé.
- **Mode daltonien** (les énigmes ne doivent jamais reposer uniquement sur la couleur).
- Commandes simples : **tactile** (tablette), clavier/souris, manette.
- Pas de limite de temps stressante dans les énigmes (ou option pour la désactiver).
- Représentation variée des personnages (filles/garçons, origines, handicaps).

---

## 9. Choix techniques

| Sujet | Recommandation | Pourquoi |
|---|---|---|
| Moteur | **Godot 4** | Gratuit et open source, très bon support des tilemaps isométriques, export PC / Mac / Linux / Android / iOS / Web, idéal pour la 2D. |
| Alternative web | Phaser 3 (JavaScript) | Si l'on veut un jeu 100 % navigateur dès le départ. |
| Style graphique | **2D pixel art isométrique** ou 2D illustré | Coût de production maîtrisé, rendu chaleureux. La 3D isométrique (Godot 3D ou Unity) est possible mais bien plus coûteuse. |
| Contenu éducatif | **Fichiers de données** (JSON/YAML) séparés du code | Les enseignants / rédacteurs peuvent ajouter des énigmes et des fiches sans toucher au code. |
| Sauvegarde | Locale (hors ligne) d'abord, synchronisation cloud ensuite | Fonctionne sans Internet, plus simple pour la protection des données. |
| Voix | Comédiens pour le récit + synthèse vocale de qualité pour les énigmes générées | Les énigmes aléatoires ne peuvent pas toutes être enregistrées. |
| Plateformes cibles | **Tablette + PC** en priorité | Ce sont les appareils les plus utilisés par les enfants à la maison et à l'école. |

### Architecture logicielle (simplifiée)
```
/game
  /world        → îles, scènes, tilemaps isométriques, PNJ
  /player       → déplacement, pouvoirs, inventaire
  /puzzles      → « gabarits » d'énigmes réutilisables (pont à poids, serrure, frise…)
  /learning     → référentiel de compétences, moteur adaptatif, révision espacée
  /culture      → fiches culturelles, musée
  /ui           → menus, dialogues, espace parents
/content        → données éditables : énigmes, textes, fiches (JSON/YAML) + audio
/tools          → éditeur de contenu, scripts de vérification
```

L'idée clé : un **gabarit d'énigme** (ex : « pont à poids ») + des **données** (cible = 24, blocs = [3, 4, 6, 8], compétence = `MATH-C3-CM1-MULT-02`) = une énigme. On peut ainsi produire des centaines d'énigmes avec une dizaine de gabarits.

---

## 10. Données personnelles et cadre légal

Le jeu s'adresse à des mineurs, c'est un point **essentiel** :
- Respect du **RGPD** et des recommandations de la **CNIL** sur les mineurs ; consentement parental pour toute donnée en ligne.
- **Collecte minimale** : un prénom/pseudo et une classe suffisent, pas de nom complet, pas d'adresse, pas de photo.
- Pas de chat libre entre joueurs, pas de publicité, pas de pistage publicitaire.
- Hébergement des données en Europe si synchronisation cloud.
- Classification **PEGI 3** visée.
- Si une diffusion en école est envisagée : se renseigner sur les exigences des établissements et sur une éventuelle labellisation par le ministère.

---

## 11. Équipe nécessaire (idéal) et version « petite équipe »

| Rôle | Petite équipe / solo | Équipe complète |
|---|---|---|
| Game design | Vous | Game designer |
| Programmation | 1 développeur (Godot) | 2-3 développeurs |
| Graphismes | Assets libres/achetés au début, puis 1 artiste | Artiste 2D + animateur |
| Contenu pédagogique | **1 enseignant** consultant (indispensable) | Équipe pédagogique par cycle |
| Son et musique | Banques libres de droits | Compositeur + comédiens voix |
| Tests | Enfants de l'entourage (avec accord des parents) | Tests en classe, panel régulier |

---

## 12. Feuille de route

### Phase 0 — Cadrage (2-4 semaines)
- Valider le nom, l'univers, le public prioritaire (cycle 3 recommandé).
- Extraire les compétences du programme CM1 (maths + français) dans un tableur.
- Rencontrer 1-2 enseignants et quelques parents pour valider le concept.
- Choisir le moteur (Godot 4 recommandé) et le style graphique (planches d'ambiance).

### Phase 1 — Prototype jouable (1-2 mois)
- Déplacement isométrique du héros, caméra, collisions, une petite zone.
- **3 gabarits d'énigmes** (ex : pont à poids, serrure des accords, frise chronologique).
- Dialogues avec Plume, système d'indices gradués.
- Objectif : **tester avec 5 à 10 enfants**. Questions clés : est-ce amusant ? les énigmes sont-elles comprises ? l'enfant veut-il continuer ?

### Phase 2 — Tranche verticale / MVP (3-4 mois)
- **Une île complète** (ex : Montagnes des Nombres) : village, zone d'exploration, 1 donjon, 1 gardien, 1 pouvoir.
- 8-10 gabarits d'énigmes, ~30 compétences CM1 couvertes.
- Moteur adaptatif v1, sauvegarde locale, 10-15 fiches culturelles, musée.
- Espace parents v1 (profil, classe, temps de jeu, compétences).
- Voix off, options d'accessibilité de base.
- **Durée de jeu visée : 2 à 3 heures.**

### Phase 3 — Bêta (4-6 mois)
- 3-4 îles, couverture CM1-CM2 en maths, français, sciences, histoire-géo.
- Tests élargis (familles, une ou deux classes).
- Équilibrage de la difficulté grâce aux données de jeu (anonymisées).
- Version tablette.

### Phase 4 — Lancement (v1.0)
- Toutes les îles pour le cycle 3, mode enseignant de base.
- Distribution : stores mobiles, PC (Steam / itch.io), éventuellement version web.

### Phase 5 — Extensions
- Contenus cycle 2 puis cycle 4 (mêmes îles, nouvelles énigmes et nouvelles zones).
- Mode cycle 1 (maternelle) dédié.
- Événements saisonniers, nouvelles régions culturelles (une île par continent ?).
- Mode coopératif local (parent-enfant ou frères et sœurs).

---

## 13. Modèle économique (pistes)

1. **Achat unique** (ex. 15-25 €) avec extensions par niveau scolaire — simple et rassurant pour les parents.
2. **Abonnement familial** (nouveaux contenus réguliers, synchronisation, tableau de bord avancé).
3. **Licence établissements / collectivités** (écoles, médiathèques).
4. Version gratuite limitée à la première île pour faire découvrir.

À éviter absolument pour un public enfant : publicité, achats intégrés poussés, mécaniques de dépendance.

---

## 14. Indicateurs de réussite

- **Plaisir** : durée moyenne des sessions, taux de retour d'un jour sur l'autre, retours des enfants.
- **Apprentissage** : progression de la maîtrise par compétence, comparaison avant/après sur un petit test.
- **Confiance des parents** : utilisation et satisfaction de l'espace parents.

---

## 15. Risques principaux et parades

| Risque | Parade |
|---|---|
| Le jeu ressemble à « des exercices déguisés » | Intégrer les énigmes dans le monde (mécanismes, portes), tester tôt avec des enfants, garder du jeu pur entre les énigmes. |
| Erreurs pédagogiques ou culturelles | Relecture systématique par un enseignant, référentiel de compétences validé. |
| Coût de production du contenu | Gabarits d'énigmes + données, outil d'édition de contenu. |
| Trop ambitieux pour démarrer | Commencer par **une île, un niveau (CM1), deux matières**. |
| Données des enfants | Hors ligne par défaut, collecte minimale, conformité RGPD dès la conception. |
| Ressemblance trop forte avec un jeu existant | Univers, personnages, graphismes et musique originaux dès les premières planches. |

---

## 16. Prochaines étapes concrètes

1. Valider ce plan et le public prioritaire (cycle 3 / CM1 ?).
2. Choisir le nom définitif et le style graphique (je peux proposer des planches d'ambiance).
3. Construire le tableur des compétences CM1 maths + français.
4. Lancer le **prototype Godot** : une zone isométrique, le héros, Plume, et les 3 premiers gabarits d'énigmes.
