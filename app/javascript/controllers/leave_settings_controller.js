import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["amount", "subtract", "add", "unit"]

  connect() {
    // Allow exact amounts when typing, including entitlements already saved.
    this.amountTarget.step = "any"
    this.subtractTarget.hidden = false
    this.addTarget.hidden = false
    this.sync()
  }

  increase() {
    this.adjust(0.5)
  }

  decrease() {
    this.adjust(-0.5)
  }

  adjust(change) {
    const input = this.amountTarget
    const next = (input.valueAsNumber || 0) + change
    input.value = Math.max(Number(input.min), Math.min(Number(input.max), next.toFixed(2)))
    input.dispatchEvent(new Event("input", { bubbles: true }))
  }

  sync() {
    const input = this.amountTarget
    const days = input.valueAsNumber || 0
    this.subtractTarget.disabled = days <= Number(input.min)
    this.addTarget.disabled = days >= Number(input.max)
    this.unitTarget.textContent = days === 1 ? "day" : "days"
  }
}
