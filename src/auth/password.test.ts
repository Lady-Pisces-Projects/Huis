import { expect, test } from "vitest";
import { validName, matches, encodePassword } from "./password";

test("validates usernames", () => {
  expect(validName("test.user")).toBe(true);
  expect(validName("bad!")).toBe(false);
});
test("salts separately and rejects missing and incorrect credentials", async () => {
  const p = "example long password";
  const hash = await encodePassword(p);
  expect(hash).not.toBe(await encodePassword(p));
  expect(await matches(p,hash)).toBe(true);
  expect(await matches(p+"x",hash)).toBe(false);
  expect(await matches(p)).toBe(false);
});
