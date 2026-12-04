-- =====================================================================
-- 「一句。」の初期スキーマ
--
-- 守るルール（すべてサーバー側で判定する）
--   - ルームの中身（メンバー・川柳・メッセージ）はメンバーしか見られない
--   - 「強制ここで一句！」は 1ルームにつき1時間に1回。同時に押されても1人だけが通る
--   - 投稿は締め切り（10分）まで、1人1回だけ
--   - 締め切りまでは他人の句は見られない（締め切りと同時に全員に公開）
--   - 時刻はすべてデータベースの now() で決める（端末の時計は使わない）
-- =====================================================================

create extension if not exists btree_gist with schema extensions;

-- ---------------------------------------------------------------------
-- テーブル
-- ---------------------------------------------------------------------

-- ユーザーのプロフィール（auth.users と1対1）
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '' check (char_length(display_name) <= 20),
  avatar_url text,
  notify_challenge boolean not null default true,
  notify_messages boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.rooms (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(btrim(name)) between 1 and 20),
  icon_url text,
  owner_id uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.room_members (
  room_id uuid not null references public.rooms (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role text not null default 'member' check (role in ('owner', 'member')),
  joined_at timestamptz not null default now(),
  -- ここまでのメッセージを読んだ
  last_read_at timestamptz not null default now(),
  primary key (room_id, user_id)
);
create index room_members_user_idx on public.room_members (user_id);

-- 招待コード（ルームごとに1つ）
create table public.invitations (
  code text primary key check (code ~ '^[A-Z0-9]{8}$'),
  room_id uuid not null unique references public.rooms (id) on delete cascade,
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);

-- 「強制ここで一句！」のイベント
create table public.challenges (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms (id) on delete cascade,
  triggered_by uuid references public.profiles (id) on delete set null,
  started_at timestamptz not null default now(),
  -- 投稿の締め切り（この時刻に一斉公開）
  ends_at timestamptz not null,
  -- このルームで次に発動できる時刻
  next_available_at timestamptz not null,
  created_at timestamptz not null default now(),
  check (started_at < ends_at and ends_at <= next_available_at),
  -- 念のための二重防止: 同じルームで発動制限の期間が重なるイベントは入れられない
  constraint challenges_no_overlap exclude using gist (
    room_id with =,
    tstzrange(started_at, next_available_at) with &&
  )
);
create index challenges_room_started_idx on public.challenges (room_id, started_at desc);

-- 川柳（1イベントにつき1人1作品）
create table public.poems (
  id uuid primary key default gen_random_uuid(),
  challenge_id uuid not null references public.challenges (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  line1 text not null default '' check (char_length(line1) <= 30),
  line2 text not null default '' check (char_length(line2) <= 30),
  line3 text not null default '' check (char_length(line3) <= 30),
  created_at timestamptz not null default now(),
  unique (challenge_id, user_id),
  check (btrim(line1) <> '' or btrim(line2) <> '' or btrim(line3) <> '')
);

-- 誰が投稿済みか（中身は含まない。イベント中もメンバーが見られる）
create table public.challenge_submissions (
  challenge_id uuid not null references public.challenges (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  submitted_at timestamptz not null default now(),
  primary key (challenge_id, user_id)
);

-- 川柳へのリアクション（同じ種類は1人1回）
create table public.reactions (
  poem_id uuid not null references public.poems (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null check (kind in ('laugh', 'clap', 'fire', 'skull', 'heart')),
  created_at timestamptz not null default now(),
  primary key (poem_id, user_id, kind)
);

-- チャット（画像などは kind を増やして拡張する）
create table public.messages (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms (id) on delete cascade,
  sender_id uuid references public.profiles (id) on delete set null,
  kind text not null default 'text' check (kind in ('text')),
  body text not null check (char_length(btrim(body)) between 1 and 1000),
  reply_to_id uuid references public.messages (id) on delete set null,
  created_at timestamptz not null default now()
);
create index messages_room_created_idx on public.messages (room_id, created_at desc);

create table public.message_reactions (
  message_id uuid not null references public.messages (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null check (kind in ('laugh', 'clap', 'fire', 'skull', 'heart')),
  created_at timestamptz not null default now(),
  primary key (message_id, user_id, kind)
);

-- 通知の記録（プッシュ通知を送るきっかけ。送信は Phase 4）
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  room_id uuid not null references public.rooms (id) on delete cascade,
  kind text not null check (kind in ('challenge', 'message')),
  challenge_id uuid references public.challenges (id) on delete cascade,
  message_id uuid references public.messages (id) on delete cascade,
  created_at timestamptz not null default now(),
  read_at timestamptz
);
create index notifications_user_idx on public.notifications (user_id, created_at desc);

-- ---------------------------------------------------------------------
-- 共通の関数
-- ---------------------------------------------------------------------

-- ログイン中のユーザーがルームのメンバーか（RLS から使う）
create function public.is_room_member(p_room uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.room_members
    where room_id = p_room and user_id = (select auth.uid())
  );
$$;

-- ログイン中のユーザーと同じルームにいるか（プロフィールを見せてよいか）
create function public.shares_room_with(p_user uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from public.room_members mine
    join public.room_members theirs using (room_id)
    where mine.user_id = (select auth.uid()) and theirs.user_id = p_user
  );
$$;

-- 画面に出すプロフィール（退出した人の名前も出せるよう、RLS を通さずに読む）
create function public.profile_json(p_user uuid)
returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object('id', p.id, 'display_name', p.display_name, 'avatar_url', p.avatar_url)
  from public.profiles p where p.id = p_user;
$$;

create function public.touch_updated_at()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger profiles_touch before update on public.profiles
  for each row execute function public.touch_updated_at();
create trigger rooms_touch before update on public.rooms
  for each row execute function public.touch_updated_at();

-- 新規登録したらプロフィールを作る（ユーザー名は未設定）
create function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles (id) values (new.id);
  return new;
end;
$$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- 作成時刻は必ずサーバーの時刻にする（クライアントが送った値は使わない）
create function public.force_server_time()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  new.created_at := now();
  return new;
end;
$$;

create trigger poems_server_time before insert on public.poems
  for each row execute function public.force_server_time();
create trigger messages_server_time before insert on public.messages
  for each row execute function public.force_server_time();

-- 投稿されたら「投稿済み」を記録する
create function public.record_submission()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.challenge_submissions (challenge_id, user_id, submitted_at)
  values (new.challenge_id, new.user_id, new.created_at);
  return new;
end;
$$;

create trigger poems_record_submission after insert on public.poems
  for each row execute function public.record_submission();

-- 発動・新着メッセージを、ほかのメンバーの通知として記録する
create function public.notify_challenge()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.notifications (user_id, room_id, kind, challenge_id)
  select m.user_id, new.room_id, 'challenge', new.id
  from public.room_members m
  where m.room_id = new.room_id and m.user_id is distinct from new.triggered_by;
  return new;
end;
$$;

create trigger challenges_notify after insert on public.challenges
  for each row execute function public.notify_challenge();

create function public.notify_message()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.notifications (user_id, room_id, kind, message_id)
  select m.user_id, new.room_id, 'message', new.id
  from public.room_members m
  where m.room_id = new.room_id and m.user_id is distinct from new.sender_id;
  return new;
end;
$$;

create trigger messages_notify after insert on public.messages
  for each row execute function public.notify_message();

-- ---------------------------------------------------------------------
-- Row Level Security（クライアントだけで権限を管理しない）
-- ---------------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.rooms enable row level security;
alter table public.room_members enable row level security;
alter table public.invitations enable row level security;
alter table public.challenges enable row level security;
alter table public.poems enable row level security;
alter table public.challenge_submissions enable row level security;
alter table public.reactions enable row level security;
alter table public.messages enable row level security;
alter table public.message_reactions enable row level security;
alter table public.notifications enable row level security;

-- 書き込める列を絞る（ほかの列や行の追加は、下の関数経由でだけ行う）
revoke insert, update, delete on all tables in schema public from anon, authenticated;
grant update (display_name, avatar_url, notify_challenge, notify_messages)
  on public.profiles to authenticated;
grant update (name, icon_url) on public.rooms to authenticated;
grant insert (challenge_id, user_id, line1, line2, line3) on public.poems to authenticated;
grant insert, delete on public.reactions to authenticated;
grant insert (room_id, sender_id, kind, body, reply_to_id) on public.messages to authenticated;
grant insert, delete on public.message_reactions to authenticated;

create policy profiles_select on public.profiles for select to authenticated
  using (id = (select auth.uid()) or public.shares_room_with(id));
create policy profiles_update on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy rooms_select on public.rooms for select to authenticated
  using (public.is_room_member(id));
create policy rooms_update on public.rooms for update to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));

create policy room_members_select on public.room_members for select to authenticated
  using (public.is_room_member(room_id));

create policy invitations_select on public.invitations for select to authenticated
  using (public.is_room_member(room_id));

create policy challenges_select on public.challenges for select to authenticated
  using (public.is_room_member(room_id));

-- 自分の句はいつでも、他人の句は締め切り後だけ
create policy poems_select on public.poems for select to authenticated
  using (
    user_id = (select auth.uid())
    or exists (
      select 1 from public.challenges c
      where c.id = poems.challenge_id and c.ends_at <= now() and public.is_room_member(c.room_id)
    )
  );
-- 投稿は本人が、締め切り前のイベントにだけ（1人1回は unique 制約で守る）
create policy poems_insert on public.poems for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.challenges c
      where c.id = poems.challenge_id and now() < c.ends_at and public.is_room_member(c.room_id)
    )
  );

