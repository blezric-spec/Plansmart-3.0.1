-- ADDITIVE migration: creates a new table only. Touches no existing data.
create table if not exists public.curriculum_indicators (
  id bigint generated always as identity primary key,
  subject text not null,
  class_level text not null,            -- K1, K2, B1 ... B6
  strand_no int, strand text,
  substrand_no int, substrand text,
  standard_code text, standard text,
  indicator_code text not null,         -- K1, K2, B1 ... B6.1.1.1.1
  indicator text,
  exemplars text,
  competencies text,
  source_page int,
  note text,
  unique (class_level, subject, indicator_code)
);
create index if not exists curriculum_indicators_lookup
  on public.curriculum_indicators (class_level, subject, indicator_code);
alter table public.curriculum_indicators enable row level security;
-- Curriculum is shared reference data: signed-in users can read, nobody can write from the app.
create policy "curriculum readable by signed-in users"
  on public.curriculum_indicators for select to authenticated using (true);
