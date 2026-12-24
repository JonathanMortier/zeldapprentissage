# Les Gardiens du Savoir — prototype Godot

Squelette jouable du jeu décrit dans [`docs/PLAN_DE_CREATION.md`](../docs/PLAN_DE_CREATION.md) :
une petite zone isométrique, le héros, Plume la chouette-lanterne et une première
énigme, le **pont à poids**.

**▶ Jouer en ligne : https://jonathanmortier.github.io/zeldapprentissage/**

![Plume accueille l'enfant](../docs/captures/prototype_accueil.png)
![L'énigme du pont à poids](../docs/captures/prototype_enigme_pont.png)
![Le tableau de bord parents](../docs/captures/prototype_tableau_de_bord.png)

## Ouvrir le projet

1. Installer **Godot 4.8** (gratuit) depuis godotengine.org, version standard (pas « .NET »).
2. Lancer Godot, cliquer sur **Importer**, choisir le fichier `game/project.godot`.
3. Appuyer sur **F5** (ou le bouton ▶ en haut à droite) pour jouer.

## Ce que fait le prototype

1. **Écran titre** « Touche pour commencer » (nécessaire sur le web pour le son).
2. **Premier lancement** : un adulte crée le **code parent** (6 chiffres, codes trop simples
   refusés), choisit le **prénom**, le **niveau scolaire**, si l'enfant peut **lancer le jeu seul**,
   et les **temps maximum par jour et par semaine**. Sur téléphone, c'est le **clavier du téléphone**
   qui s'ouvre (pavé numérique pour le code) ; dans la version web, il est ouvert par
   `scripts/autoload/web_keyboard.gd`. Le code passe tout seul au champ suivant au 6e chiffre.
3. **L'aventure** : Plume accueille l'enfant. **Le haut de l'écran** est fait de pastilles
   lisibles sur le décor (`scripts/ui/hud.gd`) : à gauche la carte de l'enfant (initiale, prénom,
   niveau, pages du Grand Livre, étincelles, sablier) ; au centre l'objectif court (« réparer le
   pont », « réveiller les 6 gardiens »…) avec un cristal par gardien, qui se remplit avec les
   questions réussies et devient doré ; à droite des boutons ronds avec leur nom (Îles, Jeux, Son,
   Parents). **Les dialogues** (`scripts/ui/dialogue_box.gd`) sont une boîte basse avec le
   portrait de celui qui parle (Plume, l'ami, la pierre gravée), son nom sur une étiquette, des
   points pour la réplique en cours et « Suivant » (rappel « Entrée » sauf sur téléphone). On **touche le sol** (ou on clique) pour se déplacer,
   ou on utilise les **flèches du clavier**. Toucher Plume donne de l'aide. La touche
   **Entrée** fait « Suivant » dans les dialogues, « Question suivante » / « Continuer » dans les
   questions, et lance le jeu depuis l'écran titre (sauf dans un champ de saisie).
4. **Le pont est cassé** : toucher le pont ou le socle ouvre l'énigme du pont à poids.
   Les nombres sont tirés au hasard selon le niveau (du CP à la 6e). Une erreur ne fait jamais
   perdre : elle explique ce qui ne va pas, et le bouton « Un indice ? » donne une aide graduée
   (indice → rappel → les bons blocs brillent).
5. **Le pont réparé**, on traverse, on lit la **pierre gravée** (fiche culturelle) et on ouvre le
   **coffre** : une page du Grand Livre, rangée dans le musée.
5b. **Les gardiens du savoir** : six colonnes surmontées d'un cristal de la couleur de leur matière
   (mathématiques et français avant la rivière ; anglais, histoire, géographie et sciences après le
   pont). Chaque pilier occupe **4 cases (2 × 2)** : la case de son chiffre sur la carte et trois
   cases d'herbe à côté, choisies pour ne couper aucun chemin (`_make_big_gardien` dans
   `world.gd`). On peut le toucher sur tout son dessin, colonne et cristal compris, ou sur
   n'importe laquelle de ses cases. Toucher un gardien ouvre une **série de 3 questions** choisies selon le niveau de l'enfant
   en commençant par les compétences les moins maîtrisées. Une erreur affiche un indice et on
   réessaie ; chaque bonne réponse du premier coup vaut **une étoile** (et une étincelle). La
   première série terminée donne une page du Grand Livre et le cristal se rallume en doré.
   On peut revenir rejouer : les questions changent, et on gagne encore des étincelles.
   **L'écran des questions** : le gardien (ou l'ami) se tient dans le décor, à gauche, et « parle »
   dans une grande carte. Le bandeau de la carte est à la couleur de la matière, avec un cristal
   par question (doré quand elle est réussie) et la croix « Plus tard ». Les réponses sont
   lettrées A, B, C, D ; une erreur est barrée en rouge, la bonne réponse devient verte. En bas,
   Plume donne l'aide, les indices et le « Bravo ». La carte prend la hauteur de son contenu
   (`scripts/puzzles/quiz.gd`). Les images SVG sont aussi exportées telles quelles pour dessiner
   le gardien en grand sans flou (filtre d'export `assets/images/*.svg`).
   **Fin de série** : les étoiles, les étincelles gagnées et l'état du cristal (« 3 questions
   réussies sur 21 »), puis deux boutons : **« Encore 3 questions »** (nouvelle série chez le même
   gardien) ou **« Retour sur l'île »** (aussi avec Entrée). Plume ne parle plus après une série
   ordinaire ; elle ne parle que s'il y a du nouveau : page du Grand Livre, île terminée, chapeau
   gagné.
