// Deletes the calling user's auth.users row entirely (fuel_logs and
// service_records cascade via their `on delete cascade` foreign keys).
//
// This function must run with the SERVICE ROLE key -- never embed that key
// in the Flutter app. Deploy with:
//   supabase functions deploy delete-account
// The service role key is read from the function's own environment
// (SUPABASE_SERVICE_ROLE_KEY, set automatically by Supabase for edge
// functions) -- it is never hardcoded here or passed in from the client.
//
// Call from the app once deployed:
//   await Supabase.instance.client.functions.invoke('delete-account');

import { createClient } from 'jsr:@supabase/supabase-js@2'

Deno.serve(async (req) => {
  const authHeader = req.headers.get('Authorization')
  if (!authHeader) {
    return new Response(JSON.stringify({ error: 'Missing Authorization header' }), { status: 401 })
  }

  // Client scoped to the caller's own JWT, used only to identify who is asking.
  const callerClient = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_ANON_KEY')!,
    { global: { headers: { Authorization: authHeader } } },
  )
  const { data: userData, error: userError } = await callerClient.auth.getUser()
  if (userError || !userData.user) {
    return new Response(JSON.stringify({ error: 'Not authenticated' }), { status: 401 })
  }

  // Admin client, service-role scoped, used only to perform the deletion.
  const adminClient = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  )
  const { error: deleteError } = await adminClient.auth.admin.deleteUser(userData.user.id)
  if (deleteError) {
    return new Response(JSON.stringify({ error: deleteError.message }), { status: 500 })
  }

  return new Response(JSON.stringify({ success: true }), { status: 200 })
})
