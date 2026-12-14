import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["period", "yearFields", "customFields"]

  connect() {
    this.refresh()
  }

  refresh() {
    this.yearFieldsTarget.hidden = this.periodTarget.value !== "year"
    this.customFieldsTarget.hidden = this.periodTarget.value !== "custom"
  }
}
