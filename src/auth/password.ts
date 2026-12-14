import { randomBytes, scrypt, timingSafeEqual } from "node:crypto";

export function validName(name: string) {
  return /^[a-z0-9._-]{4,64}$/.test(name);
}

function derive(password: string, salt: string) {
  return new Promise<Buffer>((resolve, reject) => {
    scrypt(password, salt, 32, { N: 32768, r: 8, p: 3, maxmem: 64 * 1024 ** 2 },
      (error, key) => error ? reject(error) : resolve(key));
  });
}

export async function encodePassword(password: string) {
  const salt = randomBytes(16).toString("hex");
  return salt + ":" + (await derive(password, salt)).toString("hex");
}

export async function matches(password: string, hash?: string) {
  const [salt, expected] = (hash ?? "0".repeat(32) + ":" + "0".repeat(64)).split(":");
  const result = timingSafeEqual(await derive(password, salt!), Buffer.from(expected!, "hex"));
  return Boolean(hash && result);
}
