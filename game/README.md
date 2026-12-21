# Les Gardiens du Savoir — prototype Godot

Squelette jouable du jeu décrit dans [`docs/PLAN_DE_CREATION.md`](../docs/PLAN_DE_CREATION.md) :
une petite zone isométrique, le héros, Plume la chouette-lanterne et une première
énigme, le **pont à poids**.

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
3. **L'aventure** : Plume accueille l'enfant. On **touche le sol** (ou on clique) pour se déplacer,
   ou on utilise les **flèches du clavier**. Toucher Plume donne de l'aide.
4. **Le pont est cassé** : toucher le pont ou le socle ouvre l'énigme du pont à poids.
   Les nombres sont tirés au hasard selon le niveau (du CP à la 6e). Une erreur ne fait jamais
   perdre : elle explique ce qui ne va pas, et le bouton « Un indice ? » donne une aide graduée
   (indice → rappel → les bons blocs brillent).
5. **Le pont réparé**, on traverse, on lit la **pierre gravée** (fiche culturelle) et on ouvre le
   **coffre** : une page du Grand Livre, rangée dans le musée.
6. **Temps de jeu** : le sablier en haut à droite décompte le temps ; quand il est écoulé,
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
    maps/                  cartes dessinées avec des lettres (voir la légende dans le fichier)
  scenes/                main.tscn (point d'entrée), world.tscn (la zone)
  scripts/
    autoload/              ContentDB (lecture du contenu), GameState (sauvegarde, code parent, temps)
    world/                 carte isométrique, héros, Plume, décor
    puzzles/               énigmes (pont à poids)
    learning/              calcul de la maîtrise des compétences
    parent/                code parent, configuration, tableau de bord (calculs, graphiques, écran)
    ui/                    écrans et composants d'interface
  tests/                 tests automatiques et captures d'écran
```

**Modifier la carte** : dans `content/maps/pied_des_montagnes.json`, chaque lettre est une case
(`T` arbre, `~` rivière, `=` pont, `C` coffre…). **Changer la difficulté** : dans
`content/puzzles/pont_a_poids.json`, chaque niveau a son nombre de blocs et ses valeurs min/max.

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
modifient un réglage depuis le tableau de bord.

Captures d'écran (avec un affichage) : `godot --path game -s res://tests/screenshots.gd -- <dossier>`.

## Exporter pour le web, Android et iPhone

- **Web** : dans Godot, menu *Éditeur › Gérer les modèles d'export* pour télécharger les modèles,
  puis *Projet › Exporter › Web*. Le résultat (dans `build/web/`) se met sur n'importe quel
  hébergement de fichiers statiques. Le préréglage utilise la version **sans multithreading**,
  qui n'a pas besoin de réglages spéciaux du serveur et marche mieux sur iPhone.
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
- La voix de Plume utilise la **synthèse vocale de l'appareil** quand elle existe ; le jeu final
  utilisera des voix enregistrées.
- Les fiches culturelles portent `"a_verifier": true` : elles doivent être relues par un enseignant.
- Le **tableau de bord parents** est pensé pour l'écran paysage de la tablette ; la mise en page
  téléphone en portrait de la maquette n'est pas encore faite. Le référentiel de compétences
  (`content/competences.json`) n'est qu'un extrait : 12 compétences de CM1 pour la démonstration.
- L'Anglais n'a pas encore de compétences : il apparaîtra dans le tableau de bord dès qu'elles
  seront ajoutées au contenu.
