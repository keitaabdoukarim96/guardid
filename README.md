# PassFort — Gestionnaire de mots de passe sécurisé

> Application mobile Flutter de gestion de mots de passe, avec authentification biométrique, génération de mots de passe et stockage chiffré.

<p align="center">
<img src="assets/images/Passfort.gif" width="300" alt="Passfort">
</p>

---

## Présentation générale

**PassFort** est une application mobile de gestion de mots de passe développée avec Flutter.
Elle permet à chaque utilisateur de stocker, organiser et générer des mots de passe en toute sécurité, directement sur son téléphone, sans connexion internet requise.

L'application est entièrement en **français**, conçue avec un design moderne aux couleurs **bordeaux et or**, et supporte les modes **clair et sombre**.

- **Développeurs** : FANOU & KEITA
- **Version** : 1.0.0
- **Plateformes** : Android, iOS
- **Langue** : Français

---

## Fonctionnalités principales

### 1. Authentification sécurisée
- Création de compte avec nom complet, email et mot de passe
- Indicateur de force du mot de passe (Faible / Moyen / Bon / Excellent)
- Connexion par email et mot de passe
- **Authentification biométrique** : empreinte digitale et Face ID
- Blocage automatique après 3 tentatives échouées
- Les mots de passe sont hachés en **SHA-256** avant stockage

### 2. Coffre-fort de mots de passe
- Stockage chiffré local avec **Flutter Secure Storage**
- Chaque utilisateur a son propre espace isolé (`passwords_{userId}`)
- Affichage des mots de passe sous forme de cartes avec icône de la plateforme
- **Masquage automatique** : le mot de passe se cache après 30 secondes
- **Copie en un clic** avec animation de confirmation
- **Recherche en temps réel** dans tous les mots de passe
- **Filtrage par catégorie**
- Modification d'une entrée en cliquant directement sur la carte
- Suppression avec dialogue de confirmation

### 3. 12 catégories de mots de passe

| Catégorie | Description |
|---|---|
| Connexion | Sites web et services en ligne |
| Réseaux sociaux | Facebook, Instagram, TikTok… |
| Email | Gmail, Outlook, Yahoo… |
| Banque | Comptes bancaires et codes secrets |
| Carte bancaire | Numéro de carte, PIN, CVV |
| Travail | Outils professionnels, VPN… |
| Application | Netflix, Spotify, Adobe… |
| WiFi | Réseaux et mots de passe WiFi |
| Identité | Passeport, carte nationale, permis… |
| Note sécurisée | Texte confidentiel chiffré |
| Shopping | Amazon, FNAC, Cdiscount… |
| Autre | Tout ce qui ne rentre pas ailleurs |

Chaque catégorie a ses propres **champs adaptés** (ex : numéro de carte pour "Carte bancaire", SSID pour "WiFi", etc.).

### 4. Générateur de mots de passe

Trois modes de génération :

- **Complexe** : longueur de 6 à 50 caractères, choix des majuscules, minuscules, chiffres, symboles, exclusion des caractères ambigus (I, l, O, 0)
- **Phrase secrète (Passphrase)** : combinaison de mots aléatoires (4 mots minimum)
- **PIN** : code numérique de longueur variable

Le mot de passe généré peut être copié en un clic.

### 5. Détection automatique des plateformes
L'application reconnaît automatiquement plus de **40 plateformes populaires** (Google, Facebook, Netflix, PayPal, GitHub, etc.) et affiche l'icône et la couleur correspondante sur chaque carte.

### 6. Paramètres et personnalisation
- Basculement entre **mode clair et mode sombre**
- Modification du **profil utilisateur** (nom complet)
- **Changement de mot de passe** sécurisé
- Déconnexion avec effacement des données en mémoire

---

## Sécurité

| Mécanisme | Détail |
|---|---|
| Chiffrement des données | Flutter Secure Storage (AES) |
| Hachage des mots de passe | SHA-256 |
| Authentification biométrique | local_auth (empreinte / Face ID) |
| Isolation des données | Stockage par utilisateur (`passwords_{userId}`) |
| Vérification avant affichage | Le mot de passe maître est demandé avant de révéler un secret |
| Masquage automatique | Les mots de passe se cachent après 30 secondes |
| Protection anti-brute-force | Blocage après 3 tentatives échouées |
| Déconnexion propre | Effacement de la session et des données en mémoire |

---

## Architecture technique

### Stack
- **Framework** : Flutter (Dart)
- **Gestion d'état** : Provider (ChangeNotifier)
- **Stockage** : Flutter Secure Storage
- **Authentification biométrique** : local_auth
- **Navigation** : PageRouteBuilder (transitions personnalisées)
- **Icônes** : Iconsax + Font Awesome
- **Animations** : flutter_animate, flutter_staggered_animations
- **Polices** : Google Fonts (Inter)

