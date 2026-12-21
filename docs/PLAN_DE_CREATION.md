# Plan de création — Jeu d'aventure éducatif en vue isométrique

> Document de travail — version 5 (21/12/2026) — cibles : **mobile (Android, iOS) et navigateur web**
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
- **C'est le parent, et lui seul, qui choisit le niveau** (la classe) de chaque enfant. Ce réglage est protégé par un **code parent** : l'enfant ne peut pas le modifier (détails au §7).
- Ensuite, un **moteur adaptatif** ajuste la difficulté par compétence, **mais uniquement à l'intérieur du niveau choisi** (un enfant peut être en avance en calcul et en difficulté en orthographe). Il ne change jamais le niveau lui-même : au mieux, il *suggère* au parent un changement dans l'espace parents.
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

### 7.1 Premier lancement : le parent configure le jeu
Au tout premier lancement, le jeu s'ouvre sur l'**espace parents**, pas sur l'aventure :
1. Un écran explique en une phrase : « Cette étape est réservée à un adulte. »
2. Le parent **crée son code parent** (saisi deux fois pour confirmation).
3. Il crée le profil de chaque enfant : prénom ou pseudo, avatar, et **niveau scolaire** (de la petite section à la 3e, regroupé par cycle).
4. Il règle les options : **mode de lancement** (seul ou avec le code parent, voir §7.8), **temps maximum par jour et par semaine** (voir §7.9), combat oui/non, voix off, police adaptée…
5. Il « rend la main » à l'enfant : l'aventure commence.

Le jeu ne démarre pas tant qu'aucun code parent n'a été créé.

### 7.2 Le code parent
- **Forme** : un code de **6 chiffres** plutôt qu'un mot de passe. Sur téléphone et tablette, c'est beaucoup plus pratique à saisir, et 6 chiffres sont suffisants pour un enfant qui tente au hasard. (Variante possible : mot de passe libre pour les parents qui préfèrent.)
- **Refus des codes trop simples** : 000000, 123456, 111111, l'année de naissance… sont refusés.
- **Saisie masquée** (points à la place des chiffres) et clavier numérique dont les touches **ne laissent pas deviner** le code (pas de touche mise en évidence).
- **Anti-essais** : après 5 erreurs, attente de 1 minute, puis délais de plus en plus longs. Le parent voit dans le tableau de bord qu'il y a eu des tentatives ratées.
- **Sécurité du stockage** : le code n'est **jamais enregistré en clair**, seulement sous forme d'empreinte chiffrée (« hachage »), pour qu'on ne puisse pas le lire en fouillant les fichiers de sauvegarde.
- **Session parent temporaire** : une fois le code saisi, l'espace parents reste ouvert quelques minutes, puis se **verrouille automatiquement** (et immédiatement si l'on retourne au jeu).

### 7.3 Ce que protège le code parent
| Protégé par le code | Libre pour l'enfant |
|---|---|
| Choix et changement du **niveau scolaire** | Jouer, explorer, résoudre les énigmes |
| Création / suppression d'un profil enfant | Choisir son profil sur l'écran d'accueil (sans code) |
| Mode de lancement (seul ou avec code), temps maximum par jour et par semaine, temps bonus, mode sans combat | Personnaliser son héros, sa maison, son compagnon |
| Tableau de bord détaillé, réinitialisation de la progression | Réglages de confort : volume, taille du texte |
| Liens vers l'extérieur, achats, compte famille (exigé par les stores, voir §9 bis) | Consulter le musée et ses badges |

Le simple calcul « pour adultes » qu'on voit dans beaucoup d'applications ne suffit **pas** ici : un enfant de CM2 ou de collège sait le résoudre. Le code parent le remplace pour tout ce qui est sensible.

