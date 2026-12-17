import assert from "node:assert/strict";
import test from "node:test";
import {
  createPrivateKey,
  generateKeyPairSync,
  webcrypto,
} from "node:crypto";

import { pemToBytes } from "../src/index.js";

async function assertRsaKeyImports(pem) {
  const der = pemToBytes(pem);
  const key = await webcrypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  assert.equal(key.type, "private");
  assert.equal(key.algorithm.name, "RSASSA-PKCS1-v1_5");
}

test("imports PKCS#1 RSA private keys after PKCS#8 wrapping", async () => {
  const { privateKey } = generateKeyPairSync("rsa", {
    modulusLength: 2048,
    privateKeyEncoding: { type: "pkcs1", format: "pem" },
    publicKeyEncoding: { type: "spki", format: "pem" },
  });

  await assertRsaKeyImports(privateKey);
});

test("imports PKCS#8 RSA private keys", async () => {
  const { privateKey } = generateKeyPairSync("rsa", {
    modulusLength: 2048,
    privateKeyEncoding: { type: "pkcs1", format: "pem" },
    publicKeyEncoding: { type: "spki", format: "pem" },
  });
  const pkcs8 = createPrivateKey(privateKey).export({
    type: "pkcs8",
    format: "pem",
  });

  await assertRsaKeyImports(pkcs8);
});

test("normalizes escaped newlines in Cloudflare secrets", async () => {
  const { privateKey } = generateKeyPairSync("rsa", {
    modulusLength: 2048,
    privateKeyEncoding: { type: "pkcs1", format: "pem" },
    publicKeyEncoding: { type: "spki", format: "pem" },
  });
  const escaped = privateKey.replace(/\r?\n/gu, "\\n");

  await assertRsaKeyImports(escaped);
});

test("rejects unsupported or malformed private keys", () => {
  assert.throws(
    () => pemToBytes("-----BEGIN ENCRYPTED PRIVATE KEY-----\\nAAAA\\n-----END ENCRYPTED PRIVATE KEY-----"),
    /não suportado/u,
  );
  assert.throws(() => pemToBytes("not a PEM"), /PEM válido/u);
});
