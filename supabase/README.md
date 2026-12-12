# Supabase resources page setup

`resources.html` is a responsive, static HTML resource hub styled to match the home page. It has separate **Lessons**, **Exams**, and **Presentations** sections. Visitors can download published files without signing in; approved admins can sign in to manage resources, multilingual events, and join requests.

## One-time Supabase setup

1. Open the Supabase project used by the site and go to **SQL Editor**.
2. Copy the complete contents of [`setup.sql`](setup.sql) into a new query and click **Run**. It is safe to rerun on an existing project or the earlier link-based resource setup. It creates/upgrades the resource tables, public storage buckets, and row/storage policies. The `event-images` bucket accepts images up to 2 MB. Join requests use the existing `public.join_requests` table permissions and RLS policies.
3. Run [`events.sql`](events.sql) once after `setup.sql`. It adds the multilingual events table and its row-level security policies without changing existing data. Published events are public; only users already in `admin_users` can create or delete them.
4. Go to **Authentication → Users** and create an email/password account for each administrator. Do not enable public sign-ups for this page.
5. Copy an admin's user UUID, return to **SQL Editor**, and run this once for each admin (replace the example UUID):

   ```sql
   insert into public.admin_users (user_id) values ('YOUR-AUTH-USER-UUID');
   ```

Only people explicitly added to `admin_users` can publish/delete resources or events, or manage join requests. Never add an untrusted user's ID.

## Using the page

After Vercel deploys the commit and the SQL setup is complete, open `/resources.html` and sign in. Admins can publish Lessons, Exams, or Presentations, manage multilingual events, review join requests, and open a prefilled email draft for accepted or rejected applicants. Visitors can download published files without an account. The public bucket means uploaded documents are public—do not upload private or sensitive files.

The URL and publishable key in `resources.html` are browser-safe configuration. Never put a Supabase `service_role` or secret key in client-side code. If using a different Supabase project, replace those two browser config values with that project's URL and publishable key.