### 7.4 Code oublié
- **Avec un compte famille** (adresse e-mail du parent) : lien de réinitialisation envoyé par e-mail. C'est la solution la plus sûre.
- **Sans compte** (jeu 100 % hors ligne) : à la création du code, le jeu affiche un **code de secours** à usage unique, à noter sur papier ou à garder dans le téléphone du parent. Ce code permet de choisir un nouveau code parent.
- En dernier recours : réinstallation du jeu, ce qui efface la progression (le parent en est prévenu à l'avance).

### 7.5 Limite à connaître (version web)
Dans le navigateur, un enfant débrouillard pourrait effacer les données du site et repartir de zéro avec un nouveau profil et le niveau de son choix. Il perdrait toute sa progression, ce qui est déjà dissuasif. Pour verrouiller complètement :
- avec un **compte famille**, le niveau est stocké **sur le serveur** et rétabli à la reconnexion ;
- sur mobile, les **contrôles parentaux du système** (Google Family Link, Temps d'écran d'Apple) empêchent l'enfant de désinstaller ou réinstaller l'application.

### 7.6 Changer le niveau en cours d'année
- Le parent peut changer le niveau à tout moment (passage en classe supérieure en septembre, enfant en avance ou en difficulté).
- **Rien n'est perdu** : l'histoire, les objets et les pouvoirs sont conservés ; seuls les contenus des énigmes changent. Le niveau de maîtrise de chaque compétence est conservé aussi.
- Le jeu peut **suggérer** un changement (« Lina réussit presque tout en CM1 : passer au CM2 ? »), mais seul le parent décide, avec son code.
- Un rappel automatique à la **rentrée scolaire** propose au parent de passer à la classe suivante.

### 7.7 Tableau de bord avec graphiques

L'objectif : en **30 secondes**, le parent sait combien de temps son enfant a joué, s'il progresse, et dans quels domaines. Le détail reste accessible pour ceux qui veulent creuser.

#### Écran d'accueil du tableau de bord (un enfant à la fois)
```
┌──────────────────────────────────────────────────────────────┐
│ Lina · CM1            [ 7 jours | 4 semaines | Année ]       │
├──────────────────────────────────────────────────────────────┤
│ « Cette semaine, Lina a joué 2 h 10, dont 1 h 05 d'énigmes.  │
│   Elle progresse nettement en fractions. L'accord du verbe   │
│   avec le sujet est encore fragile. »                        │
├──────────────┬──────────────┬──────────────┬─────────────────┤
│ Temps de jeu │ Énigmes      │ Compétences  │ Compétences     │
│ 2 h 10       │ réussies     │ acquises     │ en progrès      │
│ ▲ +20 min    │ 84 %         │ 12 (+3)      │ 5               │
├──────────────┴──────────────┴──────────────┴─────────────────┤
│ ① Temps de jeu par jour         ② Niveau par domaine          │
│ ③ Évolution dans le temps       ④ Points forts / à renforcer  │
└──────────────────────────────────────────────────────────────┘
```

#### ① Temps de jeu par jour — histogramme
- Une barre par jour (vue 7 jours) ou par semaine (vue 4 semaines / année).
- Chaque barre est découpée en deux : **temps d'énigmes** (apprentissage) et **temps d'exploration / aventure**. Les parents voient ainsi la part réellement consacrée à apprendre.
- Une **ligne horizontale** montre la limite fixée par le parent : limite par jour dans la vue « 7 jours », limite par semaine dans la vue « 4 semaines ».
- Au toucher d'une barre : détail du jour (heures des sessions, matières travaillées).

#### ② Niveau par domaine — barres horizontales
- Une barre par discipline (Français, Maths, Sciences, Histoire-géo, Anglais…), longueur = **niveau de maîtrise** actuel.
- Toucher une discipline la **déplie** en domaines du programme (ex. Maths → Nombres, Calcul, Géométrie, Grandeurs et mesures), puis en compétences.
- Repère visuel : la zone des **« attendus de fin d'année »** du programme pour la classe choisie. On compare l'enfant **au programme**, jamais aux autres enfants.
- Pas de graphique « radar » (en toile d'araignée) : joli mais difficile à lire et à comparer.

#### ③ Évolution dans le temps — courbes
- Une courbe par discipline montrant l'évolution du niveau de maîtrise semaine après semaine : c'est le graphique qui répond à « **est-ce qu'il s'améliore ?** ».
- Par défaut, 2 ou 3 disciplines affichées à la fois pour rester lisible ; le parent choisit lesquelles.
- Des **repères** sur la courbe : « île des Nombres terminée », « passage en CM2 ».

#### ④ Points forts et points à renforcer — listes plutôt que graphique
- **3 réussites** récentes (« Maîtrise maintenant les tables de 6 à 9 »).
- **3 compétences à travailler**, chacune avec une idée simple d'activité hors écran (« Faire les courses ensemble et calculer la monnaie »).
- Un mot sur les **efforts** (énigmes recommencées jusqu'à la réussite), pas seulement sur les résultats.

#### Règles de présentation
- **Langage simple**, pas de jargon : « acquis », « en cours », « à découvrir » plutôt qu'un pourcentage brut seul.
- **Pas d'alarme sur peu de données** : en dessous d'un certain nombre d'énigmes, le jeu affiche « pas encore assez d'informations » au lieu d'un niveau trompeur.
- **Résumé écrit en tête** de page, généré automatiquement à partir des chiffres, pour les parents qui ne lisent pas les graphiques.
- **Pas de comparaison entre frères et sœurs** ni de classement.
- Lisible pour tous : couleurs + libellés (jamais la couleur seule), lisible sur un petit téléphone, en mode clair et sombre.
- L'enfant **n'a pas accès** à ces graphiques (ils sont derrière le code parent) ; il voit seulement ses badges et sa progression dans le jeu, toujours présentés positivement.

#### Comment les chiffres sont calculés
- Le jeu enregistre pour chaque énigme : date et heure, compétence(s), réussite ou non, nombre d'indices utilisés, durée. Il enregistre aussi le début et la fin de chaque session.
- Le **niveau de maîtrise** d'une compétence (0 à 100) tient compte de la justesse, des indices utilisés et de la régularité dans le temps (une compétence réussie une fois il y a trois mois pèse moins qu'une réussite répétée récemment).
- Le niveau d'un domaine ou d'une discipline est la moyenne de ses compétences, pondérée par ce que prévoit le programme pour la classe.
- Une page « **Comment lire ces chiffres ?** » l'explique simplement aux parents.

#### Technique et données
- Les calculs et les graphiques sont faits **sur l'appareil**, dans l'espace parents du jeu : ils fonctionnent hors ligne, sur mobile comme dans le navigateur.
- Avec le **compte famille** : historique conservé même en changeant d'appareil, tableau de bord consultable aussi depuis un navigateur, et **bilan hebdomadaire par e-mail** (optionnel, désactivé par défaut).
- Export **PDF** d'un bilan (à montrer à l'enseignant, par exemple).
- Ces données d'apprentissage concernent un mineur : aucune n'est partagée avec un tiers, et le parent peut les **effacer** à tout moment.

### 7.8 Lancement du jeu : seul ou avec le code parent
Pour chaque enfant, le parent choisit comment le jeu peut être lancé :

| Mode | Ce qui se passe à l'ouverture du jeu | Pour qui |
|---|---|---|
| **Lancement libre** (par défaut) | L'enfant touche son profil et joue tout de suite, sans code. Les limites de temps (§7.9) s'appliquent quand même. | Enfant autonome, appareil familial |
| **Lancement avec le code parent** | Un adulte doit saisir le code parent pour ouvrir une session de jeu. | Jeunes enfants, ou parents qui veulent décider de chaque moment de jeu |

- Le réglage est **propre à chaque enfant** : l'aîné peut lancer seul pendant que le plus jeune a besoin du code.
- Le choix est lui-même **protégé par le code parent** (§7.3) : l'enfant ne peut pas passer de « avec code » à « libre ».
- En lancement avec code, le parent peut **ouvrir la session pour une durée précise** (« 30 min ») au moment où il saisit le code, dans la limite du temps restant de la journée et de la semaine.
- **Option « code enfant »** (facultative, utile avec des frères et sœurs) : chaque enfant choisit un petit code en images (3 animaux à toucher dans l'ordre) pour qu'un autre enfant ne joue pas sur son profil. Ce n'est pas une sécurité forte, juste une protection entre enfants ; le code parent reste le seul à donner accès aux réglages.

### 7.9 Temps maximum par jour et par semaine
Le parent fixe, pour chaque enfant, **deux plafonds indépendants**. Le premier atteint arrête la journée de jeu.

- **Par jour** : de 15 min à 2 h, par pas de 5 min, ou « pas de limite ».
  - Option : **durées différentes selon les jours** (ex. 30 min en semaine, 1 h le mercredi et le week-end, 1 h 30 pendant les vacances scolaires, détectées selon la zone A, B ou C).
- **Par semaine** : de 1 h à 14 h, ou « pas de limite ». La semaine va du lundi au dimanche.
  - Si le temps hebdomadaire choisi est plus petit que la somme des temps journaliers, c'est lui qui s'arrête en premier : le jeu le signale au parent au moment du réglage (« avec ces réglages, Lina ne pourra pas jouer tous les jours au maximum »).
- **Plages horaires autorisées** (facultatif) : par exemple pas avant 8 h ni après 20 h.
- **Pause conseillée** (facultatif) : au bout de 30 à 45 min d'affilée, Plume propose une pause de quelques minutes.

**Ce que voit l'enfant**
- Un **sablier discret** dans le coin de l'écran indique le temps restant aujourd'hui ; il devient visible et animé dans les 5 dernières minutes.
- **Fin douce** : 5 min avant la fin, Plume prévient ; le jeu laisse terminer l'énigme ou le combat en cours (jusqu'à 3 min de plus) puis ramène le héros au village et **sauvegarde**. Jamais de coupure en pleine énigme.
- Quand le temps est écoulé, un écran apaisé : « Plume se repose, on se retrouve demain ! » avec l'heure à laquelle le jeu sera de nouveau disponible (demain, ou lundi si c'est la limite de la semaine). Le **musée** et la consultation des badges peuvent rester accessibles hors temps (réglable).

