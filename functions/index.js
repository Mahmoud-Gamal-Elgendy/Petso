const admin = require("firebase-admin");
const {onDocumentCreated} = require("firebase-functions/v2/firestore");

admin.initializeApp();

exports.sendQueuedNotification = onDocumentCreated(
  "notification_queue/{notificationId}",
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) return;

    const notification = snapshot.data();
    const recipientId = notification.recipientId;
    if (!recipientId) {
      await snapshot.ref.update({
        status: "skipped",
        error: "missing-recipient",
        processedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      return;
    }

    const userSnapshot = await admin
      .firestore()
      .collection("users")
      .doc(recipientId)
      .get();
    const user = userSnapshot.data() || {};
    const tokens = Array.isArray(user.fcmTokens) ? user.fcmTokens : [];

    if (tokens.length === 0) {
      await snapshot.ref.update({
        status: "skipped",
        error: "no-tokens",
        processedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      return;
    }

    const response = await admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title: notification.title || "Petso",
        body: notification.body || "",
      },
      data: stringifyData({
        type: notification.type || "",
        ...(notification.data || {}),
      }),
    });

    await snapshot.ref.update({
      status: response.failureCount > 0 ? "partial" : "sent",
      successCount: response.successCount,
      failureCount: response.failureCount,
      processedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  },
);

function stringifyData(data) {
  return Object.fromEntries(
    Object.entries(data).map(([key, value]) => [key, String(value ?? "")]),
  );
}
