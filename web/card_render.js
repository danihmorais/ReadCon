window.readconRender = function (host, source, math, size) {
  host.style.cssText = 'overflow:auto;box-sizing:border-box;padding:10px;border-radius:8px;background:#0d1117;color:#eee'
  host.style.fontSize = size + 'px'
  host.textContent = source
  if (math && window.katex) {
    katex.render(source, host, {displayMode:true, throwOnError:false, trust:false, maxSize:20, maxExpand:500})
  } else if (!math && window.hljs) {
    const code = document.createElement('code')
    code.style.whiteSpace = 'pre-wrap'
    code.textContent = source
    host.replaceChildren(code)
    hljs.highlightElement(code)
  }
}
