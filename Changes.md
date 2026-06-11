# Changes

This document summarizes the dark-mode refactor, the "Ver técnica" feature, the P0 bug-fix sweep, the polish + XP overhaul, the follow-up sweep, the new beginner-friendly routine catalogue, the units + descriptions enrichment, plus a code-review of recommendations that were intentionally **not** changed.

---

## Units + descriptions enrichment (latest)

Auditing the 9 routines against the yuhonas/free-exercise-db catalogue revealed that six exercises had no image match: `Burpees`, `Cobra`, `Rodillas altas`, `Saltos de tijera`, `Flexiones de rodillas`, `Abdominales` (this last one was a hyphen mismatch — the catalog uses `sit-up`, not `sit up`). On top of that, the isometric / time-based exercises (planks, side-planks, jumping jacks, high knees, cobra hold) were being displayed and stored as "reps", which was confusing.

### What changed

**Data model** — [`fitaku-admin/scripts/routines_data.mjs`](../fitaku-admin/scripts/routines_data.mjs) every exercise now carries two new fields:
- `unidad: 'reps' | 'segundos'` (defaults to `'reps'` when missing on legacy docs).
- `descripcion: string` — short imperative instructions for the movement, used as a fallback when "Ver Técnica" can't resolve an image and shown alongside the image when it can.

A `D` object near the top of the file holds the 17 unique descriptions so they're written once and reused across rutinas; two helpers `reps(...)` and `seg(...)` produce each exercise entry, keeping the routine bodies compact.

**Dictionary fix** — [`exercise_technique_service.dart`](lib/src/services/exercise_technique_service.dart) `abdominales`/`abdominal` now map to `sit-up` with hyphen, which is how yuhonas spells it. After this fix the catalogue has matches for: Sentadillas, Flexiones, Plancha, Plancha lateral, Crunch, Abdominales, Zancadas, Mountain climbers, Sentadillas con salto, Gato vaca, Puente de glúteos, Dominadas. The remaining five (Burpees, Cobra, Rodillas altas, Saltos de tijera, Flexiones de rodillas) genuinely don't exist in yuhonas — for those the descripcion text is the explanation.

**Flutter UI**:
- [`active_workout_screen.dart`](lib/src/screens/workout/active_workout_screen.dart) — reads `unidad`. The right-hand info card switches between `REPS` (with `Icons.fitness_center`) and `SEG` (with `Icons.timer_outlined`). The Ver-Técnica modal now renders the `descripcion` under the image area as a "CÓMO HACERLO" block, so even when the catalogue has no match the user sees concrete instructions.
- [`routine_preview_screen.dart`](lib/src/screens/workout/routine_preview_screen.dart) — the exercise list subtitle shows `X series x N reps` or `X series x N seg` based on `unidad`.

**Backward compatibility** — both screens default to `unidad = 'reps'` when the field is missing, so legacy routine docs created via the admin panel without the new fields still render correctly.

### Cuenta de unidades

- **Tiempo (segundos):** Plancha (todos los niveles, 20–45 s), Plancha lateral (30 s/lado), Cobra (15–20 s hold), Saltos de tijera (30/45/60 s), Rodillas altas (30/45 s). Total: 11 entradas de las 47 totales.
- **Reps:** los 36 ejercicios restantes (sentadillas, flexiones, abdominales, burpees, zancadas, dominadas, mountain climbers, puente de glúteos, sentadillas con salto, crunch, flexiones de rodillas, gato-vaca).

### Estado en Firestore

Re-sembrado con `node scripts/seed_routines_client.mjs --wipe`. Las 9 rutinas viven en Firestore con los 47 ejercicios actualizados (47/47 con `unidad`, 47/47 con `descripcion`).

### Follow-up tracked

El panel de administración React ([`RoutinesManager.jsx`](../fitaku-admin/src/components/RoutinesManager.jsx)) sigue dando de alta rutinas con el esquema antiguo (`nombre`, `series`, `repeticiones`). El cliente ya tolera la ausencia de `unidad`/`descripcion`, pero cuando se quiera dar a la administradora la capacidad de elegir reps vs segundos y de teclear descripciones, habrá que añadir los dos campos al formulario y al payload. Documentado como follow-up.

---

## Beginner routine catalogue

