import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["trigger", "menu", "chevron"]

  toggle(event) {
    event.preventDefault()
    event.stopPropagation()

    if (this.menuTarget.hidden) {
      this.open()
    } else {
      this.close()
    }
  }

  closeIfOutside(event) {
    if (!this.element.contains(event.target)) this.close()
  }

  closeOnEscape(event) {
    if (this.menuTarget.hidden) return

    event.preventDefault()
    this.close()
    this.triggerTarget.focus()
  }

  open() {
    this.menuTarget.hidden = false
    this.menuTarget.classList.add("show")

    const menuWidth = this.menuTarget.getBoundingClientRect().width || 220
    const bounds = this.element.getBoundingClientRect()
    const rightSpace = window.innerWidth - bounds.right
    const leftSpace = bounds.left
    const openLeft = rightSpace < menuWidth && leftSpace > rightSpace

    this.menuTarget.classList.toggle("opens-left", openLeft)
    this.chevronTarget.classList.toggle("fa-chevron-left", openLeft)
    this.chevronTarget.classList.toggle("fa-chevron-right", !openLeft)
    this.triggerTarget.setAttribute("aria-expanded", "true")
  }

  close() {
    this.menuTarget.hidden = true
    this.menuTarget.classList.remove("show", "opens-left")
    this.chevronTarget.classList.remove("fa-chevron-left")
    this.chevronTarget.classList.add("fa-chevron-right")
    this.triggerTarget.setAttribute("aria-expanded", "false")
  }
}
