import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["dialog", "select"];
  static values = { required: Boolean };

  connect() {
    if (this.requiredValue) this.open();
  }

  open() {
    this.dialogTarget.hidden = false;
    if (this.hasSelectTarget) this.selectTarget.focus();
  }

  close(event) {
    if (this.requiredValue) {
      event?.preventDefault();
      return;
    }

    this.dialogTarget.hidden = true;
  }

  closeOnBackdrop(event) {
    if (event.target === this.dialogTarget) this.close(event);
  }
}