The Firestore `routines` collection is now sown from a single source file: [`fitaku-admin/scripts/routines_data.mjs`](../fitaku-admin/scripts/routines_data.mjs). It defines **9 rutinas (3 por personaje)** con progresión por niveles 1 → 2 → 3, todas pensadas para usuarios principiantes y sin material extra. Los nombres de ejercicio están alineados con el diccionario Español→Inglés del cliente para que cada uno tenga animación de "Ver Técnica".

| Personaje | Nivel 1 | Nivel 2 | Nivel 3 |
|---|---|---|---|
| **Saitama** (Fuerza) | Iniciación del Héroe (12 min) | Entrenamiento de Saitama (18 min) | Un Solo Puñetazo (25 min) |
| **Sonic** (Cardio) | Corre, Sonic, Corre (10 min) | Intervalos del Erizo Azul (15 min) | Velocidad Supersónica (20 min) |
| **Luffy** (Flex/Calistenia) | Estiramientos de Goma (12 min) | Calistenia Pirata (18 min) | Engranaje del Capitán (22 min) |

**Diseño de progresión por personaje:**
- **Saitama**: fuerza pura con movimientos compuestos básicos (sentadillas, flexiones, abdominales, zancadas, plancha). Sin saltos. Replica la estética simple del "entrenamiento diario" del personaje. Nivel 3 añade burpees.
- **Sonic**: cardio explosivo con saltos de tijera, mountain climbers, rodillas altas, sentadillas con salto y burpees. Diseñado para subir pulsaciones rápido en intervalos.
- **Luffy**: mezcla calistenia y movilidad (gato-vaca, puente de glúteos, cobra, plancha lateral). Niveles 2 y 3 introducen dominadas y burpees para combinar flexibilidad con fuerza funcional.

**Mecanismo de despliegue** — [`fitaku-admin/scripts/seed_routines.mjs`](../fitaku-admin/scripts/seed_routines.mjs) usa `firebase-admin` para sincronizar las 9 rutinas con Firestore. El script es idempotente (cada rutina tiene id fijo) y acepta el flag `--wipe` para borrar antes rutinas previas de los 3 personajes. Lanzar con:

```bash
cd fitaku-admin
npm install
export GOOGLE_APPLICATION_CREDENTIALS="/ruta/al/serviceAccount.json"
npm run seed:routines              # añade / sobrescribe
npm run seed:routines -- --wipe    # borra primero y luego siembra
```

Instrucciones detalladas en [`fitaku-admin/scripts/README.md`](../fitaku-admin/scripts/README.md). El admin panel sigue siendo válido para editar rutinas a mano; el script sólo automatiza el caso "poblar desde cero".

**Mapeo de ejercicios extendido** — [exercise_technique_service.dart](lib/src/services/exercise_technique_service.dart) gana nuevos términos en el diccionario para los ejercicios nuevos del catálogo: `sentadilla(s) con salto` → `jump squat`, `plancha lateral` → `side plank`, `flexiones de rodillas` → `knee push up`, `rodillas altas`/`skipping` → `high knees`, `gato vaca` → `cat`, `cobra`/`estiramiento de cobra` → `cobra`, `superman` → `superman`, `puente` → `glute bridge`.

---

## Follow-up sweep

### 1. Firestore composite-index error in the XP query — fixed

The `_finishWorkout` query for diminishing-returns combined two `==` filters with a `>` filter (`fecha_hora > sevenDaysAgo order by fecha_hora`), which Firestore requires a composite index for. That's the `FAILED_PRECONDITION` you saw in the logs. Restructured the query to use only the two equality predicates (`id_usuario` and `id_rutina`) and filter the date range in memory ([active_workout_screen.dart](lib/src/screens/workout/active_workout_screen.dart)). No index needed; same result.

### 2. Ver técnica card now shows a real thumbnail

`_buildInteractiveThumbnail` was rendering an empty background because every Firestore `gif_url` is empty in your data. It now uses a `FutureBuilder` over `ExerciseTechniqueService.fetchTechniqueImages(nombre)` and displays the *first* yuhonas image as the thumbnail (with the existing darken blend so the "VER TÉCNICA" pill stays readable). A circular play-arrow badge sits center-stack so the card reads as tappable even before the image loads. The first exercise in a routine pays the catalog-download cost; the rest are instant (service cache).

### 3. Workout history shows the actual routine name, not the Firestore ID

`_finishWorkout` now reads `nombre` from the routine doc (falling back to `widget.routineName`) and writes it as `nombre_rutina` on the workout_logs entry. [stats_screen.dart](lib/src/screens/stats/stats_screen.dart) reads `nombre_rutina` first and falls back to `id_rutina` for legacy logs so old records still render readable text. New logs going forward will show e.g. "Rutina de Saitama" instead of `rutina_saitama_01`.

