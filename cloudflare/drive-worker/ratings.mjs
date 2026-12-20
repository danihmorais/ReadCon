const summary = 'SELECT COUNT(*) AS count, ROUND(AVG(stars), 1) AS average FROM ratings';

export async function ratings(request, env, reply) {
  if (request.method === 'GET') return reply(200, await env.DB.prepare(summary).first());
  if (request.method !== 'POST') return reply(405);
  const ip = request.headers.get('CF-Connecting-IP');
  if (!ip || !(await env.RATING_LIMIT.limit({key: ip})).success) return reply(429);
  const size = Number(request.headers.get('Content-Length'));
  if (request.headers.get('Content-Type') !== 'application/json' || !size || size > 256) {
    return reply(400);
  }
  const data = await request.json().catch(() => null);
  if (typeof data?.token !== 'string' || !/^[a-f0-9]{64}$/.test(data.token)) return reply(400);
  const stars = data.stars;
  if (stars !== null && (!Number.isInteger(stars) || stars < 1 || stars > 5)) return reply(400);
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(data.token));
  const voter = btoa(String.fromCharCode(...new Uint8Array(digest)));
  const change = stars === null
    ? env.DB.prepare('DELETE FROM ratings WHERE voter = ?').bind(voter)
    : env.DB.prepare('INSERT INTO ratings (voter, stars) VALUES (?, ?) ON CONFLICT(voter) DO UPDATE SET stars = excluded.stars').bind(voter, stars);
  const [, result] = await env.DB.batch([change, env.DB.prepare(summary)]);
  return reply(200, result.results[0]);
}