create policy challenge_submissions_select on public.challenge_submissions for select to authenticated
  using (exists (
    select 1 from public.challenges c
    where c.id = challenge_submissions.challenge_id and public.is_room_member(c.room_id)
  ));

-- 見られる句（上の poems_select を通る句）にだけリアクションできる
create policy reactions_select on public.reactions for select to authenticated
  using (exists (select 1 from public.poems p where p.id = reactions.poem_id));
create policy reactions_insert on public.reactions for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.poems p where p.id = reactions.poem_id)
  );
create policy reactions_delete on public.reactions for delete to authenticated
  using (user_id = (select auth.uid()));

create policy messages_select on public.messages for select to authenticated
  using (public.is_room_member(room_id));
create policy messages_insert on public.messages for insert to authenticated
  with check (
    sender_id = (select auth.uid())
    and public.is_room_member(room_id)
    and (
      reply_to_id is null
      or exists (
        select 1 from public.messages parent
        where parent.id = messages.reply_to_id and parent.room_id = messages.room_id
      )
    )
  );

create policy message_reactions_select on public.message_reactions for select to authenticated
  using (exists (select 1 from public.messages m where m.id = message_reactions.message_id));
create policy message_reactions_insert on public.message_reactions for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.messages m where m.id = message_reactions.message_id)
  );
