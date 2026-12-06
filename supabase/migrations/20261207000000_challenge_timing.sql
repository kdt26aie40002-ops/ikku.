-- =====================================================================
-- 「強制ここで一句！」の時間を変える
--
--   - 投稿の制限時間: 10分 → 3分
--   - 発動の間隔: 1ルームにつき1時間に1回 → 3時間に1回
--
-- 変えるのは発動の関数だけ。すでに発動したイベントの時刻はそのままで、
-- 次に発動したイベントから新しい時間になる。
-- （同時に押されたときの判定と、二重防止の排他制約は今まで通り）
-- =====================================================================

create or replace function public.trigger_challenge(p_room uuid)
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
  values (p_room, v_user, now(), now() + interval '3 minutes', now() + interval '3 hours')
  returning id into v_challenge;
  return v_challenge;
end;
$$;
