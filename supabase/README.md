# Awakening Club Supabase setup

The static site uses Supabase for its public resource and event listings and for the existing admin sign-in flow. The browser uses the project's publishable key; no service-role or secret key belongs in website code.

## One-time setup

1. Open the Supabase project used by the site and go to **SQL Editor**.
2. Run the complete [`setup.sql`](setup.sql). It creates/upgrades the resource tables and policies, creates the events table and poster bucket, and applies the relevant row and storage policies. The script is safe to rerun.
3. In **Authentication → Users**, create an email/password account for each administrator. Do not enable public sign-ups for these admin pages.
4. Add each administrator's user UUID to the existing `admin_users` table:

   ```sql
   insert into public.admin_users (user_id) values ('YOUR-AUTH-USER-UUID');
   ```

Only users explicitly added to `admin_users` can manage resources, join requests, or events. Never add an untrusted user's ID.

## Events

After Vercel deploys the site, open `/events.html`. Visitors can browse published upcoming events and follow registration links; selecting **Event details** expands the event description. Approved admins can sign in on that page to create, edit, publish, and delete events, including uploading posters (PNG, JPEG, or WebP up to 5 MB). Draft events are visible only to approved admins. Poster files are public so they can be displayed on the site; do not upload private or sensitive images.

Event data is stored in `public.events`. The `club-event-posters` storage bucket is public for reads and restricted to approved admins for uploads and deletes. RLS is enforced by Supabase independently of the page's admin interface.

## Resources and membership

The existing `/resources.html` page continues to publish and download lessons, exams, and presentations and to review join requests. The existing membership form and its API are unchanged.

The Supabase URL and publishable key used by the pages are browser-safe configuration already used by the site. If switching projects, update the shared `supabase-client.js` configuration to that project's URL and publishable key. Never put a `service_role` or secret key in client-side code.
