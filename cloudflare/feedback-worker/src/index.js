const MAX_REQUEST_BYTES = 6 * 1024 * 1024;
const MAX_IMAGE_BYTES = 5 * 1024 * 1024;
const MAX_DESCRIPTION_LENGTH = 4000;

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

function isAllowedOrigin(request, env) {
  return request.headers.get("Origin") === env.ALLOWED_ORIGIN;
}

function identifyImage(bytes) {
  if (
    bytes.length >= 8 &&
    bytes[0] === 0x89 &&
    bytes[1] === 0x50 &&
    bytes[2] === 0x4e &&
    bytes[3] === 0x47 &&
    bytes[4] === 0x0d &&
    bytes[5] === 0x0a &&
    bytes[6] === 0x1a &&
    bytes[7] === 0x0a
  ) {
    return { extension: "png", contentType: "image/png" };
  }

  if (
    bytes.length >= 3 &&
    bytes[0] === 0xff &&
    bytes[1] === 0xd8 &&
    bytes[2] === 0xff
  ) {
    return { extension: "jpg", contentType: "image/jpeg" };
  }

  if (
    bytes.length >= 12 &&
    String.fromCharCode(...bytes.slice(0, 4)) === "RIFF" &&
    String.fromCharCode(...bytes.slice(8, 12)) === "WEBP"
  ) {
    return { extension: "webp", contentType: "image/webp" };
  }

  return null;
}

function safeTitle(category, description) {
  const firstLine = description
    .split(/\r?\n/u, 1)[0]
    .replace(/\s+/gu, " ")
    .trim()
    .slice(0, 72);
  return "[Feedback] " + CATEGORIES[category] + ": " + (firstLine || "Novo relato");
}

async function serveAttachment(request, env, key) {
  const object = await env.FEEDBACK_ATTACHMENTS.get("feedback/" + key);
  if (!object) {
    return new Response("Not found", {
      status: 404,
      headers: {
        "Cache-Control": "no-store",
        "X-Content-Type-Options": "nosniff",
      },
    });
  }

  const headers = new Headers();
  object.writeHttpMetadata(headers);
  headers.set("Content-Type", object.httpMetadata?.contentType || "application/octet-stream");
  headers.set("Content-Length", String(object.size));
  headers.set("Cache-Control", "public, max-age=31536000, immutable");
  headers.set("X-Content-Type-Options", "nosniff");
  headers.set("Content-Security-Policy", "default-src 'none'; sandbox");
  headers.set("Access-Control-Allow-Origin", "*");
  return new Response(object.body, { headers });
}

