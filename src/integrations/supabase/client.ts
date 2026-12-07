import { createClient } from '@supabase/supabase-js';
import type { Database } from './types';

// Reads GitHub Secrets first, falls back to your independent Supabase project if Lovable strips env vars
const SUPABASE_URL = 
  import.meta.env.VITE_SUPABASE_URL || "https://pporcfmhtctyewmlkoag.supabase.co";

const SUPABASE_KEY = 
  import.meta.env.VITE_SUPABASE_ANON_KEY || 
  import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY || 
  "YOUR_SUPABASE_ANON_KEY_HERE";

export const supabase = createClient<Database>(SUPABASE_URL, SUPABASE_KEY, {
  auth: {
    storage: localStorage,
    persistSession: true,
    autoRefreshToken: true,
  }
});
