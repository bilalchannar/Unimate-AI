// Runs records.sql and hardening.sql in a PostgreSQL inside Node and checks who
// can reach what. It never connects to the real project.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { PGlite } = require('@electric-sql/pglite');

const ali = '11111111-1111-4111-8111-111111111111';
const sara = '22222222-2222-4222-8222-222222222222';
const read = (name) => fs.readFileSync(path.join(__dirname, '..', name), 'utf8');

// The parts of Supabase that the rules build on, with its generous default rights.
const supabase = `
create role anon; create role authenticated;
create schema auth; create schema storage;
grant usage on schema public, auth, storage to anon, authenticated;
alter default privileges in schema public grant all on tables to anon, authenticated;
create table auth.users (id uuid primary key, email text, raw_user_meta_data jsonb default '{}');
create function auth.uid() returns uuid language sql stable
  as $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
create table storage.buckets (id text primary key, name text, public boolean,
  file_size_limit bigint, allowed_mime_types text[]);
create table storage.objects (id serial primary key, bucket_id text references storage.buckets, name text);
alter table storage.objects enable row level security;
grant all on storage.objects to anon, authenticated;
grant usage on sequence storage.objects_id_seq to anon, authenticated;
create function storage.foldername(name text) returns text[] language sql immutable
  as $$ select (string_to_array(name, '/'))[1:array_length(string_to_array(name, '/'), 1) - 1] $$;
`;

