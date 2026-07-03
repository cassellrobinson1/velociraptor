-- Storage RLS policies for the private `essays` and `attachments` buckets.
--
-- Files are stored under a per-user folder: `<user_id>/<uuid>-<filename>`.
-- These policies ensure a user can only read/write/delete objects inside
-- their own `<user_id>/` prefix. Without explicit policies, storage.objects
-- defaults to deny for the `authenticated` role, which would also break
-- legitimate uploads, so this migration is both a security control and a
-- correctness fix.

-- Ensure buckets exist and are private. (Idempotent: safe on re-run.)
insert into storage.buckets (id, name, public)
values
    ('essays', 'essays', false),
    ('attachments', 'attachments', false)
on conflict (id) do update set public = false;

-- Helper predicate: the first path segment must equal the caller's uid.
-- storage.foldername(name) returns the path segments as a text[].

-- essays bucket ----------------------------------------------------------
create policy "essays owner read"
    on storage.objects for select
    to authenticated
    using (
        bucket_id = 'essays'
        and (storage.foldername(name))[1] = auth.uid()::text
    );

create policy "essays owner insert"
    on storage.objects for insert
    to authenticated
    with check (
        bucket_id = 'essays'
        and (storage.foldername(name))[1] = auth.uid()::text
    );

create policy "essays owner update"
    on storage.objects for update
    to authenticated
    using (
        bucket_id = 'essays'
        and (storage.foldername(name))[1] = auth.uid()::text
    )
    with check (
        bucket_id = 'essays'
        and (storage.foldername(name))[1] = auth.uid()::text
    );

create policy "essays owner delete"
    on storage.objects for delete
    to authenticated
    using (
        bucket_id = 'essays'
        and (storage.foldername(name))[1] = auth.uid()::text
    );

-- attachments bucket -----------------------------------------------------
create policy "attachments owner read"
    on storage.objects for select
    to authenticated
    using (
        bucket_id = 'attachments'
        and (storage.foldername(name))[1] = auth.uid()::text
    );

create policy "attachments owner insert"
    on storage.objects for insert
    to authenticated
    with check (
        bucket_id = 'attachments'
        and (storage.foldername(name))[1] = auth.uid()::text
    );

create policy "attachments owner update"
    on storage.objects for update
    to authenticated
    using (
        bucket_id = 'attachments'
        and (storage.foldername(name))[1] = auth.uid()::text
    )
    with check (
        bucket_id = 'attachments'
        and (storage.foldername(name))[1] = auth.uid()::text
    );

create policy "attachments owner delete"
    on storage.objects for delete
    to authenticated
    using (
        bucket_id = 'attachments'
        and (storage.foldername(name))[1] = auth.uid()::text
    );
