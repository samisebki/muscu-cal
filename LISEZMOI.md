# Muscu & Kcal : installer l'app sur ton iPhone et ton Apple Watch

App iOS (SwiftUI, iOS 17 ou plus récent) avec 4 onglets :

- **Séance** : ton programme de la semaine (lundi push, mardi jambes, mercredi pecs, jeudi dos/bras, samedi finisher). Tu tapes le poids et les reps de chaque série puis tu coches. L'app reprend les charges de la séance précédente, lance un minuteur de repos et te dit quand augmenter la charge (double progression).
- **Historique** : toutes tes séances, et pour chaque exercice une courbe de la charge max et ton record.
- **Calories** : objectif 2 700 kcal et macros du plan. Ajout en un geste des repas du plan, des collations de 16 h, d'aliments au poids (30 aliments de base), de tes aliments récents ou d'une saisie manuelle. Bouton « Copier les repas de la veille ».
- **Poids** : tes pesées, la courbe, la moyenne sur 7 jours et le conseil d'ajustement des calories (+150-200 kcal si tu prends moins de 0,25 kg par semaine).

Et sur l'**Apple Watch** (watchOS 10 ou plus récent), 2 pages (glisse vers le haut ou tourne la couronne) :

- **Séance** : choisis ton jour puis un exercice. Règle le poids avec la **couronne**, les reps avec **− / +**, et touche **Valider la série**. La montre reprend tes charges de la dernière fois, lance le minuteur de repos et **vibre à la fin du repos**, même poignet baissé. Touche ✕ à côté d'une série pour l'annuler.
- **Calories** : calories restantes et protéines du jour. **Ajouter un repas** : repas du plan, collations, aliments récents, ou **saisie rapide** des calories à la couronne. Glisse un repas vers la gauche pour le supprimer.

**Synchronisation** : tout ce que tu notes sur la montre arrive sur l'iPhone, et l'iPhone renvoie à la montre le résumé de ta journée. Si l'iPhone est loin (vestiaire, sac), la montre garde tout en mémoire et l'envoie dès que les deux sont à nouveau proches. L'iPhone reste la référence : c'est lui qui garde l'historique.

Les données restent sur tes appareils (SwiftData), sans compte ni internet.

## Ce qu'il te faut

- Une **Apple Watch** jumelée à ton iPhone (watchOS 10 ou plus récent), pour la version montre.
- **Un Mac** avec **Xcode** (gratuit sur le Mac App Store, version 16 ou plus récente).
- **Ton identifiant Apple** habituel : pas besoin de payer le compte développeur à 99 €/an.
- Ton iPhone et son câble.

## Installation (15 minutes la première fois)

1. Dézippe `MuscuCalories.zip` et double-clique sur **`MuscuCalories.xcodeproj`**.
2. Dans Xcode : menu **Xcode > Settings > Accounts**, clique sur **+** et connecte ton identifiant Apple.
3. Dans la colonne de gauche, clique sur le projet **MuscuCalories** (icône bleue).
   - **Identifiant unique** : sous **PROJECT**, sélectionne **MuscuCalories** > onglet **Build Settings**, tape `BASE_BUNDLE_ID` dans la recherche et remplace `com.CHANGE-MOI.muscukcal` par quelque chose d'unique, par exemple `com.samisebki.muscukcal`. L'app montre prend automatiquement le même identifiant suivi de `.watchkitapp`.
   - **Signature** : sous **TARGETS**, sélectionne **MuscuCalories** > onglet **Signing & Capabilities** > **Team** : choisis « Ton Nom (Personal Team) ». Fais pareil pour la cible **MuscuWatch**.
4. Branche ton iPhone au Mac, déverrouille-le et touche **Se fier à cet ordinateur**.
5. Sur l'iPhone, active le **Mode développeur** : **Réglages > Confidentialité et sécurité > Mode développeur** (tout en bas), active-le, l'iPhone redémarre, confirme. L'option n'apparaît qu'une fois l'iPhone appairé avec Xcode : branche-le, déverrouille-le, touche « Se fier », puis choisis-le en haut de la fenêtre Xcode. Ferme et rouvre Réglages si elle n'apparaît pas tout de suite.
6. En haut de la fenêtre Xcode, choisis ton iPhone dans la liste des appareils, puis clique sur **▶︎** (ou Cmd + R).
7. Au premier lancement, l'iPhone refuse d'ouvrir l'app « développeur non approuvé » : va dans **Réglages > Général > VPN et gestion de l'appareil**, touche ton identifiant Apple puis **Faire confiance**. Relance l'app.

### Sur l'Apple Watch

8. Garde l'iPhone branché au Mac, la montre au poignet, déverrouillée et sur le même Wi-Fi. Ouvre **Device Hub** (menu **Xcode > Open Developer Tool > Device Hub** ; dans Xcode 27, il remplace l'ancienne fenêtre « Devices and Simulators ») : ta montre apparaît sous ton iPhone (la première préparation peut prendre plusieurs minutes).
9. Sur la montre, active le **Mode développeur** : **Réglages > Confidentialité et sécurité > Mode développeur**, puis laisse-la redémarrer et confirme.
10. En haut de la fenêtre Xcode, à gauche du nom de l'appareil, choisis le schéma **MuscuWatch** puis ta montre comme appareil, et clique sur **▶︎**. Au premier lancement, autorise les notifications : c'est ce qui fait vibrer la montre à la fin du repos.
11. Ouvre une fois l'app sur l'iPhone pour que la montre reçoive ton historique et tes objectifs.

## À savoir avec un compte Apple gratuit

- L'app **expire au bout de 7 jours** (sur l'iPhone et sur la montre) : elle ne s'ouvre plus. Rebranche l'iPhone et refais ▶︎ dans Xcode pour chaque schéma (MuscuCalories puis MuscuWatch) : c'est réinstallé en quelques minutes **et tes données sont conservées** (ne supprime pas l'app de l'iPhone, sinon tu perds tes données).
- Tu peux avoir 3 apps de ce type installées en même temps.
- Après le premier branchement, tu peux installer par Wi-Fi : Xcode le propose pour un appareil déjà appairé, dans Device Hub.

## Si quelque chose bloque

- **« Failed to register bundle identifier »** : l'identifiant est déjà pris, change `BASE_BUNDLE_ID` (étape 3).
- **La montre n'apparaît pas dans Xcode** : déverrouille-la, mets-la sur le chargeur près du Mac, et vérifie que l'iPhone et la montre sont sur le même Wi-Fi que le Mac. Dans Device Hub, le bouton **+** permet aussi d'ajouter un appareil à proximité ; le Mode développeur de la montre n'apparaît parfois qu'après ça.
- **Rien ne se synchronise** : ouvre l'app sur l'iPhone puis sur la montre, avec les deux proches et le Bluetooth activé. La page Séance de la montre affiche l'heure de la dernière synchro en bas.
- **Le projet ne s'ouvre pas** : mets Xcode à jour (version 16 minimum), ou écris-moi.
- **Une erreur de compilation** : copie-moi le message rouge d'Xcode et je corrige.

## Personnaliser

- Objectifs caloriques et poids visé : onglet **Calories > ⋯ > Mes objectifs**.
- Ajouter un exercice pendant une séance : bouton **Ajouter un exercice** en bas de la séance.
- Modifier le programme lui-même : fichier `Shared/ProgramData.swift`, utilisé par l'iPhone et la montre (ou demande-moi).
- Modifier les repas du plan et la liste d'aliments : `Shared/NutritionData.swift`.
