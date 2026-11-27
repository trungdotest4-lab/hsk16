"use client";

import { createClient, type SupabaseClient } from "@supabase/supabase-js";

// Project Supabase "hsk16". Khóa publishable là khóa công khai (vẫn nằm trong mã trang
// gửi cho trình duyệt), quyền truy cập dữ liệu do RLS trong supabase/schema.sql quyết định.
// Ghi thẳng ở đây để không phụ thuộc biến môi trường trên Vercel (từng trỏ vào project đã bị xóa).
const SUPABASE_URL = "https://lndxjrtfvsmvlwzjimyh.supabase.co";
const SUPABASE_KEY = "sb_publishable_242XeXBDFJ5sa17qjI60QA_Bv1hSsxk";

let client: SupabaseClient | null = null;

// Trả về client Supabase dùng chung phía trình duyệt
export function getSupabase(): SupabaseClient | null {
  if (client) return client;
  client = createClient(SUPABASE_URL, SUPABASE_KEY);
  return client;
}
