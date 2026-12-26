import {createRemoteJWKSet, importPKCS8, jwtVerify, SignJWT} from 'jose'

const issuer = 'https://token.actions.githubusercontent.com'
const keys = createRemoteJWKSet(new URL(issuer + '/.well-known/jwks'))
const tokenUrl = 'https://oauth2.googleapis.com/token'
let cached

export async function authorize(request, jwks = keys) {
  const bearer = request.headers.get('Authorization')?.match(/^Bearer ([\w.-]+)$/)
  if (!bearer) return null
  const {payload} = await jwtVerify(bearer[1], jwks, {
    algorithms: ['RS256'], issuer, audience: 'readcon-push',
    requiredClaims: ['exp', 'iat'], maxTokenAge: '5m'
  })
  if (payload.repository_id !== '1496909433' ||
      payload.repository !== 'danihmorais/ReadCon' ||
      payload.ref !== 'refs/heads/main' ||
      payload.event_name !== 'workflow_dispatch' ||
      payload.workflow_ref !== 'danihmorais/ReadCon/.github/workflows/push-send.yml@refs/heads/main' ||
      !/^\d+$/.test(payload.run_id)) return null
  return payload.run_id
}

export async function accessToken(env) {
  if (cached?.until > Date.now() && cached.project === env.PROJECT_ID) return cached.token
  const account = JSON.parse(env.FCM_SERVICE_ACCOUNT)
  if (account.project_id !== env.PROJECT_ID || !account.client_email) throw Error('project')
  const key = await importPKCS8(account.private_key, 'RS256')
  const assertion = await new SignJWT({scope:'https://www.googleapis.com/auth/firebase.messaging'})
    .setProtectedHeader({alg:'RS256', typ:'JWT'})
    .setIssuer(account.client_email).setAudience(tokenUrl)
    .setIssuedAt().setExpirationTime('55m').sign(key)
  const response = await fetch(tokenUrl, {
    method:'POST', redirect:'manual', signal: AbortSignal.timeout(10000),
    body: new URLSearchParams({grant_type:'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion})
  })
  if (!response.ok) throw Error('oauth')
  const result = await response.json()
  if (!result.access_token) throw Error('oauth')
  cached = {project:env.PROJECT_ID, token:result.access_token, until:Date.now() + (result.expires_in - 120) * 1000}
  return cached.token
}
