/* ==========================================================================
   FIXORA — Supabase client
   1. Supabase dashboard → Project Settings → API (or "Connect").
   2. Paste the Project URL and the anon / publishable key below.
      The anon key is SAFE to put in front-end code: Row Level Security in
      schema.sql decides what it can read and write.
      NEVER put the service_role / secret key in any file on GitHub Pages.
   3. Load it on a page as a module:
        <script type="module">
          import { supabase } from './supabase/supabase-client.js';
          const { data } = await supabase.from('categories').select('*');
        </script>
   ========================================================================== */
import { createClient } from 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm';

export const SUPABASE_URL = 'https://YOUR-PROJECT-REF.supabase.co';
export const SUPABASE_ANON_KEY = 'YOUR-ANON-KEY';

export const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

/* Handy wrappers the forms will use when we connect them */

// Register: role is 'client', 'professional' or 'store' (admin cannot be chosen)
export function signUp({ email, password, fullName, phone, role }) {
  return supabase.auth.signUp({
    email,
    password,
    options: { data: { full_name: fullName, phone, role } }
  });
}

export function signIn({ email, password }) {
  return supabase.auth.signInWithPassword({ email, password });
}

export function signOut() {
  return supabase.auth.signOut();
}

// The signed-in person's profile row (role decides which dashboard to open)
export async function getMyProfile() {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return null;
  const { data, error } = await supabase.from('profiles').select('*').eq('id', user.id).single();
  if (error) throw error;
  return data;
}