### 4. Register screen: inline validation on blur

Converted [register_screen.dart](lib/src/screens/auth/register_screen.dart) to a `Form` of `TextFormField`s with `AutovalidateMode.onUnfocus` — validation fires as soon as you leave a field (red border + message under it). Rules:

| Field | Rule |
|---|---|
| Nombre | Required |
| Correo | Required; standard `local@domain.tld` regex |
| Contraseña | Required; ≥ 8 chars; at least one uppercase, one lowercase, one digit |
| Confirmar | Required; must match the password field exactly |

The submit button no longer fires the network call until `formKey.currentState!.validate()` passes. Firebase Auth errors (already-in-use email, invalid format, etc.) still surface as before.

### 5. Settings — Acerca de

New screen [`about_screen.dart`](lib/src/screens/settings/about_screen.dart): app icon, name, version, three info sections (qué es Fitaku · cómo funciona la experiencia · privacidad), and a year-aware copyright line. New "Acerca de" ListTile in Settings opens it.

### 6. Settings — Eliminar cuenta

New "Eliminar cuenta" entry in [settings_screen.dart](lib/src/screens/settings/settings_screen.dart) (under a new "CUENTA" section, in red). Tapping it:
1. Shows a confirmation dialog explaining the action is permanent.
2. Deletes the user's `affinities` subcollection, the `users/{uid}` doc, and every `workout_logs` doc with their `id_usuario`.
3. Calls `currentUser.delete()` on Firebase Auth.
4. Navigates back to the Login screen with the full stack cleared.

If Firebase returns `requires-recent-login` (sign-in older than ~5 min), the flow prompts for the password, calls `reauthenticateWithCredential`, then retries the delete. Other FirebaseAuth errors are shown via SnackBar with the underlying message.

---

## Polish + XP overhaul

### 1. Técnica images: no longer cropped

`_AlternatingTechniqueAnimation` ([active_workout_screen.dart](lib/src/screens/workout/active_workout_screen.dart)) now uses `BoxFit.contain` instead of `BoxFit.cover` and the surrounding container has a 12 px inner padding. Result: the start/end position frames are shown in full (with breathing room) instead of being clipped at the edges.

### 2. Heatmap calendar: European week (Monday-first)

The `flutter_heatmap_calendar: ^1.0.5` package is hardcoded to Sunday-first (its `WEEK_LABEL` is `['', 'Sun', 'Mon', ...]` and the grid layout has no `startingDayOfWeek` knob). Dropped the package entirely and replaced it with a small custom widget `_MondayHeatmapCalendar` inside [heatmap_calendar_widget.dart](lib/src/screens/stats/heatmap_calendar_widget.dart):

- 7-column grid starting on Monday, with Spanish day-letter headers (`L M X J V S D`).
- Spanish month labels (`Enero`, `Febrero`, …).
- Day cells fill with green opacity scaled to the workout count for the month; empty days use `colorScheme.surfaceContainerHighest` so the calendar reads correctly in both light and dark mode.
- Today's cell gets a 2 px primary-color border.
- Click handler shows a SnackBar with the date in **European format DD/MM/YYYY** and either the workout count or "Día de descanso" — and the previous SnackBar is now hidden before showing the new one, so consecutive day-taps update immediately.
- Prev/next-month arrows in the header.

[pubspec.yaml](pubspec.yaml) updated to remove the now-unused `flutter_heatmap_calendar` dependency.

### 3. Emojis → vector icons (inline UI only)

Replaced the three hardcoded UI emojis with Material icons (Firestore-stored character icons left untouched — they require a separate data-migration follow-up):

- [home_screen.dart:345](lib/src/screens/home/home_screen.dart:345) — streak `'🔥'` → `Icon(Icons.local_fire_department, color: Colors.orange.shade800, size: 18)`.
- [active_workout_screen.dart](lib/src/screens/workout/active_workout_screen.dart) — old level-up dialog title `'¡NIVEL AUMENTADO! 🎉'` → `Row` with `Icon(Icons.celebration)` + text. The dialog itself was retired (see XP section below) — the new results screen also uses an `Icon(Icons.celebration)` in its level-up banner.
- [onboarding_screen.dart](lib/src/screens/auth/onboarding_screen.dart) — character selector avatars: `👊` → `Icons.fitness_center` (red, Saitama/Fuerza), `⚡` → `Icons.bolt` (blue, Sonic/Cardio), `👒` → `Icons.self_improvement` (green, Luffy/Flex).

