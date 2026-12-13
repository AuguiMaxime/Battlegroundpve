# Mini Battleground

Auto-battler solo en paysage, pour Android et PC, fait avec **Godot 4.7** (GDScript).
C'est la recréation de `mini-battleground-rn`, la version React Native d'origine.

Recrutez des créatures à la taverne, fusionnez-les par trois, puis regardez-les se battre.
Vous avez 5 cœurs et 15 vagues à franchir. Satan vous attend au tour 15, et l'Abîme continue sans fin après lui.

## Lancer le jeu

Ouvrez le dossier dans Godot 4.7, puis appuyez sur F5.

## Commandes

| Geste | Action |
|---|---|
| Toucher une carte de l'étal | L'acheter |
| Toucher une carte en main | La poser, ou lancer le sort |
| Glisser une carte | Acheter, poser, déplacer, cibler |
| Glisser vers l'étal | Vendre |
| Appui long ou clic droit | Voir le détail de la carte |

## Organisation

| Dossier | Contenu |
|---|---|
| `scripts/data` | Cartes, héros, bonus et vagues : **tout l'équilibrage est là** |
| `scripts/core/combat_sim.gd` | Le combat, calculé d'un bloc sans affichage |
| `scripts/autoload/game.gd` | Les règles : taverne, fusions, pouvoirs, tours, sauvegarde |
| `scripts/ui` | Les écrans. `combat_screen.gd` rejoue les événements du combat |
| `tools` | Génération des sons, des icônes et des textures (décors, cadres, boutons, effets) |
| `tests` | Tests des règles, équilibrage et captures d'écran |

### Ajouter une carte

1. Ajoutez une ligne dans `scripts/data/cards.gd`.
2. Déposez son illustration (400 x 600) dans `assets/cards/<id>.webp`.
3. Écrivez son effet dans `combat_sim.gd` (combat) ou `game.gd` (taverne).

## Tests

```
godot --headless --path . res://tests/rules_test.tscn
godot --headless --path . res://tests/balance_test.tscn -- --runs=200
godot --path . --resolution 1280x720 res://tests/ui_shots.tscn -- --out=captures
```

Le test d'équilibrage fait jouer un robot simple avec chaque héros et affiche son taux de victoire.

## Crédits

- Polices : Fredoka et Rubik Wet Paint (SIL Open Font License), Material Icons (Apache 2.0).
- Illustrations et musiques : reprises du jeu d'origine.
- Effets sonores : générés par `tools/gen_audio.gd`.
- Décors, cadres et effets visuels : générés par `tools/bake_textures.tscn`.
