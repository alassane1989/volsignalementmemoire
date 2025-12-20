/**
 * Import function triggers from their respective submodules:
 *
 * const { onCall } = require("firebase-functions/v2/https");
 * const { onDocumentWritten } = require("firebase-functions/v2/firestore");
 *
 * See a full list of supported triggers at https://firebase.google.com/docs/functions
 */

const {setGlobalOptions} = require("firebase-functions");
const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

// ✅ Limite globale des instances
setGlobalOptions({maxInstances: 10});

/**
 * 🔔 Notification BLE : zone prioritaire + fallback global
 */
exports.notifyOnDetection = functions.firestore
    .document("detections/{detectionId}")
    .onCreate(async (snap, context) => {
      const detection = snap.data();
      if (!detection || !detection.lat || !detection.lng) return null;

      const RADIUS_KM = 5; // rayon de la zone
      const now = Date.now();
      const ACTIVE_TIME = 1000 * 60 * 30; // 30 min activité utilisateur

      // 🔍 Récupération moto
      const motoSnap = await admin.firestore()
          .collection("motos")
          .doc(detection.motoId)
          .get();

      if (!motoSnap.exists) return null;
      const moto = motoSnap.data();

      // 🔍 Récupération utilisateurs actifs avec position
      const usersSnap = await admin.firestore()
          .collection("users").get();

      const tokensInZone = [];

      usersSnap.forEach((doc) => {
        const user = doc.data();

        if (!user.fcmToken || !user.lastLocation ||
           !user.lastLocationUpdatedAt) {
          return;
        }

        // ⏱️ utilisateur récent ?
        const lastUpdate = user.lastLocationUpdatedAt.toMillis();
        if (now - lastUpdate > ACTIVE_TIME) return;

        // 📏 Distance
        const distance = haversineDistance(
            detection.lat,
            detection.lng,
            user.lastLocation.latitude,
            user.lastLocation.longitude,
        );

        if (distance <= RADIUS_KM) {
          tokensInZone.push(user.fcmToken);
        }
      });

      // 🔔 Payload commun
      const payload = {
        notification: {
          title: "⚠️ Moto volée détectée",
          body: `Moto ${moto.immatriculation} repérée près de vous`,
        },
        android: {
          notification: {
            channelId: "default_channel",
          },
        },
        data: {
          motoId: detection.motoId,
          detectionId: context.params.detectionId,
          type: "ble_detection",
        },
      };

      try {
      // 🟢 PRIORITÉ : zone
        if (tokensInZone.length > 0) {
          await admin.messaging().sendToDevice(tokensInZone, payload);
          console.log("Notification ZONE envoyée :", tokensInZone.length);
        } else {
        // 🔁 FALLBACK : global
          await admin.messaging().sendToTopic("citizens", payload);
          console.log("Fallback GLOBAL utilisé");
        }

        // 👮 Police toujours notifiée
        await admin.messaging().sendToTopic("police", payload);
        console.log("Notification envoyée à la police");
      } catch (err) {
        console.error("Erreur notification :", err);
      }

      return null;
    });

/**
 * 📐 Calcul distance GPS (Haversine)
 * @param {number} lat1 - Latitude du premier point
 * @param {number} lon1 - Longitude du premier point
 * @param {number} lat2 - Latitude du second point
 * @param {number} lon2 - Longitude du second point
 * @return {number} Distance en kilomètres
 */
function haversineDistance(lat1, lon1, lat2, lon2) {
  const toRad = (x) => (x * Math.PI) / 180;
  const R = 6371;

  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);

  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) *
      Math.cos(toRad(lat2)) *
      Math.sin(dLon / 2) ** 2;

  return R * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}
