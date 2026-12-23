# flutter-budget-app

Application mobile de gestion de budget pour étudiants, développée avec Flutter et SQLite.

## Fonctionnalités

- Ajouter, modifier et supprimer des dépenses et des revenus
- Fixer un budget mensuel et voir ce qu'il reste à dépenser
- Voir la répartition des dépenses par catégorie
- Naviguer d'un mois à l'autre
- Données enregistrées sur l'appareil, sans compte ni connexion

## Lancer le projet

Flutter 3.10 ou plus récent est nécessaire.

Sur ordinateur, dans Chrome :

```bash
flutter create . --project-name budget_etudiant --platforms web,android,ios
flutter pub get
dart run sqflite_common_ffi_web:setup
flutter run -d chrome --web-port 5000
```

Sur un téléphone ou un émulateur : `flutter run`.

La première commande génère les dossiers `web/`, `android/` et `ios/`, sans remplacer le code existant.
La troisième installe les fichiers SQLite nécessaires au navigateur.

## Structure

- `lib/models.dart` : opérations, catégories, calculs et formats
- `lib/database.dart` : base SQLite
- `lib/screens/` : écran d'accueil et formulaire
- `test/` : tests des calculs
