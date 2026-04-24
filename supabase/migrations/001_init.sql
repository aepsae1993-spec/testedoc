-- =============================================
-- E-Document System — Supabase Schema
-- Run this in Supabase SQL Editor
-- =============================================

-- Enable UUID extension
create extension if not exists "uuid-ossp";

-- =============================================
-- TABLE: teachers (บุคลากร/ครู)
-- =============================================
create table if not exists public.teachers (
  id            text primary key,              -- รหัสครู เช่น t1, t2
  name          text not null,
  department    text not null,
  line_user_id  text default '',
  drive_folder_id text default '',
  created_at    timestamptz default now(),
  updated_at    timestamptz default now()
);

-- =============================================
-- TABLE: documents (เอกสาร)
-- =============================================
create table if not exists public.documents (
  id              text primary key default ('DOC_' || extract(epoch from now())::bigint::text),
  doc_no          text not null,               -- เลขรับ เช่น 001/2568
  title           text not null,               -- ชื่อเรื่อง
  sender          text not null,               -- ผู้ส่ง
  status          text not null default 'รอ ผอ. พิจารณา',
  file_url        text default '',             -- Google Drive URL (ไฟล์หลัก)
  attachment_url  text default '',             -- Google Drive URL (ไฟล์แนบ)
  note            text default '',
  target          text default '',             -- "all" หรือ "t1,t2,t3"
  tracking_data   jsonb default '{}',          -- {"t1":"read","t2":"completed"}
  urgent          text default '',             -- "ด่วนมาก" หรือ ""
  created_at      timestamptz default now(),
  updated_at      timestamptz default now()
);

-- =============================================
-- TABLE: line_groups (กลุ่ม LINE OA)
-- =============================================
create table if not exists public.line_groups (
  id          uuid primary key default uuid_generate_v4(),
  group_id    text unique not null,
  group_name  text default 'กลุ่มใหม่',
  status      text default 'active',
  added_at    timestamptz default now(),
  note        text default ''
);

-- =============================================
-- TABLE: settings (การตั้งค่าระบบ)
-- =============================================
create table if not exists public.settings (
  key         text primary key,
  value       text not null,
  description text default '',
  updated_at  timestamptz default now()
);

-- ข้อมูลตั้งต้น settings
insert into public.settings (key, value, description) values
  ('CURRENT_YEAR', (extract(year from now()) + 543)::text, 'ปี พ.ศ. ปัจจุบัน'),
  ('LAST_RUNNING_NO', '0', 'เลขรันล่าสุด'),
  ('SCHOOL_NAME', 'โรงเรียนของคุณ', 'ชื่อโรงเรียน'),
  ('DIRECTOR_LINE_USER_ID', '', 'LINE User ID ของผู้อำนวยการ'),
  ('DIRECTOR_NAME', 'ผอ.', 'ชื่อผู้อำนวยการ'),
  ('CLERK_LINE_USER_ID', '', 'LINE User ID ของธุรการ'),
  ('CLERK_NAME', 'ธุรการ', 'ชื่อธุรการ')
on conflict (key) do nothing;

-- =============================================
-- ROW LEVEL SECURITY (เปิดไว้ ใช้ service_role จาก API)
-- =============================================
alter table public.teachers enable row level security;
alter table public.documents enable row level security;
alter table public.line_groups enable row level security;
alter table public.settings enable row level security;

-- Policy: ให้ anon / authenticated อ่าน-เขียนได้ (ระบบนี้ auth ทำเอง)
create policy "allow_all_teachers" on public.teachers for all using (true) with check (true);
create policy "allow_all_documents" on public.documents for all using (true) with check (true);
create policy "allow_all_line_groups" on public.line_groups for all using (true) with check (true);
create policy "allow_all_settings" on public.settings for all using (true) with check (true);

-- =============================================
-- STORAGE BUCKET: school-assets (โลโก้โรงเรียน)
-- =============================================
insert into storage.buckets (id, name, public) 
values ('school-assets', 'school-assets', true)
on conflict (id) do nothing;

-- Policy: ให้ public อ่านได้, ต้อง service_role เพื่อเขียน
create policy "public read school-assets" on storage.objects
  for select using (bucket_id = 'school-assets');

create policy "service role write school-assets" on storage.objects
  for insert with check (bucket_id = 'school-assets');

create policy "service role update school-assets" on storage.objects
  for update using (bucket_id = 'school-assets');

-- =============================================
-- INDEXES
-- =============================================
create index if not exists idx_documents_status on public.documents(status);
create index if not exists idx_documents_created_at on public.documents(created_at desc);
create index if not exists idx_documents_doc_no on public.documents(doc_no);

-- =============================================
-- ตัวอย่างข้อมูลครู (ลบออกได้หลัง setup จริง)
-- =============================================
insert into public.teachers (id, name, department) values
  ('t1', 'ครูสมชาย ใจดี', 'คณิตศาสตร์'),
  ('t2', 'ครูสมหญิง รักเรียน', 'ภาษาไทย'),
  ('t3', 'ครูวิทยา ก้าวหน้า', 'วิทยาศาสตร์')
on conflict (id) do nothing;
