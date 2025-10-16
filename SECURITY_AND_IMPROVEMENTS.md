# 🔒 Sécurité & Améliorations - Social App

## 🔴 FAILLES CRITIQUES À CORRIGER (PRIORITÉ 1)

### 1. Firestore Security Rules

**STATUT** : ❌ VULNÉRABLE  
**IMPACT** : Critique - N'importe qui peut lire/modifier les données

**Problème actuel** :

```javascript
// firestore.rules - TROP PERMISSIF
allow read, write: if request.auth != null;
```

**Solution à implémenter** :

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    // Users - Lecture publique, écriture propriétaire uniquement
    match /users/{userId} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == userId;

      // Champ blockedUsers - validation
      allow update: if request.auth.uid == userId
                    && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['blockedUsers', 'updatedAt']);
    }

    // Messages - Seulement les participants
    match /messages/{messageId} {
      allow read: if request.auth != null
                  && request.auth.uid in resource.data.participants;
      allow create: if request.auth != null
                    && request.auth.uid in request.resource.data.participants
                    && request.auth.uid == request.resource.data.senderId;
      allow update: if request.auth.uid == resource.data.senderId
                    || (request.resource.data.diff(resource.data).affectedKeys().hasOnly(['isRead', 'readAt']))
                    || (request.resource.data.diff(resource.data).affectedKeys().hasOnly(['reactions']))
                    || (request.resource.data.diff(resource.data).affectedKeys().hasOnly(['hiddenBy']));
      allow delete: if request.auth.uid == resource.data.senderId;
    }

    // Conversations - Seulement les participants
    match /conversations/{conversationId} {
      allow read: if request.auth != null
                  && request.auth.uid in resource.data.participants;
      allow write: if request.auth != null
                   && request.auth.uid in request.resource.data.participants;
    }

    // Groups - Membres uniquement
    match /groups/{groupId} {
      allow read: if request.auth != null
                  && request.auth.uid in resource.data.members;
      allow create: if request.auth != null
                    && request.auth.uid == request.resource.data.createdBy;
      allow update: if request.auth.uid in resource.data.members;
      allow delete: if request.auth.uid == resource.data.createdBy;
    }

    // Group Messages
    match /groupMessages/{messageId} {
      allow read: if request.auth != null
                  && exists(/databases/$(database)/documents/groups/$(resource.data.groupId))
                  && request.auth.uid in get(/databases/$(database)/documents/groups/$(resource.data.groupId)).data.members;
      allow create: if request.auth != null
                    && request.auth.uid == request.resource.data.senderId;
      allow update: if request.auth.uid == resource.data.senderId
                    || request.resource.data.diff(resource.data).affectedKeys().hasOnly(['hiddenBy']);
    }

    // Statuses - Lecture si contact ou participant
    match /statuses/{statusId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null
                    && request.auth.uid == request.resource.data.userId;
      allow delete: if request.auth.uid == resource.data.userId;
    }

    // Voice Messages
    match /voiceMessages/{messageId} {
      allow read: if request.auth != null
                  && request.auth.uid in resource.data.participants;
      allow create: if request.auth != null
                    && request.auth.uid == request.resource.data.senderId;
      allow update: if request.auth.uid in resource.data.participants;
    }

    // View Once Messages - Accès strict
    match /conversations/{convId}/viewOnceMessages/{msgId} {
      allow read: if request.auth != null
                  && (request.auth.uid == resource.data.senderId
                      || request.auth.uid == resource.data.receiverId);
      allow create: if request.auth != null
                    && request.auth.uid == request.resource.data.senderId;
      allow update: if request.auth.uid == resource.data.receiverId
                    && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['viewedByReceiver', 'viewedAt', 'deletedFromStorage']);
      allow delete: if request.auth.uid == resource.data.senderId
                    || request.auth.uid == resource.data.receiverId;
    }
  }
}
```

---

### 2. Firebase Storage Rules

**STATUT** : ❌ VULNÉRABLE  
**IMPACT** : Critique - Upload illimité possible

**Solution** :

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {

    // Profile images - Max 5MB
    match /profile_images/{userId}/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == userId
                   && request.resource.size < 5 * 1024 * 1024
                   && request.resource.contentType.matches('image/.*');
    }

    // Status images - Max 10MB, expire après 24h
    match /status_images/{userId}/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == userId
                   && request.resource.size < 10 * 1024 * 1024
                   && request.resource.contentType.matches('image/.*');
      allow delete: if request.auth.uid == userId;
    }

    // Voice messages - Max 10MB, MP3/WAV/M4A uniquement
    match /voice_messages/{userId}/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == userId
                   && request.resource.size < 10 * 1024 * 1024
                   && (request.resource.contentType.matches('audio/.*')
                       || request.resource.contentType == 'application/octet-stream');
      allow delete: if request.auth != null;
    }

    // View Once images - Max 5MB
    match /view_once/{userId}/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == userId
                   && request.resource.size < 5 * 1024 * 1024
                   && request.resource.contentType.matches('image/.*');
      allow delete: if request.auth != null;
    }
  }
}
```