**Ce que peut faire le parent**
- Accorder du **temps bonus** ponctuel avec le code parent (« +15 min aujourd'hui »), qui n'est pas reporté au lendemain.
- Voir dans le tableau de bord (§7.7) le temps utilisé par rapport aux limites, jour par jour et semaine par semaine (la limite apparaît en pointillés sur le graphique du temps de jeu).
- Recevoir, avec le compte famille, une notification facultative quand la limite hebdomadaire est presque atteinte.

**Comment le temps est compté**
- Seul le temps où le jeu est **réellement actif** compte : jeu en arrière-plan, écran éteint ou inactivité de plus de 2 min ne sont pas décomptés.
- Avec le **compte famille**, le temps est **partagé entre les appareils** : 20 min sur la tablette + 10 min sur l'ordinateur = 30 min sur la journée.
- Sans compte, chaque appareil compte séparément : le parent en est averti dans les réglages.
- **Changement de l'heure de l'appareil** pour gagner du temps : le jeu repère les retours en arrière de l'horloge et, en cas de doute, garde le décompte le plus prudent. Avec le compte famille, l'heure du serveur fait foi.
- Ces limites s'ajoutent aux outils du téléphone (Temps d'écran d'Apple, Family Link de Google), sans les remplacer.

---

## 8. Accessibilité et inclusion

- **Voix off** sur tous les textes (indispensable pour cycles 1-2 et pour les enfants dyslexiques).
- **Police adaptée** à la dyslexie (option), taille de texte réglable, contraste élevé.
- **Mode daltonien** (les énigmes ne doivent jamais reposer uniquement sur la couleur).
- Commandes simples, **pensées d'abord pour le tactile** (téléphone, tablette), puis clavier/souris dans le navigateur (voir §9 bis).
- Pas de limite de temps stressante dans les énigmes (ou option pour la désactiver).
- Représentation variée des personnages (filles/garçons, origines, handicaps).

---

## 9. Choix techniques

| Sujet | Recommandation | Pourquoi |
|---|---|---|
| Plateformes cibles | **Mobile (smartphone + tablette, Android et iOS) + navigateur web** | Une seule base de code pour les trois cibles (voir §9 bis). PC en bonus via le navigateur. |
| Moteur | **Godot 4**, langage **GDScript**, rendu **« Compatibility »** (WebGL 2) | Gratuit et open source, très bon support des tilemaps isométriques, exporte la même base de code en application Android, iOS et en version Web. Le rendu « Compatibility » est celui qui fonctionne partout, y compris dans les navigateurs mobiles. |
| Alternative | Phaser 3 (JavaScript) + Capacitor pour les stores | Option si la version web devient *la* priorité absolue (chargement quasi instantané), au prix d'un outillage d'édition de niveaux moins intégré (éditeur externe Tiled). |
| Style graphique | **2D pixel art isométrique** ou 2D illustré | Coût de production maîtrisé, rendu chaleureux. La 3D isométrique (Godot 3D ou Unity) est possible mais bien plus coûteuse. |
| Contenu éducatif | **Fichiers de données** (JSON/YAML) séparés du code | Les enseignants / rédacteurs peuvent ajouter des énigmes et des fiches sans toucher au code. |
| Sauvegarde | Locale (hors ligne) d'abord, synchronisation cloud ensuite | Fonctionne sans Internet, plus simple pour la protection des données. Sur le web, voir la mise en garde du §9 bis. |
| Voix | Comédiens pour le récit + voix pré-générées pour les énigmes | Les énigmes aléatoires ne peuvent pas toutes être enregistrées par des comédiens : on pré-génère les fragments audio (nombres, mots) plutôt que de compter sur la synthèse vocale de l'appareil, très inégale selon les téléphones et navigateurs. |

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

## 9 bis. Mobile et navigateur web : contraintes et choix

Viser le mobile **et** le web change plusieurs décisions dès le départ. Mieux vaut les intégrer dès le prototype que les découvrir à la fin.

### Une seule base de code, trois sorties
```
            ┌──────────────► Application Android (Google Play)
Projet Godot ├──────────────► Application iOS / iPadOS (App Store)
            └──────────────► Version Web (WebAssembly + WebGL 2), jouable sur ordinateur, tablette et téléphone
```
- Le code, les scènes et le contenu sont **communs**. Seuls quelques réglages diffèrent par plateforme (sauvegarde, achats, liens externes).
- **GDScript** et pas C# : dans Godot 4, les projets C# ne s'exportent pas vers le web.
- Utiliser l'export web **sans multithreading** (disponible depuis Godot 4.3) : il évite les réglages serveur spéciaux (en-têtes « cross-origin isolation ») et fonctionne mieux sur Safari / iPhone.
- Ces points techniques évoluent vite : **les revérifier sur la version de Godot en vigueur** au lancement du prototype.

### Commandes tactiles (priorité n° 1)
- Le jeu doit être **conçu d'abord pour le doigt**, la souris et le clavier venant en complément.
- Déplacement : **toucher l'endroit où aller** (le héros s'y rend tout seul), ou joystick virtuel en option pour les plus grands.
- Actions : 1 à 3 gros boutons contextuels maximum (« parler », « utiliser le pouvoir », « attaquer »).
- Énigmes : **glisser-déposer** et gros boutons. Zones tactiles d'au moins ~1 cm (environ 48 px) : les doigts d'enfant sont moins précis.
- Pas de gestes compliqués (double appui, appui long caché, pincement obligatoire).
- Clavier virtuel à éviter dans les énigmes de français : préférer des **lettres ou mots à placer** (étiquettes) plutôt que la saisie libre.

