begin;
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;
create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 name text not null default 'Participante' check(char_length(name) between 1 and 80),
 username text unique check(username ~ '^[a-z0-9_]{3,30}$'), avatar_path text, bio text default '', timezone text not null default 'America/Bogota',
 motivation text default '', goals text default '', theme text not null default 'sage' check(theme in ('sage','yellow','purple','pink','blue','green','terracotta')),
 mode text not null default 'light' check(mode in ('light','dark')), nudges boolean not null default true, quiet_start int default 22 check(quiet_start between 0 and 23), quiet_end int default 7 check(quiet_end between 0 and 23),
 created_at timestamptz not null default now(), check(avatar_path is null or (split_part(avatar_path,'/',1)='profiles' and split_part(avatar_path,'/',2)=id::text))
);
create table public.challenges (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles on delete cascade,
 title text not null default 'Mi reto de 75 días', start_date date not null, duration int not null default 75 check(duration between 1 and 365),
 archived boolean not null default false, created_at timestamptz default now(), unique(id,user_id)
);
create unique index one_active_challenge on public.challenges(user_id) where not archived;
create table public.habits (
 id uuid primary key default gen_random_uuid(), user_id uuid not null, challenge_id uuid not null,
 title text not null check(char_length(title) between 1 and 100), target text not null default '', active_from date not null, active_until date, weekdays int[] not null default '{0,1,2,3,4,5,6}' check(weekdays <@ array[0,1,2,3,4,5,6]), shareable boolean not null default false,
 category text not null default 'custom', created_at timestamptz default now(),
 foreign key(challenge_id,user_id) references public.challenges(id,user_id) on delete cascade, unique(id,user_id,challenge_id),check(active_until is null or active_until>=active_from)
);
create table public.daily_logs (
 id uuid primary key default gen_random_uuid(), user_id uuid not null, challenge_id uuid not null, habit_id uuid not null, day date not null,
 status text not null check(status in ('done','pending','rest','na')), updated_at timestamptz not null default now(),
 unique(habit_id,day),foreign key(habit_id,user_id,challenge_id) references public.habits(id,user_id,challenge_id) on delete cascade
);
create table public.mood_logs (
 user_id uuid not null, challenge_id uuid not null, day date not null, mood int check(mood between 1 and 5), weight_kg numeric check(weight_kg is null or weight_kg>0), measurements text default '', good text default '', hard text default '', tomorrow text default '', notes text default '',
 primary key(challenge_id,day), foreign key(challenge_id,user_id) references public.challenges(id,user_id) on delete cascade
);
create table public.groups (
 id uuid primary key default gen_random_uuid(), name text not null check(char_length(name) between 1 and 80), description text default '', image_path text, created_by uuid references public.profiles on delete set null, created_at timestamptz default now(),check(image_path is null or (split_part(image_path,'/',1)='groups' and split_part(image_path,'/',2)=id::text))
);
create table public.group_members (
 group_id uuid references public.groups on delete cascade,user_id uuid references public.profiles on delete cascade,
 role text not null check(role in ('admin','member')),joined_at timestamptz default now(), primary key(group_id,user_id)
);
create table public.group_invites (
 id uuid primary key default gen_random_uuid(), group_id uuid not null references public.groups on delete cascade, token uuid not null unique default gen_random_uuid(), expires_at timestamptz not null default now()+interval '7 days', revoked boolean not null default false, created_at timestamptz default now()
);
create table public.sharing_preferences (
 group_id uuid not null,user_id uuid not null,share_progress boolean not null default false,
 primary key(group_id,user_id),foreign key(group_id,user_id) references public.group_members(group_id,user_id) on delete cascade
);
create table public.evidence (
 id uuid primary key default gen_random_uuid(), user_id uuid not null, challenge_id uuid not null, habit_id uuid not null, day date not null, path text not null unique,
 description text default '', created_at timestamptz default now(),foreign key(habit_id,user_id,challenge_id) references public.habits(id,user_id,challenge_id) on delete cascade,
 check(split_part(path,'/',1)=user_id::text),unique(id,user_id)
);
create table public.evidence_shares (
 evidence_id uuid not null,user_id uuid not null,group_id uuid not null,
 primary key(evidence_id,group_id),foreign key(evidence_id,user_id) references public.evidence(id,user_id) on delete cascade,
 foreign key(group_id,user_id) references public.group_members(group_id,user_id) on delete cascade
);
create table public.posts (
 id uuid primary key default gen_random_uuid(),group_id uuid not null,user_id uuid not null,body text not null check(char_length(body) between 1 and 1000),
 evidence_id uuid,created_at timestamptz default now(),
 foreign key(group_id,user_id) references public.group_members(group_id,user_id) on delete cascade,
 foreign key(evidence_id,user_id) references public.evidence(id,user_id) on delete cascade
);
create table public.comments (
 id uuid primary key default gen_random_uuid(),post_id uuid not null references public.posts on delete cascade,user_id uuid not null references public.profiles on delete cascade,body text not null check(char_length(body) between 1 and 500),created_at timestamptz default now()
);
create table public.reactions (
 post_id uuid references public.posts on delete cascade,user_id uuid references public.profiles on delete cascade,emoji text not null check(emoji in ('💚','🙌','🔥','👏')), primary key(post_id,user_id,emoji)
);
create table public.notifications (
 id uuid primary key default gen_random_uuid(),user_id uuid not null references public.profiles on delete cascade,sender_id uuid references public.profiles on delete set null,group_id uuid references public.groups on delete cascade,
 body text not null,created_at timestamptz default now(),read_at timestamptz
);
create index logs_owner_day on public.daily_logs(user_id,day);
create index habits_challenge on public.habits(challenge_id);
create index membership_user on public.group_members(user_id);
create index posts_group_time on public.posts(group_id,created_at desc);
create index comments_post on public.comments(post_id);
create index notifications_recipient on public.notifications(user_id,created_at desc);
create index shares_group on public.evidence_shares(group_id);
create or replace function private.is_member(g uuid) returns boolean language sql stable security definer set search_path='' as $$select auth.uid() is not null and exists(select 1 from public.group_members m where m.group_id=g and m.user_id=auth.uid())$$;
create or replace function private.is_admin(g uuid) returns boolean language sql stable security definer set search_path='' as $$select auth.uid() is not null and exists(select 1 from public.group_members m where m.group_id=g and m.user_id=auth.uid() and m.role='admin')$$;
create or replace function private.can_post(p uuid) returns boolean language sql stable security definer set search_path='' as $$select exists(select 1 from public.posts where id=p and private.is_member(group_id))$$;
create or replace function private.can_evidence(e uuid) returns boolean language sql stable security definer set search_path='' as $$select auth.uid() is not null and exists(select 1 from public.evidence x where x.id=e and (x.user_id=auth.uid() or exists(select 1 from public.evidence_shares s where s.evidence_id=e and private.is_member(s.group_id))))$$;
create or replace function private.can_object(p text) returns boolean language sql stable security definer set search_path='' as $$select exists(select 1 from public.evidence e where e.path=p and private.can_evidence(e.id))$$;
create or replace function private.valid_zone() returns trigger language plpgsql set search_path='' as $$begin if not exists(select 1 from pg_catalog.pg_timezone_names where name=new.timezone) then raise exception 'Zona horaria inválida';end if;return new;end$$;
create trigger validate_timezone before insert or update of timezone on public.profiles for each row execute function private.valid_zone();
-- Reject logs outside the challenge and habit schedule. An existing log remains editable if the habit schedule changes only through its owner.
create or replace function private.validate_log() returns trigger language plpgsql set search_path='' as $$begin
 if not exists(select 1 from public.habits h join public.challenges c on c.id=h.challenge_id where h.id=new.habit_id and h.user_id=new.user_id and h.challenge_id=new.challenge_id and new.day>=greatest(c.start_date,h.active_from) and new.day<=c.start_date+c.duration-1 and (h.active_until is null or new.day<=h.active_until) and extract(dow from new.day)::int=any(h.weekdays)) then raise exception 'Fecha fuera del hábito o reto';end if;
 new.updated_at=now();return new;end$$;
