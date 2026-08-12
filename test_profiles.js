const https = require('https');

function getProfiles() {
  const url = "https://wzotqxrmewmgqetpahrm.supabase.co/rest/v1/profiles?select=*";
  const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY;`nif (!serviceRoleKey) { console.error("Set SUPABASE_SERVICE_ROLE_KEY environment variable"); process.exit(1); }
  
  const options = {
    method: 'GET',
    headers: {
      'apikey': serviceRoleKey,
      'Authorization': 'Bearer ' + serviceRoleKey
    }
  };
  
  const req = https.request(url, options, (res) => {
    let data = '';
    res.on('data', (chunk) => {
      data += chunk;
    });
    res.on('end', () => {
      console.log('Status Code:', res.statusCode);
      try {
        const json = JSON.parse(data);
        console.log('Profiles count:', json.length);
        json.forEach(p => {
          console.log(`ID: ${p.id}, Name: ${p.full_name}, Role: ${p.role}, Status: ${p.status}`);
        });
      } catch (e) {
        console.log('Raw output:', data);
      }
    });
  });
  
  req.on('error', (err) => {
    console.error('Error:', err);
  });
  
  req.end();
}

getProfiles();