async function createFeedbackIssue(request, env) {
  const contentLength = Number(request.headers.get("Content-Length") || 0);
  if (contentLength > MAX_REQUEST_BYTES) {
    return jsonResponse(
      { error: "request_too_large" },
      413,
      { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN },
    );
  }

  const clientIp = request.headers.get("CF-Connecting-IP") || "unknown";
  const rateLimit = await env.FEEDBACK_RATE_LIMITER.limit({ key: clientIp });
  if (!rateLimit.success) {
    return jsonResponse(
      { error: "rate_limited" },
      429,
      { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN },
    );
  }

  let form;
  try {
    form = await request.formData();
  } catch {
    return jsonResponse(
      { error: "invalid_form" },
      400,
      { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN },
    );
  }

  if (String(form.get("website") || "").trim()) {
    return jsonResponse(
      { success: true },
      201,
      { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN },
    );
  }

  const category = String(form.get("category") || "");
  const description = String(form.get("description") || "").trim();
  const platform = String(form.get("platform") || "Desconhecida").slice(0, 80);
  const appVersion = String(form.get("appVersion") || "Desconhecida").slice(0, 40);

  if (!Object.hasOwn(CATEGORIES, category)) {
    return jsonResponse(
      { error: "invalid_category" },
      400,
      { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN },
    );
  }
  if (description.length < 10 || description.length > MAX_DESCRIPTION_LENGTH) {
    return jsonResponse(
      { error: "invalid_description" },
      400,
      { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN },
    );
  }

  let attachmentKey = null;
  let attachmentUrl = null;
  const attachment = form.get("attachment");

  if (attachment && typeof attachment.arrayBuffer === "function") {
    if (attachment.size > MAX_IMAGE_BYTES) {
      return jsonResponse(
        { error: "image_too_large" },
        413,
        { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN },
      );
    }

    const bytes = new Uint8Array(await attachment.arrayBuffer());
    const image = identifyImage(bytes);
    if (!image) {
      return jsonResponse(
        { error: "unsupported_image" },
        415,
        { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN },
      );
    }

    const fileId = crypto.randomUUID();
    const filename = fileId + "." + image.extension;
    attachmentKey = "feedback/" + filename;
    await env.FEEDBACK_ATTACHMENTS.put(attachmentKey, bytes, {
      httpMetadata: { contentType: image.contentType },
      customMetadata: { source: "ReadCon feedback form" },
    });
    attachmentUrl = new URL("/attachments/" + filename, new URL(request.url).origin).toString();
  }

  const userAgent = String(request.headers.get("User-Agent") || "Desconhecido").slice(0, 240);
  const issueBody = [
    "## Tipo",
    CATEGORIES[category],
    "",
    "## Relato",
    description,
    "",
    "## Ambiente",
    "- Aplicativo: ReadCon " + appVersion,
    "- Plataforma: " + platform,
    "- Navegador: " + userAgent,
    "",
    "## Captura de tela",
    attachmentUrl ? "![Captura de tela do relato](" + attachmentUrl + ")" : "Não anexada.",
    "",
    "---",
    "Enviado pelo formulário interno de feedback do ReadCon.",
  ].join("\n");

  try {
    const issueResponse = await fetch(
      "https://api.github.com/repos/" + env.GITHUB_REPOSITORY + "/issues",
      {
        method: "POST",
        headers: {
          "Accept": "application/vnd.github+json",
          "Authorization": "Bearer " + env.GITHUB_TOKEN,
          "Content-Type": "application/json",
          "User-Agent": "ReadCon-Feedback-Worker",
          "X-GitHub-Api-Version": "2022-11-28",
        },
        body: JSON.stringify({
          title: safeTitle(category, description),
          body: issueBody,
        }),
      },
    );

    if (!issueResponse.ok) {
      const details = await issueResponse.text();
      console.error("GitHub issue creation failed:", issueResponse.status, details);
      throw new Error("GitHub issue creation failed");
    }

    return jsonResponse(
      { success: true },
      201,
      { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN },
    );
  } catch (error) {
    if (attachmentKey) {
      await env.FEEDBACK_ATTACHMENTS.delete(attachmentKey).catch(() => {});
    }
    console.error("Feedback issue submission failed:", error);
    return jsonResponse(
      { error: "submission_failed" },
      502,
      { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN },
    );
  }
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const origin = request.headers.get("Origin");

    if (request.method === "OPTIONS") {
      if (origin !== env.ALLOWED_ORIGIN) {
        return new Response(null, { status: 403 });
      }
      return new Response(null, {
        status: 204,
        headers: {
          "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN,
          "Access-Control-Allow-Methods": "POST, GET, OPTIONS",
          "Access-Control-Allow-Headers": "Content-Type",
          "Access-Control-Max-Age": "86400",
          "Vary": "Origin",
        },
      });
    }

    if (request.method === "GET" && url.pathname.startsWith("/attachments/")) {
      const filename = url.pathname.slice("/attachments/".length);
      if (!/^[0-9a-f-]{36}\.(png|jpg|webp)$/iu.test(filename)) {
        return new Response("Not found", { status: 404 });
      }
      return serveAttachment(request, env, filename);
    }

    if (request.method !== "POST" || url.pathname !== "/feedback") {
      return new Response("Not found", { status: 404 });
    }

    if (!isAllowedOrigin(request, env)) {
      return new Response("Forbidden", { status: 403 });
    }

    if (!request.headers.get("Content-Type")?.toLowerCase().startsWith("multipart/form-data")) {
      return jsonResponse(
        { error: "multipart_required" },
        415,
        { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN },
      );
    }

    try {
      return await createFeedbackIssue(request, env);
    } catch (error) {
      console.error("Feedback request failed:", error);
      return jsonResponse(
        { error: "submission_failed" },
        502,
        { "Access-Control-Allow-Origin": env.ALLOWED_ORIGIN },
      );
    }
  },
};