create trigger validate_daily_log before insert or update on public.daily_logs for each row execute function private.validate_log();
-- Groups are created and joined atomically. Only these functions can change membership.
create or replace function private.create_group(n text,d text) returns uuid language plpgsql security definer set search_path='' as $$declare g uuid;begin if auth.uid() is null then raise exception 'No autenticado';end if;insert into public.groups(name,description,created_by) values(n,d,auth.uid()) returning id into g;insert into public.group_members values(g,auth.uid(),'admin',now());insert into public.sharing_preferences values(g,auth.uid(),false);return g;end$$;
create or replace function private.join_group(t uuid) returns uuid language plpgsql security definer set search_path='' as $$declare g uuid;begin if auth.uid() is null then raise exception 'No autenticado';end if;select group_id into g from public.group_invites where token=t and not revoked and expires_at>now();if g is null then raise exception 'Invitación inválida o vencida';end if;insert into public.group_members(group_id,user_id,role) values(g,auth.uid(),'member') on conflict do nothing;insert into public.sharing_preferences values(g,auth.uid(),false) on conflict do nothing;return g;end$$;
create or replace function private.remove_member(g uuid,u uuid) returns void language plpgsql security definer set search_path='' as $$begin
 if auth.uid() is null or (u<>auth.uid() and not private.is_admin(g)) then raise exception 'Sin permiso';end if;
 perform 1 from public.groups where id=g for update;
 delete from public.group_members where group_id=g and user_id=u;
 if not exists(select 1 from public.group_members where group_id=g) then delete from public.groups where id=g;
 elsif not exists(select 1 from public.group_members where group_id=g and role='admin') then update public.group_members set role='admin' where group_id=g and user_id=(select user_id from public.group_members where group_id=g order by joined_at limit 1);end if;
