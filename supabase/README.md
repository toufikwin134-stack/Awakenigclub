# Supabase resources page setup

`resources.html` is a responsive, static HTML resource hub styled to match the home page. It has separate **Lessons**, **Exams**, and **Presentations** sections. Visitors can download published files without signing in; approved admins can sign in to upload or delete.

## One-time Supabase setup

1. Open the Supabase project used by the site and go to **SQL Editor**.
2. Copy the complete contents of [`setup.sql`](setup.sql) into a new query and click **Run**. It is safe to run on a new project or the earlier link-based resource setup. It creates/upgrades the tables, public storage bucket, and row/storage policies.
3. Go to **Authentication → Users** and create an email/password account for each administrator. Do not enable public sign-ups for this page.
4. Copy an admin's user UUID, return to **SQL Editor**, and run this once for each admin (replace the example UUID):

   ```sql
   insert into public.admin_users (user_id) values ('YOUR-AUTH-USER-UUID');
   ```

Only people explicitly added to `admin_users` can upload or delete. Never add an untrusted user's ID.

## Using the page

After Vercel deploys the commit, open `/resources.html`, sign in, choose Lessons, Exams, or Presentations, enter a title and description, and select a PDF, PPTX, or DOCX file no larger than 50 MB. Visitors can download published resources without an account. The public bucket means uploaded documents are public—do not upload private or sensitive files.

The URL and publishable key in `resources.html` are browser-safe configuration. Never put a Supabase `service_role` or secret key in client-side code. If using a different Supabase project, replace those two browser config values with that project's URL and publishable key.
