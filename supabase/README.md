# Supabase resources page setup

The static site has a resource hub at `resources.html`. It lists lessons, presentations, and exams. Approved admins can sign in and upload PDF, PPTX, or DOCX files (maximum 50 MB), and delete resources. Visitors can download published files.

## Configure the database and storage

1. In the Supabase project configured in `resources.html`, open **SQL Editor**.
2. Run the contents of [`setup.sql`](setup.sql). This creates or upgrades the tables, configures the public `club-resources` bucket with a 50 MB file limit and accepted MIME types, and applies policies that restrict uploads/deletes and publishing/deleting records to approved admins.
3. In **Authentication → Users**, create an account for each site administrator (email/password; do not enable public sign-ups just for this page).
4. Copy the admin user's UUID and, in SQL Editor, run:

   ```sql
   insert into public.admin_users (user_id) values ('YOUR-AUTH-USER-UUID');
   ```

   Only users explicitly added to `admin_users` can publish or delete. Never add an untrusted user's ID.

## Upload resources

Open `resources.html` on the deployed website, sign in with an approved admin account, and choose a resource type, title, optional description, and a PDF/PPTX/DOCX file of no more than 50 MB. The bucket is public so students can download published resources without signing in; its upload and delete policies still require an approved admin. Do not store sensitive or private documents in this public bucket.

The Supabase URL and publishable key in the page are browser-safe configuration values. Do not put a Supabase `service_role` or secret key in this static site. If you use a different Supabase project, update both values in `resources.html`.
