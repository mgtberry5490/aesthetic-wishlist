alter table public.wishlist_items
  add column if not exists size text not null default '' check (char_length(size) <= 80),
  add column if not exists color text not null default '' check (char_length(color) <= 80),
  add column if not exists is_clothing boolean not null default false;

create or replace function public.get_shared_wishlist(p_share_token text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'displayName', nullif(w.display_name, ''),
    'items',
    coalesce(
      jsonb_agg(
        jsonb_build_object(
          'id', i.id,
          'title', i.title,
          'productUrl', i.product_url,
          'imageUrl', i.image_url,
          'notes', i.notes,
          'status', i.status,
          'isClothing', i.is_clothing,
          'size', i.size,
          'color', i.color,
          'addedAt', i.added_at,
          'reserved', case
            when (select auth.uid()) = w.owner_id then false
            else r.item_id is not null
          end
        ) order by i.added_at desc
      ) filter (where i.id is not null),
      '[]'::jsonb
    )
  )
  from public.wishlists w
  left join public.wishlist_items i
    on i.wishlist_id = w.id
    and i.status <> 'No longer want'
  left join public.gift_reservations r on r.item_id = i.id
  where w.share_token::text = p_share_token
  group by w.id, w.owner_id, w.display_name;
$$;

alter table public.wishlist_items
  drop column if exists priority;
