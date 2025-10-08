# 💬 ChatApp - Application de Chat Social

Une application de messagerie instantanée moderne construite avec Flutter et Firebase, inspirée de WhatsApp.

## ✨ Fonctionnalités

### Phase 1 - Authentification & Profils (Complète)

- ✅ Inscription avec email/mot de passe
- ✅ Connexion utilisateur
- ✅ Sélection d'emoji comme avatar de profil (48 emojis stylés)
- ✅ Gestion de l'état en ligne/hors ligne
- ✅ Interface moderne avec palette de couleurs Slate
- ✅ Design responsive et élégant

### Phase 2 - Découverte d'utilisateurs (Complète)

- ✅ Liste de tous les utilisateurs inscrits
- ✅ Recherche d'utilisateurs par nom ou email
- ✅ Affichage du statut en ligne/hors ligne
- ✅ Prévisualisation des profils (avatar, bio)
- ✅ Interface de recherche moderne avec filtres

### Phase 3 - Messagerie en temps réel (Actuelle)

- ✅ Conversations 1-à-1
- ✅ Messages en temps réel avec StreamBuilder
- ✅ Interface de chat moderne et fluide
- ✅ Indicateur de statut en ligne dans le chat
- ✅ Horodatage des messages (HH:mm)
- ✅ Séparateurs de dates (Aujourd'hui, Hier, date)
- ✅ Bulles de messages avec design différencié
- ✅ Création automatique de conversations
- ✅ Scroll automatique aux nouveaux messages

### Prochaines fonctionnalités

- 📜 Liste des conversations sur la page d'accueil
- 🔔 Compteur de messages non lus
- 🔔 Notifications push
- 📷 Partage de médias
- 👥 Groupes de discussion
- 🔐 Chiffrement des messages
- ⚡ Statuts et stories

## 🎨 Design

L'application utilise :

- **Palette de couleurs** : Slate (du gris clair au noir)
- **Typographie** : Google Fonts (Poppins pour les titres, Inter pour le texte)
- **Style** : Material Design 3 avec des coins arrondis et des ombres subtiles
- **Avatars** : Emojis personnalisables au lieu de photos de profil

## 🚀 Technologies

- **Flutter** 3.6+
- **Firebase**
  - Authentication (email/password)
  - Cloud Firestore (base de données)
  - Firebase Storage (pour les médias futurs)
- **Provider** pour la gestion d'état
- **Google Fonts** pour la typographie

## 📦 Installation

1. Cloner le projet

```bash
git clone [url-du-repo]
cd social2
```

2. Installer les dépendances

```bash
flutter pub get
```

3. Configurer Firebase (déjà fait)

- Les fichiers de configuration Firebase sont déjà en place
- `google-services.json` pour Android
- Configuration iOS/Web/Windows dans `firebase_options.dart`

4. Lancer l'application

```bash
flutter run
```

## 📁 Structure du projet

```
lib/
├── main.dart                 # Point d'entrée de l'app
├── firebase_options.dart     # Configuration Firebase
├── models/
│   └── user_model.dart       # Modèle utilisateur
├── services/
│   └── auth_service.dart     # Service d'authentification
├── providers/
│   └── auth_provider.dart    # Provider pour l'état d'auth
├── screens/
│   ├── splash_screen.dart    # Écran de démarrage
│   ├── auth/
│   │   ├── signin_screen.dart    # Connexion
│   │   └── signup_screen.dart    # Inscription
│   └── home/
│       └── home_screen.dart      # Écran d'accueil
├── widgets/
│   └── emoji_selector.dart   # Sélecteur d'emoji
└── utils/
    └── constants.dart        # Constantes (couleurs, emojis)
```

## 🎯 Modèle de données

### User

```dart
{
  uid: String,
  email: String,
  username: String,
  emojiAvatar: String,
  createdAt: DateTime,
  isOnline: bool,
  lastSeen: DateTime?
}
```

## 🔐 Règles de sécurité Firebase

À configurer dans Firebase Console :

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == userId;
    }
  }
}
```

## 📱 Configuration Android

**MinSdkVersion** : 23 (requis pour Firebase)

## 👨‍💻 Développement

L'application suit les bonnes pratiques Flutter :

- Architecture propre avec séparation des couches
- Gestion d'état avec Provider
- Design system cohérent
- Code organisé et maintenable

## 📄 Licence

Ce projet est privé et à usage personnel.