---

### 3. Validation des uploads d'images

**Fichier** : `lib/screens/chat/chat_screen.dart`, `lib/screens/profile/edit_profile_screen.dart`

**À ajouter** :

```dart
// Fonction utilitaire à créer
Future<File?> pickAndValidateImage() async {
  try {
    final XFile? image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1920,
      maxHeight: 1080,
      imageQuality: 85, // Compression à 85%
    );

    if (image == null) return null;

    final File file = File(image.path);
    final int fileSize = await file.length();

    // Limite 5MB
    if (fileSize > 5 * 1024 * 1024) {
      throw Exception('Image trop volumineuse (max 5MB)');
    }

    return file;
  } catch (e) {
    print('Erreur sélection image: $e');
    return null;
  }
}
```

---

### 4. Rate Limiting (Anti-spam)

**NOUVEAU FICHIER** : `lib/utils/rate_limiter.dart`

```dart
class RateLimiter {
  static final Map<String, DateTime> _lastActions = {};

  static bool canPerformAction(String actionKey, {Duration cooldown = const Duration(milliseconds: 500)}) {
    final now = DateTime.now();
    final lastAction = _lastActions[actionKey];

    if (lastAction == null || now.difference(lastAction) >= cooldown) {
      _lastActions[actionKey] = now;
      return true;
    }

    return false;
  }

  static void reset(String actionKey) {
    _lastActions.remove(actionKey);
  }
}

// UTILISATION dans _sendMessage() :
if (!RateLimiter.canPerformAction('send_message_${widget.conversationId}')) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Veuillez patienter avant d\'envoyer un autre message')),
  );
  return;
}
```

---

### 5. Gestion d'erreurs améliorée

**NOUVEAU FICHIER** : `lib/utils/error_handler.dart`

```dart
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

class ErrorHandler {
  static void handleError(BuildContext context, dynamic error, {String? customMessage}) {
    String message = customMessage ?? 'Une erreur est survenue';

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          message = 'Accès refusé. Vérifiez vos permissions.';
          break;
        case 'network-request-failed':
          message = 'Erreur réseau. Vérifiez votre connexion.';
          break;
        case 'quota-exceeded':
          message = 'Quota dépassé. Réessayez plus tard.';
          break;
        case 'unauthenticated':
          message = 'Session expirée. Veuillez vous reconnecter.';
          break;
        default:
          message = 'Erreur Firebase: ${error.code}';
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 4),
      ),
    );

    // Log pour debugging
    print('ERROR: $error');
  }
}
```

---

## 🟡 BUGS POTENTIELS À SURVEILLER (PRIORITÉ 2)

### 1. Memory Leaks - StreamBuilders

