# Build configuration

The app takes its Supabase settings at compile time from `--dart-define` values,
usually supplied through one of the JSON files in this folder. Nothing is
hardcoded: `lib/core/env.dart` has no default project URL and no default key, and
a build without them stops at startup instead of quietly pointing at a
development project.

## Keys

| Key | What it is |
| --- | --- |
| `SUPABASE_URL` | Project URL, `https://<project-ref>.supabase.co` |
| `SUPABASE_ANON_KEY` | Publishable (anon) key. Public by design; the service role key never belongs in a build. |
| `FLAVOR` | `dev` or `prod`. Defaults to `dev`. |
| `DEV_BYPASS_PHONE`, `DEV_BYPASS_EMAIL`, `DEV_BYPASS_PASSWORD` | Optional test account for debug runs. Empty means off. A release build that carries any of them refuses to start. |

Both required values come from the Supabase dashboard: **Project settings -> API**.
`SUPABASE_URL` is the project URL and `SUPABASE_ANON_KEY` is the publishable key.

## Local development

```bash
cp env/dev.example.json env/dev.json
# then put the development project URL and key in env/dev.json
flutter run --dart-define-from-file=env/dev.json
```

`env/dev.json` is gitignored, so the URL and key never reach the repository. That
file is the only place they belong - not in `lib/core/env.dart`, not in any other
source file.

## Release

```bash
flutter build appbundle --dart-define-from-file=env/prod.json
```

with `env/prod.json` (also gitignored) carrying the production URL and key and
`"FLAVOR": "prod"`. `env/prod.example.json` is the template.

## Without the values

Every build, debug or release, stops at startup with a message that names what is
missing, for example:

```
إعدادات Supabase ناقصة: SUPABASE_URL و SUPABASE_ANON_KEY. مفيش عنوان مشروع ولا
مفتاح افتراضي في الكود، فالتطبيق مش هيقوم من غيرهم. ابعتهم مع البناء:
flutter build appbundle --dart-define-from-file=env/prod.json — وللتطوير المحلي:
flutter run --dart-define-from-file=env/dev.json (شوف env/README.md و
env/dev.example.json).
```

Only the missing ones are named, so a half-filled file says exactly what is left.

## Files

| File | Committed | What it is |
| --- | --- | --- |
| `env/dev.example.json` | yes | Template for local development. Empty on purpose. |
| `env/dev.ci.json` | yes | Placeholder values the CI build uses. Not a real project. |
| `env/prod.example.json` | yes | Template for a release build. Empty on purpose. |
| `env/dev.json`, `env/prod.json` | no | Your real values. Gitignored. |
