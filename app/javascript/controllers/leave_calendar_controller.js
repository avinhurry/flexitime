import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["calendar", "months", "month", "continuation", "day", "start", "end", "preview", "heading", "save", "fields"]
  static values = { previewUrl: String }

  connect() {
    this.defaultHeading = this.headingTarget.textContent
    if (this.fieldsTarget.dataset.collapse === "true") this.fieldsTarget.open = false
    const params = new URLSearchParams(window.location.search)
    if (params.has("from")) {
      this.startTarget.value = params.get("from")
      this.endTarget.value = params.get("to")
    }
    this.waitingForEnd = this.startTarget.value && !this.endTarget.value
    this.update(null, true)
  }

  disconnect() {
    this.cancelPreview()
    cancelAnimationFrame(this.scrollFrame)
  }

  changeMonth(event) {
    if (!this.startTarget.value) return

    const link = event.currentTarget
    const url = new URL(link.href)
    url.searchParams.set("from", this.startTarget.value)
    url.searchParams.set("to", this.endTarget.value)
    link.href = url.toString()
  }

  select(event) {
    if (this.dragged && event.detail > 0) return

    const { date, edit, off } = event.currentTarget.dataset
    if (this.waitingForEnd && this.startTarget.value) {
      this.choose(this.startTarget.value, date)
      this.waitingForEnd = false
      this.update()
    } else if (edit) {
      window.location.assign(edit)
    } else if (off === "false") {
      this.choose(date, date)
      this.waitingForEnd = true
      this.update()
    }
  }

  start(event) {
    if (!event.isPrimary || event.button !== 0) return
    this.dragged = false
    const button = event.target.closest("[data-date]")
    if (!button || button.dataset.edit) return

    const { date, edge } = button.dataset
    this.anchor = edge === "first" ? this.endTarget.value : edge === "last" ? this.startTarget.value : date
    this.startX = event.clientX
    this.startY = event.clientY
    this.pointer = event.pointerId
    button.setPointerCapture(event.pointerId)
  }

  move(event) {
    if (this.pointer !== event.pointerId) return
    if (!this.dragged) {
      if (Math.hypot(event.clientX - this.startX, event.clientY - this.startY) < 6) return
      this.dragged = true
      this.waitingForEnd = false
      this.previousDate = null
      this.cancelPreview()
      if (this.hasContinuationTarget && this.continuationTarget.hidden) {
        this.continuationTarget.hidden = false
        this.monthsTarget.classList.add("leave-months-paired", "is-dragging")
      }
    }

    this.extendTo(event.clientX, event.clientY)
    cancelAnimationFrame(this.scrollFrame)
    this.scrollAtEdge(event.clientX, event.clientY)
  }

  scrollAtEdge(x, y) {
    const bounds = this.monthsTarget.getBoundingClientRect()
    const nearTop = y < 56 && bounds.top < 0
    const nearBottom = y > window.innerHeight - 56 && bounds.bottom > window.innerHeight
    if (!nearTop && !nearBottom) return

    this.scrollFrame = requestAnimationFrame(() => {
      const before = window.scrollY
      window.scrollBy(0, nearTop ? -8 : 8)
      if (window.scrollY === before) return
      this.extendTo(x, y)
      this.scrollAtEdge(x, y)
    })
  }

  extendTo(x, y) {
    const button = document.elementFromPoint(x, y)?.closest("[data-date]")
    if (!button || !this.element.contains(button)) return

    const date = button.dataset.date
    if (date === this.previousDate) return
    this.previousDate = date
    this.choose(this.anchor, date)
    this.update()
  }

  finish(event) {
    if (this.pointer !== event.pointerId) return
    if (this.dragged) this.extendTo(event.clientX, event.clientY)
    this.endDrag()
  }

  endDrag() {
    cancelAnimationFrame(this.scrollFrame)
    this.pointer = null
    if (!this.dragged) return

    this.monthsTarget.classList.remove("is-dragging")
    if (this.hasContinuationTarget) {
      const endMonth = this.endTarget.value.slice(0, 7)
      const paired = endMonth === this.continuationTarget.dataset.month
      this.continuationTarget.hidden = !paired
      this.monthsTarget.classList.toggle("leave-months-paired", paired)
    }
    this.update()
  }

  cancel() {
    this.endDrag()
    this.dragged = false
  }

  choose(a, b) {
    const [first, last] = [a, b].sort()
    this.startTarget.value = first
    this.endTarget.value = first === last ? "" : last
  }

  update(event, browsing = false) {
    if (event) this.waitingForEnd = false
    const first = this.startTarget.value
    const last = this.endTarget.value || first
    const single = first === last

    this.highlight(first, last)
    this.cancelPreview()
    this.saveTarget.disabled = !first
    this.saveTarget.classList.toggle("hidden", !first)
    this.previewTarget.textContent = ""
    this.headingTarget.textContent = this.defaultHeading
    if (!first) return

    const start = this.format(first)
    this.headingTarget.textContent = single ? start : start + " to " + this.format(last)
    // Keep the grid still while a range is being dragged across months.
    if (this.pointer != null) return
    const months = Array.from(new Set([first.slice(0, 7), last.slice(0, 7)]))
    const visible = this.monthTargets.map(month => month.dataset.month)
    const refresh = !browsing && months.join() !== visible.join()
    this.timer = setTimeout(() => this.preview(refresh), 150)
  }

  highlight(first, last) {
    for (const day of this.dayTargets) {
      const { date, off } = day.dataset
      const selected = first && first <= date && date <= last && off === "false"
      day.setAttribute("aria-pressed", String(Boolean(selected)))
      delete day.dataset.edge
      if (selected && first !== last && (date === first || date === last)) {
        day.dataset.edge = date === first ? "first" : "last"
      }
    }
  }

  format(date) {
    return new Date(date + "T12:00:00").toLocaleDateString("en-GB", { day: "numeric", month: "short", year: "numeric" })
  }

  cancelPreview() {
    clearTimeout(this.timer)
    this.request?.abort()
  }

  async preview(refresh) {
    this.request = new AbortController()
    const body = new FormData(this.startTarget.form)
    body.delete("_method")
    if (refresh) body.set("calendar", "1")

    try {
      const response = await fetch(this.previewUrlValue, {
        method: "POST",
        body,
        headers: { "Accept": "application/json", "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content || "" },
        signal: this.request.signal
      })
      const result = await response.json()
      if (result.calendar && this.pointer == null) {
        this.calendarTarget.innerHTML = result.calendar
        this.highlight(this.startTarget.value, this.endTarget.value || this.startTarget.value)
      }
      this.previewTarget.textContent = result.message
      this.saveTarget.disabled = response.status === 422
    } catch (error) {
      if (error.name !== "AbortError") this.previewTarget.textContent = "Preview unavailable. Check the dates before saving."
    }
  }
}
