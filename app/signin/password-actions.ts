"use server";

import { redirect } from "next/navigation";
import { db, getSession, setSessionCookie, withSession } from "../../lib/server";
import { encodePassword, matches, validName } from "../../src/auth/password";

function fields(form: FormData) {
  const name = String(form.get("username") ?? "").trim().toLowerCase();
  const password = String(form.get("password") ?? "");
  return { name, password, valid: process.env.HUIS_PASSWORD_LOGIN === "1" &&
    validName(name) && Array.from(password).length >= 15 && password.length <= 128 };
}

export async function passwordLogin(form: FormData) {
  const { name, password, valid } = fields(form);
  const failed = "/signin?reason=password";
  if (!valid) redirect(failed);
  try {
    const row = await db().withoutFirm(async c => (await c.query(
      "SELECT * FROM huis.password_attempt($1)", [name])).rows[0]);
    if (!await matches(password, row?.hash) || !row) throw new Error("Denied");
    const context = { firmId: row.fid, userId: row.uid };
    await db().withFirm(context, async s => {
      await s.client.query("SELECT huis.password_success($1)", [row.version_id]);
    });
    await setSessionCookie({ ...context, provider: "password", subject: row.version_id });
  } catch {
    redirect(failed);
  }
  redirect("/dashboard");
}

export async function savePassword(form: FormData) {
  const { name, password, valid } = fields(form);
  const session = await getSession();
  if (!session || !["microsoft", "google"].includes(session.provider) ||
      typeof session.iat !== "number" || Date.now()/1000 - session.iat > 600)
    redirect("/signin?reason=recent");
  if (!valid || password !== form.get("confirm") || password.toLowerCase().includes(name))
    redirect("/password?error=invalid");
  const hash = await encodePassword(password);
  const saved = await withSession(async s => {
    await s.client.query("SELECT huis.save_password($1,$2)", [name, hash]);
    return true;
  }).catch(() => false);
  redirect(saved ? "/password?saved=1" : "/password?error=unavailable");
}
