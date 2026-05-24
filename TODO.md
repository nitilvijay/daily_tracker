# Daily Tracker TODOs

## High-Level Implementation Steps

- [x] 1. Define project architecture, package choices, and app modules.
- [x] 2. Implement domain model (`TrackerTask`) with validation and serialization.
- [x] 3. Implement local persistence (Hive) and queue storage for offline parsing.
- [x] 4. Implement LLM service contract (request/response, validation, fallback parser).
- [x] 5. Implement icon mapping/cache service.
- [x] 6. Implement voice capture service (`speech_to_text`) with permissions and transcript flow.
- [x] 7. Build mobile-first UI (composer + daily/weekly/monthly views + totals).
- [x] 8. Wire offline queue processing and connectivity-aware sync behavior.
- [x] 9. Add tests (unit/widget) and CI workflow (`fvm flutter analyze`, `fvm flutter test`).

## Notes

- LLM is integrated directly from app via API key loaded from secure storage at runtime.
- Voice is fully wired for Android/iOS using `speech_to_text`.
- Editing/deleting remains minimal for MVP.