### 4. XP algorithm overhaul + Results screen

New file: [`lib/src/services/xp_calculator.dart`](lib/src/services/xp_calculator.dart) — pure-function calculator returning an `XpBreakdown` (every component is exposed, not just the total):

| Component | Value |
|---|---|
| **Base** | +30 XP |
| **Tiempo** | +2 XP per completed minute, capped at +40 (≈ 20 min) |
| **Racha** | +2 XP per current-streak day, capped at +30 (≈ 15 days) |
| **Primer del día** | +20 XP if `lastWorkoutDate != today`, else 0 |
| **Repetición** | -5 XP per completion of this *same routine* in the last 7 days, capped at -25 |
| **Mínimo** | Final result clamped to ≥ 5 XP |

New file: [`lib/src/screens/workout/workout_results_screen.dart`](lib/src/screens/workout/workout_results_screen.dart) — the new post-workout screen that replaces the old "+50 XP" SnackBar / dialog flow:

- Big `+N` total XP.
- Per-line breakdown with icons & colors per component (only shows the first-of-day row and the repetition row when they apply).
- Inline level-up banner (atleta + maestría) when applicable.
- "CONTINUAR" button returns to the home stack (`Navigator.popUntil(...first)`).

Wired into [`_finishWorkout`](lib/src/screens/workout/active_workout_screen.dart):
1. Query `workout_logs` for `id_usuario == uid && id_rutina == thisRoutine && fecha_hora > now-7d` to get `recentSameRoutineCount` for the repetition penalty.
2. Compute streak + first-of-day from `lastWorkoutDate` (same logic from the prior P0 sweep, now also feeds the calculator).
3. Call `XpCalculator.calculate(...)`, persist totals, navigate via `Navigator.pushReplacement` to `WorkoutResultsScreen` with the breakdown + level-up info. The old `_showLevelUpDialog()` method was removed (level-up state is now displayed inside the results screen).

### Profile picture upload — still failing on your device?

The platform permissions and currentUser guard from the last PR are already in place. The Android logs you shared are emulator-side Google Play Services noise (Phenotype.API / ProviderInstaller warnings — present on every stock emulator); they are **not** the upload error.

If the upload still fails after a fresh install, the most likely cause is **Firebase Storage Security Rules** denying writes. Open the Firebase Console → Storage → Rules and confirm something like:

```text
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /profile_pictures/{userId}.jpg {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

Reproduce the upload and read the actual SnackBar text the app now shows ("Error al subir la imagen: \<message\>"). The `<message>` will tell you whether it's `permission-denied`, `unauthorized`, `network-request-failed`, etc. — share that and I can pinpoint the cause.

---

## P0 bug-fix sweep

Five reported bugs, fixed together. Every other item in the user's larger request list is captured under **Tracked follow-ups** below — none are silently dropped.

### 1. Técnica: switched data source (the ExerciseDB mirror was paywalled)

The previous mirror (`exercisedb-api.vercel.app`) now returns **HTTP 402 Payment Required**, which is why every exercise was showing "Técnica no disponible". Switched [`lib/src/services/exercise_technique_service.dart`](lib/src/services/exercise_technique_service.dart) to the **yuhonas/free-exercise-db** catalog on GitHub raw (~870 exercises, 2 static JPGs per exercise — start + end position; no API key, no quota).

- Public method renamed: `fetchGifUrl(...)` → `fetchTechniqueImages(...) : Future<List<String>>` (returns 0, 1, or 2 fully-qualified URLs).
- Catalog (~2 MB JSON) fetched once on first lookup and cached for the session.
- Same Spanish→English map + accent stripping as before.
- 8-second timeout; cache misses (network failure or no match) cached as `[]`.

In [`active_workout_screen.dart`](lib/src/screens/workout/active_workout_screen.dart), the `_showExerciseTutorial` bottom sheet now hands the URL list to a new private widget `_AlternatingTechniqueAnimation` (added at the bottom of the file) that **cross-fades between the start and end position images every 700 ms** to simulate a GIF-like animation. `Timer` is cancelled in `dispose()`; images are `precacheImage`'d on first build to avoid flicker.

### 2. Profile photo upload: platform permissions + visible errors

Root cause: missing platform permission declarations. Fixed:

- [`ios/Runner/Info.plist`](ios/Runner/Info.plist) — added `NSPhotoLibraryUsageDescription` and `NSCameraUsageDescription`.
- [`android/app/src/main/AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml) — added `INTERNET`, `READ_MEDIA_IMAGES` (Android 13+), and `READ_EXTERNAL_STORAGE` scoped to `maxSdkVersion="32"`.
- [`home_screen.dart` `_uploadProfilePicture`](lib/src/screens/home/home_screen.dart): added a `currentUser` null guard up front; tracked whether the loading dialog was shown so we only pop it once; replaced the silent generic `'Error al subir la imagen'` with `'Error al subir la imagen: $e'` and a `debugPrint` so the real FirebaseException surfaces instead of being swallowed.

