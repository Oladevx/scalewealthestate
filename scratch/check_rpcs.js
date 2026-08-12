const url = "https://wzotqxrmewmgqetpahrm.supabase.co";
const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY;`nif (!serviceRoleKey) { console.error("Set SUPABASE_SERVICE_ROLE_KEY environment variable"); process.exit(1); }

async function run() {
  try {
    const res = await fetch(`${url}/rest/v1/`, {
      headers: { 'apikey': serviceRoleKey, 'Authorization': `Bearer ${serviceRoleKey}` }
    });
    const data = await res.json();
    console.log("RPC paths:");
    const rpcs = Object.keys(data.paths).filter(p => p.startsWith("/rpc/"));
    console.log(rpcs);
  } catch (err) {
    console.error(err);
  }
}
run();