**Fichiers concernés** : Tous les screens avec StreamBuilder

**Problème** : StreamBuilder imbriqués peuvent ne pas se dispose correctement

**Solution** :

```dart
// Utiliser des StreamSubscription explicites dans les cas complexes
class _ChatScreenState extends State<ChatScreen> {
  StreamSubscription? _messagesSubscription;

  @override
  void initState() {
    super.initState();
    _messagesSubscription = _chatService.getMessages(widget.conversationId).listen((messages) {
      // Traiter les messages
    });
  }

  @override
  void dispose() {
    _messagesSubscription?.cancel();
    super.dispose();
  }
}
```

### 2. Race Conditions - Suppressions simultanées

**Fichiers** : `lib/services/chat_service.dart`, `lib/services/group_service.dart`

**À ajouter** :

```dart
// Utiliser transactions Firestore pour opérations critiques
Future<void> deleteMessageSafely(String messageId) async {
  await _firestore.runTransaction((transaction) async {
    final docRef = _firestore.collection('messages').doc(messageId);
    final snapshot = await transaction.get(docRef);

    if (!snapshot.exists) {
      throw Exception('Message déjà supprimé');
    }

    transaction.update(docRef, {
      'deletedBy': userId,
      'deletedAt': FieldValue.serverTimestamp(),
    });
  });
}
```

### 3. Statuts orphelins

**Fichier** : `lib/services/status_service.dart`

**À ajouter** :

```dart
// Dans postStatus(), utiliser try-finally
Future<void> postStatus(...) async {
  String? uploadedUrl;
  try {
    // Upload image
    uploadedUrl = await _uploadStatusImage(imageFile, userId);

    // Créer le document Firestore
    await _firestore.collection('statuses').add({...});

  } catch (e) {
    // Nettoyer le fichier uploadé si erreur Firestore
    if (uploadedUrl != null) {
      try {
        await FirebaseStorage.instance.refFromURL(uploadedUrl).delete();
      } catch (deleteError) {
        print('Erreur nettoyage: $deleteError');
      }
    }
    rethrow;
  }
}
```

### 4. Cache inconsistant lors du changement d'utilisateur

**Fichier** : `lib/providers/data_cache_provider.dart`

**À améliorer** :

```dart
void init(String userId) {
  // Vérifier si c'est un nouvel utilisateur
  if (_userId != null && _userId != userId) {
    print('⚠️ Changement d\'utilisateur détecté: $_userId → $userId');
    clearCache(); // Forcer le clear
  }

  if (_userId == userId && _isInitialized) {
    print('⚠️ Cache déjà initialisé pour $userId');
    return;
  }

  _userId = userId;
  // ... reste du code
}
```

---

## 🟢 AMÉLIORATIONS RECOMMANDÉES (PRIORITÉ 3)

### 1. Pagination des messages

**Fichiers** : `chat_service.dart`, `group_service.dart`, `voice_conversation_service.dart`

```dart
Stream<List<MessageModel>> getMessagesPaginated(
  String conversationId, {
  int limit = 20,
  DocumentSnapshot? startAfter,
}) {
  Query query = _firestore
      .collection('messages')
      .where('conversationId', isEqualTo: conversationId)
      .orderBy('timestamp', descending: true)
      .limit(limit);

  if (startAfter != null) {
    query = query.startAfterDocument(startAfter);
  }

  return query.snapshots().map((snapshot) =>
      snapshot.docs.map((doc) => MessageModel.fromFirestore(doc)).toList());
}
```

### 2. Analytics & Crashlytics

**Fichier** : `pubspec.yaml`

```yaml
dependencies:
  firebase_analytics: ^10.8.0
  firebase_crashlytics: ^3.4.8
```

**Fichier** : `lib/main.dart`

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Crashlytics
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  runApp(MyApp());
}
```

### 3. Compression automatique des images

**NOUVEAU FICHIER** : `lib/utils/image_compressor.dart`

```dart
import 'package:flutter_image_compress/flutter_image_compress.dart';

