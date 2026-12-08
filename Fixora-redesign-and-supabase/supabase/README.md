# Fixora × Supabase

## 1. Create the project
1. Sign in at [supabase.com](https://supabase.com) and click **New project**.
2. Name it `fixora`, choose a strong database password and save it somewhere safe.
3. Pick the region closest to South Africa (for example **Africa (Cape Town)** if it's offered, otherwise **West EU (London/Ireland)**).

## 2. Create the tables
1. Open **SQL Editor → New query**.
2. Paste all of [`schema.sql`](schema.sql) and click **Run**.
3. Check **Table Editor**. You should see 23 tables, with **Categories** already filled in.

## 3. Connect the website
1. Go to **Project Settings → API** and copy the **Project URL** and the **anon / publishable key**.
2. Paste them into [`supabase-client.js`](supabase-client.js).
3. Never commit the **service_role / secret** key.

## 4. Auth settings
- **Authentication → Providers → Email** should be on. Leave **Confirm email** on for real users, or turn it off while you test.
- Under **Authentication → URL Configuration**, add `https://tmosetlha.github.io/FIXORA_PROTOTYPE_MOCKBOARDS/` as the Site URL.

## 5. Make yourself an admin
Sign up through the site first, then run this in the SQL Editor:
```sql
update public.profiles set role = 'admin'
where id = (select id from auth.users where email = 'you@example.com');
```

## What's in the database
| Area | Tables |
|---|---|
| People | `profiles` (one per user, with role), `professional_profiles`, `professional_categories`, `portfolio_items`, `saved_professionals`, `categories` |
| Hardware | `stores`, `products`, `orders`, `order_items` |
| Jobs | `jobs`, `job_applications` (quotes) |
| Messaging | `conversations`, `conversation_members`, `messages` |
| Agreements and money | `agreements` (versioned mini-contracts), `milestones`, `payments` (records only, no card data) |
| Trust | `reviews`, `notifications`, `verification_requests`, `reports` (incl. disputes), `audit_log` |

**Security built in:**
- Row Level Security is on for every table.
- Nobody can make themselves an admin.
- Only the client of a completed job can review it.
- Only the people in a conversation can read its messages.
- Payment status can only be changed by the server (the payment provider's webhook), never by the browser.
