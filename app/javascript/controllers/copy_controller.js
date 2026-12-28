import { Controller } from "@hotwired/stimulus"

// Copies the text of a field to the clipboard.
export default class extends Controller {
  static targets = ["source"]

  select() {
    this.sourceTarget.select()
  }

  async copy(event) {
    const button = event.currentTarget
    try {
      await navigator.clipboard.writeText(this.sourceTarget.value)
    } catch {
      // The clipboard API needs HTTPS; fall back to the old command.
      this.sourceTarget.select()
      document.execCommand("copy")
    }
    const label = button.textContent
    button.textContent = button.dataset.copyDone
    setTimeout(() => { button.textContent = label }, 1500)
  }
}