end$$;
-- Only approved fields are projected. Never expose biographies, diary, private habits, or profile settings.
create or replace function private.group_snapshot(g uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$declare result jsonb;begin
 if not private.is_member(g) then raise exception 'Sin permiso';end if;
 select coalesce(jsonb_agg(jsonb_build_object('user_id',m.user_id,'name',p.name,'username',p.username,'avatar_path',p.avatar_path,'role',m.role,'share_progress',coalesce(s.share_progress,false),
 'day',case when s.share_progress and c.id is not null then greatest(0,least(c.duration,((now() at time zone p.timezone)::date-c.start_date+1))) end,
 'duration',case when s.share_progress then c.duration end,
 'habits',case when s.share_progress then coalesce((select jsonb_agg(jsonb_build_object('title',h.title,'status',coalesce(l.status,'pending'))) from public.habits h left join public.daily_logs l on l.habit_id=h.id and l.day=(now() at time zone p.timezone)::date where h.challenge_id=c.id and h.shareable and (now() at time zone p.timezone)::date between greatest(c.start_date,h.active_from) and least(c.start_date+c.duration-1,coalesce(h.active_until,'infinity'::date)) and extract(dow from (now() at time zone p.timezone)::date)::int=any(h.weekdays)),'[]'::jsonb) else '[]'::jsonb end)), '[]'::jsonb) into result
 from public.group_members m join public.profiles p on p.id=m.user_id left join public.sharing_preferences s on s.group_id=m.group_id and s.user_id=m.user_id left join public.challenges c on c.user_id=m.user_id and not c.archived where m.group_id=g;return result;
end$$;
create or replace function private.nudge(g uuid,u uuid,msg text) returns void language plpgsql security definer set search_path='' as $$declare recipient public.profiles%rowtype;hour_now int;begin
 if not private.is_member(g) or u=auth.uid() or not exists(select 1 from public.group_members where group_id=g and user_id=u) then raise exception 'Sin permiso';end if;
 if msg not in ('¡Todavía estás a tiempo!','¡Vamos, tú puedes!','¿Hacemos el entrenamiento juntos?','¡Hoy también cuenta!') then raise exception 'Mensaje no permitido';end if;
 perform pg_advisory_xact_lock(hashtext(auth.uid()::text||u::text));
 select * into recipient from public.profiles where id=u;hour_now=extract(hour from now() at time zone recipient.timezone);
 if not recipient.nudges or (recipient.quiet_start<>recipient.quiet_end and (case when recipient.quiet_start<recipient.quiet_end then hour_now>=recipient.quiet_start and hour_now<recipient.quiet_end else hour_now>=recipient.quiet_start or hour_now<recipient.quiet_end end)) then raise exception 'El destinatario tiene recordatorios en pausa';end if;
 if exists(select 1 from public.notifications where sender_id=auth.uid() and user_id=u and created_at>now()-interval '24 hours') then raise exception 'Solo un empujoncito por persona cada 24 horas';end if;
 insert into public.notifications(user_id,sender_id,group_id,body) values(u,auth.uid(),g,msg);
end$$;
create or replace function private.delete_account() returns void language plpgsql security definer set search_path='' as $$declare u uuid:=auth.uid();g uuid;begin if u is null then raise exception 'No autenticado';end if;
 if exists(select 1 from storage.objects where (bucket_id='evidence' and split_part(name,'/',1)=u::text) or (bucket_id='identity-images' and split_part(name,'/',1)='profiles' and split_part(name,'/',2)=u::text)) then raise exception 'Elimina las imágenes antes de eliminar la cuenta';end if;
 for g in select group_id from public.group_members where user_id=u loop perform private.remove_member(g,u);end loop;
 delete from auth.users where id=u;end$$;
-- Invoker wrappers expose only the narrow operations above to PostgREST.
create function public.create_group(n text,d text) returns uuid language sql security invoker set search_path='' as $$select private.create_group(n,d)$$;
create function public.join_group(t uuid) returns uuid language sql security invoker set search_path='' as $$select private.join_group(t)$$;
create function public.remove_member(g uuid,u uuid) returns void language sql security invoker set search_path='' as $$select private.remove_member(g,u)$$;
create function public.group_snapshot(g uuid) returns jsonb language sql security invoker set search_path='' as $$select private.group_snapshot(g)$$;
create function public.nudge(g uuid,u uuid,msg text) returns void language sql security invoker set search_path='' as $$select private.nudge(g,u,msg)$$;
create function public.delete_account() returns void language sql security invoker set search_path='' as $$select private.delete_account()$$;
-- No anonymous table access; grant only required operations.
do $$declare t text;begin foreach t in array array['profiles','challenges','habits','daily_logs','mood_logs','groups','group_members','group_invites','sharing_preferences','evidence','evidence_shares','posts','comments','reactions','notifications'] loop execute format('alter table public.%I enable row level security',t);execute format('revoke all on public.%I from anon, authenticated',t);end loop;end$$;
grant select,insert,update on public.profiles to authenticated;
grant select,insert,update,delete on public.challenges,public.habits,public.daily_logs,public.mood_logs,public.evidence,public.evidence_shares,public.posts,public.comments,public.reactions,public.group_invites to authenticated;
grant select on public.groups to authenticated;
grant update(name,description,image_path) on public.groups to authenticated;
grant select,update on public.sharing_preferences to authenticated;
grant select on public.group_members,public.notifications to authenticated;
grant update(read_at) on public.notifications to authenticated;
create policy profile_self on public.profiles for all to authenticated using(id=auth.uid()) with check(id=auth.uid());
do $$declare t text;begin foreach t in array array['challenges','habits','daily_logs','mood_logs'] loop execute format('create policy owner_only on public.%I for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid())',t);end loop;end$$;
create policy group_read on public.groups for select to authenticated using(private.is_member(id));
create policy group_edit on public.groups for update to authenticated using(private.is_admin(id)) with check(private.is_admin(id));
create policy membership_read on public.group_members for select to authenticated using(private.is_member(group_id));
create policy invite_admin on public.group_invites for all to authenticated using(private.is_admin(group_id)) with check(private.is_admin(group_id));
create policy sharing_own on public.sharing_preferences for all to authenticated using(user_id=auth.uid() and private.is_member(group_id)) with check(user_id=auth.uid() and private.is_member(group_id));
create policy evidence_read on public.evidence for select to authenticated using(user_id=auth.uid() or private.can_evidence(id));
create policy evidence_insert on public.evidence for insert to authenticated with check(user_id=auth.uid());
create policy evidence_update on public.evidence for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy evidence_delete on public.evidence for delete to authenticated using(user_id=auth.uid());
create policy share_read on public.evidence_shares for select to authenticated using(user_id=auth.uid() or private.is_member(group_id));
create policy share_insert on public.evidence_shares for insert to authenticated with check(user_id=auth.uid() and private.is_member(group_id));
create policy share_delete on public.evidence_shares for delete to authenticated using(user_id=auth.uid());
create policy post_read on public.posts for select to authenticated using(private.is_member(group_id));
create policy post_insert on public.posts for insert to authenticated with check(user_id=auth.uid() and private.is_member(group_id) and (evidence_id is null or exists(select 1 from public.evidence_shares where evidence_id=posts.evidence_id and group_id=posts.group_id and user_id=auth.uid())));
create policy post_delete on public.posts for delete to authenticated using(user_id=auth.uid());
create policy comment_read on public.comments for select to authenticated using(private.can_post(post_id));
create policy comment_insert on public.comments for insert to authenticated with check(user_id=auth.uid() and private.can_post(post_id));
create policy comment_delete on public.comments for delete to authenticated using(user_id=auth.uid());
create policy reaction_read on public.reactions for select to authenticated using(private.can_post(post_id));
create policy reaction_insert on public.reactions for insert to authenticated with check(user_id=auth.uid() and private.can_post(post_id));
create policy reaction_delete on public.reactions for delete to authenticated using(user_id=auth.uid());
create policy notification_read on public.notifications for select to authenticated using(user_id=auth.uid());
create policy notification_update on public.notifications for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('evidence','evidence',false,2097152,array['image/jpeg','image/png','image/webp']) on conflict(id) do nothing;
create policy evidence_object_read on storage.objects for select to authenticated using(bucket_id='evidence' and (split_part(name,'/',1)=auth.uid()::text or private.can_object(name)));
create policy evidence_object_insert on storage.objects for insert to authenticated with check(bucket_id='evidence' and split_part(name,'/',1)=auth.uid()::text);
create policy evidence_object_delete on storage.objects for delete to authenticated using(bucket_id='evidence' and split_part(name,'/',1)=auth.uid()::text);

-- Group calendar: authorized shared habits only, aggregated by the local date of each member.
create function private.group_calendar(g uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;begin
if not private.is_member(g) then raise exception 'Sin permiso';end if;
select coalesce(jsonb_agg(to_jsonb(daily) order by daily.day),'[]'::jsonb) into result from (
 select d.day::date as day,count(*) filter(where l.status='done') as completed,count(*) filter(where l.status='rest') as rest,count(*) filter(where l.status='na') as na,count(*) filter(where l.status is null or l.status='pending') as pending
 from public.group_members m join public.sharing_preferences s on s.group_id=m.group_id and s.user_id=m.user_id and s.share_progress
 join public.profiles p on p.id=m.user_id join public.challenges c on c.user_id=m.user_id and not c.archived join public.habits h on h.challenge_id=c.id and h.shareable
 cross join lateral generate_series(greatest(c.start_date,h.active_from,((now() at time zone p.timezone)::date-74))::timestamp,least(c.start_date+c.duration-1,coalesce(h.active_until,'infinity'::date),(now() at time zone p.timezone)::date)::timestamp,interval '1 day') d(day)
 left join public.daily_logs l on l.habit_id=h.id and l.day=d.day::date
 where m.group_id=g and extract(dow from d.day)::int=any(h.weekdays) group by d.day::date
) daily;return result;end$$;
create function public.group_calendar(g uuid) returns jsonb language sql security invoker set search_path='' as $$select private.group_calendar(g)$$;
revoke execute on function public.group_calendar(uuid) from public,anon;
grant execute on function public.group_calendar(uuid) to authenticated;
-- Identity images use a separate bucket, so changing group/profile images cannot expose personal evidence.
create function private.can_identity_image(p text) returns boolean language sql stable security definer set search_path='' as $$
select auth.uid() is not null and (
 exists(select 1 from public.profiles x where x.avatar_path=p and (x.id=auth.uid() or exists(select 1 from public.group_members a join public.group_members b on a.group_id=b.group_id where a.user_id=auth.uid() and b.user_id=x.id)))
 or exists(select 1 from public.groups x where x.image_path=p and private.is_member(x.id))
 or (split_part(p,'/',1)='profiles' and split_part(p,'/',2)=auth.uid()::text)
 or exists(select 1 from public.group_members m where m.user_id=auth.uid() and m.role='admin' and split_part(p,'/',1)='groups' and split_part(p,'/',2)=m.group_id::text))
$$;
create function private.can_write_identity(p text) returns boolean language sql stable security definer set search_path='' as $$
select auth.uid() is not null and ((split_part(p,'/',1)='profiles' and split_part(p,'/',2)=auth.uid()::text) or exists(select 1 from public.group_members m where m.user_id=auth.uid() and m.role='admin' and split_part(p,'/',1)='groups' and split_part(p,'/',2)=m.group_id::text))
$$;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('identity-images','identity-images',false,2097152,array['image/jpeg']) on conflict(id) do nothing;
create policy identity_read on storage.objects for select to authenticated using(bucket_id='identity-images' and private.can_identity_image(name));
create policy identity_insert on storage.objects for insert to authenticated with check(bucket_id='identity-images' and private.can_write_identity(name));
create policy identity_delete on storage.objects for delete to authenticated using(bucket_id='identity-images' and private.can_write_identity(name));

-- Restrict functions: private schema is NOT added to API exposed schemas.
revoke execute on all functions in schema private from public,anon;
grant execute on all functions in schema private to authenticated;
revoke execute on function public.create_group(text,text),public.join_group(uuid),public.remove_member(uuid,uuid),public.group_snapshot(uuid),public.nudge(uuid,uuid,text),public.delete_account() from public,anon;
grant execute on function public.create_group(text,text),public.join_group(uuid),public.remove_member(uuid,uuid),public.group_snapshot(uuid),public.nudge(uuid,uuid,text),public.delete_account() to authenticated;
commit;
