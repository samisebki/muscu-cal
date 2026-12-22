# Muscu & Kcal

Application **iPhone + Apple Watch** en SwiftUI pour suivre un programme de musculation (charges, répétitions, progression) et compter ses calories, avec synchronisation entre la montre et le téléphone.

Pensée pour un programme hebdomadaire escalade + musculation et un objectif de prise de masse : le programme et le plan nutrition sont préremplis, tout se note en quelques secondes à la salle, depuis le téléphone ou le poignet.

## Fonctionnalités

### iPhone
- **Séance du jour** : programme de la semaine prérempli (exercices, séries, fourchettes de reps, temps de repos). Saisie du poids et des reps de chaque série, reprise automatique des charges de la séance précédente.
- **Double progression** : l'app signale quand le haut de la fourchette est atteint sur toutes les séries et qu'il faut augmenter la charge.
- **Minuteur de repos** lancé automatiquement après chaque série validée, réglé sur le repos prévu par l'exercice.
- **Historique** : séances passées, et pour chaque exercice une courbe de la charge maximale (Swift Charts) et le record personnel.
- **Compteur de calories** : objectif quotidien et macronutriments (protéines, glucides, lipides) avec anneau de progression. Ajout rapide des repas du plan, d'aliments au poids (base de 30 aliments courants), d'aliments récents ou d'une saisie manuelle, et copie des repas de la veille.
- **Suivi du poids** : pesées, courbe, moyenne sur 7 jours et conseil d'ajustement des calories selon le rythme de prise de poids.

### Apple Watch
- Séance au poignet : choix du jour et de l'exercice, poids réglé avec des boutons − / + ou la Digital Crown, reps en un geste, validation de la série avec retour haptique.
- Vibration à la fin du repos via une notification locale, même poignet baissé.
- Calories restantes et protéines du jour, ajout rapide d'un repas du plan, d'un aliment récent ou d'une saisie à la couronne.

## Stack technique

| Domaine | Choix |
|---|---|
| Interface | SwiftUI (iOS 17+, watchOS 10+) |
| Données | SwiftData, stockage local sur l'iPhone |
| Graphiques | Swift Charts |
| Synchronisation | WatchConnectivity |
| Notifications | UserNotifications (fin de repos sur la montre) |
| Projet | Xcode, groupes synchronisés avec le système de fichiers, aucune dépendance externe |

## Architecture

```
MuscuCalories/        App iPhone : modèles SwiftData, vues (Séance, Historique, Calories, Poids), SyncManager
MuscuWatch/           App Apple Watch : WatchStore et vues (séance, calories)
Shared/               Code commun aux deux cibles : programme, plan nutrition, formatage, messages de synchro
```

**Synchronisation iPhone ↔ montre.** L'iPhone est la source de vérité et garde la base SwiftData.
- La montre envoie chaque action (série ou repas ajouté ou supprimé) avec `transferUserInfo` : les messages sont mis en file et livrés même si l'iPhone n'est pas joignable sur le moment, par exemple resté au vestiaire.
- L'iPhone applique ces actions (dédoublonnées par identifiant stable), puis renvoie un résumé de la journée avec `updateApplicationContext` : séries du jour, dernière séance de chaque exercice, repas, objectifs et aliments récents.
- La montre fusionne ce résumé avec ce qu'elle a noté hors ligne, et garde une copie locale pour fonctionner sans le téléphone.

## Installer sur son iPhone

Il faut un Mac avec Xcode 16 ou plus récent et un identifiant Apple (le compte gratuit suffit).

1. Ouvrir `MuscuCalories.xcodeproj`.
2. Dans les Build Settings du projet, remplacer `BASE_BUNDLE_ID` (`com.CHANGE-MOI.muscukcal`) par un identifiant unique.
3. Choisir son équipe dans Signing & Capabilities pour les cibles MuscuCalories et MuscuWatch.
4. Activer le Mode développeur sur l'iPhone (et la montre), choisir l'appareil comme destination et lancer (Cmd + R).

Le guide détaillé, avec les cas de blocage, est dans [LISEZMOI.md](LISEZMOI.md).
