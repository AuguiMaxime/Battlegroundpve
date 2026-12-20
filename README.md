# Mini Battleground

Auto-battler solo en paysage, pour Android et PC, fait avec **Godot 4.7** (GDScript).
C'est la recréation de `mini-battleground-rn`, la version React Native d'origine.

Recrutez des créatures à la taverne, fusionnez-les par trois, puis regardez-les se battre.

- **Sets** : Humains, Bêtes, Nature, Morts-vivants, Mécas, Sorciers et des cartes neutres. Chaque partie se joue avec 1, 2 ou 3 sets au choix (ou au hasard). Poser plusieurs cartes du même set active sa synergie, en trois paliers.
- **Cartes** : 208 serviteurs, 78 sorts, 10 cartes spéciales et 24 boss, la liste complète est dans `cartes.txt`. Trois stratégies communes à tous les sets : « Une fois posé » (doublé par Brann), « À sa mort » (Titus) et Fin du tour (l'Horloger). À partir du niveau de fusion 5, ces trois-là triplent les effets.
- **Fusion** : trois copies donnent le niveau 2, puis chaque copie ajoute un niveau. Les compteurs Puissance, Forêt et Fléau grandissent pendant toute la partie.
- **Progression** : chaque partie rapporte de l'expérience et des pièces. Les niveaux donnent des pièces et des plateaux.
- **Boutique** : on commence avec 2 sets et 2 héros, le reste s'achète avec les pièces. Dans la version de test, tout est débloqué (`Progress.TEST_UNLOCK`).
- **14 héros**, chacun avec son pouvoir.
- **Campagne** : 20 manches en quatre chapitres et cinq difficultés (Facile, Moyen, Difficile, Titanesque, Cauchemar). Les vagues commencent petites et grossissent jusqu'à 14 ennemis ; chacune a un thème et, plus tard, un Chef dont l'aura renforce son camp tant qu'il vit. Un boss tiré au hasard toutes les cinq manches, chacun avec un pouvoir qui contre certains jeux, et Satan à la fin. Une campagne gagnée peut continuer en mode infini.
- **Marathon** : des étapes sans fin, un boss toutes les cinq, une mutation des ennemis toutes les dix, et un classement des cinq meilleures courses.
- **Tutoriel** : deux tours guidés, proposés à la première partie.
- **Images manquantes** : la liste est dans `assets_manquants.txt` (régénérée par `tools/list_assets.gd`).

## Lancer le jeu

Ouvrez le dossier dans Godot 4.7, puis appuyez sur F5.

## Commandes

| Geste | Action |
|---|---|
| Toucher une carte de l'étal | L'acheter |
| Toucher une carte en main | La poser, ou lancer le sort |
| Glisser une carte | Acheter, poser, déplacer, cibler |
| Glisser vers l'étal ou un bord de l'écran (gauche, droite, bas) | Vendre |
| Deux appuis rapides sur un sort ciblé | Le lancer sur un serviteur au hasard |
| Appui long (aussi en combat) ou clic droit | Lire la description de la carte |

## Organisation

| Dossier | Contenu |
|---|---|
| `scripts/data` | Cartes, sets (`sets.gd`), héros, niveaux (`progress.gd`), rencontres (`events.gd`), bonus, vagues, campagne (`campaign.gd`) et marathon (`marathon.gd`) : **tout l'équilibrage est là** |
| `scripts/core/combat_sim.gd` | Le combat, calculé d'un bloc sans affichage |
| `scripts/autoload/game.gd` | Les règles : taverne, fusions, pouvoirs, tours, sauvegarde |
| `scripts/ui` | Les écrans. `combat_screen.gd` rejoue les événements du combat |
| `tools` | Génération des sons, des icônes et des textures (décors, cadres, boutons, effets) |
| `tests` | Tests des règles, équilibrage et captures d'écran |

### Ajouter une carte

1. Ajoutez une ligne dans `scripts/data/cards.gd`.
2. Déposez son illustration (400 x 600) dans `assets/cards/<id>.webp`. Sans image, la carte en emprunte une.
3. Son set est le dernier champ de sa ligne (`""` pour une carte neutre).
4. Écrivez son effet dans `combat_sim.gd` (combat) ou `game.gd` (taverne).

## Liste des cartes

`cartes.txt` se lit et se modifie dans le Bloc-notes. Pour le réécrire depuis le jeu (son introduction est gardée) :

```
godot --headless --path . --script res://tools/export_cartes.gd -- --ecraser
```

## Tests

```
godot --headless --path . res://tests/rules_test.tscn
godot --headless --path . res://tests/balance_test.tscn -- --runs=200
godot --headless --path . res://tests/balance_test.tscn -- --runs=100 --campagne=moyen
godot --headless --path . res://tests/balance_test.tscn -- --runs=100 --campagne=moyen --sets=humain,meca
godot --headless --path . res://tests/scale_test.tscn -- --runs=24                  # robot malin : force du plateau par set et par manche
godot --headless --path . res://tests/scale_test.tscn -- --runs=16 --campagne=moyen # ses victoires par set
godot --headless --path . res://tests/scale_test.tscn -- --cartes=5 --runs=4         # chaque carte posée niveau 5 : qui s'emballe, qui est trop faible
godot --headless --path . res://tests/balance_test.tscn -- --runs=50 --marathon
godot --path . --resolution 1280x720 res://tests/ui_shots.tscn -- --out=captures
godot --path . --resolution 1280x720 res://tests/flow_test.tscn -- --out=captures
godot --path . --resolution 1280x720 --disable-vsync res://tests/perf_test.tscn
```

Le test d'équilibrage fait jouer un robot simple avec chaque héros et affiche son taux de victoire.

## Crédits

- Polices : Lilita One, Fredoka et Rubik Wet Paint (SIL Open Font License).
- Icônes : dessinées pour le jeu par `tools/gen_ui_icons.js` (SVG dans `assets/ui/icons`).
- Illustrations et musiques : reprises du jeu d'origine.
- Effets sonores : générés par `tools/gen_audio.gd`.
- Décors, cadres et effets visuels : générés par `tools/bake_textures.tscn`.