### 3. Streak: consecutive training days, not workout count

Previously `currentStreak` just incremented every workout (`rachaActual + 1`). Now [`active_workout_screen.dart` `_finishWorkout`](lib/src/screens/workout/active_workout_screen.dart) reads a new `lastWorkoutDate` field (ISO `yyyy-MM-dd` string) from the user doc and applies:

- No prior workout → streak = 1.
- Already trained today → streak unchanged.
- Last workout was yesterday → streak + 1.
- Gap > 1 day → streak resets to 1.

Then writes `currentStreak` and `lastWorkoutDate` atomically. No data migration needed — missing field is treated as "no prior workout".

### 4. Stats screen tabs: visible in light mode

The TabBar in [`stats_screen.dart`](lib/src/screens/stats/stats_screen.dart) lost its `labelColor` / `unselectedLabelColor` in the prior theme refactor, leaving the "Atributos" / "Constancia" icons + text dark on a light AppBar. Restored with theme-aware values: selected = `colorScheme.primary` (blue), unselected = `colorScheme.onSurfaceVariant` (muted grey). The green indicator strip stays. Works correctly in both modes.

### 5. Level-up dialog firing every workout

Diagnosis: with `xpGanada = 50` and an affinity per-level threshold of `/ 50`, every workout crossed a threshold so the dialog always fired. Aligned the affinity threshold to `/ 100` (matching global) in [`active_workout_screen.dart:120`](lib/src/screens/workout/active_workout_screen.dart:120). Affinity now levels up every 2 workouts (legitimate threshold crossing) instead of every single one. **This is a minimal fix**; the full XP overhaul (variable XP, diminishing returns, first-of-day bonus, time/streak factors) is tracked below.

---

## Tracked follow-ups (from the user's request, deferred to separate PRs)

Each item below is intentionally not addressed in this PR. The goal is to keep this PR a focused bug-fix sweep; bundling all 15+ items would be unsafe to review.

- **XP algorithm overhaul** — results screen with XP earned; diminishing returns for repeated routines; first-of-day bonus; streak + workout-duration as XP factors. *Needs design before code.*
- **Rest timer between exercises** in `active_workout_screen.dart`. *New UX flow.*
- **Register screen**: convert fields to a `Form` of `TextFormField`s with on-blur validation (red borders), require min 8 chars + upper/lower/digit for passwords.
- **Onboarding**: replace raw `double.parse` / `int.parse` ([onboarding_screen.dart:51-52](lib/src/screens/auth/onboarding_screen.dart:51)) with `validator:` on a `TextFormField`; show a specific "Solo números" error when letters are typed; range-validate weight (e.g. 30–300 kg) and height (e.g. 100–250 cm); add a base level field.
- **Settings**: implement "Acerca de" screen; implement account deletion (Firestore delete + `currentUser.delete()` + sign-out).
- **Replace emojis with vector images** — touches many widgets; needs asset work.
- **Login screen**: improve FITAKU logo (asset work).
- **Character catalog** ([`character_catalog_screen.dart`](lib/src/screens/workout/character_catalog_screen.dart)): allow description to fit fully in the card (remove `maxLines: 2` and use `Wrap` or full-height card); show current XP level for the character; add real character images (asset work); seed more routines in Firestore.
- **Stats — graph tab**: milestone counter (e.g. "5 attribute level-ups").
- **Heatmap calendar** ([`heatmap_calendar_widget.dart`](lib/src/screens/stats/heatmap_calendar_widget.dart)): on day click, query `workout_logs` for that date and show the routine name(s) in the toast instead of just the count; format the date as DD/MM/YYYY; explore alternatives to `SnackBar` for immediate display (e.g. inline panel that updates `setState`).
- **Home screen** — user listed "HOME" without a sub-bullet; no specific change identified, treating as already-addressed by prior dashboard refactor.

