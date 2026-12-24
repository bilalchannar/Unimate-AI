create table public.student_records (
 owner_id uuid not null default auth.uid() references auth.users on delete cascade,
 kind text not null check(kind in ('students','courses','attendance','planner_tasks','resources','academic_records','saved_notes','saved_summaries','quizzes','quiz_attempts','study_plans')),
 record_id text not null,
 payload jsonb not null check(jsonb_typeof(payload)='object'),
 primary key(owner_id,kind,record_id),
 check(kind <> 'students' or (record_id=owner_id::text and payload->>'uid'=owner_id::text))
);
alter table public.student_records enable row level security;
revoke all on public.student_records from anon, public;
grant select,insert,update,delete on public.student_records to authenticated;
create policy own_records on public.student_records for all to authenticated using(owner_id=(select auth.uid())) with check(owner_id=(select auth.uid()));
create unique index course_code_per_student on public.student_records(owner_id,upper(payload->>'courseCode')) where kind='courses';
create or replace function public.merge_student_record(student uuid,category text,identifier text,changes jsonb) returns void language sql security invoker set search_path='' as $$
insert into public.student_records as r(owner_id,kind,record_id,payload) values(student,category,identifier,changes) on conflict(owner_id,kind,record_id) do update set payload=r.payload||excluded.payload;
$$;
revoke execute on function public.merge_student_record from public,anon;
grant execute on function public.merge_student_record to authenticated;
create or replace function public.new_student() returns trigger language plpgsql security definer set search_path='' as $$
begin
insert into public.student_records(owner_id,kind,record_id,payload) values(new.id,'students',new.id::text,jsonb_build_object('uid',new.id,'email',new.email,'fullName',new.raw_user_meta_data->>'full_name','university',new.raw_user_meta_data->>'university','degreeProgram',new.raw_user_meta_data->>'degreeProgram','currentSemester',new.raw_user_meta_data->>'currentSemester','profileCompleted',false,'createdAt',now()));
return new;
end; $$;
revoke execute on function public.new_student from public,anon,authenticated;
create trigger unimate_profile after insert on auth.users for each row execute function public.new_student();
insert into storage.buckets(id,name,public) values ('unimate-files','unimate-files',false) on conflict(id) do nothing;
create policy unimate_files_owner on storage.objects for all to authenticated using (bucket_id='unimate-files' and (storage.foldername(name))[1]=auth.uid()::text) with check (bucket_id='unimate-files' and (storage.foldername(name))[1]=auth.uid()::text);
