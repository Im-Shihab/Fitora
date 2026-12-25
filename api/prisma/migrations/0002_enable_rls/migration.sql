-- Supabase exposes the public schema through its Data API. RLS with no policies
-- blocks anon/authenticated clients. Prisma connects as the table owner and is not affected.
-- Any NEW table needs the same line in its own migration.
DO $$
DECLARE t text;
BEGIN
  FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'public'
  LOOP EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t); END LOOP;
END $$;
