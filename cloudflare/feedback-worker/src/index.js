const MAX_REQUEST_BYTES = 8 * 1024 * 1024;
const MAX_IMAGE_BYTES = 7 * 1024 * 1024;
const MAX_DESCRIPTION_LENGTH = 4000;
const API_VERSION = "2026-03-10";
const CATEGORIES = {
  bug: "Relato de problema",
  feature: "Sugestão de funcionalidade",
  other: "Outro assunto",
};

function jsonResponse(payload, status, headers = {}) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store",
      ...headers,
    },
  });
}

function identifyImage(bytes) {
  if (bytes.length >= 8 && bytes[0] === 0x89 && bytes[1] === 0x50 &&
      bytes[2] === 0x4e && bytes[3] === 0x47 && bytes[4] === 0x0d &&
      bytes[5] === 0x0a && bytes[6] === 0x1a && bytes[7] === 0x0a) {
    return { extension: "png", contentType: "image/png" };
  }
  if (bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) {
    return { extension: "jpg", contentType: "image/jpeg" };
  }
  if (bytes.length >= 12 &&
      String.fromCharCode(...bytes.slice(0, 4)) === "RIFF" &&
      String.fromCharCode(...bytes.slice(8, 12)) === "WEBP") {
    return { extension: "webp", contentType: "image/webp" };
  }
  return null;
}

function plainText(value) {
  return value.replaceAll("@", "＠").replaceAll("#", "＃");
}

