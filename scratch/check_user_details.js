const url = "https://wzotqxrmewmgqetpahrm.supabase.co";
const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY;`nif (!serviceRoleKey) { console.error("Set SUPABASE_SERVICE_ROLE_KEY environment variable"); process.exit(1); }

async function run() {
  try {
    console.log("Checking users in Supabase Auth...");
    const res = await fetch(`${url}/auth/v1/admin/users`, {
      method: 'GET',
      headers: {
        'apikey': serviceRoleKey,
        'Authorization': `Bearer ${serviceRoleKey}`
      }
    });

    if (!res.ok) {
      console.error("Failed to fetch users status:", res.status);
      const errText = await res.text();
      console.error(errText);
      return;
    }

    const data = await res.json();
    console.log(`Total users found: ${data.users.length}`);
    
    const targetEmail = "daricholamide1@gmail.com";
    const user = data.users.find(u => u.email.toLowerCase() === targetEmail.toLowerCase());
    
    if (user) {
      console.log(`\nUser found:`);
      console.log(`ID: ${user.id}`);
      console.log(`Email: ${user.email}`);
      console.log(`Email Confirmed At: ${user.email_confirmed_at}`);
      console.log(`Phone: ${user.phone}`);
      console.log(`Last Sign In: ${user.last_sign_in_at}`);
      console.log(`Metadata:`, JSON.stringify(user.user_metadata, null, 2));
    } else {
      console.log(`\nUser with email "${targetEmail}" does NOT exist in Supabase Auth.`);
      console.log("Existing users in database:");
      data.users.forEach(u => {
        console.log(`- ${u.email} (ID: ${u.id}, Created: ${u.created_at})`);
      });
    }

  } catch (err) {
    console.error("Error:", err);
  }
}

run();