async function main() {
  const db = new PGlite();
  // Runs one statement the way the API does for a student, or for nobody.
  const as = (user, sql, values = []) => db.transaction(async (tx) => {
    await tx.query("select set_config('request.jwt.claim.sub', $1, true)", [user ?? '']);
    await tx.exec(`set local role ${user ? 'authenticated' : 'anon'}`);
    const result = await tx.query(sql, values);
    return result.rows.length ? result.rows : result.affectedRows ?? 0;
  });
  const denied = (promise, message) => assert.rejects(promise, /denied|violates|row-level/, message);
  const insert = `insert into public.student_records(owner_id, kind, record_id, payload) values ($1, $2, $3, $4)`;
  const course = (code) => JSON.stringify({ courseName: 'Physics', courseCode: code });
  let count = 0;
  const test = async (name, check) => { await check(); count++; console.log('ok   ' + name); };

  await db.exec(supabase);
  await db.exec(read('records.sql'));
  await db.query(`insert into auth.users values ($1, 'ali@example.com', '{"full_name":"Ali"}'), ($2, 'sara@example.com', '{}')`, [ali, sara]);
  await db.query(insert, [ali, 'courses', 'old', JSON.stringify({ courseCode: 'OLD', text: 'x'.repeat(3e6) })]);
  await db.exec(read('hardening.sql'));
  await db.exec(read('hardening.sql'));

  await test('signing up creates one profile', async () => {
    const [row] = await as(ali, `select payload from public.student_records where kind = 'students'`);
    assert.equal(row.payload.fullName, 'Ali');
    assert.equal(row.payload.uid, ali);
  });
  await test('records saved before hardening.sql are still there', async () => {
    assert.equal((await as(ali, `select 1 from public.student_records where record_id = 'old'`)).length, 1);
  });
  await test('a student can add, read, change and delete own records', async () => {
    await as(ali, insert, [ali, 'courses', 'c1', course('PHY1')]);
    await as(ali, `select public.merge_student_record($1, 'courses', 'c1', '{"progress": 40}')`, [ali]);
    const [row] = await as(ali, `select payload from public.student_records where record_id = 'c1'`);
    assert.deepEqual([row.payload.courseCode, row.payload.progress], ['PHY1', 40]);
    await as(ali, insert, [ali, 'courses', 'c2', course('PHY2')]);
    assert.equal(await as(ali, `delete from public.student_records where record_id = 'c2'`), 1);
  });
  await test('another student sees and changes nothing of it', async () => {
    assert.equal((await as(sara, `select count(*)::int as n from public.student_records where owner_id = $1`, [ali]))[0].n, 0);
    assert.equal(await as(sara, `update public.student_records set payload = '{}' where record_id = 'c1'`), 0);
    assert.equal(await as(sara, `delete from public.student_records where record_id = 'c1'`), 0);
    await denied(as(sara, insert, [ali, 'courses', 'x', course('X')]));
    await denied(as(sara, `select public.merge_student_record($1, 'courses', 'c1', '{"progress": 1}')`, [ali]));
    await as(sara, insert, [sara, 'courses', 's1', course('PHY1')]);
    await denied(as(sara, `update public.student_records set owner_id = $1 where record_id = 's1'`, [ali]));
  });
  await test('nobody gets in without signing in', async () => {
    await denied(as(null, 'select * from public.student_records'));
    await denied(as(null, insert, [ali, 'courses', 'x', course('X')]));
    await denied(as(null, `select public.merge_student_record($1, 'courses', 'c1', '{}')`, [ali]));
    assert.equal((await as(null, 'select count(*)::int as n from storage.objects'))[0].n, 0);
  });
  await test('a student cannot empty the table or call the sign-up function', async () => {
    await denied(as(ali, 'truncate public.student_records'));
    await denied(as(ali, 'select public.new_student()'));
  });
  await test('profiles cannot lose their UID', async () => {
    for (const payload of [{}, {uid:null}, {uid:sara}]) {
      await denied(as(ali, "update public.student_records set payload = $1 where kind = 'students'", [JSON.stringify(payload)]));
    }
  });
  await test('wrong records are refused', async () => {
    await denied(as(ali, insert, [ali, 'admins', 'x', '{}']), 'unknown kind');
    await denied(as(ali, insert, [ali, 'courses', 'x', '[]']), 'not an object');
    await denied(as(ali, insert, [ali, 'courses', 'x', course('phy1')]), 'same course code');
    await denied(as(ali, insert, [ali, 'courses', '', course('E')]), 'empty ID');
    await denied(as(ali, insert, [ali, 'students', 'x', JSON.stringify({ uid: ali })]), 'second profile');
    await denied(as(ali, insert, [ali, 'courses', 'big', JSON.stringify({ text: 'x'.repeat(3e6) })]), 'too large');
    await as(ali, insert, [ali, 'saved_notes', 'large', JSON.stringify({ text: 'x'.repeat(1.9e6) })]);
  });
  await test('files stay in the folder of their owner', async () => {
    const add = `insert into storage.objects(bucket_id, name) values ('unimate-files', $1)`;
    await as(ali, add, [`${ali}/resources/a.pdf`]);
    assert.equal((await as(ali, 'select name from storage.objects')).length, 1);
    assert.equal((await as(sara, 'select count(*)::int as n from storage.objects'))[0].n, 0);
    assert.equal(await as(sara, 'delete from storage.objects'), 0);
    for (const name of [`${ali}/resources/b.pdf`, `x/${sara}/b.pdf`, `${sara}`, 'b.pdf']) await denied(as(sara, add, [name]), name);
  });
  await test('the bucket is private and limits size and type', async () => {
    const { rows: [bucket] } = await db.query('select * from storage.buckets');
    assert.deepEqual([bucket.public, Number(bucket.file_size_limit), bucket.allowed_mime_types],
      [false, 10485760, ['application/pdf', 'image/png', 'image/jpeg']]);
  });
  await test('deleting an account deletes its records', async () => {
    await db.query('delete from auth.users where id = $1', [ali]);
    const { rows } = await db.query('select distinct owner_id from public.student_records');
    assert.deepEqual(rows.map((row) => row.owner_id), [sara]);
  });
  console.log(`${count} checks passed`);
  await db.close();
}

main().catch((error) => { console.error(error); process.exitCode = 1; });
