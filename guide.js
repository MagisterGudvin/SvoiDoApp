const menu = document.querySelector('#menu')
const nav = document.querySelector('nav')
function toggleMenu(open) {
  menu.setAttribute('aria-expanded', open)
  nav.classList.toggle('open', open)
}
menu.onclick = () => toggleMenu(!nav.classList.contains('open'))
document.addEventListener('click', event => {
  if (!menu.contains(event.target)) toggleMenu(false)
})
document.addEventListener('keydown', event => {
  if (event.key === 'Escape' && nav.classList.contains('open')) {
    toggleMenu(false)
    menu.focus()
  }
})

const tour = document.querySelector('#tour')
const tabs = [...tour.querySelectorAll('.tabs button')]
const captions = tour.querySelectorAll('#caption p')
const slides = tour.querySelectorAll('.slide')
const dots = tour.querySelectorAll('.dots span')
const theme = tour.querySelector('#theme')
const preview = tour.querySelector('#preview')
let current = 0
let dark = false

function show(index) {
  current = (index + tabs.length) % tabs.length
  tabs.forEach((tab, i) => {
    const selected = i === current
    tab.setAttribute('aria-pressed', selected)
    slides[i].setAttribute('aria-hidden', !selected)
    captions[i].setAttribute('aria-hidden', !selected)
    dots[i].classList.toggle('active', selected)
  })
  const images = slides[current].children
  theme.disabled = images.length === 1
  theme.textContent = dark ? 'Показать светлую тему' : 'Показать тёмную тему'
  if (images.length === 2) {
    images[0].setAttribute('aria-hidden', dark)
    images[1].setAttribute('aria-hidden', !dark)
  }
}
tabs.forEach((tab, i) => tab.onclick = () => show(i))
theme.onclick = () => {
  dark = !dark
  show(current)
}
tour.querySelector('.prev').onclick = () => show(current - 1)
tour.querySelector('.next').onclick = () => show(current + 1)
tour.onkeydown = event => {
  if (event.altKey || event.ctrlKey || event.metaKey) return
  if (event.key !== 'ArrowLeft' && event.key !== 'ArrowRight') return
  event.preventDefault()
  show(current + (event.key === 'ArrowRight' ? 1 : -1))
  if (tabs.includes(event.target) || event.target === theme) tabs[current].focus({preventScroll:true})
}
document.querySelectorAll('a[href="#tour"]').forEach(link => {
  link.onclick = () => show(Number(link.dataset.go || 0))
})

// Leave vertical scrolling and pinch zoom to the browser.
let start
preview.onpointerdown = event => {
  start = null
  if (!event.isPrimary || event.button !== 0) return
  preview.setPointerCapture(event.pointerId)
  start = event
}
preview.onpointercancel = () => { start = null }
preview.onpointerup = event => {
  if (start?.pointerId !== event.pointerId) return
  const dx = event.clientX - start.clientX
  const dy = event.clientY - start.clientY
  start = null
  if (Math.abs(dx) > 36 && Math.abs(dx) > Math.abs(dy) * 1.4) show(current + (dx < 0 ? 1 : -1))
}