class ImageCompressor {
  static Future<File?> compress(File file) async {
    final filePath = file.absolute.path;
    final lastIndex = filePath.lastIndexOf('.');
    final outPath = '${filePath.substring(0, lastIndex)}_compressed${filePath.substring(lastIndex)}';

    final result = await FlutterImageCompress.compressAndGetFile(
      file.absolute.path,
      outPath,
      quality: 85,
      minWidth: 1920,
      minHeight: 1080,
    );

    return result != null ? File(result.path) : null;
  }
}
```

### 4. Tests unitaires

**NOUVEAU DOSSIER** : `test/`

```dart
// test/services/chat_service_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

void main() {
  group('ChatService', () {
    test('sendMessage crée un message avec les bonnes données', () async {
      // Arrange
      final chatService = ChatService();

      // Act
      await chatService.sendMessage(...);

      // Assert
      expect(result, isNotNull);
    });
  });
}
```

### 5. Backup local des conversations

**À implémenter** :

```dart
// Utiliser sqflite pour backup local
// Exporter en JSON pour restauration
Future<void> exportConversation(String conversationId) async {
  final messages = await getMessagesOnce(conversationId);
  final json = jsonEncode(messages.map((m) => m.toJson()).toList());

  final directory = await getApplicationDocumentsDirectory();
  final file = File('${directory.path}/backup_$conversationId.json');
  await file.writeAsString(json);
}
```

---

## 📊 MONITORING À METTRE EN PLACE

### 1. Performance Monitoring

```dart
// Firebase Performance
final trace = FirebasePerformance.instance.newTrace('send_message');
await trace.start();
try {
  await sendMessage(...);
} finally {
  await trace.stop();
}
```

### 2. Métriques à suivre

- Temps moyen d'envoi de message
- Taux de réussite des uploads
- Nombre de crashes par version
- Temps de chargement des conversations
- Utilisation du cache vs réseau

---

## 🎯 ROADMAP SUGGÉRÉE

### Court terme (1 mois)

- [x] ✅ Renforcer Firestore Rules
- [x] ✅ Renforcer Storage Rules
- [x] ✅ Ajouter validation uploads
- [x] ✅ Implémenter rate limiting
- [x] ✅ Améliorer gestion d'erreurs

### Moyen terme (3 mois)

- [ ] 🔲 Pagination des messages
- [ ] 🔲 Crashlytics + Analytics
- [ ] 🔲 Compression images auto
- [ ] 🔲 Tests unitaires (couverture 50%+)
- [ ] 🔲 Cloud Functions pour nettoyage

### Long terme (6 mois)

- [ ] 🔲 Encryption de bout en bout
- [ ] 🔲 Backup & restore complet
- [ ] 🔲 Version Web
- [ ] 🔲 Appels audio/vidéo
- [ ] 🔲 Modération de contenu

---

## 📝 NOTES IMPORTANTES

### Avant de passer en production :

1. ✅ Tester sur vrais devices (pas seulement émulateur)
2. ✅ Tester avec connexion lente (throttling)
3. ✅ Tester avec 1000+ messages dans une conversation
4. ✅ Vérifier consommation batterie
5. ✅ Vérifier utilisation mémoire
6. ✅ Tester scénarios offline/online
7. ✅ Privacy Policy + Terms of Service
8. ✅ Google Play / App Store compliance

### Ressources utiles :

- [Firebase Security Rules Docs](https://firebase.google.com/docs/rules)
- [Flutter Performance Best Practices](https://flutter.dev/docs/perf/best-practices)
- [Material Design Guidelines](https://material.io/design)

---

**Dernière mise à jour** : 2025-01-16  
**Version app** : 1.0.0-dev  
**Auteur** : Votre équipe de développement
