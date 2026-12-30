-- Optional compatibility for a fresh, dedicated synthetic-data demo.
-- Run after database/pet.sql and create_pet_telemetry.sql.
-- Not a production device ownership scheme.
alter table public.pet_telemetry enable row level security;
revoke all on public.pet_telemetry from anon;
revoke all on public.pet_telemetry from authenticated;
grant select on public.pet_telemetry to authenticated;

create policy "Demo pet owner can read matching synthetic telemetry"
on public.pet_telemetry
for select to authenticated
using (
  exists (
    select 1 from public.pets p
    where p.owner_id = auth.uid()
      and p.telemetry_dog_id = pet_telemetry.pet_id
  )
);

create view public.dog_telemetry
with (security_invoker = true)
as
select
  id,
  pet_id as dog_id,
  received_at as created_at,
  to_timestamp(source_timestamp) as event_timestamp,
  heart_rate_bpm as heart_rate,
  temperature_c as temperature,
  state as activity,
  activity_level,
  weight_kg as weight
from public.pet_telemetry;

revoke all on public.dog_telemetry from anon;
revoke all on public.dog_telemetry from authenticated;
grant select on public.dog_telemetry to authenticated;
grant select on public.dog_telemetry to service_role;
