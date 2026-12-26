const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

// 1. Real-time FCM push notification for new 1-to-1 chat messages
exports.onNewChatMessage = onDocumentCreated(
  {
    document: "conversations/{convId}/messages/{msgId}",
    region: "asia-south1",
  },
  async (event) => {
    const msg = event.data?.data();
    if (!msg || !msg.recipient_id || msg.deleted_for_everyone) return;
    if (typeof msg.body === "string" && msg.body.startsWith("__HC_CALL_SIG__:")) {
      return;
    }

    const [recipientFcmSnap, senderSnap] = await Promise.all([
      db
        .collection("users")
        .doc(msg.recipient_id)
        .collection("settings")
        .doc("fcm")
        .get(),
      db.collection("users").doc(msg.sender_id).get(),
    ]);

    const fcmToken = recipientFcmSnap.data()?.fcm_token;
    if (!fcmToken) return;

    const senderName = senderSnap.data()?.display_name || "HashChat";
    const rawBody = String(msg.body || "New message");
    const preview = rawBody.startsWith("__HC_V2__:")
      ? "Sent an attachment"
      : rawBody.slice(0, 120);

    await admin.messaging().send({
      token: fcmToken,
      notification: {
        title: senderName,
        body: preview,
      },
      data: {
        type: "message",
        conversation_id: event.params.convId,
        sender_id: String(msg.sender_id || ""),
        sender_name: senderName,
        preview,
      },
      android: {
        priority: "high",
        notification: {
          channelId: "hashchat_messages_v3",
          sound: "default",
        },
      },
    });
  }
);

// 2. High-priority FCM incoming call ring alert
exports.onIncomingCallSignal = onDocumentCreated(
  {
    document: "call_signals/{recipientUid}/events/{signalId}",
    region: "asia-south1",
  },
  async (event) => {
    const sig = event.data?.data();
    if (!sig || sig.type !== "offer") return;

    const recipientFcmSnap = await db
      .collection("users")
      .doc(event.params.recipientUid)
      .collection("settings")
      .doc("fcm")
      .get();
    const fcmToken = recipientFcmSnap.data()?.fcm_token;
    if (!fcmToken) return;

    const callerName = sig.caller?.display_name || "Incoming Call";
    const isVideo = sig.is_video === true;

    await admin.messaging().send({
      token: fcmToken,
      notification: {
        title: isVideo ? "Incoming Video Call" : "Incoming Audio Call",
        body: callerName,
      },
      data: {
        type: "call",
        call_id: String(sig.call_id || ""),
        caller_name: callerName,
        is_video: isVideo ? "true" : "false",
      },
      android: {
        priority: "high",
        ttl: 30000,
        notification: {
          channelId: "hashchat_calls_v3",
          sound: "default",
        },
      },
    });
  }
);

// 3. Scheduled hourly cleanup of expired 24-hour statuses
exports.cleanupExpiredStatuses = onSchedule(
  {
    schedule: "every 60 minutes",
    region: "asia-south1",
  },
  async () => {
    const nowIso = new Date().toISOString();
    const expiredSnap = await db
      .collection("statuses")
      .where("expires_at", "<=", nowIso)
      .limit(200)
      .get();

    if (expiredSnap.empty) return;
    const batch = db.batch();
    expiredSnap.docs.forEach((doc) => batch.delete(doc.reference));
    await batch.commit();
  }
);
