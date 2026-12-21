import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {PGlite} from '@electric-sql/pglite';
const ids={migue:'11111111-1111-4111-8111-111111111111',maria:'22222222-2222-4222-8222-222222222222',manu:'33333333-3333-4333-8333-333333333333',outsider:'44444444-4444-4444-8444-444444444444'};
// Embedded PostgreSQL integration test, with minimal stubs for Supabase auth/storage.
// Actual GoTrue auth and Storage REST API must additionally be exercised on a real Supabase project.
test('RLS: own logs, private diary, invitations, group sharing, evidence and revocation',async()=>{
 const db=new PGlite();
 try {
 await db.exec(`create role anon;create role authenticated;create schema auth;create schema storage;
 create table auth.users(id uuid primary key);
 create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;
 create table storage.buckets(id text primary key,name text,public boolean,file_size_limit bigint,allowed_mime_types text[]);
 create table storage.objects(id uuid default gen_random_uuid(),bucket_id text,name text);
 alter table storage.objects enable row level security;
 grant usage on schema auth,storage to authenticated,anon;grant execute on function auth.uid() to authenticated,anon;grant select,insert,delete on storage.objects to authenticated;`);
 await db.exec(await readFile(new URL('../supabase/migrations/202612200001_initial.sql',import.meta.url),'utf8'));
 for(const [name,id] of Object.entries(ids)){await db.query('insert into auth.users values($1)',[id]);await db.query('insert into public.profiles(id,name) values($1,$2)',[id,name])}
 const as=async id=>{await db.exec('reset role;set role authenticated;');await db.query("select set_config('request.jwt.claim.sub',$1,false)",[id])};
 const q=(sql,params=[])=>db.query(sql,params);
 await as(ids.migue);
 const group=(await q("select public.create_group('Amigos','Reto') g")).rows[0].g;
 const token=(await q('insert into public.group_invites(group_id) values($1) returning token',[group])).rows[0].token;
 const ch=(await q("insert into public.challenges(user_id,start_date) values($1,(now() at time zone 'America/Bogota')::date) returning id",[ids.migue])).rows[0].id;
 const h=(await q("insert into public.habits(user_id,challenge_id,title,active_from,shareable) values($1,$2,'Lectura',(now() at time zone 'America/Bogota')::date,true) returning id",[ids.migue,ch])).rows[0].id;
 const secret=(await q("insert into public.habits(user_id,challenge_id,title,active_from,shareable) values($1,$2,'Privado',(now() at time zone 'America/Bogota')::date,false) returning id",[ids.migue,ch])).rows[0].id;
 await q("insert into public.daily_logs(user_id,challenge_id,habit_id,day,status) values($1,$2,$3,(now() at time zone 'America/Bogota')::date,'done')",[ids.migue,ch,h]);
 await q("insert into public.mood_logs(user_id,challenge_id,day,notes) values($1,$2,(now() at time zone 'America/Bogota')::date,'Diario confidencial')",[ids.migue,ch]);
 const evidence=(await q("insert into public.evidence(user_id,challenge_id,habit_id,day,path) values($1,$2,$3,(now() at time zone 'America/Bogota')::date,$4) returning id",[ids.migue,ch,secret,ids.migue+'/photo.jpg'])).rows[0].id;
 await q("insert into storage.objects(bucket_id,name) values('evidence',$1)",[ids.migue+'/photo.jpg']);
 await q('update public.sharing_preferences set share_progress=true where group_id=$1 and user_id=$2',[group,ids.migue]);
 await as(ids.maria);await q('select public.join_group($1)',[token]);await as(ids.manu);await q('select public.join_group($1)',[token]);
 await as(ids.maria);
 assert.equal((await q('select * from public.daily_logs')).rows.length,0);
 assert.equal((await q("update public.daily_logs set status='pending' where habit_id=$1 returning id",[h])).rows.length,0);
 await assert.rejects(()=>q("insert into public.daily_logs(user_id,challenge_id,habit_id,day,status) values($1,$2,$3,(now() at time zone 'America/Bogota')::date,'done')",[ids.migue,ch,secret]));
 assert.equal((await q('select * from public.mood_logs')).rows.length,0);
 assert.equal((await q('select * from public.profiles')).rows.length,1);
 let snapshot=(await q('select public.group_snapshot($1) result',[group])).rows[0].result;
 assert.equal(snapshot.find(x=>x.user_id===ids.migue).habits[0].title,'Lectura');
 assert.equal(snapshot.find(x=>x.user_id===ids.migue).habits.length,1);
 const calendar=(await q('select public.group_calendar($1) result',[group])).rows[0].result;
 assert.equal(calendar[0].completed,1);assert.equal(calendar[0].pending,0);
 await as(ids.migue);
 const late=(await q("insert into public.habits(user_id,challenge_id,title,active_from) values($1,$2,'Posterior',(now() at time zone 'America/Bogota')::date+3) returning id",[ids.migue,ch])).rows[0].id;
 await assert.rejects(()=>q("insert into public.daily_logs(user_id,challenge_id,habit_id,day,status) values($1,$2,$3,(now() at time zone 'America/Bogota')::date,'done')",[ids.migue,ch,late]));
 await as(ids.maria);
 assert.equal((await q('select * from public.evidence')).rows.length,0);
 assert.equal((await q('select * from storage.objects')).rows.length,0);
 await as(ids.outsider);
 assert.equal((await q('select * from public.groups')).rows.length,0);
 await assert.rejects(()=>q('select public.group_snapshot($1)',[group]));await assert.rejects(()=>q('select public.group_calendar($1)',[group]));
 await as(ids.migue);
 await q('insert into public.evidence_shares(evidence_id,user_id,group_id) values($1,$2,$3)',[evidence,ids.migue,group]);
 await as(ids.maria);
 assert.equal((await q('select * from public.evidence')).rows.length,1);
 assert.equal((await q('select * from storage.objects')).rows.length,1);
 await as(ids.outsider);assert.equal((await q('select * from public.evidence')).rows.length,0);
 await as(ids.migue);await q('delete from public.evidence_shares where evidence_id=$1',[evidence]);
 await as(ids.maria);assert.equal((await q('select * from storage.objects')).rows.length,0);
 await as(ids.migue);await q('update public.group_invites set revoked=true where token=$1',[token]);
 await as(ids.outsider);await assert.rejects(()=>q('select public.join_group($1)',[token]));
 }finally{await db.close()}
});
