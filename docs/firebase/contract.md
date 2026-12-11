# Firebase contract v1 — Issue #1

Status: implementation published on jani/1-firebase-contract against `lib/repository.dart` and `docs/android-client.md`; Rohan review and Android verification pending. Region `us-central1`. Demo project `demo-circuitside`. Never deploy to this demo ID.

## Paths and roles

| Path | Data and access |
| --- | --- |
| `users/{uid}` | Private self-readable/writable profile: name string (1–40), tastes list (at most 5), templates list (at most 15), optional notificationToken (nonempty string up to 2048 characters; currently stores the FID from Flutter onRegistered). No other keys. Templates use name and tasks; the server validates tasks again when copied into a trip. |
| `trips/{id}` | Member-readable aggregate matching Flutter's Trip model. All writes through callables. Query with `where('memberIds', arrayContains: uid)`. |
| `trips/{id}/members/{uid}` | Name and owner/editor/viewer role; member-readable, server-written. |
| `trips/{id}/itinerary/{itemId}` | Event plus last-modified version. |
| `trips/{id}/days/{YYYY-MM-DD}` | day, ordered itemIds, version; times remain on events. |
| `trips/{id}/packing/{itemId}` | id, name, done boolean, assignee UID or empty string, version. |
| `trips/{id}/checklists/{itemId}` | id, name, tasks, snapshot, version. |
| `trips/{id}/checklists/{itemId}/tasks/{taskId}` | id, name, done, assignee. |
| `trips/{id}/operations/{hash}` | Server-only permanent edit receipts, keyed by SHA-256(uid + ':' + opId). `create` is the creation receipt. |
| `invites/{sha256(code)}` | Server-only tripId, role, createdBy, expiresAt Unix milliseconds, usedBy nullable UID. Random 96-bit code; expires after 24 hours; single use. |
| Storage `trips/{id}/itinerary.json` | Member read; owner/editor upload of JSON under 1 MiB. No delete or public access. Membership is read from Firestore. |

Owner: edit, invite, change/remove editor/viewer. Editor: edit and upload snapshots. Viewer: read only. The owner cannot be removed or demoted. Revocation removes membership and clears task/packing assignments. All nested records inherit membership checks; invitation and operation documents are never client readable.

The aggregate fields are name (1–80), city (1–60), zone (IANA), currency (three uppercase letters), start/end (`YYYY-MM-DD`, 1–14 days), budget (integer minor units 0–100000000), members (`uid: {name, role}`), memberIds, version (integer starting at 1), itinerary, packing, checklists. Arrays have at most 75 items; checklists have at most 25 tasks and 25 snapshot tasks. IDs use 1–48 ASCII letters, digits, underscores or hyphens. Aggregate edits are capped at 700 KB.

Event: id, name, day, start/end (local minute-of-day), category (Motorsport/Food/Culture/Outdoors/Travel), cost in minor units, transfer (0–180 minutes), locked boolean. Travel-expanded intervals cannot overlap; adjacency is allowed. Fixed sample race sessions cannot be edited or reordered. Display ordering does not change scheduled time.

## Callable interface

Every call requires Firebase Auth. No caller-supplied UID is trusted. Unknown request fields are rejected.

| Callable | Request | Response |
| --- | --- | --- |
| createTrip | `{id, draft:{name,city,zone,currency,start,end,budget,seedRace}}` | `{trip}`; retry identical ID/draft by creator returns existing state |
| editTrip | `{id, edit:{section,before,after,opId}}` | `{trip,replayed}` |
| makeInvite | `{id,role:'editor'\|'viewer'}` | `{code,expiresAt}` |
| joinTrip | `{code}` (uppercase 24 hex characters) | `{id,trip}` |
| changeMember | `{id,member:uid,role:'editor'\|'viewer'\|null}` | `{trip}` |
| discover | `{id,query,category}` | `{available:false,activities:[],source:'fixture',reason:'provider-not-configured'}` until a real provider is configured |

`edit.section`: budget (before/after integers), order (before/after ID arrays of flexible items from one day), itinerary/packing/checklists (full before and after objects; null means insertion/deletion). Keep opId and body unchanged on transport retry. A reused ID with changed body is rejected. Receipts are checked after current authorization. Independent field changes merge; conflicting changes return `aborted`. Checklist tasks/snapshots are atomic arrays: concurrent changes to different tasks can still conflict and require refresh. Transaction revalidation also prevents two otherwise independent events from overlapping. No automatic last-writer overwrite.

Nested records and aggregate snapshots are written in the same Firestore transaction. Aggregate snapshots remain the client's live read model. Version advances on accepted mutations; receipt replay does not advance it. Invite replay is deliberately rejected, even for the same joining account; after a lost join response, refresh the trip list before retrying.

| Error | Meaning / client action |
| --- | --- |
| unauthenticated | Sign in |
| permission-denied | Current role cannot perform action; refresh membership |
| invalid-argument | Malformed fields/ranges; correct input |
| not-found | Missing trip/invite |
| failed-precondition | Expired/used invitation, overlap, locked race, invalid owner/member change |
| already-exists | Duplicate packing, existing membership/ID, changed retry body |
| aborted | Concurrent incompatible edit; refresh and review latest values |
| resource-exhausted | Item/member/size limit |
| unavailable/deadline-exceeded/internal | Outcome may be unknown; retry the same operation, not a new one |

The current Flutter adapter displays server messages but does not expose structured conflict details or retain a pending operation across app restart. A new button press may create a new opId; only resending the same Edit object is covered by the receipt guarantee. Rohan should retain pending payloads for robust cross-restart retries. No queued callable writes are claimed while offline.

## Demo and review

Follow [setup](setup.md). Seed trip `demo-montreal`: Montréal shared weekend, CAD 300.00, Dec 12–13, America/Toronto, labeled sample race sessions. Accounts: `owner@circuitside.example`, `editor@circuitside.example`, `viewer@circuitside.example`. Passwords/invites are generated into an ignored local file. Only owner initially belongs; editor and viewer join through invitations on screen.

Discovery currently uses Flutter's labeled sample catalog. There is no live Places/Routes provider or live freshness verification. Do not present synthetic activities or zero/default travel buffers as measured live travel times.

Sources consulted: [callables](https://firebase.google.com/docs/functions/callable), [emulator configuration](https://firebase.google.com/docs/emulator-suite/install_and_configure), [Storage rules](https://firebase.google.com/docs/storage/security/rules-conditions).

## Notification extension

The opt-in `notifyTripEdit` Firestore trigger watches new edit receipts; it adds no callable requirement. Server-only `operations/{operationId}/deliveries/{uid}` records track sent/expired outcomes. Generic FID-targeted sends exclude the actor; replay skips completed recipients. See [service verification](service-verification.md) for the emulator guard, live enablement, transient retry and duplicate-delivery limits.
