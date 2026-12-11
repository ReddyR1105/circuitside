"use strict";

// Dependency injection keeps fixture checks explicit and avoids sending from emulators.
// Delivery is best effort: a process failure after FCM accepts but before saveState
// may produce a duplicate on retry. eventId lets a future client deduplicate it.
async function notifyOperation({ tripId, actorId, eventId }, io) {
  const totals = { sent: 0, skipped: 0, expired: 0, failed: 0 };
  const trip = await io.getTrip(tripId);
  if (!trip) return totals;
  for (const uid of trip.memberIds) {
    if (uid === actorId) continue;
    const state = await io.getState(uid);
    if (state?.status === "sent" || state?.status === "expired") {
      totals.skipped++;
      continue;
    }
    // Re-read membership before each send; never include private trip contents.
    const current = await io.getTrip(tripId);
    if (!current?.memberIds.includes(uid)) {
      totals.skipped++;
      continue;
    }
    const fid = await io.getRegistration(uid);
    if (typeof fid !== "string" || !fid.trim() || fid.length > 2048) {
      totals.skipped++;
      continue;
    }
    try {
      await io.send({
        fid,
        notification: {
          title: "CircuitSide",
          body: "A shared trip was updated. Open the app to sync.",
        },
        data: { eventId },
      });
      await io.saveState(uid, { status: "sent" });
      totals.sent++;
    } catch (error) {
      if (error.code === "messaging/registration-token-not-registered") {
        // compare-and-delete prevents a late response erasing a refreshed registration.
        await io.forgetRegistration(uid, fid);
        await io.saveState(uid, { status: "expired" });
        totals.expired++;
      } else {
        // Do not remove registration on network, quota, permission or payload errors.
        totals.failed++;
      }
    }
  }
  return totals;
}
module.exports = { notifyOperation };