### Structure des dossiers
```
lib/
├── main.dart                     # Point d'entrée, MultiProvider
├── models/
│   ├── password_entry.dart       # Modèle d'une entrée de mot de passe
│   └── user_model.dart           # Modèle utilisateur
├── providers/
│   ├── auth_provider.dart        # Authentification et gestion de session
│   ├── password_provider.dart    # CRUD des mots de passe
│   └── theme_provider.dart       # Thème clair/sombre
├── screens/
│   ├── splash_screen.dart        # Écran de démarrage animé
│   ├── login_screen.dart         # Connexion
│   ├── register_screen.dart      # Inscription
│   ├── auth_screen.dart          # Authentification biométrique
│   ├── home_screen.dart          # Navigation principale (3 onglets)
│   ├── password_list_screen.dart # Liste des mots de passe
│   ├── generator_screen.dart     # Générateur de mots de passe
│   ├── settings_screen.dart      # Paramètres
│   └── add_password_screen.dart  # Ajout et modification d'une entrée
├── utils/
│   ├── password_categories.dart  # 12 catégories avec icônes et couleurs
│   └── platform_icons.dart       # Icônes pour 40+ plateformes
└── widgets/
    └── password_card.dart        # Carte d'affichage d'un mot de passe
```

### Modèles de données
```dart
// Entrée de mot de passe
PasswordEntry {
  id, site, username, password, createdAt, category, platform
}

// Utilisateur
UserModel {
  id, fullName, email, passwordHash, createdAt, lastLoginAt
}
```

---

## Parcours utilisateur

```
Démarrage
    └── Splash Screen (animation logo)
            ├── Première visite → Inscription → Authentification biométrique → Accueil
            └── Déjà inscrit   → Connexion   → Authentification biométrique → Accueil

Accueil (3 onglets)
    ├── Coffre-fort
    │       ├── Recherche + filtres par catégorie
    │       ├── Clic sur une carte   → Modifier l'entrée
    │       ├── Bouton œil           → Voir le mot de passe (vérification requise)
    │       ├── Bouton copier        → Copier en presse-papier
    │       └── Bouton supprimer     → Confirmation → Suppression
    ├── Générateur
    │       ├── Choisir le mode (Complexe / Passphrase / PIN)
    │       ├── Configurer les options
    │       └── Générer → Copier
    └── Paramètres
            ├── Thème clair/sombre
            ├── Modifier le profil
            ├── Changer le mot de passe
            └── Se déconnecter
```

---

## Design

### Palette de couleurs
| Rôle | Couleur | Code HEX |
|---|---|---|
| Couleur principale | Bordeaux | `#8A0D1E` |
| Couleur secondaire | Or | `#D4AF37` |
| Succès | Vert | `#2E7D32` |
| Avertissement | Ambre | `#F59E0B` |
| Erreur | Rouge | `#EF4444` |
| Fond sombre | Gris très foncé | `#121212` |
| Fond clair | Blanc | `#FFFFFF` |

### Typographie
- **Police principale** : Inter (Google Fonts)
- Titres : 32px / Bold
- Sous-titres : 20px / SemiBold
- Corps : 14px / Regular

### UI
- Coins arrondis : 16px (boutons), 20px (cartes), 24px (dialogues)
- Animations fluides sur toutes les transitions
- Effets glassmorphism sur certains composants
- Indicateurs de chargement animés (shimmer)

---

## Installation et lancement

```bash
# Installer les dépendances
flutter pub get

# Lancer en mode développement
flutter run

# Build Android
flutter build apk --release

# Build iOS
flutter build ios --release
```

**Prérequis** : Flutter SDK ≥ 3.0, Dart ≥ 3.0

---

## Dépendances principales

| Package | Version | Usage |
|---|---|---|
| `flutter_secure_storage` | ^9.2.4 | Stockage chiffré |
| `local_auth` | ^2.3.0 | Biométrie |
| `crypto` | ^3.0.6 | Hachage SHA-256 |
| `encrypt` | ^5.0.3 | Chiffrement |
| `provider` | ^6.1.1 | Gestion d'état |
| `flutter_animate` | ^4.5.2 | Animations |
| `iconsax` | ^0.0.8 | Icônes premium |
| `google_fonts` | ^6.2.1 | Polices |
| `uuid` | ^4.3.3 | Génération d'IDs |
| `lottie` | ^3.3.2 | Animations Lottie |

---

## Auteurs

Développé par **FANOU & KEITA** — Version 1.0.0

---

---

# 🛡️ GuardID — Extension de sécurité avancée

> Nouvelles fonctionnalités intégrées par **KEITA Abdou Karim** au-dessus de PassFort.

---

## Nouvelles fonctionnalités GuardID

### 1. 🔥 Threat Score en temps réel
Chaque mot de passe reçoit un **score de danger composite** calculé à partir de :
- L'API **Have I Been Pwned** (k-anonymity — seuls les 5 premiers caractères du hash SHA-1 sont envoyés, le mot de passe n'est **jamais** transmis en clair)
- La date de dernière modification du mot de passe
- La complexité (longueur, majuscules, chiffres, symboles)

