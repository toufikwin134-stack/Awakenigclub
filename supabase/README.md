# Supabase resources page setup

The static site now has a resource hub at `resources.html`. It lists published lessons, presentations, and exams. Admins sign in with Supabase Auth and can publish a title, description, and a link to the resource, or delete an entry.

## Configure the database

1. In the Supabase project configured in `resources.html`, open **SQL Editor**.
2. Run the contents of [`setup.sql`](setup.sql).
3. In **Authentication → Users**, create an account for each site administrator (email/password; do not enable public sign-ups just for this page).
4. Copy the admin user's UUID and, in SQL Editor, run:

   ```sql
   insert into public.admin_users (user_id) values ('YOUR-AUTH-USER-UUID');
   ```

   Only users explicitly added to `admin_users` can publish or delete. Never add an untrusted user's ID.

## Publish resources

Open `resources.html` on the deployed website, sign in using an approved admin account, and submit the resource type, title, and an `https://` or `http://` link. The linked file should be hosted somewhere students can access. Public visitors can see only published rows. Row Level Security is enabled and is the actual access-control boundary; hiding the admin form is not relied on for security.

The Supabase URL and publishable key in the page are browser-safe configuration values. Do not put a Supabase `service_role` or secret key in this static site. If you use a different Supabase project, update both values in `resources.html`.
