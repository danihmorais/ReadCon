import {readFileSync, writeFileSync} from 'node:fs';

const id = process.env.READCON_DRIVE_D1_ID?.trim();
const client = process.env.GOOGLE_OAUTH_WEB_CLIENT_ID?.trim();
if (!id || !/^[a-f0-9]{8}-(?:[a-f0-9]{4}-){3}[a-f0-9]{12}$/i.test(id)) {
  throw new Error('READCON_DRIVE_D1_ID inválido ou ausente');
}
if (!client || !/^[a-zA-Z0-9_-]+\.apps\.googleusercontent\.com$/.test(client)) {
  throw new Error('GOOGLE_OAUTH_WEB_CLIENT_ID inválido ou ausente');
}
const microsoft = process.env.MICROSOFT_OAUTH_WEB_CLIENT_ID?.trim() || '';
if (microsoft && !/^[a-f0-9]{8}-(?:[a-f0-9]{4}-){3}[a-f0-9]{12}$/i.test(microsoft)) {
  throw new Error('MICROSOFT_OAUTH_WEB_CLIENT_ID inválido');
}
const config = readFileSync('wrangler.toml', 'utf8')
  .replace('REPLACE_WITH_MICROSOFT_ID', microsoft)
  .replace('REPLACE_WITH_DATABASE_ID', id)
  .replace('REPLACE_WITH_WEB_CLIENT_ID', client);
writeFileSync('wrangler.generated.toml', config);
