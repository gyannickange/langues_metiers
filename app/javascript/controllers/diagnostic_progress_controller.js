import { Controller } from "@hotwired/stimulus"

// Counts answered groups of radio buttons in a questionnaire step, updates the counter
// and greys the submit button until every group has an answer. The button is never
// disabled: the browser and the server still check the answers on submit.
export default class extends Controller {
  static targets = ["counter", "submit"]
  static values = { total: Number, one: String, other: String, locale: { type: String, default: "fr" } }

  connect() {
    this.update()
  }

  update() {
    const answered = new Set(
      [...this.element.querySelectorAll("input[type=radio]:checked")].map((input) => input.name)
    ).size
    // Same plural rule as Rails I18n: in French, 0 and 1 are singular.
    const plural = new Intl.PluralRules(this.localeValue).select(answered)
    const template = plural === "one" ? this.oneValue : this.otherValue
    this.counterTarget.textContent = template.replace("%{count}", answered).replace("%{total}", this.totalValue)

    if (answered >= this.totalValue) {
      delete this.submitTarget.dataset.incomplete
    } else {
      this.submitTarget.dataset.incomplete = "true"
    }
  }
}
