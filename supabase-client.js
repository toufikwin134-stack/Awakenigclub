import { createClient } from 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm';

const supabaseUrl = 'https://doyznzjijczovnzacyzo.supabase.co';
const supabasePublishableKey = 'sb_publishable_eidNFgVcBdzdzg5xClgcfQ_CUTA_HcU';

export const supabase = createClient(supabaseUrl, supabasePublishableKey);
