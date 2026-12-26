-- Extra limits for a database that already has records.sql. Run once in the
-- Supabase SQL editor. It changes no saved data and can be run again safely.

-- The app only stores PDFs up to 10 MB and PNG or JPEG photos up to 5 MB.
-- Without this a changed app could fill the bucket with any file of any size.
update storage.buckets
set public = false,
    file_size_limit = 10 * 1024 * 1024,
    allowed_mime_types = array['application/pdf', 'image/png', 'image/jpeg']
where id = 'unimate-files';

-- One record may hold at most 2 MB. "not valid" leaves existing rows alone and
-- applies the rule to everything saved from now on.
alter table public.student_records drop constraint if exists student_records_size;
alter table public.student_records add constraint student_records_size
check (octet_length(payload::text) <= 2 * 1024 * 1024 and length(record_id) between 1 and 2500) not valid;

-- Supabase gives new tables more rights than the app needs. TRUNCATE, for
-- example, ignores the row rules.
revoke all on public.student_records from anon, public;
revoke truncate, references, trigger on public.student_records from authenticated;

-- SQL CHECK accepts UNKNOWN. Require a real UID even when the JSON key is absent.
alter table public.student_records drop constraint if exists student_profile_uid;
alter table public.student_records add constraint student_profile_uid
check (kind <> 'students' or (payload->>'uid') is not distinct from owner_id::text) not valid;
