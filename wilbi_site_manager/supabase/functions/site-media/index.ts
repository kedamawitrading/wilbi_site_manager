import { withSupabase } from "jsr:@supabase/server@^1";
import { AwsClient } from "npm:aws4fetch@1.0.20";
import jpeg from "npm:jpeg-js@0.4.4";

const bucket = Deno.env.get("R2_BUCKET_NAME")!;
const endpoint = "https://" + Deno.env.get("R2_ACCOUNT_ID") +
  ".r2.cloudflarestorage.com/" + bucket + "/";
const r2 = new AwsClient({
  accessKeyId: Deno.env.get("R2_ACCESS_KEY_ID")!,
  secretAccessKey: Deno.env.get("R2_SECRET_ACCESS_KEY")!,
  region: "auto", service: "s3", retries: 1,
});

class Failure extends Error {}
const maximum = 10485760;
const uuid = /^[a-f0-9]{8}-(?:[a-f0-9]{4}-){3}[a-f0-9]{12}$/;
function objectUrl(key: string) {
  if (!/^[a-zA-Z0-9_./-]+$/.test(key) || key.includes("..") || key.startsWith("/")) {
    throw new Failure("invalid");
  }
  return endpoint + key;
}

async function signed(key: string, method: "GET" | "PUT") {
  const url = new URL(objectUrl(key));
  url.searchParams.set("X-Amz-Expires", method === "PUT" ? "180" : "90");
  return (await r2.sign(url.toString(), { method, aws: { signQuery: true } })).url;
}

async function remove(key: string) {
  const res = await r2.fetch(objectUrl(key), { method: "DELETE" });
  if (!res.ok && res.status !== 404) throw new Failure("storage");
}

async function verified(key: string, size: number) {
  const result = await r2.fetch(objectUrl(key));
  if (!result.ok || !result.body) throw new Failure("missing");
  if (size > maximum || Number(result.headers.get("content-length")) !== size) {
    await result.body.cancel();
    throw new Failure("size");
  }
  const data = new Uint8Array(size);
  const reader = result.body.getReader();
  let offset = 0;
  while (true) {
    const chunk = await reader.read();
    if (chunk.done) break;
    if (offset + chunk.value.length > size) {
      await reader.cancel();
      throw new Failure("size");
    }
    data.set(chunk.value, offset);
    offset += chunk.value.length;
  }
  if (offset !== size || data[0] !== 255 || data[1] !== 216 ||
      data[size-2] !== 255 || data[size-1] !== 217) throw new Failure("invalid");
  try {
    const image = jpeg.decode(data, {
      useTArray: true, tolerantDecoding: false, maxResolutionInMP: 4,
      maxMemoryUsageInMB: 64, formatAsRGBA: false,
    });
    if (!image.width || !image.height || Math.max(image.width,image.height)>1920) {
      throw new Error();
    }
  } catch {
    throw new Failure("invalid");
  }
  return data;
}

export default {
  fetch: withSupabase({ auth: ["user"] }, async (req, ctx) => {
    const reply = (body: unknown) => Response.json(body, {
      headers: { "Cache-Control": "no-store" },
    });
    try {
      if (req.method !== "POST") throw new Failure("invalid");
      const { action, site, id, bytes } = await req.json();
      const token = req.headers.get("authorization")?.replace(/^Bearer\s+/i, "");
      if (!token) throw new Failure("denied");
      const { data: { user }, error } = await ctx.supabaseAdmin.auth.getUser(token);
      if (error && (!error.status || error.status >= 500 || error.status === 429)) {
        throw new Failure("unavailable");
      }
      if (error || !user) throw new Failure("denied");
      const actor = user.id;
      if (!actor || typeof site !== "string" || !uuid.test(site) ||
          (["delete","finish"].includes(action) && (typeof id !== "string" || !uuid.test(id)))) {
        throw new Failure("invalid");
      }
      const rpc = async (operation: string, extra = {}) => {
        const session = await ctx.supabase.rpc("lock_active_profile_role");
        if (session.error) {
          throw new Failure(session.error.code === "42501" ? "denied" : "unavailable");
        }
        const {data,error} = await ctx.supabaseAdmin.rpc("media_operation", {
          p_actor: actor, p_site: site, p_action: operation, ...extra,
        });
        if (error) {
          if (["denied","expired","capacity","minimum_images","invalid"].includes(error.message)) {
            throw new Failure(error.message);
          }
          throw new Failure("database");
        }
        return data;
      };
      if (action === "list") {
        const {role,slots,items} = await rpc("list");
        return reply({role,slots,items:await Promise.all(items.map(async (item: {
          id:string; key:string; deleting:boolean;
        }) => ({id:item.id,deleting:item.deleting,
          url:item.deleting ? null : await signed(item.key,"GET")})))});
      }
      if (action === "start") {
        if (!Number.isInteger(bytes) || bytes<1 || bytes>maximum) throw new Failure("size");
        const ticket = await rpc("start",{p_bytes:bytes});
        return reply({id:ticket.id,url:await signed("temporary/"+ticket.id,"PUT")});
      }
      if (action === "delete") {
        const media = await rpc("delete",{p_id:id});
        if (!media.done) {
          await remove(media.key);
          await rpc("removed",{p_id:id});
        }
        return reply({done:true});
      }
      if (action !== "finish") throw new Failure("invalid");
      const ticket = await rpc("check",{p_id:id});
      if (ticket.done) return reply({done:true});
      const temporary = "temporary/"+id;
      let data;
      try {
        data = await verified(temporary,ticket.bytes);
      } catch (e) {
        if (e instanceof Failure && ["invalid","size"].includes(e.message)) {
          await remove(temporary);
        }
        throw e;
      }
      // A fresh private destination for each attempt. Never copy mutable staging by key.
      const object = crypto.randomUUID();
      const key = "images/"+site+"/"+object+".jpg";
      const put = await r2.fetch(objectUrl(key), {
        method:"PUT",body:data,headers:{"Content-Type":"image/jpeg"},
      });
      if (!put.ok) throw new Failure("storage");
      try {
        const registered = await rpc("register",{
          p_id:id,p_object:object,p_bytes:data.byteLength,
        });
        if (registered.key !== key) await remove(key);
      } catch (e) {
        // An unknown commit outcome must be reconciled before removing any candidate.
        if (e instanceof Failure && ["denied","expired","capacity","invalid"].includes(e.message)) {
          await remove(key);
        }
        throw e;
      }
      await remove(temporary).catch(()=>{});
      return reply({done:true});
    } catch (e) {
      return reply({error:e instanceof Failure ? e.message : "unavailable"});
    }
  }),
};
