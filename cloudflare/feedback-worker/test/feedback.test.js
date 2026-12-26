import assert from "node:assert/strict";
import { generateKeyPairSync } from "node:crypto";
import test from "node:test";
import worker from "../src/index.js";

const env = {
  ALLOWED_ORIGIN: "https://example.org",
  FEEDBACK_RATE_LIMITER: { limit: async () => ({ success: true }) },
  GITHUB_REPOSITORY: "example/readcon",
  GITHUB_APP_ID: "123",
};
const mb = 1024 * 1024;

function submit(body, headers = {}) {
  return worker.fetch(new Request("https://example.org/feedback", {
    method: "POST", body, duplex: "half",
    headers: { Origin: env.ALLOWED_ORIGIN, ...headers },
  }), env);
}

function feedback(size) {
  const form = new FormData();
  form.set("category", "bug");
  form.set("description", "@org/team repo/test#12\n```\n@user #23\n![x](https://example.org)");
  form.set("platform", "@platform");
  form.set("appVersion", "#17");
  const bytes = new Uint8Array(size);
  bytes.set([0xff, 0xd8, 0xff]);
  form.set("attachment", new Blob([bytes]), "foto.jpg");
  return form;
}

test("stops oversized streams even with absent or understated length", async () => {
  for (const length of [null, "1"]) {
    let cancelled = false;
    const stream = new ReadableStream({
      pull(controller) { controller.enqueue(new Uint8Array(mb)); },
      cancel() { cancelled = true; },
    });
    const headers = { "Content-Type": "multipart/form-data; boundary=test" };
    if (length) headers["Content-Length"] = length;
    const response = await submit(stream, headers);
    assert.equal(response.status, 413);
    assert.equal(cancelled, true);
    assert.equal((await response.json()).error, "request_too_large");
  }
});

test("rejects images over 7 MiB independently of the request limit", async () => {
  const response = await submit(feedback(7 * mb + 1));
  assert.equal(response.status, 413);
  assert.equal((await response.json()).error, "image_too_large");
});

test("quotes feedback and environment and uploads a 7 MiB screenshot", async t => {
  env.GITHUB_APP_PRIVATE_KEY = generateKeyPairSync("rsa", {
    modulusLength: 2048,
    privateKeyEncoding: { type: "pkcs8", format: "pem" },
  }).privateKey;
  let issue;
  let artifact;
  t.mock.method(globalThis, "fetch", async (url, options) => {
    if (url.endsWith("/issues")) issue = JSON.parse(options.body);
    if (url.endsWith("/artifacts")) artifact = JSON.parse(options.body);
    return Response.json({ id: 1, token: "mock", number: 2 });
  });
  const response = await submit(feedback(7 * mb), { "User-Agent": "@browser #8" });
  assert.equal(response.status, 201);
  assert.doesNotMatch(issue.title + issue.body, /@|#\d/u);
  assert.ok(issue.body.includes("\n````\n＠org/team"));
  assert.ok(issue.body.includes("＠browser ＃8"));
  const encoded = artifact.body.split("base64,")[1].split('"')[0];
  assert.equal(Buffer.from(encoded, "base64").length, 7 * mb);
});

test("reports a missing artifact without creating a second issue", async t => {
  env.GITHUB_APP_PRIVATE_KEY = generateKeyPairSync("rsa", {
    modulusLength: 2048, privateKeyEncoding: { type: "pkcs8", format: "pem" },
  }).privateKey;
  let issues = 0;
  t.mock.method(globalThis, "fetch", async url => {
    if (url.endsWith("/issues")) issues++;
    if (url.endsWith("/artifacts")) return new Response("", {status: 503});
    return Response.json({id: 1, token: "mock", number: 2});
  });
  const response = await submit(feedback(1024));
  assert.equal((await response.json()).attachmentFailed, true);
  assert.equal(issues, 1);
});