---

## "Ver técnica" feature (initial — **superseded by P0 sweep section 1 above**)

> The ExerciseDB mirror referenced in this section now returns HTTP 402. The service has been rewritten to use yuhonas/free-exercise-db with `fetchTechniqueImages(...) → List<String>`. See **P0 sweep §1** for the current state. The notes below are kept for history.

Tapping the **VER TÉCNICA** pill in the active-workout screen now fetches an animated GIF of the movement from the **ExerciseDB public mirror** and plays it in the bottom-sheet modal. Previously the modal just rendered the literal text `'WIP'` because Firestore exercise docs don't populate `gif_url`.

**API used:** `https://exercisedb-api.vercel.app/api/v1` — a community-hosted free instance of ExerciseDB. No API key, no quota. **Caveat:** it has no SLA; if the mirror goes offline the modal degrades gracefully to the placeholder (no crash, no broken state). The endpoint is centralized in the `_baseUrl` constant in `lib/src/services/exercise_technique_service.dart`, so switching to a different mirror is a one-line change.

**New file:** `lib/src/services/exercise_technique_service.dart`
- Static `ExerciseTechniqueService.fetchGifUrl(spanishName)` → `Future<String?>`.
- Spanish→English name map (`_spanishToEnglish`) covering ~30 common exercises (sentadilla→squat, flexiones→push up, plancha→plank, burpees→burpee, dominadas→pull up, zancadas→lunge, abdominales→sit up, peso muerto→deadlift, press banca→bench press, curl de biceps→biceps curl, etc.).
- Accent stripping (á/é/í/ó/ú/ñ) before lookup, so capitalization or diacritics in Firestore don't break matching.
- In-memory cache `Map<String, String?>` keyed by the normalized English term — `null` is also cached so repeated misses don't hammer the network.
- 5-second timeout per request; any error (timeout, non-200, parse failure, no results) is caught and cached as a miss.

**To extend the map:** add an entry to `_spanishToEnglish` in `lib/src/services/exercise_technique_service.dart`. No other code needs to change.

**UI changes** in `lib/src/screens/workout/active_workout_screen.dart`:
- `_showExerciseTutorial()` now uses a `FutureBuilder<String?>`. If Firestore already provides `gif_url`, that URL is used directly (preserves the existing override path). Otherwise the service is called; while pending, a spinner is shown; on null/error, the placeholder is shown.
- The bottom-sheet's background switched from hardcoded `Colors.white` to `Theme.of(context).colorScheme.surface`, and the GIF container from `Colors.grey.shade100` to `colorScheme.surfaceContainerHighest`, so the modal also looks right in dark mode.
- `_buildImagePlaceholder()` no longer renders the literal `'WIP'` text. It now shows a `Icons.videocam_off_outlined` icon plus `'Técnica no disponible'` in `onSurfaceVariant`. Container colors are theme-aware.

**New dependency:** `http: ^1.2.0` (added to [pubspec.yaml](pubspec.yaml)).

**Follow-up (not done in this pass):** once a GIF URL is resolved for an exercise, we could write it back to the Firestore exercise document's `gif_url` field so future loads skip the API call entirely. Tracked as a candidate optimization — would need write permission on routine docs.

---

## Section A — Changes applied

### 1. Theming foundation

**`lib/main.dart`** — replaced the 3-line theme stub with two real Material 3 themes (`_buildLightTheme()` / `_buildDarkTheme()`).

Both themes now define:
- `colorScheme` seeded from `Colors.blue` (correct `brightness` per theme)
- `cardTheme` — `elevation: 0`, rounded 16 px, `surfaceTintColor: Colors.transparent` (no M3 tint bleed)
- `appBarTheme` — flat surface, transparent tint
- `dividerTheme` — outline-variant color
- `listTileTheme` — icon color tied to the scheme

Dark mode specifically uses:
- `scaffoldBackgroundColor: Color(0xFF121212)` (Material spec, not pure black)
- Card and AppBar surface `Color(0xFF1E1E1E)` — lifts cards visually above the scaffold

Default `themeNotifier` initial value changed from `ThemeMode.light` → `ThemeMode.system`, so the app respects the OS setting on first launch. The Settings switch still overrides it once the user touches it.

### 2. Dashboard fix

