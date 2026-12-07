-- =====================================================================
-- デモ用: 「強制ここで一句！」の待ち時間（発動制限）をリセットする
--
--   - 自分が参加しているすべてのルームで待ち時間をなくし、すぐに発動できるようにする
--   - 開催中のイベントは止めない（締め切りの直後から発動できるようになる）
--   - 戻り値は、待ち時間をなくしたルームの数
--
-- ルームのメンバーなら誰でも使えるので、「3時間に1回」の制限は事実上なくなる。
-- デモをやめて本番として使うときは、この関数を消す:
--   drop function public.reset_trigger_cooldowns();
-- =====================================================================

create function public.reset_trigger_cooldowns()
returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  v_user uuid := public.require_user();
  v_count integer;
begin
  -- 「次に発動できる時刻」を、いま（開催中なら締め切り）まで早める。
  -- 期間を縮めるだけなので、二重防止の排他制約（challenges_no_overlap）にはかからない
  update public.challenges c
  set next_available_at = greatest(c.ends_at, now())
  where c.next_available_at > greatest(c.ends_at, now())
    and exists (
      select 1 from public.room_members m
      where m.room_id = c.room_id and m.user_id = v_user
    );
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;
