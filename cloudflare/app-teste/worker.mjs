import {timingSafeEqual} from 'node:crypto'

const encode = value => new TextEncoder().encode(value)
const headers = {
  'Cache-Control': 'private, no-store',
  'X-Robots-Tag': 'noindex, nofollow, noarchive',
  'Referrer-Policy': 'no-referrer',
  'Content-Security-Policy': "frame-ancestors 'none'; worker-src 'self' blob:"
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url)
    if (url.protocol !== 'https:' || !env.TEST_PASSWORD || env.TEST_PASSWORD.length < 16)
      return new Response(null,{status:403,headers})
    const expected = encode('Basic ' + btoa('readcon:' + env.TEST_PASSWORD))
    const received = encode(request.headers.get('Authorization') || '')
    if (received.length !== expected.length || !timingSafeEqual(received,expected))
      return new Response(null,{status:401,headers:{
        ...headers,'WWW-Authenticate':'Basic realm="ReadCon Teste"'
      }})
    if (url.pathname === '/') return new Response(null,{status:302,headers:{
      ...headers,Location:'/app-teste/'
    }})
    if (!url.pathname.startsWith('/app-teste/')) return new Response(null,{status:404,headers})
    const clean = new Request(request)
    clean.headers.delete('Authorization')
    clean.headers.delete('Cookie')
    const asset = await env.ASSETS.fetch(clean)
    const response = new Response(asset.body,asset)
    for (const [key,value] of Object.entries(headers)) response.headers.set(key,value)
    return response
  }
}
