begin;
create or replace function public.prevent_category_cycle() returns trigger language plpgsql set search_path=public as $$declare cycle_found boolean;begin
if new.parent_id is null then return new;end if;
if new.parent_id=new.id then raise exception 'A category cannot be its own parent';end if;
with recursive ancestors(id,parent_id,path) as (
select id,parent_id,array[id] from categories where id=new.parent_id
union all select c.id,c.parent_id,a.path||c.id from categories c join ancestors a on c.id=a.parent_id where not c.id=any(a.path)
) select exists(select 1 from ancestors where id=new.id) into cycle_found;
if cycle_found then raise exception 'Category cycle rejected';end if;
return new;end$$;
create trigger categories_no_cycle before insert or update of parent_id on categories for each row execute function prevent_category_cycle();
commit;