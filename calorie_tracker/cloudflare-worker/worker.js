addEventListener('fetch', event => {
  event.respondWith(handleRequest(event.request))
})

async function handleRequest(request) {
  // CORS başlıklarını ayarla
  const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, HEAD, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
  }

  // OPTIONS isteklerini yanıtla (CORS preflight)
  if (request.method === 'OPTIONS') {
    return new Response(null, {
      headers: corsHeaders
    })
  }

  try {
    // İstek URL'sini Clarifai API'sine yönlendir
    const url = new URL(request.url)
    const clarifaiUrl = 'https://api.clarifai.com' + url.pathname + url.search

    // İsteği Clarifai'ye ilet
    const response = await fetch(clarifaiUrl, {
      method: request.method,
      headers: request.headers,
      body: request.body
    })

    // Yanıtı al ve CORS başlıklarını ekle
    const responseHeaders = new Headers(response.headers)
    Object.keys(corsHeaders).forEach(key => {
      responseHeaders.set(key, corsHeaders[key])
    })

    return new Response(response.body, {
      status: response.status,
      statusText: response.statusText,
      headers: responseHeaders
    })
  } catch (err) {
    return new Response(JSON.stringify({ error: err.message }), {
      status: 500,
      headers: {
        'Content-Type': 'application/json',
        ...corsHeaders
      }
    })
  }
}
