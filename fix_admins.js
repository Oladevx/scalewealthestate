const https = require('https');

function fixAdmins() {
  const supabaseUrl = "https://wzotqxrmewmgqetpahrm.supabase.co";
  const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY;`nif (!serviceRoleKey) { console.error("Set SUPABASE_SERVICE_ROLE_KEY environment variable"); process.exit(1); }
  
  // Endpoint to update profiles table where role is admin
  const url = new URL(supabaseUrl + "/rest/v1/profiles?role=eq.admin");
  
  const payload = JSON.stringify({
    status: 'approved'
  });
  
  const options = {
    hostname: url.hostname,
    port: 443,
    path: url.pathname + url.search,
    method: 'PATCH',
    headers: {
      'apikey': serviceRoleKey,
      'Authorization': 'Bearer ' + serviceRoleKey,
      'Content-Type': 'application/json',
      'Prefer': 'return=representation'
    }
  };
  
  const req = https.request(options, (res) => {
    let data = '';
    console.log('Status Code:', res.statusCode);
    
    res.on('data', (chunk) => {
      data += chunk;
    });
    
    res.on('end', () => {
      console.log('Response:', data);
    });
  });
  
  req.on('error', (err) => {
    console.error('Error:', err);
  });
  
  req.write(payload);
  req.end();
}

fixAdmins();
