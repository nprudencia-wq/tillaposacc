import { createClient } from '@supabase/supabase-js';
import type { Database } from './types';

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL;
const supabaseKey =
  import.meta.env.VITE_SUPABASE_ANON_KEY ||
  import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY;

// Catch missing or generic URLs immediately instead of failing with a CORS error
if (
  !supabaseUrl ||
  supabaseUrl === 'https://supabase.co' ||
  !supabaseUrl.includes('.supabase.co')
) {
  throw new Error(
    `Invalid VITE_SUPABASE_URL: "${supabaseUrl}". Check your .env file or GitHub Secrets.`
  );
}

if (!supabaseKey) {
  throw new Error(
    'Missing Supabase Key. Set VITE_SUPABASE_ANON_KEY in your .env file or GitHub Secrets.'
  );
}

export const supabase = createClient<Database>(supabaseUrl, supabaseKey, {
  auth: {
    storage: localStorage,
    persistSession: true,
    autoRefreshToken: true,
  },
});
