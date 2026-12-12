# Draft PR: Implement Firebase shared-trip contract and emulator flow

Related: #1, #2, #3, #4, #5, #7. Do not use closing keywords until Android/live acceptance and attribution are complete.

The Flutter adapter previously had no server implementation. This change supplies its six callable operations, membership rules, single-use expiring invitations, nested transactional persistence, field-level conflict checks, operation replay receipts, collaborative packing/checklists and a labeled discovery fallback. Auth/Firestore/Functions/Storage emulator checks exercise separate clients and denied writes.

Validation: run the exact commands and recorded outcomes in `docs/evidence/jani.md`. Review `docs/firebase/contract.md` before integration. Live provider APIs, live notification delivery, production services and connected Android APK acceptance are outstanding.

Reviewer: `ReddyR1105`. The first implementation commit is published and author-linked to `het1406`: d94363fa14ed9b806bc32fad62d7d50af6ed8e0a. Local Android AVDs boot, but app compilation is blocked by Dart 3.9.2 versus required ^3.13.3 and under 1 GiB free disk. Use the 90-second script's build instructions on a compatible setup. This file is PR-body preparation; the actual PR link is in the evidence ledger.