create policy message_reactions_delete on public.message_reactions for delete to authenticated
  using (user_id = (select auth.uid()));

create policy notifications_select on public.notifications for select to authenticated
  using (user_id = (select auth.uid()));

-- ---------------------------------------------------------------------
-- アプリから呼ぶ関数（RPC）
-- ---------------------------------------------------------------------

-- サーバー時刻（端末の時計のずれを補正するため）
create function public.server_now()
returns timestamptz
language sql stable
as $$ select now(); $$;

create function public.require_user()
returns uuid
language plpgsql stable set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'NOT_AUTHENTICATED';
  end if;
  return v_user;
end;
$$;

-- 見間違えやすい文字（0/O、1/I）を使わない8文字の招待コード
create function public.generate_invite_code()
returns text
language plpgsql volatile set search_path = ''
as $$
declare
  v_alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  v_code text;
begin
  loop
    v_code := '';
    for i in 1..8 loop
      v_code := v_code || substr(v_alphabet, 1 + floor(random() * length(v_alphabet))::int, 1);
    end loop;
    exit when not exists (select 1 from public.invitations where code = v_code);
  end loop;
  return v_code;
end;
$$;

-- ルームを作る（作った人がオーナー。招待コードも発行する）
create function public.create_room(p_name text, p_icon_url text default null)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_user uuid := public.require_user();
  v_room uuid;
begin
  insert into public.rooms (name, icon_url, owner_id)
  values (btrim(p_name), p_icon_url, v_user)
  returning id into v_room;
  insert into public.room_members (room_id, user_id, role) values (v_room, v_user, 'owner');
  insert into public.invitations (code, room_id, created_by)
  values (public.generate_invite_code(), v_room, v_user);
  return v_room;
end;
$$;

-- 招待コードを取得する（メンバーのみ。なければ発行する）
create function public.get_invitation(p_room uuid)
returns text
language plpgsql security definer set search_path = ''
as $$
declare
  v_user uuid := public.require_user();
  v_code text;
begin
  if not public.is_room_member(p_room) then
    raise exception 'NOT_MEMBER';
  end if;
  select code into v_code from public.invitations where room_id = p_room;
  if v_code is null then
    v_code := public.generate_invite_code();
    insert into public.invitations (code, room_id, created_by) values (v_code, p_room, v_user);
  end if;
  return v_code;
