
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { withSupabase } from "jsr:@supabase/server@^1";

interface ProvisionPayload {
  email?: string;
  full_name?: string;
  role?: string;
}

const allowedRoles = ["admin", "site_manager", "client"];

console.info("provision-user function loaded");

export default {
  fetch: withSupabase({ auth: ["user"] }, async (req, ctx) => {
    if (req.method !== "POST") {
      return Response.json(
        { error: "Method not allowed" },
        { status: 405 },
      );
    }

    try {
      const input: ProvisionPayload = await req.json();

      const email = input.email?.trim().toLowerCase();
      const fullName = input.full_name?.trim();
      const role = input.role;

      // Extract first name for personalized authentication emails.
      const firstName = fullName?.split(/\s+/)[0];

      // 1. Validate request data.
      if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
        return Response.json(
          { error: "A valid email is required" },
          { status: 400 },
        );
      }

      if (!fullName) {
        return Response.json(
          { error: "Full name is required" },
          { status: 400 },
        );
      }

      if (!role || !allowedRoles.includes(role)) {
        return Response.json(
          { error: "Invalid profile role" },
          { status: 400 },
        );
      }

      // 2. Check active administrator status BEFORE
      // sending an invitation or creating an Auth user.
      const { data: actorRole, error: roleError } =
        await ctx.supabase.rpc("lock_active_profile_role");

      if (roleError || actorRole !== "admin") {
        return Response.json(
          { error: "Only active administrators can provision users" },
          { status: 403 },
        );
      }

      // 3. Invite through the privileged Auth Admin API.
      const { data: inviteData, error: inviteError } =
        await ctx.supabaseAdmin.auth.admin.inviteUserByEmail(email, {
            data: {
              first_name: firstName,
              full_name: fullName,
            },
});

      if (inviteError || !inviteData.user) {
        console.error("Invitation failed:", inviteError);

        return Response.json(
          { error: "Unable to create user invitation" },
          { status: 400 },
        );
      }

      const newUserId = inviteData.user.id;

      // 4. Create the profile using the CALLER'S JWT.
      // This preserves auth.uid() as the acting administrator.
      const { data: profileData, error: profileError } =
        await ctx.supabase.rpc("admin_create_profile", {
          p_profile_id: newUserId,
          p_full_name: fullName,
          p_role: role,
        });

      if (profileError) {
        console.error("Profile creation failed:", profileError);

        // 5. Compensate by deleting the Auth user.
        const { error: cleanupError } =
          await ctx.supabaseAdmin.auth.admin.deleteUser(newUserId);

        if (cleanupError) {
          console.error("CRITICAL: Auth cleanup failed:", cleanupError);

          return Response.json(
            {
              error: "Provisioning failed; manual Auth cleanup required",
            },
            { status: 500 },
          );
        }

        return Response.json(
          {
            error: "Profile creation failed; invitation rolled back",
          },
          { status: 500 },
        );
      }

      return Response.json({
        success: true,
        message: "Invitation sent and profile created",
        profile: profileData,
      });

    } catch (error) {
      console.error("Provisioning error:", error);

      return Response.json(
        { error: "Unexpected provisioning error" },
        { status: 500 },
      );
    }
  }),
};
