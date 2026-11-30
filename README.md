# Taxi Driver — Espace chauffeur (Flutter)

Application chauffeur premium (noir & or). Seule fonction **réelle** : les demandes
de course, partagées avec l'app client via Supabase (table `ride_requests`, temps réel).
Tout le reste (gains, profil, appels, messages) est **simulé**.

## Parcours

1. **Accueil** : passer « En ligne ».
2. Une demande envoyée par l'app client apparaît en direct (compte à rebours de 15 s) :
   **Accepter** ou **Refuser**. Si deux chauffeurs acceptent, seul le premier l'obtient.
3. **Course en cours** : « Je suis arrivé » → « Démarrer la course » → « Terminer la course ».
   Chaque bouton met à jour le statut ; l'app client le voit instantanément.
4. **Gains / Profil** : données de démonstration (les gains du jour augmentent à chaque course terminée).

## Lancer en local

```bash
flutter create . --project-name taxi_driver --org com.taxipremium --platforms=android,ios
python3 tool/add_internet_permission.py   # permission INTERNET (release Android)
flutter pub get
flutter run
```

## Codemagic

Même procédure que l'app client : dépôt Git → Add application → `codemagic.yaml`
→ workflow `android-release` (APK + AAB) ou `ios-release` (sans signature).

## Base de données

Projet Supabase `taxi-premium` (identifiants publics dans `lib/supabase_config.dart`).
L'accès est volontairement **ouvert** (pas de connexion) : adapté à une démo, à restreindre
avant toute mise en production.
