# Pet Triage Feature

## How to run it for the first time

After pulling the branch, run:

```bash
cd pata_segura
flutter pub get
dart run build_runner build
```

If there are generated file conflicts, run:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Then run the app normally:

```bash
flutter run
```

Configure the triage Edge Function and GITHUB_MODELS_TOKEN in your own Supabase project as described in the root README. Original shared infrastructure is not included.

## Architecture

The feature is split into three parts:

- **Flutter app** — UI and image upload
- **Supabase Edge Function** — Secure backend that protects the API token
- **GitHub Models API** — Runs the actual image analysis using gpt-4o-mini

## Flow

1. The user opens the Pet Triage screen and either takes a photo or selects one from the gallery.

2. In `triage_screen.dart`, the selected image is read from the device and converted to Base64:

```dart
final bytes = await File(pickedFile.path).readAsBytes();
final base64Image = base64Encode(bytes);
```

3. The app then sends this Base64 image to the Riverpod notifier:

```dart
await ref.read(triageProvider.notifier).analyzeImage(base64Image);
```

4. The notifier calls the repository:

```dart
final repo = ref.read(triageRepositoryProvider);
final result = await repo.analyzePetImage(base64Image);
```

5. The repository calls the Supabase Edge Function named `triage`:

```dart
final response = await _client.functions.invoke(
  'triage',
  body: {'image': base64Image},
);
```

**Important:** The Flutter app does not call GitHub Models directly. It only calls Supabase.

## Why Supabase is used

The GitHub Models token must not be stored inside the Flutter app. If it were stored in Flutter, someone could extract the app and steal the token.

Instead, the token is stored securely in Supabase as a secret:

```
GITHUB_MODELS_TOKEN
```

The Supabase Edge Function reads this secret server-side and uses it to call GitHub Models.

## What the Edge Function does

The Edge Function is located at:

```
supabase/functions/triage/index.ts
```

It receives the Base64 image from Flutter, gets the GitHub token from Supabase secrets, and calls GitHub Models.

The model is defined in the Edge Function:

```typescript
const MODEL = "gpt-4o-mini";
```

The image is sent to the model as:

```typescript
url: `data:image/jpeg;base64,${image}`
```

The function asks the model to return only JSON with this structure:

```json
{
  "severity": "low | medium | high",
  "visible_signs": [],
  "recommendation": "monitor | tele-vet | urgent vet visit",
  "disclaimer": "Preliminary triage only, not a diagnosis."
}
```

The Edge Function then sends that JSON back to the Flutter app.

## What the app displays

The app receives the triage result and displays:

- **Severity level** — Color-coded badge (green/orange/red)
- **Visible signs** — List of observations from the image
- **Recommendation** — Suggested next action
- **Disclaimer** — Important note that this is preliminary only, not a diagnosis

The disclaimer is important because this feature is only a preliminary visual triage tool. It is **not** a veterinary diagnosis.

## Summary

- The app handles image selection and result display
- Supabase protects the API token and acts as the secure backend
- GitHub Models performs the image analysis using gpt-4o-mini
- The user only sees the final triage result in the app