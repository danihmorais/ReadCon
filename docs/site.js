const lines = document.querySelector('.pages g')
for (let i = 0; i < 40; i++) {
  const path = document.createElementNS('http://www.w3.org/2000/svg', 'path')
  path.setAttribute('d', `M-10 ${410 + i * 6} C340 ${820 - i * 6} 550 ${440 + i * 8} 865 ${485 + i * 4} S1250 ${375 + i * 7} 1450 ${70 + i * 10}`)
  lines.append(path)
}

const hero = document.querySelector('.hero')
const art = document.querySelector('.art')
const motion = matchMedia('(prefers-reduced-motion: no-preference) and (hover: hover)')
hero.addEventListener('pointermove', event => {
  if (!motion.matches || event.pointerType !== 'mouse') return
  const box = hero.getBoundingClientRect()
  art.style.setProperty('--x', (0.5 - (event.clientY - box.top) / box.height) * 14 + 'deg')
  art.style.setProperty('--y', ((event.clientX - box.left) / box.width - 0.5) * 18 + 'deg')
})
hero.addEventListener('pointerleave', () => {
  art.style.removeProperty('--x')
  art.style.removeProperty('--y')
})