end;
$$;

-- 招待コードで参加する（すでにメンバーなら何もしない）
create function public.join_room(p_code text)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_user uuid := public.require_user();
  v_room uuid;
begin
  select room_id into v_room
  from public.invitations
  where code = upper(regexp_replace(p_code, '[^A-Za-z0-9]', '', 'g'));
  if v_room is null then
    raise exception 'INVALID_CODE';
  end if;
  insert into public.room_members (room_id, user_id) values (v_room, v_user)
  on conflict do nothing;
  return v_room;
end;
$$;

-- 退出する。オーナーが抜けたら、いちばん前から参加している人がオーナーになる。
-- 最後の1人が抜けたらルームを消す。
create function public.leave_room(p_room uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_user uuid := public.require_user();
  v_role text;
  v_next uuid;
begin
  perform 1 from public.rooms where id = p_room for update;
  delete from public.room_members
  where room_id = p_room and user_id = v_user
  returning role into v_role;
  if v_role is null then
    return;
  end if;
  select user_id into v_next
  from public.room_members where room_id = p_room
  order by joined_at limit 1;
  if v_next is null then
    delete from public.rooms where id = p_room;
  elsif v_role = 'owner' then
    update public.room_members set role = 'owner' where room_id = p_room and user_id = v_next;
    update public.rooms set owner_id = v_next where id = p_room;
  end if;
end;
$$;

-- ルームを削除する（オーナーのみ）
create function public.delete_room(p_room uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_user uuid := public.require_user();
begin
  delete from public.rooms where id = p_room and owner_id = v_user;
  if not found then
    raise exception 'NOT_OWNER';
  end if;
end;
$$;

-- 「強制ここで一句！」を発動する。
-- ルームの行をロックしてから判定するので、同時に押されても最初の1人だけが通る。
create function public.trigger_challenge(p_room uuid)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_user uuid := public.require_user();
  v_available_at timestamptz;
  v_challenge uuid;
begin
  if not public.is_room_member(p_room) then
    raise exception 'NOT_MEMBER';
  end if;
  perform 1 from public.rooms where id = p_room for update;
  select max(next_available_at) into v_available_at
  from public.challenges where room_id = p_room;
  if v_available_at is not null and now() < v_available_at then
    raise exception 'COOLDOWN'
      using detail = to_char(v_available_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"');
  end if;
  insert into public.challenges (room_id, triggered_by, started_at, ends_at, next_available_at)
  values (p_room, v_user, now(), now() + interval '10 minutes', now() + interval '1 hour')
  returning id into v_challenge;
  return v_challenge;
end;
$$;

-- メッセージを既読にする
create function public.mark_read(p_room uuid)
returns void
language sql security definer set search_path = ''
as $$
  update public.room_members set last_read_at = now()
  where room_id = p_room and user_id = (select auth.uid());
$$;

-- ---- 画面用のまとめた読み出し（RLS を通るので、見てよいものだけが返る） ----

create function public.challenge_json(c public.challenges)
returns jsonb
language sql stable set search_path = ''
as $$
  select jsonb_build_object(
    'id', c.id,
    'room_id', c.room_id,
    'triggered_by', public.profile_json(c.triggered_by),
    'started_at', c.started_at,
    'ends_at', c.ends_at,
    'next_available_at', c.next_available_at
  );
$$;

create function public.poem_json(p public.poems)
returns jsonb
language sql stable set search_path = ''
as $$
  select jsonb_build_object(
    'id', p.id,
    'challenge_id', p.challenge_id,
    'author', public.profile_json(p.user_id),
    'lines', jsonb_build_array(p.line1, p.line2, p.line3),
    'created_at', p.created_at,
    'reactions', coalesce((
      select jsonb_agg(jsonb_build_object('user_id', r.user_id, 'kind', r.kind))
      from public.reactions r where r.poem_id = p.id
    ), '[]'::jsonb)
  );
$$;

-- 自分が参加しているルームの一覧（メンバー数・未読数・最新のイベントとメッセージ付き）
create function public.my_room_summaries()
returns jsonb
language sql stable set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'room', to_jsonb(r),
    'member_count', (select count(*) from public.room_members x where x.room_id = r.id),
    'unread_count', (
      select count(*) from public.messages msg
      where msg.room_id = r.id
        and msg.sender_id is distinct from m.user_id
        and msg.created_at > m.last_read_at
    ),
    'latest_challenge', (
      select public.challenge_json(c) from public.challenges c
      where c.room_id = r.id order by c.started_at desc limit 1
    ),
    'last_message', (
      select jsonb_build_object(
        'id', msg.id, 'room_id', msg.room_id, 'body', msg.body,
        'created_at', msg.created_at, 'sender', public.profile_json(msg.sender_id)
      )
      from public.messages msg
      where msg.room_id = r.id order by msg.created_at desc limit 1
    )
  )), '[]'::jsonb)
  from public.room_members m
  join public.rooms r on r.id = m.room_id
  where m.user_id = (select auth.uid());
