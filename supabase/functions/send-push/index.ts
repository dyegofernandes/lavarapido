// Supabase Edge Function: envia push FCM (popup no celular)
// Deploy: supabase functions deploy send-push
// Secret: FCM_SERVER_KEY = Server key do Firebase Cloud Messaging (Legacy)

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: cors });
  }

  try {
    const { user_id, title, body } = await req.json();
    if (!user_id || !title) {
      return new Response(JSON.stringify({ error: 'user_id e title obrigatórios' }), {
        status: 400,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );

    const { data: tokens, error } = await supabase
      .from('device_tokens')
      .select('token')
      .eq('user_id', user_id);

    if (error) throw error;
    const fcmKey = Deno.env.get('FCM_SERVER_KEY');
    if (!fcmKey) {
      return new Response(JSON.stringify({ error: 'FCM_SERVER_KEY não configurada', sent: 0 }), {
        status: 200,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    let sent = 0;
    for (const row of tokens ?? []) {
      const token = row.token as string;
      if (!token || token.startsWith('pending-')) continue;

      const res = await fetch('https://fcm.googleapis.com/fcm/send', {
        method: 'POST',
        headers: {
          Authorization: `key=${fcmKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          to: token,
          priority: 'high',
          notification: {
            title,
            body: body ?? '',
            sound: 'default',
            android_channel_id: 'lavarapido_alertas',
          },
          data: { title, body: body ?? '' },
        }),
      });

      if (res.ok) sent++;
    }

    return new Response(JSON.stringify({ sent }), {
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  } catch (e) {
    return new Response(JSON.stringify({ error: String(e) }), {
      status: 500,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }
});