**3 niveaux d'alerte :**

| Niveau | Couleur | Score |
|---|---|---|
| SÛR | 🟢 Vert | 0 – 30 |
| ATTENTION | 🟡 Orange | 31 – 65 |
| DANGER | 🔴 Rouge | 66 – 100 |

Un badge compact s'affiche sur chaque carte du coffre-fort. Une carte détaillée avec barre de progression est disponible dans l'Identity Map.

---

### 2. 🌌 Identity Map
Écran accessible depuis la navigation principale (onglet **Carte ID**).

Visualisez tous vos comptes sous forme de **galaxie interactive** :
- Chaque compte = un nœud coloré selon son Threat Score
- Les comptes partageant le même mot de passe sont reliés par des lignes pointillées orange
- Simulation physique **force-directed** (répulsion + attraction)
- Zoom / pan avec InteractiveViewer
- Tap sur un nœud → sheet de détail avec Threat Score complet

---

### 3. 🤖 Assistant IA intégré
Écran de chat accessible depuis la navigation principale (onglet **Assistant**).

Propulsé par **Claude Haiku** (`claude-haiku-4-5-20251001`) d'Anthropic :
- Détecte les mots de passe en doublon parmi vos comptes
- Alerte sur les comptes compromis et prépare des actions correctives
- Génère des mots de passe sécurisés à la demande
- Répond à toutes vos questions de sécurité en français
- Interface chat moderne avec indicateur de frappe animé

> 🔑 La clé API Anthropic est configurée depuis l'app et stockée via `flutter_secure_storage` — **jamais en dur dans le code**.

---

### 4. 🏛️ Héritage Digital
Accessible depuis **Paramètres → Héritage Digital**.

Protégez vos proches en cas d'inactivité prolongée :
- Désignez une **personne de confiance** (nom + email)
- Sélectionnez quels comptes lui seront transmis
- Définissez un délai d'inactivité : **30, 60, 90 ou 180 jours**
- Envoi automatique d'un email chiffré via **SendGrid API v3**
- Test d'envoi disponible depuis l'interface
- Suivi du dernier jour d'activité

> 🔑 La clé SendGrid est configurée depuis l'app et stockée via `flutter_secure_storage`.

---

### 5. 🌐 Score de Réputation des Sites
Lors de l'ajout d'un nouveau compte, l'app vérifie automatiquement :
- Interrogation de l'API **HIBP Breaches** (debounce 800ms, sans clé API requise)
- Affichage d'un bandeau d'avertissement rouge si des fuites sont détectées
- Détails : nom de la fuite, année, nombre de comptes exposés, types de données compromises

---

## Architecture GuardID

```
lib/
├── services/
│   ├── hibp_service.dart             # API Have I Been Pwned (k-anonymity)
│   ├── ai_service.dart               # API Anthropic (clé via secure storage)
│   └── heritage_service.dart         # Héritage + SendGrid
├── providers/
│   ├── threat_provider.dart          # Calcul et cache des Threat Scores
│   └── heritage_provider.dart        # État de la config héritage
├── models/
│   ├── heritage_model.dart           # Config personne de confiance
│   └── chat_message.dart             # Message du chat IA
├── screens/
│   ├── identity_map_screen.dart      # Galaxie interactive
│   ├── ai_assistant_screen.dart      # Interface chat IA
│   └── digital_heritage_screen.dart  # Configuration héritage
└── widgets/
    └── threat_score_widget.dart      # ThreatBadge + ThreatScoreCard
```

**Fichiers existants modifiés :**

| Fichier | Modification |
|---|---|
| `main.dart` | Enregistrement de `ThreatProvider` et `HeritageProvider` |
| `home_screen.dart` | +2 onglets de navigation (Carte ID, Assistant) |
| `password_card.dart` | Badge ThreatScore intégré sur chaque carte |
| `add_password_screen.dart` | Vérification réputation du site en temps réel |
| `settings_screen.dart` | Section Héritage Digital avec navigation |
| `pubspec.yaml` | Ajout du package `http` |

---

## Dépendances ajoutées

| Package | Version | Usage |
|---|---|---|
| `http` | ^1.2.0 | Appels API HIBP + Anthropic + SendGrid |

---

## Sécurité GuardID

| Mécanisme | Détail |
|---|---|
| HIBP k-anonymity | Seuls 5 caractères du hash SHA-1 sont transmis |
| Clé API Anthropic | Stockée via `flutter_secure_storage`, jamais dans le code |
| Clé SendGrid | Stockée via `flutter_secure_storage`, jamais dans le code |
| `.gitignore` | Bloque `.env`, `google-services.json`, `*.keystore`, etc. |
| Héritage chiffré | Données transmises chiffrées uniquement |

---

## Auteurs GuardID

**Nouvelles fonctionnalités GuardID** développées par **KEITA Abdou Karim** — 2026