**`lib/src/screens/home/home_screen.dart`**
- **Avatar / name spacing**: inserted `const SizedBox(width: 20)` between the `CircleAvatar` and the `Expanded` in the profile card `Row`.
- **Profile card surface**: `Colors.white` → `Theme.of(context).colorScheme.surface`.
- **Profile card shadow**: opacity now depends on `theme.brightness` (`0.4` in dark, `0.06` in light) so the dark-mode shadow registers as separation, not a black bloom.
- **`Atleta` label**: `Colors.grey` → `colorScheme.onSurfaceVariant`.
- **`NIVEL GLOBAL` label**: `Colors.blueGrey` → `colorScheme.onSurfaceVariant`.
- **Divider**: hardcoded `Color(0xFFF0F0F0)` → `theme.dividerColor`.
- **XP progress bar bg**: `Colors.grey.shade200` → `colorScheme.surfaceContainerHighest`.
- **AppBar**: removed hardcoded `backgroundColor: Colors.blueGrey[900]` / `foregroundColor: Colors.white`. Now inherits from global `AppBarTheme`.
- **Mastery bar cards** (`_buildMasteryBar`): same treatment — surface, shadow, "Progreso" label, and inner progress bar bg are all theme-aware. Added a `BuildContext context` parameter and updated the single caller.

### 3. Card/AppBar refactor across workout & stats

For each file, the same pattern: remove hardcoded `Colors.blueGrey[900]` AppBar bg, drop `color: Colors.white` from cards (so global `CardTheme` takes over), and use `surfaceContainerHighest` for the "locked" / "disabled" surface variants.

- `lib/src/screens/workout/character_catalog_screen.dart` — AppBar, card border, description text, chevron icon all theme-aware.
- `lib/src/screens/workout/character_detail_screen.dart` — AppBar; affinity Card switched to flat with outline border; locked-routine cards use `colorScheme.surfaceContainerHighest` instead of `Colors.grey.shade100`; lock icon and disabled-routine text use `onSurfaceVariant`; "Aún no hay rutinas" empty-state color theme-aware.
- `lib/src/screens/workout/routine_preview_screen.dart` — AppBar; header strip uses `surfaceContainerHighest`; exercise list cards flat with outline; avatar uses `colorScheme.primary` / `onPrimary` instead of hardcoded blueGrey/white.
- `lib/src/screens/workout/active_workout_screen.dart` — AppBar uses theme surface; abandon icon uses `onSurfaceVariant`; progress bar bg theme-aware; "EJERCICIO X DE N" pill and exercise-name text use theme colors; `_buildInfoCard` Container uses `colorScheme.surface` with brightness-aware shadow, value text uses `colorScheme.onSurface`, title text uses `onSurfaceVariant`.
- `lib/src/screens/stats/stats_screen.dart` — AppBar inherits global theme; TabBar `labelColor`/`unselectedLabelColor` removed so M3 defaults apply (still has green indicator); empty-state text uses `onSurfaceVariant`; log cards switched to flat with outline border; XP text becomes `purpleAccent.shade100` on dark for legibility.

### 4. Settings

**`lib/src/screens/settings/settings_screen.dart`**
- `APARIENCIA` section label: `Colors.grey` → `Theme.of(context).colorScheme.onSurfaceVariant`.

### 5. What was intentionally **not** changed

- **Brand accents kept**: `Colors.blue` highlights, archetype colors (red/blue/green/orange), streak orange chip, level-up amber. These read fine on both modes and are the app's identity.
- **Auth screens** (`login`, `register`, `onboarding`, `forgot_password`) — still have hardcoded colors. Out of scope per the agreed "focused fix"; documented as follow-up below.
- **Chart widgets** (`radar_chart_widget.dart`, `heatmap_calendar_widget.dart`) — hardcoded colors stay; chart legibility on dark would require its own pass.

---

## Section B — Code review (recommended follow-ups, not yet changed)

These are issues a senior Flutter dev would flag. Intentionally left alone to keep this PR a single-concern UI change; each is a candidate for its own PR.

### High severity

