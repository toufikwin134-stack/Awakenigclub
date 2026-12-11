module.exports = async (req, res) => {
  if (req.method !== 'POST') return res.status(405).end();
  const { name, email, interest } = req.body || {};
  const okEmail = /^[^@\s]+@[^@\s]+\.[a-z]{2,}$/i.test(email || '') && !/\.con$/i.test(email);
  if (!name || !interest || !okEmail) {
    return res.status(400).json({ error: 'Invalid details' });
  }
  const db = await fetch(process.env.SUPABASE_URL + '/rest/v1/join_requests', {
    method: 'POST',
    headers: { apikey: process.env.SUPABASE_KEY || process.env.SUPABASE_PUBLISHABLE_KEY || process.env.SUPABASE_ANON_KEY, 'Content-Type': 'application/json' },
    body: JSON.stringify({ name, email, interest })
  });
  if (!db.ok) return res.status(500).json({ error: 'Save failed' });
  try {
    await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: 'Bearer ' + process.env.RESEND_API_KEY,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        from: 'Awakening Club <onboarding@resend.dev>',
        to: [process.env.ADMIN_EMAIL],
        subject: 'New join request: ' + name,
        text: 'Name: ' + name + '\nEmail: ' + email + '\nInterest: ' + interest
      })
    });
  } catch (e) {}
  res.status(200).json({ ok: true });
};