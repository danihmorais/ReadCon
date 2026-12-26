import {test} from 'node:test';
import {execFileSync} from 'node:child_process';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {generateKeyPairSync, sign, createHash} from 'node:crypto';
import worker from '../cloudflare/drive-worker/worker.mjs';

const {publicKey, privateKey} = generateKeyPairSync('rsa', {modulusLength:2048});
const jwk = {...publicKey.export({format:'jwk'}), kid:'test', alg:'RS256', use:'sig'};
const iss = 'https://accounts.google.com';
const aud = 'client.apps.googleusercontent.com';
const root = 'https://schemas.openid.net/secevent/';
const risc = root + 'risc/event-type/';
const oauth = root + 'oauth/event-type/';
const receiver = 'https://worker.test/risc';
const subject = {subject_type:'iss-sub', iss, sub:'account-a'};
const now = () => Math.floor(Date.now()/1000);
const json64 = value => Buffer.from(JSON.stringify(value)).toString('base64url');
function signed(events, fields={}, header={}) {
  const unsigned = json64({alg:'RS256',kid:'test',...header}) + '.' +
    json64({iss, aud, jti:crypto.randomUUID(), iat:now(), events, ...fields});
  return unsigned + '.' + sign('RSA-SHA256', Buffer.from(unsigned), privateKey).toString('base64url');
}

function setup(t) {
  const db = new DatabaseSync(':memory:');
  t.after(() => db.close());
  const schema = readFileSync('cloudflare/drive-worker/schema.sql','utf8');
  db.exec(schema);
  db.exec(schema);
  const env = {
    GOOGLE_CLIENT_ID:aud, GOOGLE_CLIENT_SECRET:'test', APP_URL:'https://app.test/',
    SESSION_KEY:btoa('t'.repeat(32)),
    DB:{
      prepare: sql => ({bind: (...args) => {
        const stmt = db.prepare(sql);
        return {run: () => ({meta:stmt.run(...args)}), first: () => stmt.get(...args)};
      }}),
      batch(statements) {
        db.exec('BEGIN');
        try {
          const results = statements.map(s => s.run());
          db.exec('COMMIT');
          return results;
        } catch (error) {
          db.exec('ROLLBACK');
          throw error;
        }
      },
    },
  };
  t.mock.method(globalThis,'fetch',async (url,opts) => {
    if (url !== 'https://oauth2.googleapis.com/token') assert.equal(opts.redirect,'manual');
    if (url === iss + '/.well-known/risc-configuration')
      return Response.json({issuer:iss,jwks_uri:'https://www.googleapis.com/oauth2/v3/certs'});
    if (url === 'https://www.googleapis.com/oauth2/v3/certs') return Response.json({keys:[jwk]});
    if (url === 'https://openidconnect.googleapis.com/v1/userinfo')
      return Response.json({sub:opts.headers.Authorization.endsWith('notebook-a') ? 'account-a' : opts.headers.Authorization.slice(7,16), email:'secret@example.test'});
    assert.equal(url,'https://oauth2.googleapis.com/token');
    const code = opts.body.get('code');
    const scope = code === 'notebook-a' ? 'https://www.googleapis.com/auth/notebook'
      : 'https://www.googleapis.com/auth/drive.appdata';
    return Response.json({scope:(code === 'no-identity' ? '' : 'openid email ') + scope,
      access_token:code, refresh_token:code + '-refresh-token', expires_in:3600});
  });
  const call = (path,body) => worker.fetch(new Request('https://worker.test/' + path,{
    method:'POST',headers:{Origin:'https://app.test','Content-Type':'application/json','X-Requested-With':'ReadCon'},
    body:JSON.stringify({clientId:aud,...body}),
  }),env);
  async function connect(code) {
    const response = await call('exchange',{code,verifier:'a'.repeat(43),sub:'untrusted'});
    assert.equal(response.status,200);
    return (await response.json()).session;
  }
  const active = async session => (await (await call('session',{session})).json()).active;
  const send = async body => (await worker.fetch(new Request(receiver,{method:'POST',body}),env)).status;
  return {db,env,connect,active,send,call};
}

test('RISC verification stores a digest once, expires receipts and keeps CORS on other routes', async t => {
  const {db,env,send} = setup(t);
  const body = signed({[risc+'verification']:{state:'check-123'}},{aud:[aud],exp:1});
  assert.equal(await send(body),202);
  assert.equal(await send(body),202);
  const rows = db.prepare('SELECT * FROM risc_receipts').all();
  assert.equal(rows.length,1);
  assert.equal(rows[0].verification,createHash('sha256').update('check-123').digest('base64'));
  db.exec('UPDATE risc_receipts SET received=0');
  await worker.scheduled({},env);
  assert.equal(db.prepare('SELECT count(*) AS n FROM risc_receipts').get().n,0);
  assert.equal((await worker.fetch(new Request(receiver),env)).status,405);
  assert.equal((await worker.fetch(new Request('https://worker.test/exchange'),env)).status,403);
});

test('RISC refuses malformed or misdirected alerts without changing sessions',async t => {
  const {connect,active,send} = setup(t);
  const session = await connect('account-a');
  const events = {[risc+'account-disabled']:{subject}};
  for (const body of ['not-jwt','x'.repeat(17000),signed(events).replace(/\.[^.]+$/,'.AAAA'),
    signed(events,{aud:'other'}), signed(events,{iss:'https://example.org'}),
    signed(events,{iat:now()+600}), signed(events,{jti:''}), signed(events,{}, {alg:'none'}),
    signed(events,{}, {kid:'wrong'}), signed({}), signed({[risc+'account-disabled']:{}}),
    signed({[risc+'sessions-revoked']:{subject:{...subject,iss:'other'}}})]) {
    assert.equal(await send(body),400);
  }
  assert.equal(await active(session),true);
});

