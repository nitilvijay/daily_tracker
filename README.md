# Daily Tracker

Offline-first mobile Flutter app for tracking daily tasks from freeform text and voice, with LLM parsing into structured task entries.

## Features

- Text composer and voice capture (`speech_to_text`)
- Direct on-device app-to-Gemini parse flow (no backend required)
- Local persistence via Hive
- Offline queue for pending parse requests
- Daily / Weekly / Monthly views
- Category totals for weekly and monthly windows

## Setup (FVM)

1. Create env file:

```bash
cp .env.example .env
```

2. Set values in `.env`:

```env
GEMINI_API_KEY=your_key_here
GEMINI_PARSE_ENDPOINT=https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent
```

3. Run:

```bash
fvm flutter pub get
fvm flutter run
```

## Test & Quality

```bash
fvm flutter analyze
fvm flutter test --coverage
fvm dart format --set-exit-if-changed .
```

## LLM Configuration

- API key is read in this order:
  1. secure storage (`LlmService.saveApiKey`)
  2. `.env` value `GEMINI_API_KEY`
- Endpoint comes from `.env` key `GEMINI_PARSE_ENDPOINT`.
- Service calls Gemini `generateContent` and requests JSON-only output.

## Project Structure

- `lib/models/task.dart`
- `lib/services/*`
- `lib/state/providers.dart`
- `lib/screens/*`
- `lib/widgets/*`
- `.github/workflows/ci.yml`
