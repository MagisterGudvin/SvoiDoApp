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
const buttons = [...document.querySelectorAll('.tabs button')]
const caption = document.querySelector('#caption')
const descriptions = [
  caption.textContent,
  'Заведите отдельные списки для дома, работы и увлечений. Выберите для каждого значок и цвет.',
  'Запишите шаги, добавьте заметку и назначьте время напоминания. Для регулярных дел настройте повтор.',
  'Проверьте сроки из разных списков в одном месте. Сразу видно, что предстоит сделать сегодня и в ближайшие дни.',
  'Отмечайте выполненные задачи и добавляйте новые прямо с главного экрана Android.',
  'Выберите один из 11 пейзажей, от гор до морского заката. Для каждого списка можно настроить свой фон, градиент или фото.'
]
const screenImage = document.querySelector('#screen')
let current = 0
const theme = document.querySelector("#theme")
const darkScreens = {0: "modern-day-dark.png", 4: "widget-dark.png"}
let dark = false
theme.onclick = () => {
  dark = !dark
  show(current)
}
function show(index) {
  current = (index + buttons.length) % buttons.length
  const active = buttons[current]
  buttons.forEach(button => button.setAttribute('aria-pressed', button === active))
  theme.disabled = !darkScreens[current]
  theme.textContent = dark ? "Показать светлую тему" : "Показать тёмную тему"
  screenImage.src = dark && darkScreens[current] || active.dataset.src
  screenImage.alt = active.textContent
  screenImage.classList.toggle('widget', active.dataset.src.startsWith('widget'))
  caption.textContent = descriptions[current]
  document.querySelector('.pager span').textContent = (current + 1) + ' / ' + buttons.length
}
buttons.forEach((button, index) => button.onclick = () => show(index))
document.querySelectorAll('.pager button').forEach((button, i) => button.onclick = () => show(current + (i ? 1 : -1)))
document.querySelectorAll('a[href="#tour"]').forEach(link => link.onclick = () => show(Number(link.dataset.go || 0)))