function literalBlock(value) {
  const text = plainText(value);
  const fence = "`".repeat(1 + Math.max(2, ...(text.match(/`+/gu) || []).map(run => run.length)));
  return [fence, text, fence].join("\n");
}

function safeTitle(category, description) {
  const firstLine = plainText(description).replaceAll("://", "：//").split(/\r?\n/u, 1)[0].replace(/\s+/gu, " ").trim().slice(0, 72);
  return "[Feedback] " + CATEGORIES[category] + ": " + (firstLine || "Novo relato");
}

function base64Url(bytes) {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/gu, "-").replace(/\//gu, "_").replace(/=+$/u, "");
}

function concatenateBytes(...parts) {
  const length = parts.reduce((total, part) => total + part.length, 0);
  const result = new Uint8Array(length);
  let offset = 0;
  for (const part of parts) {
    result.set(part, offset);
    offset += part.length;
  }
  return result;
}

function encodeDerLength(length) {
  if (length < 0x80) return Uint8Array.of(length);
  const bytes = [];
  let remaining = length;
  while (remaining > 0) {
    bytes.unshift(remaining & 0xff);
    remaining >>>= 8;
  }
  return Uint8Array.from([0x80 | bytes.length, ...bytes]);
}

function derElement(tag, value) {
  return concatenateBytes(Uint8Array.of(tag), encodeDerLength(value.length), value);
}

function rsaPkcs1ToPkcs8(pkcs1) {
  const version = Uint8Array.of(0x02, 0x01, 0x00);
  const rsaAlgorithm = Uint8Array.of(
    0x30, 0x0d, 0x06, 0x09, 0x2a, 0x86, 0x48, 0x86,
    0xf7, 0x0d, 0x01, 0x01, 0x01, 0x05, 0x00,
  );
  return derElement(0x30, concatenateBytes(
    version,
    rsaAlgorithm,
    derElement(0x04, pkcs1),
  ));
}

function normalizePrivateKeyPem(pem) {
  if (typeof pem !== "string") return "";
  let normalized = pem
    .replace(/\\r\\n/gu, "\n")
    .replace(/\\n/gu, "\n")
    .replace(/\r\n?/gu, "\n")
    .replace(/^\uFEFF/u, "")
    .trim();
  const quoted = normalized.match(/^(['"])([\s\S]*)\1$/u);
  if (quoted) normalized = quoted[2].trim();
  return normalized;
}

function privateKeyDiagnostics(pem) {
  const raw = typeof pem === "string" ? pem : "";
  const normalized = normalizePrivateKeyPem(raw);
  const begin = normalized.match(/-----BEGIN ([A-Z ]+)-----/u);
  const label = begin ? begin[1] : null;
  const endMarker = label ? "-----END " + label + "-----" : null;
  return {
    configured: raw.trim().length > 0,
    valueType: typeof pem,
    rawLength: raw.length,
    normalizedLength: normalized.length,
    hasPemHeader: Boolean(begin),
    headerLabel: label,
    supportedHeader: label === "PRIVATE KEY" || label === "RSA PRIVATE KEY",
    headerAtStart: Boolean(begin && normalized.startsWith(begin[0])),
    hasMatchingFooter: Boolean(endMarker && normalized.includes(endMarker)),
    footerAtEnd: Boolean(endMarker && normalized.endsWith(endMarker)),
    hasRealLineBreaks: /[\r\n]/u.test(raw),
    hasEscapedLineBreaks: /\\(?:r\\)?n/u.test(raw),
    hasUtf8Bom: raw.charCodeAt(0) === 0xFEFF,
    hasOuterQuotes: /^(['"])[\s\S]*\1$/u.test(raw.trim()),
  };
}

function pemToBytes(pem) {
  const diagnostics = privateKeyDiagnostics(pem);
  const normalized = normalizePrivateKeyPem(pem);
  if (!diagnostics.configured) {
    throw new Error("GITHUB_APP_PRIVATE_KEY está ausente ou vazio.");
  }
  const begin = normalized.match(/-----BEGIN ([A-Z ]+)-----/u);
  if (!begin) {
    throw new Error("GITHUB_APP_PRIVATE_KEY não contém um cabeçalho PEM BEGIN.");
  }
  const label = begin[1];
  if (label !== "PRIVATE KEY" && label !== "RSA PRIVATE KEY") {
    throw new Error("Formato de chave privada não suportado. Use uma chave RSA PKCS#1 ou PKCS#8 sem senha.");
  }
  const bodyStart = begin.index + begin[0].length;
  const endMarker = "-----END " + label + "-----";
  const bodyEnd = normalized.indexOf(endMarker, bodyStart);
  if (bodyEnd < 0) {
    throw new Error("GITHUB_APP_PRIVATE_KEY não contém o rodapé PEM correspondente ao cabeçalho.");
  }
  const base64 = normalized.slice(bodyStart, bodyEnd).replace(/\s/gu, "");
  if (!base64 || !/^[A-Za-z0-9+/]+={0,2}$/u.test(base64) || base64.length % 4 === 1) {
    throw new Error("O conteúdo Base64 de GITHUB_APP_PRIVATE_KEY está inválido.");
  }
  const paddedBase64 = base64 + "=".repeat((4 - base64.length % 4) % 4);
  let binary;
  try {
    binary = atob(paddedBase64);
  } catch {
    throw new Error("O conteúdo Base64 de GITHUB_APP_PRIVATE_KEY não pôde ser decodificado.");
  }
  const der = Uint8Array.from(binary, (character) => character.charCodeAt(0));
  return label === "RSA PRIVATE KEY" ? rsaPkcs1ToPkcs8(der) : der;
}

async function createAppJwt(env) {
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(new TextEncoder().encode(JSON.stringify({ alg: "RS256", typ: "JWT" })));
  const payload = base64Url(new TextEncoder().encode(JSON.stringify({
    iat: now - 60, exp: now + 540, iss: String(env.GITHUB_APP_ID),
  })));
  const unsigned = header + "." + payload;
  let keyBytes;
  try {
    keyBytes = pemToBytes(env.GITHUB_APP_PRIVATE_KEY);
  } catch (error) {
    console.error("GitHub App private-key PEM validation failed:", {
      errorName: error instanceof Error ? error.name : "UnknownError",
      errorMessage: error instanceof Error ? error.message : "Unknown PEM validation error",
      ...privateKeyDiagnostics(env.GITHUB_APP_PRIVATE_KEY),
    });
    throw error;
  }
  let key;
  try {
    key = await crypto.subtle.importKey(
      "pkcs8", keyBytes,
      { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"],
    );
  } catch (error) {
    console.error("GitHub App private-key WebCrypto import failed:", {
      errorName: error instanceof Error ? error.name : "UnknownError",
      errorMessage: error instanceof Error ? error.message : "Unknown key import error",
      ...privateKeyDiagnostics(env.GITHUB_APP_PRIVATE_KEY),
    });
    throw error;
  }
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(unsigned),
  );
  return unsigned + "." + base64Url(new Uint8Array(signature));
}

async function githubRequest(path, token, options = {}) {
  const response = await fetch("https://api.github.com" + path, {
    ...options,
    headers: {
      Accept: "application/vnd.github+json",
      Authorization: "Bearer " + token,
      "Content-Type": "application/json",
      "User-Agent": "ReadCon-Feedback-Worker",
      "X-GitHub-Api-Version": API_VERSION,
      ...options.headers,
    },
  });
  if (!response.ok) {
    console.error("GitHub API request failed:", response.status, await response.text());
    throw new Error("GitHub API request failed");
  }
  return response.status === 204 ? null : response.json();
}

async function createInstallationToken(env) {
  const jwt = await createAppJwt(env);
  const repository = env.GITHUB_REPOSITORY.split("/");
  const encodedRepository = repository.map(encodeURIComponent).join("/");
  const installation = await githubRequest("/repos/" + encodedRepository + "/installation", jwt);
  const token = await githubRequest(
    "/app/installations/" + installation.id + "/access_tokens",
    jwt,
    {
      method: "POST",
      body: JSON.stringify({ repositories: [repository[1]] }),
    },
  );
  return token.token;
}

function escapeHtml(value) {
  return value.replace(/[&<>"']/gu, (character) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  })[character]);
}

function createImageArtifactHtml(description, image, bytes) {
  const chunks = [];
  for (let i = 0; i < bytes.length; i += 24576) {
    chunks.push(btoa(String.fromCharCode(...bytes.subarray(i, i + 24576))));
  }
  const encoded = chunks.join("");
  return [
    "<!doctype html><html lang=\"pt-BR\"><head><meta charset=\"utf-8\">",
    "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">",
    "<title>Captura de tela — ReadCon</title>",
    "<style>body{font:16px system-ui,sans-serif;max-width:1000px;margin:24px auto;padding:0 16px;color:#24292f}img{display:block;max-width:100%;height:auto;border:1px solid #d0d7de;border-radius:8px}p{white-space:pre-wrap;overflow-wrap:anywhere}</style>",
    "</head><body><h1>Captura de tela do feedback</h1>",
    "<p>" + escapeHtml(description) + "</p>",
    "<img alt=\"Captura de tela enviada pelo usuário\" src=\"data:" + image.contentType + ";base64," + encoded + "\">",
    "</body></html>",
  ].join("");
}

async function readForm(request) {
  const reader = request.body.getReader();
  let buffer = new Uint8Array(65536);
  let size = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      const next = size + value.byteLength;
      if (next > MAX_REQUEST_BYTES) {
        void reader.cancel().catch(() => {});
        return null;
      }
      if (next > buffer.length) {
        const expanded = new Uint8Array(Math.max(next, Math.min(MAX_REQUEST_BYTES, buffer.length * 2)));
        expanded.set(buffer);
        buffer = expanded;
      }
      buffer.set(value, size);
      size = next;
    }
  } finally {
    reader.releaseLock();
  }
  return new Response(buffer.subarray(0, size), {
    headers: { "Content-Type": request.headers.get("Content-Type") },
  }).formData();
}

async function createFeedbackIssue(request, env) {
  const contentLength = Number(request.headers.get("Content-Length") || 0);
  if (contentLength > MAX_REQUEST_BYTES) {
    return jsonResponse({ error: "request_too_large" }, 413, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
  }
  const rateLimit = await env.FEEDBACK_RATE_LIMITER.limit({
    key: request.headers.get("CF-Connecting-IP") || "unknown",
  });
  if (!rateLimit.success) {
    return jsonResponse({ error: "rate_limited" }, 429, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
  }

  let form;
  try {
    form = await readForm(request);
    if (!form) {
      return jsonResponse({ error: "request_too_large" }, 413, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
    }
  } catch {
    return jsonResponse({ error: "invalid_form" }, 400, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
  }
  if (String(form.get("website") || "").trim()) {
    return jsonResponse({ success: true }, 201, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
  }

  const category = String(form.get("category") || "");
  const description = String(form.get("description") || "").trim();
  const platform = String(form.get("platform") || "Desconhecida").slice(0, 80);
  const appVersion = String(form.get("appVersion") || "Desconhecida").slice(0, 40);
  if (!Object.hasOwn(CATEGORIES, category)) {
    return jsonResponse({ error: "invalid_category" }, 400, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
  }
  if (description.length < 10 || description.length > MAX_DESCRIPTION_LENGTH) {
    return jsonResponse({ error: "invalid_description" }, 400, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
  }

  let image = null;
  let imageBytes = null;
  const attachment = form.get("attachment");
  if (attachment && typeof attachment.arrayBuffer === "function" && attachment.size > 0) {
    if (attachment.size > MAX_IMAGE_BYTES) {
      return jsonResponse({ error: "image_too_large" }, 413, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
    }
    imageBytes = new Uint8Array(await attachment.arrayBuffer());
    image = identifyImage(imageBytes);
    if (!image) {
      return jsonResponse({ error: "unsupported_image" }, 415, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
    }
  }

  const userAgent = String(request.headers.get("User-Agent") || "Desconhecido").slice(0, 240);
  const issueBody = [
    "## Tipo", CATEGORIES[category], "", "## Relato", "", literalBlock(description), "",
    "## Ambiente", "", literalBlock([
      "Aplicativo: ReadCon " + appVersion,
      "Plataforma: " + platform,
      "Navegador: " + userAgent,
    ].join("\n")), "",
    image ? "O envio incluiu uma captura de tela. Confira os artefatos da Issue." : "Nenhuma captura de tela foi anexada.",
    "", "---", "Enviado pelo formulário interno de feedback do ReadCon.",
  ].join("\n");

  try {
    const token = await createInstallationToken(env);
    const repositoryPath = env.GITHUB_REPOSITORY.split("/").map(encodeURIComponent).join("/");
    const issue = await githubRequest("/repos/" + repositoryPath + "/issues", token, {
      method: "POST",
      body: JSON.stringify({ title: safeTitle(category, description), body: issueBody }),
    });

    if (image && imageBytes) {
      try {
        await githubRequest(
          "/repos/" + repositoryPath + "/issues/" + issue.number + "/artifacts",
          token,
          {
            method: "POST",
            body: JSON.stringify({
              type: "embedded_html",
              name: "Captura de tela do feedback",
              body: createImageArtifactHtml(description, image, imageBytes),
            }),
          },
        );
      } catch {
        return jsonResponse({ success: true, attachmentFailed: true }, 201, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
      }
    }

    return jsonResponse({ success: true }, 201, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
  } catch (error) {
    console.error("Feedback submission failed:", error);
    return jsonResponse({ error: "submission_failed" }, 502, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
  }
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const origin = request.headers.get("Origin");
    if (request.method === "OPTIONS") {
      if (origin !== env.ALLOWED_ORIGIN) return new Response(null, { status: 403 });
      return new Response(null, {
        status: 204,
        headers: {
          "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN,
          "Access-Control-Allow-Methods": "POST, OPTIONS",
          "Access-Control-Allow-Headers": "Content-Type",
          "Access-Control-Max-Age": "86400",
          Vary: "Origin",
        },
      });
    }
    if (request.method !== "POST" || url.pathname !== "/feedback") {
      return new Response("Not found", { status: 404 });
    }
    if (origin !== env.ALLOWED_ORIGIN) return new Response("Forbidden", { status: 403 });
    if (!request.headers.get("Content-Type")?.toLowerCase().startsWith("multipart/form-data")) {
      return jsonResponse({ error: "multipart_required" }, 415, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
    }
    try {
      return await createFeedbackIssue(request, env);
    } catch (error) {
      console.error("Feedback request failed:", error);
      return jsonResponse({ error: "submission_failed" }, 502, { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN });
    }
  },
};

export { pemToBytes, privateKeyDiagnostics };
