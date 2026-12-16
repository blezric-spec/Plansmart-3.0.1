# PlanSmart AI: setup

1. Put these files in your GitHub repo (replace what is there). Keep the folder structure.
2. Repo secrets (Settings > Secrets and variables > Actions): SUPABASE_URL, SUPABASE_ANON_KEY (already added).
3. Supabase:
   a. SQL editor: run supabase/curriculum/001_curriculum_indicators.sql
   b. Table editor > curriculum_indicators > Import data from CSV: supabase/curriculum/curriculum_all.csv
   c. Edge Functions: deploy generate-plan-v2 (supabase/functions/generate-plan-v2/index.ts)
   d. Edge Function secrets: add GEMINI_API_KEY (your Gemini key). It never goes in the app.
   e. Authentication > Providers > Email: keep enabled. If "Confirm email" is on, new teachers must confirm by email before signing in.
4. GitHub > Actions > Build APK > Run workflow. Download the artifact "PlanSmart-AI-apk", unzip, install app-release.apk.
