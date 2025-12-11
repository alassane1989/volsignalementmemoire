/**
 * Import function triggers from their respective submodules:
 *
 * const { onCall } = require("firebase-functions/v2/https");
 * const { onDocumentWritten } = require("firebase-functions/v2/firestore");
 *
 * See a full list of supported triggers at https://firebase.google.com/docs/functions
 */

const {setGlobalOptions} = require("firebase-functions");
const {onRequest} = require("firebase-functions/https");
const logger = require("firebase-functions/logger");
const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

// ✅ Limite globale des instances
setGlobalOptions({ maxInstances: 10 });

// Exemple de fonction HTTP (commentée)
// exports.helloWorld = onRequest((request, response) => {
//     logger.info("Hello logs!", { structuredData: true });
//     response.send("Hello from Firebase!");
// });

// ✅ Fonction Firestore → Push Notification
exports.sendPushOnNotificationCreate = functions.firestore
    .document("notifications/{notifId}")
    .onCreate(async (snap, context) => {
        const notif = snap.data();
        const title = notif.title || "Nouvelle notification";
        const body = notif.body || "Vous avez reçu une alerte";

        const usersSnapshot = await admin.firestore().collection("users").get();
        const tokens = [];

        usersSnapshot.forEach((doc) => {
            const token = doc.data().fcmToken;
            if (token) {
                tokens.push(token);
            }
        });

        const payload = {
            notification: { title, body },
            data: { notifId: context.params.notifId },
        };

        if (tokens.length > 0) {
            await admin.messaging().sendToDevice(tokens, payload);
        }
    });