$$;

create function public.get_room_members(p_room uuid)
returns jsonb
language sql stable set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'user', public.profile_json(m.user_id),
    'role', m.role,
    'joined_at', m.joined_at
  ) order by (m.role = 'owner') desc, m.joined_at), '[]'::jsonb)
  from public.room_members m
  where m.room_id = p_room;
$$;

create function public.get_challenge(p_challenge uuid)
returns jsonb
language sql stable set search_path = ''
as $$
  select public.challenge_json(c) from public.challenges c where c.id = p_challenge;
$$;

create function public.latest_challenge(p_room uuid)
returns jsonb
language sql stable set search_path = ''
as $$
  select public.challenge_json(c) from public.challenges c
  where c.room_id = p_room order by c.started_at desc limit 1;
$$;

-- イベントの句（締め切り前は自分の句だけが返る）
create function public.challenge_poems(p_challenge uuid)
returns jsonb
language sql stable set search_path = ''
as $$
  select coalesce(jsonb_agg(public.poem_json(p) order by p.created_at), '[]'::jsonb)
  from public.poems p where p.challenge_id = p_challenge;
$$;

-- ルームのタイムライン（終了したイベントと公開された句。新しい順に30件）
create function public.room_feed(p_room uuid)
returns jsonb
language sql stable set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'challenge', public.challenge_json(c),
    'poems', public.challenge_poems(c.id)
  ) order by c.started_at desc), '[]'::jsonb)
  from (
    select * from public.challenges
    where room_id = p_room and ends_at <= now()
    order by started_at desc limit 30
  ) c;
$$;

-- チャットの履歴（古い順。直近200件）
create function public.get_messages(p_room uuid)
returns jsonb
language sql stable set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', msg.id,
    'room_id', msg.room_id,
    'kind', msg.kind,
    'body', msg.body,
    'created_at', msg.created_at,
    'sender', public.profile_json(msg.sender_id),
    'reply_to', (
      select jsonb_build_object(
        'id', parent.id, 'body', parent.body,
        'sender_name', (public.profile_json(parent.sender_id)) ->> 'display_name'
      )
      from public.messages parent where parent.id = msg.reply_to_id
    ),
    'reactions', coalesce((
      select jsonb_agg(jsonb_build_object('user_id', r.user_id, 'kind', r.kind))
      from public.message_reactions r where r.message_id = msg.id
    ), '[]'::jsonb)
  ) order by msg.created_at), '[]'::jsonb)
  from (
    select * from public.messages
    where room_id = p_room
    order by created_at desc limit 200
  ) msg;
$$;

-- 内部用の関数は、アプリから直接呼べないようにする
revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.record_submission() from public, anon, authenticated;
revoke execute on function public.notify_challenge() from public, anon, authenticated;
revoke execute on function public.notify_message() from public, anon, authenticated;
revoke execute on function public.generate_invite_code() from public, anon, authenticated;

-- ---------------------------------------------------------------------
-- リアルタイム更新（変更をアプリに知らせる。RLS で見られる変更だけが届く）
-- ---------------------------------------------------------------------

alter publication supabase_realtime add table
  public.profiles,
  public.rooms,
  public.room_members,
  public.challenges,
  public.challenge_submissions,
  public.poems,
  public.reactions,
  public.messages,
  public.message_reactions;

-- ---------------------------------------------------------------------
-- 画像（プロフィール画像・ルームアイコン）
-- ---------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('images', 'images', true, 1048576, array['image/png', 'image/jpeg', 'image/gif', 'image/webp'])
on conflict (id) do nothing;

-- 自分のフォルダ（ユーザーID）にだけアップロードできる。表示は公開URLで行う
create policy images_insert_own on storage.objects for insert to authenticated
  with check (bucket_id = 'images' and (storage.foldername(name))[1] = (select auth.uid())::text);
