const { onDocumentCreated, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const admin = require("firebase-admin");

admin.initializeApp();

// Fonction déclenchée à la création d'un nouveau message
exports.sendMessageNotification = onDocumentCreated(
    "messages/{messageId}",
    async (event) => {
        try {
            const message = event.data.data();
            const messageId = event.params.messageId;

            console.log("📩 Nouveau message:", messageId);

            // Récupérer les infos de la conversation
            const conversationDoc = await admin
                .firestore()
                .collection("conversations")
                .doc(message.conversationId)
                .get();

            if (!conversationDoc.exists) {
                console.log("❌ Conversation introuvable");
                return null;
            }

            const conversation = conversationDoc.data();
            const participants = conversation.participants;

            // Trouver le destinataire (l'autre participant)
            const recipientId = participants.find((id) => id !== message.senderId);

            if (!recipientId) {
                console.log("❌ Destinataire introuvable");
                return null;
            }

            // Récupérer les infos du destinataire
            const recipientDoc = await admin
                .firestore()
                .collection("users")
                .doc(recipientId)
                .get();

            if (!recipientDoc.exists) {
                console.log("❌ Utilisateur destinataire introuvable");
                return null;
            }

            const recipient = recipientDoc.data();
            const fcmToken = recipient.fcmToken;

            if (!fcmToken) {
                console.log("❌ Pas de token FCM pour le destinataire");
                return null;
            }

            // Récupérer les infos de l'expéditeur
            const senderDoc = await admin
                .firestore()
                .collection("users")
                .doc(message.senderId)
                .get();

            const sender = senderDoc.exists ? senderDoc.data() : null;
            const senderName = sender ? sender.fullName : "Quelqu'un";

            // Préparer le contenu de la notification
            let notificationBody = message.text;
            if (message.type === "voice") {
                notificationBody = "🎤 Message vocal";
            } else if (message.text.length > 100) {
                notificationBody = message.text.substring(0, 100) + "...";
            }

            // Envoyer la notification
            const payload = {
                notification: {
                    title: senderName,
                    body: notificationBody,
                },
                data: {
                    conversationId: message.conversationId,
                    senderId: message.senderId,
                    type: "new_message",
                },
                token: fcmToken,
            };

            await admin.messaging().send(payload);
            console.log("✅ Notification envoyée à", recipientId);

            return null;
        } catch (error) {
            console.error("❌ Erreur:", error);
            return null;
        }
    }
);

// Fonction pour les nouveaux statuts
exports.sendStatusNotification = onDocumentCreated(
    "statuses/{statusId}",
    async (event) => {
        try {
            const status = event.data.data();
            const statusId = event.params.statusId;

            console.log("📝 Nouveau statut:", statusId);

            // Récupérer l'auteur du statut
            const authorDoc = await admin
                .firestore()
                .collection("users")
                .doc(status.userId)
                .get();

            if (!authorDoc.exists) return null;

            const author = authorDoc.data();

            // Récupérer toutes les conversations de l'auteur
            const conversationsSnapshot = await admin
                .firestore()
                .collection("conversations")
                .where("participants", "array-contains", status.userId)
                .get();

            // Extraire les contacts (avec qui il a discuté)
            const contactIds = new Set();
            conversationsSnapshot.docs.forEach((doc) => {
                const conv = doc.data();
                if (conv.lastMessageTime) {
                    conv.participants.forEach((id) => {
                        if (id !== status.userId) {
                            contactIds.add(id);
                        }
                    });
                }
            });

            if (contactIds.size === 0) {
                console.log("❌ Aucun contact pour ce statut");
                return null;
            }

            // Récupérer les tokens FCM de tous les contacts
            const tokens = [];
            for (const contactId of contactIds) {
                const userDoc = await admin
                    .firestore()
                    .collection("users")
                    .doc(contactId)
                    .get();

                if (userDoc.exists) {
                    const user = userDoc.data();
                    if (user.fcmToken) {
                        tokens.push(user.fcmToken);
                    }
                }
            }

            if (tokens.length === 0) {
                console.log("❌ Aucun token FCM trouvé");
                return null;
            }

            // Préparer le texte du statut (limité)
            const statusText =
                status.text.length > 50 ?
                    status.text.substring(0, 50) + "..." :
                    status.text;

            // Envoyer les notifications
            const payload = {
                notification: {
                    title: `${author.fullName} a publié un statut`,
                    body: statusText,
                },
                data: {
                    statusId: statusId,
                    userId: status.userId,
                    type: "new_status",
                },
            };

            // Envoyer à tous les tokens
            const promises = tokens.map((token) =>
                admin.messaging().send({ ...payload, token })
            );

            await Promise.all(promises);
            console.log(`✅ ${tokens.length} notifications envoyées`);

            return null;
        } catch (error) {
            console.error("❌ Erreur:", error);
            return null;
        }
    }
);

// Cloud Function pour envoyer une notification lors d'un like sur un statut
exports.sendStatusLikeNotification = onDocumentUpdated(
    "statuses/{statusId}",
    async (event) => {
        try {
            const beforeData = event.data.before.data();
            const afterData = event.data.after.data();

            // Vérifier si c'est un nouveau like
            const likedByBefore = beforeData.likedBy || [];
            const likedByAfter = afterData.likedBy || [];

            if (likedByAfter.length <= likedByBefore.length) {
                return null;
            }

            // Trouver le nouveau liker
            const newLiker = likedByAfter.find((id) => !likedByBefore.includes(id));
            if (!newLiker) return null;

            const statusOwnerId = afterData.userId;
            if (newLiker === statusOwnerId) return null;

            console.log(`❤️ ${newLiker} a liké le statut de ${statusOwnerId}`);

            // Récupérer les infos
            const likerDoc = await admin.firestore().collection("users").doc(newLiker).get();
            const ownerDoc = await admin.firestore().collection("users").doc(statusOwnerId).get();

            if (!likerDoc.exists || !ownerDoc.exists) return null;

            const liker = likerDoc.data();
            const owner = ownerDoc.data();

            if (owner.isOnline || !owner.fcmToken) {
                console.log("Propriétaire en ligne ou pas de token");
                return null;
            }

            const statusText = afterData.text.length > 30
                ? afterData.text.substring(0, 30) + "..."
                : afterData.text;

            const payload = {
                notification: {
                    title: `❤️ ${liker.fullName}`,
                    body: `a aimé votre statut : "${statusText}"`,
                },
                data: {
                    statusId: event.params.statusId,
                    userId: statusOwnerId,
                    likerId: newLiker,
                    click_action: "FLUTTER_NOTIFICATION_CLICK",
                },
            };

            await admin.messaging().sendToDevice(owner.fcmToken, payload);
            console.log("✅ Notification de like envoyée à", owner.fullName);
            return null;
        } catch (error) {
            console.error("❌ Erreur notification like:", error);
            return null;
        }
    }
);

// Fonction planifiée pour supprimer les messages vocaux expirés (toutes les heures)
exports.deleteExpiredVoiceMessages = onSchedule("every 1 hours", async (event) => {
    try {
        console.log("🔍 Recherche des messages vocaux expirés...");

        const now = admin.firestore.Timestamp.now();
        const voiceMessagesRef = admin.firestore().collection("voiceMessages");

        // Récupérer tous les messages expirés
        const expiredMessages = await voiceMessagesRef
            .where("expiresAt", "<=", now)
            .get();

        if (expiredMessages.empty) {
            console.log("✅ Aucun message vocal expiré");
            return null;
        }

        console.log(`🗑️  ${expiredMessages.size} messages vocaux expirés trouvés`);

        const batch = admin.firestore().batch();
        const storagePromises = [];

        expiredMessages.forEach((doc) => {
            const data = doc.data();

            // Supprimer le fichier audio du Storage
            if (data.audioUrl) {
                const deleteStorageFile = async () => {
                    try {
                        const bucket = admin.storage().bucket();
                        const fileUrl = data.audioUrl;
                        const baseUrl = `https://storage.googleapis.com/${bucket.name}/`;
                        const filePath = fileUrl.replace(baseUrl, "").split("?")[0];
                        const decodedPath = decodeURIComponent(filePath);

                        await bucket.file(decodedPath).delete();
                        console.log(`✅ Fichier audio supprimé: ${decodedPath}`);
                    } catch (error) {
                        console.error(`❌ Erreur suppression audio:`, error);
                    }
                };
                storagePromises.push(deleteStorageFile());
            }

            // Ajouter la suppression du document au batch
            batch.delete(doc.ref);
        });

        // Attendre la suppression de tous les fichiers audio
        await Promise.all(storagePromises);

        // Exécuter le batch pour supprimer les documents
        await batch.commit();

        console.log(`✅ ${expiredMessages.size} messages vocaux expirés supprimés`);
        return null;
    } catch (error) {
        console.error("❌ Erreur lors de la suppression des messages expirés:", error);
        return null;
    }
});

// Fonction planifiée pour supprimer les statuts expirés (toutes les heures)
exports.deleteExpiredStatuses = onSchedule("every 1 hours", async (event) => {
    try {
        console.log("🔍 Recherche des statuts expirés...");

        const now = admin.firestore.Timestamp.now();
        const statusesRef = admin.firestore().collection("statuses");

        // Récupérer tous les statuts expirés
        const expiredStatuses = await statusesRef
            .where("expiresAt", "<=", now)
            .get();

        if (expiredStatuses.empty) {
            console.log("✅ Aucun statut expiré");
            return null;
        }

        console.log(`🗑️  ${expiredStatuses.size} statuts expirés trouvés`);

        const batch = admin.firestore().batch();
        const storagePromises = [];

        expiredStatuses.forEach((doc) => {
            const data = doc.data();

            // Supprimer l'image du Storage si c'est un statut image
            if (data.type === "image" && data.imageUrl) {
                const deleteStorageFile = async () => {
                    try {
                        const bucket = admin.storage().bucket();
                        const fileUrl = data.imageUrl;
                        const baseUrl = `https://storage.googleapis.com/${bucket.name}/`;
                        const filePath = fileUrl.replace(baseUrl, "").split("?")[0];
                        const decodedPath = decodeURIComponent(filePath);

                        await bucket.file(decodedPath).delete();
                        console.log(`✅ Image de statut supprimée: ${decodedPath}`);
                    } catch (error) {
                        console.error(`❌ Erreur suppression image:`, error);
                    }
                };
                storagePromises.push(deleteStorageFile());
            }

            // Ajouter la suppression du document au batch
            batch.delete(doc.ref);
        });

        // Attendre la suppression de tous les fichiers
        await Promise.all(storagePromises);

        // Exécuter le batch pour supprimer les documents
        await batch.commit();

        console.log(`✅ ${expiredStatuses.size} statuts expirés supprimés`);
        return null;
    } catch (error) {
        console.error("❌ Erreur lors de la suppression des statuts expirés:", error);
        return null;
    }
});

