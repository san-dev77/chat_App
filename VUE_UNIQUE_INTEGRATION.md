# 🔒 Intégration de la fonctionnalité "Vue Unique"

## 📋 Ce qui a été créé

### Fichiers créés :

1. ✅ `lib/models/view_once_message_model.dart` - Modèle de données
2. ✅ `lib/services/view_once_service.dart` - Service Firebase
3. ✅ `lib/screens/view_once/image_preview_screen.dart` - Prévisualisation/Recadrage
4. ✅ `lib/screens/view_once/view_once_viewer_screen.dart` - Visualisation (supprime après)
5. ✅ `lib/widgets/view_once_message_bubble.dart` - Bulle de message

### Dépendance ajoutée :

- `cached_network_image: ^3.4.1` ✅ Installée

---

## 🔧 Étape 1 : Ajouter le bouton trombone dans ChatScreen

Dans `lib/screens/chat/chat_screen.dart`, ajouter ces imports en haut du fichier :

```dart
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../screens/view_once/image_preview_screen.dart';
import '../services/view_once_service.dart';
import '../widgets/view_once_message_bubble.dart';
```

Ajouter cette méthode dans la classe `_ChatScreenState` :

```dart
  final _viewOnceService = ViewOnceService();
  final _imagePicker = ImagePicker();

  Future<void> _sendViewOnceImage() async {
    try {
      // 1. Choisir une image
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (pickedFile == null) return;
      if (!mounted) return;

      final imageFile = File(pickedFile.path);

      // 2. Ouvrir l'écran de prévisualisation/recadrage
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ImagePreviewScreen(
            imageFile: imageFile,
            onSend: (File finalImage) async {
              Navigator.pop(context); // Fermer la prévisualisation

              // 3. Afficher un loader
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 12),
                      Text('Envoi de la photo...'),
                    ],
                  ),
                  duration: Duration(seconds: 3),
                ),
              );

              // 4. Envoyer l'image
              try {
                final authProvider = context.read<AuthProvider>();
                final currentUserId = authProvider.currentUser!.uid;
                final otherUserId = widget.otherUser.uid;

                await _viewOnceService.sendViewOnceImage(
                  conversationId: widget.conversationId,
                  senderId: currentUserId,
                  receiverId: otherUserId,
                  imageFile: finalImage,
                  isVoiceConversation: false,
                );

                if (!mounted) return;
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.white),
                        SizedBox(width: 12),
                        Text('Photo envoyée'),
                      ],
                    ),
                    backgroundColor: Colors.green,
                    duration: Duration(seconds: 2),
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Erreur : $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
          ),
        ),
      );
    } catch (e) {
      print('Erreur _sendViewOnceImage: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
```

Ajouter le bouton trombone dans le champ de saisie. Chercher la zone avec `TextField` ou `TextFormField` et ajouter ceci AVANT le bouton micro :

```dart
// Bouton trombone (vue unique)
IconButton(
  icon: const Icon(Icons.attach_file_rounded),
  onPressed: _sendViewOnceImage,
  color: isDark ? Colors.white70 : AppColors.slate600,
  tooltip: 'Envoyer une photo en vue unique',
),
```

---

## 🔧 Étape 2 : Afficher les messages vue unique dans la liste

Dans la méthode qui affiche les messages (probablement dans un `ListView.builder`), ajouter la gestion des messages vue unique :

Chercher où vous avez un `StreamBuilder` avec les messages, et dans le `builder` de votre liste, ajouter :

```dart
// Dans votre itemBuilder:
itemBuilder: (context, index) {
  final message = messages[index];

  // Si c'est un message vue unique
  if (message.type == 'viewOnce') {
    final viewOnceMessageId = message.data()['viewOnceMessageId'] as String?;

    if (viewOnceMessageId == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<ViewOnceMessageModel?>(
      stream: _viewOnceService
          .getViewOnceMessages(
            conversationId: widget.conversationId,
            isVoiceConversation: false,
          )
          .map((list) => list.firstWhere(
                (m) => m.id == viewOnceMessageId,
                orElse: () => null,
              )),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == null) {
          return const SizedBox.shrink();
        }

        return ViewOnceMessageBubble(
          message: snapshot.data!,
          currentUserId: currentUserId,
          conversationId: widget.conversationId,
          isVoiceConversation: false,
          isDark: isDark,
        );
      },
    );
  }

  // Sinon, afficher le message normalement
  return /* votre widget de message habituel */;
},
```

---

## 🔧 Étape 3 : Faire pareil pour VoiceConversationScreen

Répéter les mêmes étapes dans `lib/screens/voice/voice_conversation_screen.dart` :

1. Ajouter les mêmes imports
2. Ajouter la même méthode `_sendViewOnceImage()` (changer `isVoiceConversation: false` en `isVoiceConversation: true`)
3. Ajouter le bouton trombone
4. Afficher les messages vue unique

---

## 🔥 Firestore Rules

Ajouter ces règles dans `firestore.rules` :

```javascript
// Dans match /conversations/{conversationId}
match /viewOnceMessages/{messageId} {
  allow read: if request.auth != null &&
    (resource.data.senderId == request.auth.uid ||
     resource.data.receiverId == request.auth.uid);

  allow create: if request.auth != null &&
    request.auth.uid == request.resource.data.senderId;

  allow update: if request.auth != null &&
    request.auth.uid == resource.data.receiverId &&
    request.resource.data.diff(resource.data).affectedKeys().hasOnly(['viewedByReceiver', 'viewedAt', 'deletedFromStorage']);

  allow delete: if request.auth != null;
}

// Dans match /voiceConversations/{conversationId}
match /viewOnceMessages/{messageId} {
  allow read: if request.auth != null &&
    (resource.data.senderId == request.auth.uid ||
     resource.data.receiverId == request.auth.uid);

  allow create: if request.auth != null &&
    request.auth.uid == request.resource.data.senderId;

  allow update: if request.auth != null &&
    request.auth.uid == resource.data.receiverId &&
    request.resource.data.diff(resource.data).affectedKeys().hasOnly(['viewedByReceiver', 'viewedAt', 'deletedFromStorage']);

  allow delete: if request.auth != null;
}
```

---

## 🎯 Fonctionnement

### Pour l'expéditeur :

1. Clique sur le trombone 📎
2. Choisit une photo
3. Peut recadrer/rogner
4. Valide et envoie
5. **NE PEUT PLUS VOIR L'IMAGE** (comme WhatsApp)

### Pour le destinataire :

1. Voit "Photo en vue unique" 🔒
2. Clique pour voir
3. L'image s'affiche en plein écran
4. Dès qu'il ferme → **IMAGE SUPPRIMÉE À JAMAIS**
   - Supprimée de Firebase Storage
   - Marquée comme "vue" dans Firestore
   - Document supprimé 2 secondes après

---

## 🚀 Prochaines étapes

1. Intégrer le code dans `ChatScreen` (Étape 1)
2. Intégrer le code dans `VoiceConversationScreen` (Étape 3)
3. Mettre à jour `firestore.rules`
4. Tester !

---

## 🐛 Debug

Si l'image ne se supprime pas :

- Vérifier les logs : `print('Erreur suppression Storage: $e')`
- Vérifier les permissions Firebase Storage
- Vérifier les règles Firestore

Si le bouton trombone ne marche pas :

- Vérifier les permissions photo (Android/iOS)
- Tester d'abord avec un `print('Trombone cliqué')`

---

Besoin d'aide pour l'intégration ? Demandez-moi ! 🚀
