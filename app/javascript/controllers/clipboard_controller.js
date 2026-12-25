import { Controller } from '@hotwired/stimulus'

export default class extends Controller {
  static targets = ['source', 'help', 'feedback', 'icon']

  copy() {
    this.sourceTarget.focus()
    this.sourceTarget.select()
    navigator.clipboard?.writeText(this.sourceTarget.value)?.catch(() => {})

    if (this.hasHelpTarget && this.hasFeedbackTarget) {
      this.helpTarget.classList.add('is-hidden')
      this.feedbackTarget.classList.remove('is-hidden')
    }

    if (this.hasIconTarget) {
      this.iconTarget.classList.remove('fa-clipboard')
      this.iconTarget.classList.add('fa-check')
      clearTimeout(this.iconTimeout)
      this.iconTimeout = setTimeout(() => {
        this.iconTarget.classList.remove('fa-check')
        this.iconTarget.classList.add('fa-clipboard')
      }, 2000)
    }
  }

  disconnect() {
    clearTimeout(this.iconTimeout)
  }
}