for (const type of [risc+'account-disabled',risc+'sessions-revoked',
  risc+'account-credential-change-required',oauth+'tokens-revoked']) {
  test(type+' affects only existing sessions of the Google subject',async t => {
    const {db,connect,active,call,send} = setup(t);
    const first = await connect('account-a-1');
    const second = await connect('account-a-2');
    const other = await connect('account-b');
    db.exec("INSERT INTO sessions VALUES ('microsoft','unrelated',9999999999999)");
    const events = {[type]:{subject}};
    assert.equal(await send(signed(events,{iat:now()-60})),202);
    assert.equal(await active(first),true);
    const body = signed(events);
    assert.equal(await send(body),202);
    assert.equal(await active(first),false);
    assert.equal((await call('refresh',{session:second})).status,401);
    assert.equal(await active(other),true);
    assert.ok(db.prepare("SELECT id FROM sessions WHERE id='microsoft'").get());
    assert.equal(db.prepare('SELECT count(*) AS n FROM google_grants').get().n,1);
    const fresh = await connect('account-a-3');
    assert.equal(await send(body),202);
    assert.equal(await active(fresh),true);
    assert.doesNotMatch(JSON.stringify(db.prepare('SELECT * FROM google_grants').all()),/account-|secret@|refresh-token/);
  });
}

test('both Google refresh token identifiers select the intended grant',async t => {
  const {connect,active,send} = setup(t);
  const a = await connect('account-a-device01');
  const b = await connect('account-a-mobile02');
  const revoke = (token_identifier_alg,token) => send(signed({[oauth+'token-revoked']:{
    subject:{subject_type:'token',token_type:'refresh_token',token_identifier_alg,token}}}));
  assert.equal(await revoke('prefix','account-a-device01-refresh-token'.slice(0,16)),202);
  assert.equal(await active(a),false);
  assert.equal(await active(b),true);
  const digest = input => createHash('sha512').update(input).digest();
  const value = digest(digest('account-a-mobile02-refresh-token')).toString('base64');
  assert.equal(await revoke('hash_base64_sha512_sha512',value),202);
  assert.equal(await active(b),false);
});

test('legacy and unidentified Google grants cannot be used or renewed', async t => {
  const {db,call,connect,active} = setup(t);
  const refused = await call('exchange',{code:'no-identity',verifier:'a'.repeat(43)});
  assert.equal(refused.status,403);
  assert.equal(db.prepare('SELECT count(*) n FROM sessions').get().n,0);
  const session = await connect('account-a');
  db.exec('UPDATE google_grants SET account=NULL');
  assert.equal(await active(session),false);
  assert.equal((await call('refresh',{session})).status,401);
  db.exec('DELETE FROM google_grants');
  assert.equal(await active(session),false);
  assert.equal((await call('refresh',{session})).status,401);
});

test('Drive and Notebook popup sessions expire, cannot refresh and follow account revocation', async t => {
  const {db,send,call,active} = setup(t);
  const popup = async (code,purpose='drive') => {
    const response = await call('popup',{code,purpose});
    assert.equal(response.status,200);
    const data = await response.json();
    assert.deepEqual(Object.keys(data).sort(),['access_token','expires_in','session']);
    assert.equal(data.access_token,code);
    assert.equal(await active(data.session),true);
    assert.equal((await call('refresh',{session:data.session})).status,401);
    return data.session;
  };
  const drive = await popup('account-a');
  const notebook = await popup('notebook-a','notebook');
  const other = await popup('account-b');
  assert.equal(db.prepare("SELECT count(*) n FROM sessions WHERE ciphertext<>''").get().n,0);
  assert.equal(await send(signed({[risc+'sessions-revoked']:{subject}})),202);
  assert.equal(await active(drive),false);
  assert.equal(await active(notebook),false);
  assert.equal(await active(other),true);
  db.exec('UPDATE sessions SET expires=0');
  assert.equal(await active(other),false);
});

test('RISC inspection cannot change the receiver or enable a stream', () => {
  execFileSync('python3', ['-B','-c', `
from unittest.mock import patch
import register_risc as r
for mode in ('check', 'verify'):
    replies = [{'accessToken':'mock'}, r.CONFIG, {'status':'enabled'}, {}]
    with patch.object(r.subprocess,'check_output',return_value='mock'), patch.object(r,'api',side_effect=replies) as request:
        r.register('readcon-test',mode=mode)
        calls = request.call_args_list
        assert all('readwrite' not in scope for scope in calls[0].args[2]['scope'])
        assert [call.args[0] for call in calls[1:]] == [r.API,r.API+'/status'] + ([r.API+':verify'] if mode=='verify' else [])
for current in (None, {'delivery':{'url':'https://other.test/risc'}}, dict(r.CONFIG,events_requested=[])):
    with patch.object(r.subprocess,'check_output',return_value='mock'), patch.object(r,'api',side_effect=[{'accessToken':'mock'},current]):
        try:
            r.register('readcon-test',mode='verify')
        except SystemExit:
            continue
        raise AssertionError('incomplete configuration accepted')
`], {cwd:'cloudflare/drive-worker'});
});
