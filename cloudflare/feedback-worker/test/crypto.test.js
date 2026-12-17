import assert from "node:assert/strict";
import test from "node:test";
import {
  createPrivateKey,
  generateKeyPairSync,
  webcrypto,
} from "node:crypto";

import {
  pemToBytes,
  privateKeyDiagnostics,
} from "../src/index.js";

function generateRsaPrivateKey() {
  return generateKeyPairSync("rsa", {
    modulusLength: 2048,
    privateKeyEncoding: { type: "pkcs1", format: "pem" },
    publicKeyEncoding: { type: "spki", format: "pem" },
  }).privateKey;
}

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
  await assertRsaKeyImports(generateRsaPrivateKey());
});

test("imports PKCS#8 RSA private keys", async () => {
  const pkcs8 = createPrivateKey(generateRsaPrivateKey()).export({
    type: "pkcs8",
    format: "pem",
  });
  await assertRsaKeyImports(pkcs8);
});

test("normalizes escaped newlines in Cloudflare secrets", async () => {
  const privateKey = generateRsaPrivateKey();
  const escaped = privateKey.replace(/\r?\n/gu, "\\n");
  await assertRsaKeyImports(escaped);
});

test("normalizes escaped CRLF and surrounding quotes", async () => {
  const privateKey = generateRsaPrivateKey();
  const escaped = '"' + privateKey.replace(/\r?\n/gu, "\\r\\n") + '"';
  await assertRsaKeyImports(escaped);
});

test("normalizes actual CRLF line endings and a UTF-8 BOM", async () => {
  const privateKey = generateRsaPrivateKey();
  const windowsPem = "\uFEFF" + privateKey.replace(/\r?\n/gu, "\r\n");
  await assertRsaKeyImports(windowsPem);
});

test("reports an absent secret without exposing its value", () => {
  const diagnostics = privateKeyDiagnostics(undefined);
  assert.equal(diagnostics.configured, false);
  assert.equal(diagnostics.valueType, "undefined");
  assert.equal(diagnostics.rawLength, 0);
  assert.throws(() => pemToBytes(undefined), /ausente ou vazio/u);
});

test("reports a missing PEM header without exposing the supplied value", () => {
  const secret = "SENTINEL_PRIVATE_VALUE_THAT_MUST_NOT_BE_LOGGED";
  const diagnostics = privateKeyDiagnostics(secret);
  assert.equal(diagnostics.configured, true);
  assert.equal(diagnostics.hasPemHeader, false);
  assert.equal(diagnostics.hasMatchingFooter, false);
  assert.doesNotMatch(JSON.stringify(diagnostics), /SENTINEL_PRIVATE_VALUE/u);
  assert.throws(() => pemToBytes(secret), /cabeçalho PEM BEGIN/u);
});

test("reports a missing PEM footer", () => {
  const malformed = "-----BEGIN RSA PRIVATE KEY-----\nQUJDRA==";
  const diagnostics = privateKeyDiagnostics(malformed);
  assert.equal(diagnostics.hasPemHeader, true);
  assert.equal(diagnostics.supportedHeader, true);
  assert.equal(diagnostics.hasMatchingFooter, false);
  assert.throws(() => pemToBytes(malformed), /rodapé PEM correspondente/u);
});

test("diagnostics expose only metadata, never private key material", () => {
  const privateKey = generateRsaPrivateKey();
  const diagnostics = privateKeyDiagnostics(privateKey);
  const serialized = JSON.stringify(diagnostics);
  const firstPayloadLine = privateKey.split(/\r?\n/u)[1];
  assert.equal(diagnostics.hasPemHeader, true);
  assert.equal(diagnostics.hasMatchingFooter, true);
  assert.equal(diagnostics.supportedHeader, true);
  assert.equal(serialized.includes(firstPayloadLine), false);
  assert.equal(serialized.includes(privateKey), false);
});

test("rejects unsupported or malformed private keys", () => {
  assert.throws(
    () => pemToBytes("-----BEGIN ENCRYPTED PRIVATE KEY-----\nAAAA\n-----END ENCRYPTED PRIVATE KEY-----"),
    /não suportado/u,
  );
  assert.throws(() => pemToBytes("not a PEM"), /cabeçalho PEM BEGIN/u);
  assert.throws(
    () => pemToBytes("-----BEGIN PRIVATE KEY-----\n@@@\n-----END PRIVATE KEY-----"),
    /Base64/u,
  );
});
