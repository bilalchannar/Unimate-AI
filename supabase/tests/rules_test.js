// Runs records.sql, hardening.sql and plans.sql in a PostgreSQL inside Node and checks who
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
create role anon; create role authenticated; create role service_role bypassrls;
create schema auth; create schema storage;
grant usage on schema public, auth, storage to anon, authenticated, service_role;
alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
create table auth.users (id uuid primary key, email text, raw_user_meta_data jsonb default '{}');
create function auth.uid() returns uuid language sql stable
  as $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
create table storage.buckets (id text primary key, name text, public boolean,
  file_size_limit bigint, allowed_mime_types text[]);
create table storage.objects (id serial primary key, bucket_id text references storage.buckets, name text, metadata jsonb);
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
  // Runs one statement the way the server does with its secret key.
  const server = (sql, values = []) => db.transaction(async (tx) => {
    await tx.exec('set local role service_role');
    return (await tx.query(sql, values)).rows;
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
  await db.exec(read('plans.sql'));
  await db.exec(read('plans.sql'));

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
  const planOf = async (user) => (await as(user, 'select public.my_plan() as p'))[0].p;
  const use = (user, kind) => as(user, 'select public.count_ai_use($1)', [kind]);
  let payments = 0;
  const pay = async (user, plan, months = 1) => {
    const [{ id }] = await server(`insert into public.payments(owner_id, plan, months, amount, is_test, tracker)
      values ($1, $2, $3, 299, true, $4) returning id`, [user, plan, months, `track_${++payments}`]);
    return id;
  };
  const activate = async (id) => (await server('select public.activate_payment($1) as done', [id]))[0].done;
  const daysLeft = (plan) => (new Date(plan.endsAt) - Date.now()) / 864e5;
  const near = (value, low, high) => assert.ok(value > low && value < high, `${value} is not from ${low} to ${high}`);

  await test('a new student is on the free plan and sees all three', async () => {
    const plan = await planOf(sara);
    assert.deepEqual([plan.plan, plan.endsAt, plan.usage], ['free', null, {}]);
    assert.deepEqual(plan.plans.map((p) => [p.id, p.month_price, p.semester_price, p.tutor, p.materials]),
      [['free', 0, 0, 50, 3], ['plus', 299, 1199, 150, 15], ['pro', 699, 2799, 400, 30]]);
    const end = new Date(Date.parse(plan.periodEnds) + 5 * 36e5);
    assert.deepEqual([end.getUTCDate(), end.getUTCHours()], [1, 0], 'the first of a month in Pakistan');
  });
  await test('AI use counts for its student only and cannot be taken back', async () => {
    await use(ali, 'tutor'); await use(ali, 'tutor'); await use(ali, 'materials');
    assert.deepEqual((await planOf(ali)).usage, { tutor: 2, materials: 1 });
    assert.deepEqual((await planOf(sara)).usage, {});
    await denied(use(ali, 'unlimited'), 'unknown kind');
    for (const sql of ['delete from public.ai_usage', 'update public.ai_usage set used = 1', 'select * from public.ai_usage']) await denied(as(ali, sql), sql);
  });
  await test('a student cannot give away a plan or change its price', async () => {
    const id = await pay(ali, 'pro');
    await denied(as(ali, 'select public.activate_payment($1)', [id]));
    await denied(as(ali, `insert into public.subscriptions values ($1, 'pro', now(), now() + interval '1 year')`, [ali]));
    await denied(as(ali, `insert into public.payments(owner_id, plan, months, amount, is_test, tracker) values ($1, 'pro', 1, 1, true, 'x')`, [ali]));
    await denied(as(ali, `update public.payments set status = 'paid'`));
    await denied(as(ali, 'update public.plans set month_price = 1'));
    await denied(as(ali, 'select * from public.plan_of($1)', [sara]));
    await denied(as(ali, 'select public.stored_bytes($1)', [sara]));
    for (const call of ['my_plan()', `count_ai_use('tutor')`, 'has_file_space()']) await denied(as(null, `select public.${call}`), call);
    assert.equal((await planOf(ali)).plan, 'free');
  });
  await test('a payment starts its plan once', async () => {
    const id = await pay(ali, 'plus');
    assert.equal(await activate(id), true);
    assert.equal(await activate(id), false);
    const plan = await planOf(ali);
    assert.deepEqual([plan.plan, plan.usage], ['plus', {}]);
    near(daysLeft(plan), 27, 32);
    assert.equal((await planOf(sara)).plan, 'free');
  });
  await test('paying again adds to the end, and a semester is five months', async () => {
    await use(ali, 'tutor');
    await activate(await pay(ali, 'plus', 5));
    const plan = await planOf(ali);
    near(daysLeft(plan), 180, 186);
    assert.deepEqual(plan.usage, { tutor: 1 });
    near((new Date(plan.periodEnds) - Date.now()) / 864e5, 27, 32);
  });
  await test('moving up turns the days left into days of the new plan', async () => {
    await activate(await pay(ali, 'pro'));
    const plan = await planOf(ali);
    assert.equal(plan.plan, 'pro');
    near(daysLeft(plan), 28 + 180 * 299 / 699, 32 + 186 * 299 / 699);
    assert.deepEqual(plan.usage, { tutor: 1 }, 'what was used this month still counts');
  });
  await test('limits start again every month of the plan', async () => {
    await db.query(`update public.subscriptions set started_at = started_at - interval '1 month 3 days' where owner_id = $1`, [ali]);
    assert.deepEqual((await planOf(ali)).usage, {});
  });
  await test('a plan that ended is the free plan again, and nothing is lost', async () => {
    await db.query(`update public.subscriptions set started_at = now() - interval '2 months', ends_at = now() - interval '1 second' where owner_id = $1`, [ali]);
    const plan = await planOf(ali);
    assert.deepEqual([plan.plan, plan.usage], ['free', { tutor: 2, materials: 1 }]);
    assert.equal((await as(ali, `select 1 from public.student_records where record_id = 'large'`)).length, 1);
    await activate(await pay(ali, 'plus'));
    near(daysLeft(await planOf(ali)), 27, 32);
  });
  await test('files stop at the space of the plan, except the profile photo', async () => {
    const add = `insert into storage.objects(bucket_id, name) values ('unimate-files', $1)`;
    await as(sara, add, [`${sara}/resources/a.pdf`]);
    await db.query(`update storage.objects set metadata = '{"size": 52428800}' where name = $1`, [`${sara}/resources/a.pdf`]);
    assert.equal((await planOf(sara)).storageUsed, 52428800);
    await denied(as(sara, add, [`${sara}/resources/b.pdf`]));
    await denied(as(sara, add, [`${sara}/profile/other.png`]));
    await as(sara, add, [`${sara}/profile/avatar.png`]);
    await denied(as(sara, add, [`${ali}/profile/avatar.png`]));
    await activate(await pay(sara, 'plus'));
    await as(sara, add, [`${sara}/resources/b.pdf`]);
    assert.equal((await as(sara, 'select name from storage.objects')).length, 3);
  });
  await test('a weekly report can be saved', async () => {
    await as(sara, insert, [sara, 'weekly_reports', '2026-12-21', '{"headline":"Good week"}']);
  });
  await test('deleting an account deletes its records', async () => {
    await db.query('delete from auth.users where id = $1', [ali]);
    for (const table of ['subscriptions', 'ai_usage']) {
      assert.equal((await db.query(`select 1 from public.${table} where owner_id = $1`, [ali])).rows.length, 0);
    }
    const kept = await db.query('select owner_id from public.payments where owner_id is null');
    assert.ok(kept.rows.length > 0, 'payments stay for the accounts, without the student');
    const { rows } = await db.query('select distinct owner_id from public.student_records');
    assert.deepEqual(rows.map((row) => row.owner_id), [sara]);
  });
  console.log(`${count} checks passed`);
  await db.close();
}

main().catch((error) => { console.error(error); process.exitCode = 1; });