| # | File / line | Issue |
|---|---|---|
| 1 | `lib/src/screens/auth/register_screen.dart:43` | `userCredential.user!.uid` — force-unwrap crashes if Firebase returns null (e.g. weak-password rejected after creation). Use `?.uid` and short-circuit. |
| 2 | `lib/src/screens/auth/onboarding_screen.dart:51-52` | `double.parse()` / `int.parse()` on user input with no try/catch. Malformed weight/height/age strings throw `FormatException`. Switch to `tryParse` and surface a validation error. |
| 3 | `lib/src/screens/home/home_screen.dart:620` | `FirebaseAuth.instance.currentUser!.uid` during photo upload — crashes if the user logs out mid-upload. Capture the uid once at the start of the async flow and guard nulls. |
| 4 | `lib/src/screens/workout/active_workout_screen.dart:184` | `widget.exercises[_currentIndex] as Map<String, dynamic>` — unsafe cast; if Firestore returns an unexpected shape (e.g. List<dynamic>), the screen crashes. Validate at the source. |
| 5 | `lib/src/screens/auth/login_screen.dart:43` | `Random().nextInt(totalFrases)` for quote loading: two reads of the collection size are not atomic. If the collection shrinks between calls the index can be out of range. Read once, then index. |

### Medium severity

| # | File / line | Issue |
|---|---|---|
| 6 | `lib/src/screens/home/home_screen.dart:69` | A `StreamBuilder` per character row → O(n) live Firestore listeners on a single screen. Aggregate affinities in one query or cache them in the user document. |
| 7 | `lib/src/screens/stats/stats_screen.dart:69` | `StreamBuilder` handles `connectionState.waiting` and `!hasData` but not `snapshot.hasError`. Users silently see "no data" when the query in fact errored. |
| 8 | `lib/src/screens/workout/active_workout_screen.dart:93,116,119` | `int xpGanada = 50` is a magic number (with a literal `TODO`). Global level threshold is `xp / 100` but affinity uses `/ 50` — undocumented and inconsistent. Centralize in a `ProgressionService`. |
| 9 | 3 files | `_getColorPorArquetipo` is duplicated in `home_screen.dart`, `character_catalog_screen.dart`, `character_detail_screen.dart`. Extract to `lib/src/utils/archetype.dart`. |
| 10 | `lib/src/screens/auth/onboarding_screen.dart:81` | `catch (e)` shows raw exception text in a SnackBar. Replace with a user-friendly message and log the raw error. |

### Performance / UX

| # | File / line | Issue |
|---|---|---|
| 11 | `lib/src/screens/workout/active_workout_screen.dart:345` | `Image.network` for exercise GIFs has no timeout, no error builder, no caching. Add `cached_network_image` or at least an `errorBuilder` + `loadingBuilder`. |
| 12 | `lib/src/screens/workout/rest_timer_sheet.dart:32` | `Navigator.pop(context)` called from inside a `setState` callback when the timer hits zero. If the user has navigated meanwhile, the wrong route gets popped. Capture the navigator before the timer starts and check `mounted`. |
| 13 | Auth screens | Hardcoded colors (mostly `Colors.blueGrey`, `Colors.grey`, `Colors.blue.withOpacity`) not addressed here; the auth flow looks washed-out in dark mode. Track as a follow-up theming PR. |

### Architecture / maintainability

| # | File / line | Issue |
|---|---|---|
| 14 | `lib/src/screens/auth/login_screen.dart:33-56` | Business logic (random-quote fetching) lives in `initState` of a stateful widget. Move to a `QuotesService` / repository. |
| 15 | `lib/src/screens/workout/active_workout_screen.dart:88-172` | XP math + level-up logic + Firestore writes + UI updates all mixed in `_finishWorkout`. Extract progression to a `ProgressionService.completeWorkout(...)` returning a result struct. |
| 16 | `lib/src/screens/stats/stats_screen.dart:87` | `logs.sort(...)` runs on every rebuild. Sort in the Firestore query (`orderBy('fecha_hora', descending: true)`) instead. |
| 17 | `lib/src/models/user_model.dart` | No `fromMap()` / `toMap()` factory — every screen does ad-hoc `int.tryParse(userData['totalXp']?.toString())`. Centralize. |
| 18 | `lib/src/screens/home/home_screen.dart` | All widget methods (`_buildUserProfileCard`, `_buildMasteryBar`, `_buildInfoCard`) are instance methods returning widget trees; consider extracting to small `StatelessWidget` classes with `const` constructors so the framework can skip rebuilds. |
| 19 | App-wide | No `ThemeMode` persistence — the user's choice is lost on app restart (only the `ValueNotifier` holds it). Persist with `shared_preferences`. |
| 20 | App-wide | No central design tokens. Spacing (`24`, `16`, `12`) is repeated as magic numbers. A simple `spacing.dart` (`const xs = 4; const sm = 8; const md = 16;`) would help consistency. |