5c. **Pour jouer** : des **étincelles** à ramasser en marchant dessus, des **buissons** à couper en
   les touchant (certains cachent une étincelle), des **chapeaux** à débloquer (5, 12, 20 et
   30 étincelles ; toucher le héros change de chapeau), des papillons, des confettis, et
   l'**objectif du moment** affiché en haut à gauche (réparer le pont, puis rallumer les
   6 cristaux). Bruitages et petite musique ; le bouton haut-parleur coupe le son.

   ![Couper un buisson](../docs/captures/prototype_buisson.png)
5d. **Mini-jeux** (bouton *Mini-jeux* du bandeau) : chaque monde terminé (tous ses cristaux
   rallumés) débloque un mini-jeu. Le premier monde débloque **Le serpent gourmand** ;
   **Casse-briques** et **Pluie de blocs** (des pièces de 1 à 5 carrés, pensées pour les enfants)
   sont réservés aux mondes 2 et 3. Tout se joue au doigt (glisser, toucher, gros boutons) ou au
   clavier, et le record de chaque jeu est gardé. Le temps passé dans les mini-jeux compte dans
   le temps de jeu, et ils se ferment tout de suite quand le sablier est vide. Dans l'espace
   parents, **Essayer les mini-jeux** ouvre les trois jeux, même ceux pas encore débloqués.
   L'ordre de déblocage se règle dans `content/minijeux.json`.

