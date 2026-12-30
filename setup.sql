create table members (
  id bigint generated always as identity primary key,
  callsign text not null check (char_length(callsign) between 2 and 24),
  role text not null check (char_length(role) between 2 and 40),
  rank text check (char_length(rank) <= 20),
  region text not null check (char_length(region) <= 30),
  youtube text check (char_length(youtube) <= 100),
  reason text not null check (char_length(reason) between 5 and 200),
  intro text not null check (char_length(intro) between 5 and 300),
  created_at timestamptz not null default now()
);
create unique index one_callsign on members (lower(trim(callsign)));
alter table members enable row level security;  -- no direct public access

create function enlist(p_callsign text, p_role text, p_rank text, p_region text,
  p_youtube text, p_reason text, p_intro text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if (select count(*) from members where created_at > now() - interval '1 minute') >= 10 then
    raise exception 'Too many enlistments. Try again in a minute.';
  end if;
  insert into members (callsign, role, rank, region, youtube, reason, intro)
  values (trim(p_callsign), p_role, p_rank, p_region, nullif(trim(p_youtube),''), trim(p_reason), trim(p_intro));
end $$;

-- only public fields leave the database
create function board() returns table (callsign text, role text, youtube text, reason text)
language sql security definer set search_path = public as $$
  select callsign, role, youtube, reason from members order by id desc limit 500
$$;
grant execute on function enlist, board to anon;
