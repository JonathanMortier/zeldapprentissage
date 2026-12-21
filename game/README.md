# Les Gardiens du Savoir — prototype Godot

Squelette jouable du jeu décrit dans [`docs/PLAN_DE_CREATION.md`](../docs/PLAN_DE_CREATION.md) :
une petite zone isométrique, le héros, Plume la chouette-lanterne et une première
énigme, le **pont à poids**.

![Plume accueille l'enfant](../docs/captures/prototype_accueil.png)
![L'énigme du pont à poids](../docs/captures/prototype_enigme_pont.png)

## Ouvrir le projet

1. Installer **Godot 4.8** (gratuit) depuis godotengine.org, version standard (pas « .NET »).
2. Lancer Godot, cliquer sur **Importer**, choisir le fichier `game/project.godot`.
3. Appuyer sur **F5** (ou le bouton ▶ en haut à droite) pour jouer.

## Ce que fait le prototype

1. **Écran titre** « Touche pour commencer » (nécessaire sur le web pour le son).
2. **Premier lancement** : un adulte crée le **code parent** (6 chiffres, codes trop simples
   refusés), choisit le **prénom**, le **niveau scolaire**, si l'enfant peut **lancer le jeu seul**,
   et les **temps maximum par jour et par semaine**.
3. **L'aventure** : Plume accueille l'enfant. On **touche le sol** (ou on clique) pour se déplacer,
   ou on utilise les **flèches du clavier**. Toucher Plume donne de l'aide.
4. **Le pont est cassé** : toucher le pont ou le socle ouvre l'énigme du pont à poids.
   Les nombres sont tirés au hasard selon le niveau (du CP à la 6e). Une erreur ne fait jamais
   perdre : elle explique ce qui ne va pas, et le bouton « Un indice ? » donne une aide graduée
   (indice → rappel → les bons blocs brillent).
5. **Le pont réparé**, on traverse, on lit la **pierre gravée** (fiche culturelle) et on ouvre le
   **coffre** : une page du Grand Livre, rangée dans le musée.
6. **Temps de jeu** : le sablier en haut à droite décompte le temps ; quand il est écoulé,
   « Plume se repose ». Le bouton **Espace parents** (avec le code) montre le temps joué,
   les compétences travaillées, et permet d'accorder **+15 min**.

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
    parent/                code parent, configuration, espace parents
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

Captures d'écran (avec un affichage) : `godot --path game -s res://tests/screenshots.gd -- <dossier>`.

## Exporter pour le web, Android et iPhone

- **Web** : dans Godot, menu *Éditeur › Gérer les modèles d'export* pour télécharger les modèles,
  puis *Projet › Exporter › Web*. Le résultat (dans `build/web/`) se met sur n'importe quel
  hébergement de fichiers statiques. Le préréglage utilise la version **sans multithreading**,
  qui n'a pas besoin de réglages spéciaux du serveur et marche mieux sur iPhone.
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
- Le **tableau de bord parents** complet (graphiques) n'est pas encore codé : voir la maquette.
