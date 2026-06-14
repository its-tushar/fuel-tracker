# fuel-tracker

## Supabase setup

1. Open your Supabase project SQL editor and run `supabase/schema.sql`.
2. Find your project URL and publishable key in Supabase project settings.
3. Run the app with those values:

```sh
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://your-project-ref.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=your-publishable-key
```

Existing local fuel logs and service records are assigned stable IDs locally,
then uploaded to the signed-in Supabase account during the first sync.