### Écrans et orientation
- **Mode paysage** obligatoire pour le jeu (la vue isométrique s'y prête mieux). **Exception : l'espace parents** peut passer en **portrait sur téléphone**, plus naturel pour lire un tableau de bord (voir la maquette).
- Interface **adaptative** : du petit smartphone (≈ 5,5") à la grande tablette et à l'écran d'ordinateur. Tester tôt sur un petit téléphone, c'est là que les textes deviennent illisibles.
- Respect des **zones de sécurité** (encoche, coins arrondis, barre de navigation).
- Sur le web : bouton plein écran et message « tourne ton téléphone » en mode portrait.

### Performances et taille de téléchargement
- Cible : **téléphones et tablettes d'entrée de gamme de 4-5 ans**, souvent ceux qu'on laisse aux enfants.
- Budget à respecter : 60 images/s visées, 30 minimum ; mémoire limitée ; peu d'effets lumineux coûteux.
- La 2D isométrique (sprites, tilemaps) est un **atout** ici : bien plus légère que la 3D.
- **Version web** : le moteur seul pèse plusieurs Mo. Il faut donc :
  - un **premier chargement léger** (écran titre + première zone), puis le reste chargé **île par île** en arrière-plan ;
  - des images compressées et un audio en format compressé (Ogg) ;
  - un **écran de chargement animé** (avec Plume) pour que l'attente passe bien.
- **Mobile natif** : viser une application de moins de ~150 Mo au départ, avec téléchargement des îles supplémentaires si nécessaire.

### Audio
- Les navigateurs (surtout sur iPhone) **bloquent le son tant que l'utilisateur n'a pas touché l'écran** : prévoir un écran « Touche pour commencer » avant toute musique ou voix off.
- La voix off étant essentielle (enfants non lecteurs), elle doit être testée sur Safari iOS et Chrome Android dès le prototype.

### Sauvegarde et hors-ligne
- **Applications mobiles** : sauvegarde locale fiable, le jeu fonctionne sans réseau.
- **Navigateur** : la sauvegarde est stockée dans le navigateur, qui peut l'**effacer** (navigation privée, nettoyage des données, Safari qui supprime les données de sites peu visités). Parades :
  - proposer un **compte famille optionnel** avec synchronisation (même progression sur la tablette et sur l'ordinateur) ;
  - ou, sans compte, un **code de sauvegarde** à recopier ou un fichier de sauvegarde à exporter ;
  - avertir clairement les parents dans l'espace parents.
- Option : rendre la version web **installable** (application web progressive, « Ajouter à l'écran d'accueil ») et jouable hors ligne après le premier chargement.

### Distribution
- **Web** : hébergement statique simple (aucun serveur de jeu nécessaire), sur un nom de domaine propre au jeu. Pratique pour les écoles : un simple lien, rien à installer.
- **Google Play** : programme « Familles » de Google (règles strictes pour les applications destinées aux enfants : publicité, données, contenus).
- **App Store** : catégorie « Enfants » d'Apple, qui impose notamment l'absence de publicité et de pistage par des tiers, et une **barrière parentale** avant tout lien externe, achat ou demande d'autorisation.
- Prévoir les **comptes développeur** (Google : frais uniques ; Apple : abonnement annuel) et un **Mac** pour compiler et publier la version iOS.
- Le modèle économique du §13 doit être compatible avec les deux stores : sur mobile, un achat de contenu doit passer par le système de paiement du store (avec sa commission). La version web peut proposer l'achat directement.

---

## 10. Données personnelles et cadre légal

Le jeu s'adresse à des mineurs, c'est un point **essentiel** :
- Respect du **RGPD** et des recommandations de la **CNIL** sur les mineurs ; consentement parental pour toute donnée en ligne.
- **Collecte minimale** : un prénom/pseudo et une classe suffisent, pas de nom complet, pas d'adresse, pas de photo. L'e-mail du parent n'est demandé que s'il crée un compte famille (synchronisation, récupération du code parent).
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
- Déplacement isométrique du héros **au toucher** (et à la souris), caméra, collisions, une petite zone.
- **Export web dès la première semaine**, mis en ligne sur une page privée : chaque version se teste immédiatement sur téléphone, tablette et ordinateur, sans installation.
- Test régulier sur **un vieux téléphone Android, un iPhone/iPad (Safari) et un ordinateur** : performances, son, lisibilité des textes.
- **3 gabarits d'énigmes** (ex : pont à poids, serrure des accords, frise chronologique).
- Dialogues avec Plume, système d'indices gradués.
- Écran de premier lancement avec **création du code parent** et **choix du niveau** (version simple, sans tableau de bord).
- Objectif : **tester avec 5 à 10 enfants**. Questions clés : est-ce amusant ? les énigmes sont-elles comprises ? l'enfant veut-il continuer ?

### Phase 2 — Tranche verticale / MVP (3-4 mois)
- **Une île complète** (ex : Montagnes des Nombres) : village, zone d'exploration, 1 donjon, 1 gardien, 1 pouvoir.
- 8-10 gabarits d'énigmes, ~30 compétences CM1 couvertes.
- Moteur adaptatif v1, sauvegarde locale, 10-15 fiches culturelles, musée.
- Espace parents v1 : code parent, choix du niveau protégé, profils, **mode de lancement** (seul ou avec code), **temps maximum par jour et par semaine**, fin de session douce.
- Tableau de bord v1 : résumé écrit, chiffres clés, **graphique du temps de jeu** ① et **niveau par domaine** ②.
- Voix off, options d'accessibilité de base.
- Chargement progressif de la version web, sauvegarde web avec code/fichier d'export.
- Premières versions **Android** (test interne Google Play) et **iOS** (TestFlight).
- **Durée de jeu visée : 2 à 3 heures.**

### Phase 3 — Bêta (4-6 mois)
- 3-4 îles, couverture CM1-CM2 en maths, français, sciences, histoire-géo.
- Tests élargis (familles, une ou deux classes).
- Équilibrage de la difficulté grâce aux données de jeu (anonymisées).
- Bêta publique **web** + bêtas mobiles (test fermé Google Play, TestFlight).
- Compte famille optionnel et synchronisation entre appareils.
- Tableau de bord v2 : **courbes d'évolution** ③, points forts / à renforcer ④, export PDF, bilan hebdomadaire par e-mail (optionnel).
- Préparation des dossiers stores (programme Familles de Google, catégorie Enfants d'Apple).

### Phase 4 — Lancement (v1.0)
- Toutes les îles pour le cycle 3, mode enseignant de base.
- Distribution simultanée : **Google Play, App Store et site web** (le web servant aussi de démo gratuite et d'accès pour les écoles).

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
- **Confiance des parents** : utilisation et satisfaction de l'espace parents ; les parents comprennent-ils les graphiques ? (à tester avec quelques parents dès le MVP).

---

## 15. Risques principaux et parades

| Risque | Parade |
|---|---|
| Le jeu ressemble à « des exercices déguisés » | Intégrer les énigmes dans le monde (mécanismes, portes), tester tôt avec des enfants, garder du jeu pur entre les énigmes. |
| Erreurs pédagogiques ou culturelles | Relecture systématique par un enseignant, référentiel de compétences validé. |
| Coût de production du contenu | Gabarits d'énigmes + données, outil d'édition de contenu. |
| Trop ambitieux pour démarrer | Commencer par **une île, un niveau (CM1), deux matières**. |
| Données des enfants | Hors ligne par défaut, collecte minimale, conformité RGPD dès la conception. |
| Jeu lent ou trop lourd sur mobile / dans le navigateur | 2D légère, chargement île par île, tests hebdomadaires sur appareils modestes dès le prototype. |
| L'enfant contourne le code parent | Code à 6 chiffres non trivial, anti-essais, code jamais stocké en clair, niveau stocké côté serveur avec le compte famille, contrôles parentaux du système. |
| Le parent oublie son code | Réinitialisation par e-mail (compte famille) ou code de secours affiché à la création. |
| Perte de sauvegarde dans le navigateur | Compte famille optionnel, code ou fichier de sauvegarde, avertissement aux parents. |
| Refus de publication sur les stores | Lire les règles « enfants » de Google et d'Apple dès la phase 0 ; ni publicité ni pistage tiers ; barrière parentale. |
| Ressemblance trop forte avec un jeu existant | Univers, personnages, graphismes et musique originaux dès les premières planches. |

---

## 16. Prochaines étapes concrètes

1. Valider ce plan et le public prioritaire (cycle 3 / CM1 ?).
2. Choisir le nom définitif et le style graphique (je peux proposer des planches d'ambiance).
3. Construire le tableur des compétences CM1 maths + français.
4. Lancer le **prototype Godot** : une zone isométrique jouable au doigt, le héros, Plume, et les 3 premiers gabarits d'énigmes, publié en version web dès le départ pour être testé sur téléphone et tablette.
5. Ouvrir les comptes développeur Google Play et Apple (et prévoir l'accès à un Mac pour iOS).
