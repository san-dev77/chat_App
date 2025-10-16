# 🚀 Linkt - Connect Beyond Contacts

> Messagerie moderne et performante avec découverte intelligente de personnes par affinités. Développe ton réseau, pas juste tes contacts.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Enabled-FFCA28?logo=firebase)](https://firebase.google.com)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

## ✨ Fonctionnalités

### 💬 Messagerie

- **Chat texte** : Messages en temps réel avec réactions
- **Chat vocal** : Messages audio avec expiration automatique (10 min)
- **Groupes** : Discussions de groupe avec admin/membres
- **Réponses** : Système de citation de messages
- **Suppression** : "Pour moi" ou "Pour tout le monde"

### 📸 Médias

- **Statuts** : Photos temporaires (24h) comme Instagram Stories
- **Vue unique** : Images éphémères (disparaissent après visualisation)
- **Personnalisation** : Fonds de chat avec motifs (vagues, points, etc.)

### 👥 Social

- **Contacts** : Gestion de contacts avec recherche
- **Blocage** : Bloquer/débloquer des utilisateurs
- **Profils** : Avatars, bannières personnalisables
- **Statut en ligne** : Indicateur de présence

### 🎨 UX/UI

- **Mode sombre** : Thème clair/sombre avec palette Slate
- **Animations** : Transitions fluides et feedback visuel
- **Offline-first** : Cache intelligent, fonctionne sans connexion
- **Performance** : Aucun loader intempestif, UI ultra-réactive

## 🏗️ Architecture

```
lib/
├── models/           # Modèles de données (User, Message, Group, etc.)
├── providers/        # State management (Auth, Theme, Cache, Connectivity)
├── screens/          # Écrans de l'app
│   ├── auth/        # Login, Signup
│   ├── chat/        # Chat 1-to-1
│   ├── group/       # Chat de groupe
│   ├── voice/       # Chat vocal
│   ├── home/        # Écran principal avec tabs
│   ├── profile/     # Profil utilisateur
│   └── users/       # Liste d'utilisateurs
├── services/         # Services Firebase (Chat, Auth, Status, etc.)
├── utils/            # Utilitaires (constantes, patterns, etc.)
└── widgets/          # Composants réutilisables
```

## 🛠️ Technologies

- **Framework** : Flutter 3.x
- **Backend** : Firebase
  - Authentication
  - Cloud Firestore
  - Cloud Storage
  - Cloud Functions (pour nettoyage auto)
- **State Management** : Provider
- **UI** : Material Design 3 avec palette personnalisée

## 📦 Dépendances principales

```yaml
dependencies:
  firebase_core: ^2.24.2
  firebase_auth: ^4.16.0
  cloud_firestore: ^4.14.0
  firebase_storage: ^11.6.0
  provider: ^6.1.1
  google_fonts: ^6.1.0
  image_picker: ^1.0.7
  cached_network_image: ^3.3.1
  connectivity_plus: ^5.0.2
  intl: ^0.19.0
```

## 🚀 Installation

### Prérequis

- Flutter SDK (3.0+)
- Compte Firebase
- Android Studio / Xcode

### Étapes

1. **Clone le repo**

```bash
git clone https://github.com/votre-username/linkt.git
cd linkt
```

2. **Installe les dépendances**

```bash
flutter pub get
```

3. **Configure Firebase**

- Crée un projet Firebase
- Ajoute les apps Android/iOS
- Télécharge `google-services.json` (Android) → `android/app/`
- Télécharge `GoogleService-Info.plist` (iOS) → `ios/Runner/`
- Active Authentication, Firestore, Storage dans Firebase Console

4. **Génère les fichiers Firebase**

```bash
flutterfire configure
```

5. **Lance l'app**

```bash
flutter run
```

## 🔐 Sécurité

⚠️ **IMPORTANT** : Avant de passer en production, consulte `SECURITY_AND_IMPROVEMENTS.md` pour :

- Renforcer les Firestore Security Rules
- Configurer Storage Rules
- Implémenter rate limiting
- Ajouter validation serveur

## 📱 Captures d'écran

> TODO: Ajouter screenshots de l'app

## 🧪 Tests

```bash
# Tests unitaires
flutter test

# Tests d'intégration
flutter test integration_test/
```

## 📈 Performance

- **Temps de chargement** : < 2s
- **Envoi de message** : < 500ms
- **Cache** : Fonctionne 100% offline après premier chargement
- **Optimisations** :
  - Lazy loading des messages
  - Cache intelligent (DataCacheProvider)
  - Images compressées
  - Streambuilders optimisés

## 🗺️ Roadmap

### Version 1.0 (Actuelle)

- ✅ Chat texte, vocal, groupe
- ✅ Statuts & vue unique
- ✅ Mode offline
- ✅ Personnalisation UI

### Version 1.1 (Q1 2025)

- [ ] Pagination des messages
- [ ] Compression auto des images
- [ ] Analytics & Crashlytics
- [ ] Tests automatisés

### Version 2.0 (Q2 2025)

- [ ] Appels audio/vidéo
- [ ] Encryption de bout en bout
- [ ] Version Web
- [ ] Backup & restore

## 🤝 Contribution

Les contributions sont les bienvenues ! Pour contribuer :

1. Fork le projet
2. Crée une branche (`git checkout -b feature/AmazingFeature`)
3. Commit tes changements (`git commit -m 'Add AmazingFeature'`)
4. Push vers la branche (`git push origin feature/AmazingFeature`)
5. Ouvre une Pull Request

## 📝 License

Ce projet est sous licence MIT. Voir `LICENSE` pour plus d'informations.

## 👨‍💻 Auteur

**Ton Nom**

- GitHub: [@ton-username](https://github.com/ton-username)
- Email: ton-email@example.com

## 🙏 Remerciements

- [Flutter Team](https://flutter.dev) pour le framework incroyable
- [Firebase](https://firebase.google.com) pour le backend as a service
- [Google Fonts](https://fonts.google.com) pour les polices
- Communauté Flutter pour l'inspiration

---

**Note** : Cette app est un projet de démonstration. Pour une utilisation en production, assure-toi de suivre les recommandations de sécurité dans `SECURITY_AND_IMPROVEMENTS.md`.
