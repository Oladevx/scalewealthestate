const url = "https://wzotqxrmewmgqetpahrm.supabase.co";
const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY;`nif (!serviceRoleKey) { console.error("Set SUPABASE_SERVICE_ROLE_KEY environment variable"); process.exit(1); }

async function run() {
  try {
    console.log("Fetching DB OpenAPI schema...");
    const res = await fetch(`${url}/rest/v1/`, {
      method: 'GET',
      headers: {
        'apikey': serviceRoleKey,
        'Authorization': `Bearer ${serviceRoleKey}`
      }
    });

    if (!res.ok) {
      console.error("Failed to fetch schema status:", res.status);
      return;
    }

    const data = await res.json();
    console.log("Tables found in database:");
    const tables = Object.keys(data.definitions);
    console.log(JSON.stringify(tables, null, 2));

    console.log("\nDetails of tables:");
    for (const tableName of tables) {
      const properties = Object.keys(data.definitions[tableName].properties || {});
      console.log(`- Table [${tableName}]: ${properties.join(', ')}`);
    }

  } catch (err) {
    console.error("Error:", err);
  }
}

run();
