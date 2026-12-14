import { notFound } from "next/navigation";
import { savePassword } from "../../signin/password-actions";

export default async function Password({searchParams}: {
  searchParams: Promise<{error?: string; saved?: string}>
}) {
  if (process.env.HUIS_PASSWORD_LOGIN !== "1") notFound();
  const {error, saved} = await searchParams;
  return <section className="panel">
    <h1>Set or reset your password</h1>
    <p>Use this form within 10 minutes of signing in with Google or Microsoft 365.
      Firms requiring organization sign-in do not allow passwords.</p>
    {saved && <p role="status">Saved. Use your username and password next time you log in.</p>}
    {error && <p role="alert">{error === "invalid" ? "Check your username and make sure both passwords match the requirements." :
      "Unable to save. Try a different username or check with your firm administrator."}</p>}
    <form action={savePassword} style={{display:"grid",gap:14}}>
      <label>Username (4–64 letters, numbers, dots, underscores or hyphens)
        <input name="username" autoComplete="username" required pattern="[a-zA-Z0-9._\-]{4,64}" /></label>
      <label>New password (15–128 characters, exclude your username)
        <input name="password" type="password" autoComplete="new-password" required minLength={15} maxLength={128}/></label>
      <label>Confirm password <input type="password" name="confirm" autoComplete="new-password" required maxLength={128}/></label>
      <button type="submit" className="button">Save password</button>
    </form>
  </section>;
}
