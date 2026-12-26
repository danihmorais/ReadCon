import {timingSafeEqual} from 'node:crypto'

const origin = 'https://danihmorais.github.io'
const encode = value => new TextEncoder().encode(value)
const headers = {
  'Access-Control-Allow-Origin': origin,
  'Cache-Control': 'private, no-store',
  'X-Content-Type-Options': 'nosniff',
  'X-Robots-Tag': 'noindex, nofollow, noarchive',
  'Content-Type': 'application/octet-stream',
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url)
    const reject = status => new Response(null, {status, headers})
    if (url.protocol !== 'https:' || request.headers.get('Origin') !== origin)
      return reject(403)
    if (url.pathname !== '/app-teste/bridge.js') return reject(404)
    if (request.method === 'OPTIONS') {
      return new Response(null, {status:204, headers:{
        ...headers,
        'Access-Control-Allow-Methods': 'GET',
        'Access-Control-Allow-Headers': 'Authorization',
      }})
    }
    if (request.method !== 'GET') return reject(405)
    if (!env.TEST_PASSWORD || !/^[!-~]{12,128}$/.test(env.TEST_PASSWORD)) return reject(503)
    const expected = encode('Basic ' + btoa('readcon:' + env.TEST_PASSWORD))
    const received = encode(request.headers.get('Authorization') || '')
    if (received.length !== expected.length || !timingSafeEqual(received,expected))
      return reject(401)
    // Never forward the browser's credentials to the static asset binding.
    const asset = await env.ASSETS.fetch(new Request(url.origin + url.pathname))
    if (asset.status !== 200) return reject(503)
    return new Response(asset.body, {headers})
  }
}
