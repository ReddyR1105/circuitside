"use strict";
const INVITE_TTL_MS = 24 * 60 * 60 * 1000;
function expiresAt(now) {
  return now + INVITE_TTL_MS;
}
function usable(invite, now) {
  return invite.usedBy === null && invite.expiresAt > now;
}
module.exports = { expiresAt, usable };
