create or replace function public.set_shared_item_bought(
  p_share_token text,
  p_item_id text,
  p_bought boolean
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_wishlist_id uuid;
  target_owner_id uuid;
begin
  select id, owner_id
    into target_wishlist_id, target_owner_id
  from public.wishlists
  where share_token::text = p_share_token;

  if target_wishlist_id is null
    or (select auth.uid()) = target_owner_id
    or p_bought is null
  then
    return false;
  end if;

  if not exists (
    select 1
    from public.wishlist_items
    where id = p_item_id
      and wishlist_id = target_wishlist_id
      and status <> 'No longer want'
  ) then
    return false;
  end if;

  if p_bought then
    insert into public.gift_reservations (item_id)
    values (p_item_id)
    on conflict (item_id) do nothing;
  else
    delete from public.gift_reservations
    where item_id = p_item_id;
  end if;

  return true;
end;
$$;

revoke all on function public.set_shared_item_bought(text, text, boolean) from public;
grant execute on function public.set_shared_item_bought(text, text, boolean) to anon, authenticated;