5f. **Les amis** : dans chaque monde, trois amis se promènent autour de leur maison (sur l'île :
   Noisette l'écureuil, Pic le hérisson, Coâ la grenouille ; dans le Bois d'Automne : Roussette la
   renarde, Pomme la tortue, Lilou le lapin). Une bulle « ? » au-dessus d'eux signale qu'ils ont
   encore des énigmes ; on les touche pour leur parler. Chacun pose 2 énigmes à la fois
   (devinettes, charades, suites logiques, problèmes pièges) qui rapportent 2 étincelles par
   bonne réponse du premier coup. Quand toutes sont résolues, la bulle devient un cœur. Les
   énigmes des amis ne comptent pas pour terminer le monde. Elles sont dans `content/amis/`
   (même format que les questions, avec les répliques de l'ami), et leur maison est dans
   « amis » du fichier de carte.

   ![Pomme la tortue propose une énigme](../docs/captures/prototype_ami.png)

5h. **Plusieurs enfants** : à chaque lancement, l'écran « Qui joue aujourd'hui ? » propose un
   bouton par enfant (prénom, niveau, pages, étincelles). Chaque enfant a **sa propre partie**
   (îles, cristaux, amis, étincelles, chapeaux), son niveau, son mode de lancement, ses limites
   de temps et ses statistiques dans l'espace parents ; le code parent est commun.
   « + Ajouter un enfant » demande le code parent, puis ses réglages. Dans l'espace parents :
   « Changer d'enfant » ramène à l'écran de choix, et les réglages de l'enfant permettent de
   supprimer son profil (deux appuis, il en reste toujours un). Quand le temps d'un enfant est
   écoulé, l'écran de repos propose aussi « Changer d'enfant ». Une ancienne sauvegarde (un seul
   enfant) devient automatiquement le profil du premier enfant.

   ![Qui joue aujourd'hui ?](../docs/captures/prototype_qui_joue.png)

5g. **Les îles** : dès qu'une île est terminée, un bouton « Îles » apparaît dans le bandeau. Il
   ouvre la liste des îles ouvertes (la première, et chaque île dont la précédente est
   terminée) : on peut y retourner, par exemple pour finir les énigmes des amis, puis revenir.
   Tout ce qui a été fait sur chaque île est gardé.

   ![La carte des îles](../docs/captures/prototype_iles.png)

5e. **Le coffre et le monde suivant** : le coffre de chaque monde est fermé par un cadenas
   tant que les six cristaux ne brillent pas en or. Une fois ouvert, il donne une page du Grand
   Livre et emmène l'enfant dans le monde suivant : après l'île, **le Bois d'Automne**, avec
   six nouveaux gardiens et leurs questions.

   ![Le coffre fermé par un cadenas](../docs/captures/prototype_coffre_ferme.png)

   ![Le Bois d'Automne](../docs/captures/prototype_bois_d_automne.png)

   ![L'arcade des mini-jeux](../docs/captures/prototype_minijeux.png)

   ![Une question du gardien des Langues](../docs/captures/prototype_question.png)
6. **Temps de jeu** : le sablier (le rond vert de la carte de l'enfant, en haut à gauche, avec
   les minutes qui restent ; il passe au rouge les 5 dernières minutes) décompte le temps ; quand il est écoulé,
   « Plume se repose ». Le temps passé dans une énigme est compté à part (« énigmes »),
   le temps passé dans l'espace parents ne compte pas.
7. **Tableau de bord parents** (bouton *Espace parents*, avec le code), d'après la maquette :
   - période **7 jours / 4 semaines / Année** (de septembre à juin) ;
   - une phrase de synthèse et 4 chiffres clés : temps de jeu, temps d'énigmes,
     énigmes réussies, compétences du niveau acquises ;
   - **temps de jeu** en barres empilées (énigmes / aventure) avec la **limite** en pointillé
     rouge ; toucher une colonne affiche le détail ;
   - **progrès par matière** : part des compétences du niveau acquises, avec un repère
     « rythme attendu » (part de l'année scolaire écoulée) ; toucher une matière montre ses domaines.
     Sous 5 énigmes, la jauge est grisée : « pas encore assez d'informations » ;
   - **évolution** : une courbe par matière et le rythme attendu ;
   - **points forts** et **à renforcer**, avec une idée d'activité hors écran ;
   - **+15 min aujourd'hui**, **Réglages** (niveau, lancement seul ou avec code, limites,
     changement de code) et **Verrouiller**.

   Pour essayer les graphiques sans jouer des semaines, le bouton gris **Données de démo**
   (visible seulement quand on lance le jeu depuis l'éditeur, jamais dans une version exportée)
   remplit quatre mois d'historique fictif. Attention, il remplace la progression enregistrée.

![L'évolution par matière](../docs/captures/prototype_tableau_de_bord_evolution.png)

## Organisation des fichiers

```
game/
  project.godot          réglages du projet (paysage, rendu « Compatibility » pour le web)
  export_presets.cfg     export Web (sans multithreading, installable comme application)
  content/               LE CONTENU ÉDUCATIF, modifiable sans programmer
    competences.json       compétences du programme (extrait)
    puzzles/               réglages des énigmes par niveau, textes des indices
    dialogues/plume.json   répliques de Plume
    culture/fiches.json    fiches culturelles
    questions/             questions des gardiens, un fichier par matière et par monde (environ 15 par niveau)
    amis/                  les amis et leurs énigmes
    maps/                  cartes dessinées avec des lettres (voir la légende dans le fichier)
  assets/sons/           bruitages et musique (fabriqués par tools/generer_sons.py)
  assets/images/         dessins du décor et des personnages (SVG : arbres, héros, chapeaux…)
  assets/shaders/        la mer animée (calculée par la carte graphique)
  tools/                 générateurs : île du premier monde, sons, aperçu web
  scenes/                main.tscn (point d'entrée), world.tscn (la zone)
  scripts/
    autoload/              ContentDB (lecture du contenu), GameState (sauvegarde, code parent, temps,
                           étincelles), Sons (bruitages, musique), WebKeyboard (clavier du téléphone)
    world/                 carte isométrique, héros, Plume, décor
    puzzles/               énigmes (pont à poids, questions des gardiens)
    minigames/             arcade et mini-jeux (serpent, casse-briques, pluie de blocs)
    learning/              calcul de la maîtrise des compétences
    parent/                code parent, configuration, tableau de bord (calculs, graphiques, écran)
    ui/                    écrans et composants d'interface
  tests/                 tests automatiques et captures d'écran
```

**Modifier la carte** : chaque monde est une île de 56 × 42 cases, fabriquée par
`python3 game/tools/generer_ile.py <monde>` (forme de la côte, rivière, lac, chemins, forêts ;
les réglages de chaque monde sont en haut du script, changer `seed` donne une autre île, et le
script vérifie que tout reste atteignable). Le résultat est
`content/maps/pied_des_montagnes.json`, où chaque lettre est une case (`o` mer, `p` plage,
`T` arbre, `~` rivière, `=` pont, `C` coffre, `f` fleurs, `R` rocher, `1` à `9` gardiens…, la
légende complète est dans le fichier) : on peut aussi le retoucher à la main.

**Terminer un monde** : il faut réussir **toutes** les questions de chaque gardien (celles du
niveau de l'enfant). Chaque série en pose 3, en commençant par celles pas encore réussies ; la
jauge autour du cristal montre l'avancée. Quand un gardien est complet, son cristal devient
doré et l'enfant gagne une page du Grand Livre ; quand tous le sont, le monde est terminé, le
mini-jeu suivant se débloque et **le cadenas du coffre s'ouvre**. Ouvrir le coffre donne une
dernière page, puis emmène l'enfant dans **le monde suivant** (la sauvegarde retient le monde
en cours).

**Les mondes** : 1. *Le pied des Montagnes des Nombres* (`pied_des_montagnes`), 2. *Le Bois
d'Automne* (`bois_d_automne`, décor d'automne, six nouveaux gardiens avec leurs propres
questions : `maths_2.json`, `francais_2.json`…). L'ordre des mondes et le mini-jeu de chacun
sont dans `content/minijeux.json`. **Ajouter un monde** : ajouter ses réglages dans
`tools/generer_ile.py` et le lancer, compléter le fichier de carte produit (`nom`, `theme`,
`gardiens`, `fiche_pierre`, `fiche_coffre`, et `textes` pour les répliques de Plume propres à
ce monde), créer ses fichiers de questions, puis l'ajouter dans la liste des mondes. Tant
qu'un monde n'a pas de carte, le coffre du monde précédent annonce qu'il arrive bientôt.

**Dessins** : les décors et personnages sont des fichiers SVG dans `assets/images/` (dessinés
deux fois plus grands, affichés à moitié pour rester nets). `scripts/world/art.gd` indique pour
chacun le point posé au sol ; on peut remplacer un dessin par un autre du même nom. **Changer la difficulté** : dans
`content/puzzles/pont_a_poids.json`, chaque niveau a son nombre de blocs et ses valeurs min/max.

### Ajouter des questions

Chaque matière a son fichier dans `content/questions/` (`maths.json`, `francais.json`,
`anglais.json`, `histoire.json`, `geographie.json`, `sciences.json`). Pour ajouter une question,
on copie un bloc dans la liste `questions` et on le modifie :

```json
{
  "id": "ma-12",
  "competence": "MATH-C3-CM1-MULT-02",
  "classes": ["CE2", "CM1", "CM2"],
  "question": "Combien font 6 × 9 ?",
  "choix": ["54", "56", "45", "63"],
  "reponse": "54",
  "indice": "6 × 10 = 60, puis enlève 6.",
  "explication": "6 × 9 = 54."
}
```

- `id` : unique dans le fichier.
- `competence` : un identifiant de `content/competences.json`. C'est lui qui fait avancer les
  graphiques du tableau de bord parents. Pour une nouvelle compétence, on l'ajoute d'abord dans
  `competences.json`.
- `classes` : les niveaux auxquels la question est posée (`CP`, `CE1`, `CE2`, `CM1`, `CM2`, `6e`).
  S'il n'y a pas assez de questions pour un niveau, le jeu prend dans tout le fichier.
- `reponse` : recopiée **exactement** comme dans `choix` (2 à 4 choix, mélangés à l'affichage).
- `indice` : affiché après une erreur ; `explication` : affichée quand c'est réussi.
- facultatif, pour l'anglais, deux champs (toujours `"langue": "en"`) :
  - `"audio": {"texte": "How old are you?", "langue": "en"}` : ce que le bouton « Écouter » lit
    **avant** la réponse (le mot à traduire, la question en anglais). Il ne doit **jamais**
    contenir la réponse : les tests le vérifient ;
  - `"audio_reponse": {"texte": "red", "langue": "en"}` : la réponse en anglais, que l'enfant peut
    écouter (« Écouter la réponse ») **une fois qu'il l'a trouvée**.
  Le bouton n'apparaît que si l'appareil a une voix anglaise ; les questions en français ne sont
  jamais lues.

**Répondre** : dans une question à choix, toucher une réponse la **choisit** (elle devient bleue,
on peut changer d'avis), puis le bouton **« Valider »** la vérifie. Cela évite les erreurs d'un
doigt qui glisse sur téléphone. Au clavier : touches **A, B, C, D** pour choisir, **Entrée** pour
valider puis passer à la question suivante.

**Sur téléphone** (`UiKit.fit_screen`, appelé au lancement et quand l'écran tourne) : l'affichage
est agrandi d'environ 20 % (le jeu est dessiné pour 600 points de haut au lieu de 720), les cases
de réponse sont plus hautes et le texte plus gros. Tenu en hauteur, le jeu demande de tourner le
téléphone.

**Les autres modes de question** (champ `type`, en plus des champs ci-dessus) :

- **Plusieurs bonnes réponses** : l'enfant touche toutes les bonnes réponses puis « Valider ».
  Une mauvaise réponse cochée est barrée, et le jeu dit s'il en manque.
  ```json
  "type": "plusieurs",
  "question": "Touche tous les nombres pairs.",
  "choix": ["14", "23", "38", "41", "50", "67"],
  "reponses": ["14", "38", "50"]
  ```
  Au moins 2 bonnes réponses, et au moins un mauvais choix.
- **Remettre dans l'ordre** : on écrit les `elements` **dans le bon ordre** ; le jeu les
  mélange, et l'enfant les touche un par un (un élément pas à sa place est refusé).
  ```json
  "type": "ordre",
  "question": "Range les périodes de la plus ancienne à la plus récente.",
  "elements": ["la Préhistoire", "l'Antiquité", "le Moyen Âge", "les Temps modernes", "l'époque contemporaine"]
  ```
  Au moins 3 éléments, tous différents.
- **Avec une image** (pour n'importe quel mode) : `"image": "questions/drapeau_france"` affiche
  `assets/images/questions/drapeau_france.svg` à côté de la question (« De quel pays est ce
  drapeau ? », « Quelle heure indique l'horloge ? », « À quelle période… ? »). On peut aussi
  utiliser les dessins des amis (`"image": "ami_herisson"`). Images fournies : horloges,
  fractions, figures, drapeaux, fruits, thermomètres, rose des vents, monuments.

![Question à remettre dans l'ordre](../docs/captures/prototype_question_ordre.png)

**Ajouter une matière (un nouveau gardien)** : créer `content/questions/musique.json` sur le même
modèle (`discipline`, `gardien`, `sigle` = la lettre sur la colonne, `accueil`, `questions`),
poser un chiffre libre (par exemple `7`) sur la carte, et ajouter `"7": "musique"` dans
`"gardiens"` en bas du fichier de carte. Les tests (`tests/run_tests.gd`) vérifient
automatiquement chaque fichier de questions : compétence existante, question bien formée selon
son mode (réponse présente parmi les choix, image qui existe…), au moins 3 questions par niveau.

Les questions fournies sont **des exemples** (marqués `"a_verifier": true`) : elles doivent être
relues par un enseignant avant de servir vraiment.

## Tests

Sans fenêtre, depuis le dossier du dépôt :

```
godot --headless --path game -s res://tests/run_tests.gd
```

Ils vérifient les conversions isométriques, le code parent (codes simples refusés, blocage après
5 erreurs, code jamais stocké en clair), le temps de jeu (limites jour/semaine, bonus), la génération
des énigmes pour chaque niveau, puis jouent la zone de bout en bout (énigme, pont, coffre).
Ils contrôlent aussi les calculs du tableau de bord (regroupement par jour, semaine et mois,
rythme attendu, maîtrise rejouée dans le temps), affichent l'écran pour chaque période et
modifient un réglage depuis le tableau de bord. Ils vérifient qu'un gardien n'est terminé
qu'après toutes ses questions, qu'une série de révision ne redonne pas de page, que le coffre
reste fermé tant que les cristaux ne brillent pas tous et qu'il mène au monde suivant. Ils ramassent des étincelles, coupent un buisson,
débloquent un chapeau, vérifient que le sol n'est pas redessiné à chaque image, puis
débloquent et jouent les trois mini-jeux. Si une erreur de script interrompt un test, le
bilan le signale (« le test … est allé jusqu'au bout »).

Captures d'écran (avec un affichage) : `godot --path game -s res://tests/screenshots.gd -- <dossier>`.

Légèreté sur téléphone : `godot --headless --path game -s res://tests/bench_monde.gd` affiche le
temps de calcul moyen d'une image sur la carte (environ 0,7 ms sur un ordinateur ; un téléphone
dans un navigateur est 5 à 10 fois plus lent). Pour que ça reste fluide : le sol n'est dessiné
qu'une fois, par morceaux de 8 × 8 cases (ceux hors de l'écran ne sont pas affichés), la mer
est animée par la carte graphique, les dessins sont des images préparées une fois, seuls les
éléments animés sont redessinés, et la version web limite la finesse de l'image à 2 pixels par point
(les téléphones récents en ont souvent 3, ce qui fait plus du double de pixels à calculer).

**Sons** : bruitages et musique sont fabriqués par `python3 game/tools/generer_sons.py`
(sons originaux, synthétisés ; il faut `numpy` et `ffmpeg`), dans `game/assets/sons/`.

## Exporter pour le web, Android et iPhone

- **Web** : dans Godot, menu *Éditeur › Gérer les modèles d'export* pour télécharger les modèles,
  puis *Projet › Exporter › Web*. Le résultat (dans `build/web/`) se met sur n'importe quel
  hébergement de fichiers statiques. Le préréglage utilise la version **sans multithreading**,
  qui n'a pas besoin de réglages spéciaux du serveur et marche mieux sur iPhone.
- **GitHub Pages (automatique)** : `.github/workflows/pages.yml` lance les tests, exporte le
  préréglage « Web » et met le jeu en ligne à chaque envoi sur `main`, à l'adresse
  `https://<compte>.github.io/zeldapprentissage/ (le nom du dépôt)`. À faire une seule fois : sur GitHub,
  *Settings › Pages › Build and deployment › Source* : choisir **GitHub Actions**, puis relancer
  le flux dans l'onglet *Actions* (« Run workflow »). Pour un dépôt privé, Pages demande un
  compte payant (GitHub Pro) ; sinon il faut rendre le dépôt public. Le site, lui, est public.
  Après l'export, `game/tools/preparer_pages.py` remplace le service worker de Godot par une
  version « en ligne d'abord » : un simple rechargement de la page montre la dernière version
  (celui de Godot gardait l'ancienne copie). Les navigateurs qui ont encore l'ancien service
  worker passent au nouveau d'eux-mêmes (en général dans les 24 h) ; pour forcer tout de suite,
  vider les données du site dans le navigateur, ou ouvrir le jeu dans un onglet privé.
- **Version bêta (branche `develop`)** : chaque envoi sur `develop` met la bêta en ligne à
  `https://<compte>.github.io/zeldapprentissage/beta/`, pour essayer les nouveautés avant de
  les passer sur `main`. Pages ne publie qu'un site à la fois : chaque mise en ligne reconstruit
  donc les deux branches (avec leurs tests) et les publie ensemble. Si la bêta ne passe pas ses
  tests lors d'un envoi sur `main`, la version normale est quand même mise en ligne et `/beta/`
  affiche une page d'attente. La bêta a **sa propre sauvegarde** (`sauvegarde_beta.json`) :
  elle ne touche jamais à la partie de la version normale, même dans le même navigateur.
  Elle se reconnaît au message orange de l'écran titre et à « (bêta) » dans l'onglet.
  À faire une seule fois : GitHub n'autorise d'abord que `main` à publier le site. Dans
  *Settings › Environments › github-pages › Deployment branches and tags*, ajouter `develop`.
- **Aperçu sur claude.ai** : le préréglage « Web (aperçu) » exporte une version sans
  installation (pas de service worker) dans `build/apercu/`. L'hébergeur ne sert pas les
  fichiers `.pck` : `python3 game/tools/preparer_apercu_web.py build/apercu` convertit les
  données du jeu en script avant la mise en ligne.
- **Android** : ajouter un préréglage Android dans la même fenêtre (Godot guide l'installation
  du SDK Android).
- **iPhone / iPad** : ajouter un préréglage iOS ; la compilation finale se fait sur un **Mac** avec Xcode.

## Ce qui reste volontairement simple

- Les graphismes sont **dessinés par le code** (formes simples) : ils seront remplacés par de
  vraies illustrations sans changer la logique.
- Le **calcul de maîtrise** est une première version (`scripts/learning/mastery.gd`), à remplacer
  par le moteur adaptatif du plan.
- Les répliques de Plume s'affichent **sans être lues à voix haute** ; seul le bouton
  « Écouter » des questions d'anglais utilise la voix de l'appareil.
- Les fiches culturelles portent `"a_verifier": true` : elles doivent être relues par un enseignant.
- Le **tableau de bord parents** est pensé pour l'écran paysage de la tablette ; la mise en page
  téléphone en portrait de la maquette n'est pas encore faite. Le référentiel de compétences
  (`content/competences.json`) n'est qu'un extrait : 12 compétences de CM1 pour la démonstration.
- L'Anglais n'a pas encore de compétences : il apparaîtra dans le tableau de bord dès qu'elles
  seront ajoutées au contenu.
