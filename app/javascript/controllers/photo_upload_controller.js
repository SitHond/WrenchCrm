import { Controller } from "@hotwired/stimulus"

const MAX_SIDE = 2000

// Shrinks large phone photos before upload. Redrawing also drops EXIF data such as GPS coordinates.
export default class extends Controller {
  static targets = ["input"]

  async shrink(event) {
    if (this.done) {
      this.done = false
      return
    }
    event.preventDefault()
    event.stopImmediatePropagation()
    const submitter = event.submitter
    if (submitter) submitter.disabled = true

    const transfer = new DataTransfer()
    for (const file of this.inputTarget.files) transfer.items.add(await this.smaller(file))
    this.inputTarget.files = transfer.files

    if (submitter) submitter.disabled = false
    this.done = true
    this.element.requestSubmit(submitter)
  }

  async smaller(file) {
    if (!file.type.startsWith("image/")) return file
    try {
      const bitmap = await createImageBitmap(file, { imageOrientation: "from-image" })
      const scale = Math.min(1, MAX_SIDE / Math.max(bitmap.width, bitmap.height))
      const canvas = document.createElement("canvas")
      canvas.width = Math.round(bitmap.width * scale)
      canvas.height = Math.round(bitmap.height * scale)
      const context = canvas.getContext("2d")
      context.fillStyle = "#fff"
      context.fillRect(0, 0, canvas.width, canvas.height)
      context.drawImage(bitmap, 0, 0, canvas.width, canvas.height)
      const blob = await new Promise((resolve) => canvas.toBlob(resolve, "image/jpeg", 0.85))
      return blob ? new File([blob], file.name.replace(/\.\w+$/, "") + ".jpg", { type: "image/jpeg" }) : file
    } catch {
      return file // the browser cannot decode it, the server decides
    }
  }
}
