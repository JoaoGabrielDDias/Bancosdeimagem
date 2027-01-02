begin;
create table public.rota_members(user_id uuid primary key references auth.users on delete cascade, role text not null check(role in ('admin','team')));
create table public.rota_products(sku text primary key check(sku ~ '^[A-Z0-9]{12}$'), item jsonb not null);
create table public.rota_state(id int primary key check(id=1),rev int not null default 0,pack text,images int not null default 0);
insert into public.rota_state(id) values(1);
create table public.rota_photos(code text primary key check(code ~ '^[A-Z0-9]{8}$'),payload jsonb not null,author uuid not null);
alter table public.rota_members enable row level security;
alter table public.rota_products enable row level security;
alter table public.rota_state enable row level security;
alter table public.rota_photos enable row level security;
revoke all on public.rota_members,public.rota_state,public.rota_products,public.rota_photos from public,anon,authenticated;
grant select on public.rota_members,public.rota_state,public.rota_products,public.rota_photos to authenticated;
create policy own_role on public.rota_members for select to authenticated using(user_id=(select auth.uid()));
create policy read_state on public.rota_state for select to authenticated using(exists(select from public.rota_members where user_id=(select auth.uid())));
create policy read_products on public.rota_products for select to authenticated using(exists(select from public.rota_members where user_id=(select auth.uid())));
create policy read_photos on public.rota_photos for select to authenticated using(exists(select from public.rota_members where user_id=(select auth.uid())));
insert into storage.buckets(id,name,public) values('rota-private','rota-private',false);
create policy rota_download on storage.objects for select to authenticated using(bucket_id='rota-private' and exists(select from public.rota_members where user_id=(select auth.uid())));
create policy rota_upload on storage.objects for insert to authenticated with check(bucket_id='rota-private' and exists(select from public.rota_members where user_id=(select auth.uid()) and role='admin'));
create function public.rota_publish(p_rows jsonb,p_pack text,p_rev int) returns void language plpgsql security definer set search_path='' as $$
begin
 if not exists(select from public.rota_members where user_id=auth.uid() and role='admin') then raise exception 'Acesso negado'; end if;
 perform from public.rota_state where id=1 and rev=p_rev for update;
 if not found then raise exception 'Versão alterada. Recarregue a página.'; end if;
 if p_rows is null or jsonb_array_length(p_rows)=0 then raise exception 'Arquivo vazio'; end if;
 if p_pack is not null and not exists(select from storage.objects where bucket_id='rota-private' and name=p_pack) then raise exception 'Pacote ausente'; end if;
 insert into public.rota_products(sku,item) select x->>'sku',x from jsonb_array_elements(p_rows) x
 on conflict(sku) do update set item=excluded.item;
 update public.rota_state set rev=rev+1,pack=coalesce(p_pack,pack) where id=1;
end $$;
create function public.rota_photo(p_code text,p_data jsonb) returns void language plpgsql security definer set search_path='' as $$
declare r text;
begin
 select role into r from public.rota_members where user_id=auth.uid();
 if r is null or not exists(select from public.rota_products where left(sku,8)=p_code) then raise exception 'Acesso ou produto inválido'; end if;
 if p_data is null then
  if r<>'admin' then raise exception 'Somente administrador'; end if;
  delete from public.rota_photos where code=p_code;
 else
  if (p_data->>'c' = p_code and p_data->>'pic' ~ '^data:image/(webp|png|jpeg);base64,' and length(p_data::text)<2000000 and jsonb_array_length(p_data->'vec') between 1 and 4096 and not exists(select from jsonb_array_elements(p_data->'vec') v where jsonb_typeof(v)<>'number')) is not true then raise exception 'Foto inválida'; end if;
  insert into public.rota_photos values(p_code,p_data,auth.uid())
   on conflict(code) do update set payload=excluded.payload,author=excluded.author where r='admin' or public.rota_photos.author=auth.uid();
  if not found then raise exception 'Outra pessoa já vinculou uma foto'; end if;
 end if;
 update public.rota_state set images=images+1 where id=1;
end $$;
revoke all on function public.rota_publish(jsonb,text,int),public.rota_photo(text,jsonb) from public,anon;
grant execute on function public.rota_publish(jsonb,text,int),public.rota_photo(text,jsonb) to authenticated;
commit;

create schema if not exists rota_private;
revoke all on schema rota_private from public,anon,authenticated;
create table rota_private.invites(email text primary key,role text not null check(role in ('admin','team')));
alter table rota_private.invites enable row level security;
revoke all on rota_private.invites from public,anon,authenticated;
create function public.rota_accept() returns void language plpgsql security definer set search_path='' as $$
begin
with invitation as (delete from rota_private.invites i using auth.users u where u.id=auth.uid() and u.email_confirmed_at is not null and lower(u.email)=i.email returning i.role)
insert into public.rota_members(user_id,role) select auth.uid(),role from invitation on conflict(user_id) do nothing;
end $$;
revoke all on function public.rota_accept() from public,anon;
grant execute on function public.rota_accept() to authenticated;
