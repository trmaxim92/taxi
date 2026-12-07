import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "modal", "form", "step", "stepDot", "progress", "error", "submitError",
    "summary", "submit", "typeInput", "ipFields", "fullName", "phone",
    "city", "inn", "taxSystem", "address", "consent",
    "licenseNumber", "licenseIssueDate", "licenseExpiryDate", "experienceSince"
  ]

  connect() {
    this.currentStep = 1
    this.escapeHandler = (event) => {
      if (event.key === "Escape" && this.hasModalTarget && !this.modalTarget.hidden) this.close()
    }
    document.addEventListener("keydown", this.escapeHandler)
  }

  disconnect() {
    document.removeEventListener("keydown", this.escapeHandler)
  }

  open(event) {
    if (event) event.preventDefault()

    this.formTarget.reset()
    this.clearErrors()
    this.toggleIpFields()
    this.goTo(1)
    this.modalTarget.hidden = false
    document.body.classList.add("reg-modal-open")

    const firstField = this.modalTarget.querySelector("input, button")
    if (firstField) window.setTimeout(() => firstField.focus(), 50)
  }

  close() {
    this.modalTarget.hidden = true
    document.body.classList.remove("reg-modal-open")
  }

  next() {
    if (!this.validateStep(this.currentStep)) return

    const nextStep = Math.min(this.currentStep + 1, 3)
    this.goTo(nextStep)
    if (nextStep === 3) this.renderSummary()
  }

  back() {
    this.goTo(Math.max(this.currentStep - 1, 1))
  }

  selectType() {
    this.toggleIpFields()
    this.clearErrors()
  }

  async submit(event) {
    event.preventDefault()

    this.goTo(2)
    if (!this.validateStep(2)) return
    this.goTo(3)

    const button = this.submitTarget
    const originalLabel = button.textContent
    button.disabled = true
    button.textContent = "Регистрируем…"
    this.hideError(this.submitErrorTarget)

    try {
      const response = await fetch(this.formTarget.action, {
        method: "POST",
        headers: {
          "Accept": "application/json",
          "X-CSRF-Token": this.csrfToken()
        },
        body: new FormData(this.formTarget),
        credentials: "same-origin"
      })

      const data = await response.json().catch(() => ({
        ok: false,
        errors: [ "Не удалось прочитать ответ сервера. Попробуйте ещё раз." ]
      }))

      if (response.ok && data.ok) {
        this.showSuccess()
      } else {
        this.goTo(3)
        this.showError((data.errors || [ "Не удалось создать профиль. Попробуйте ещё раз." ]).join(" "), this.submitErrorTarget)
      }
    } catch (error) {
      this.goTo(3)
      this.showError("Нет связи с сервером. Проверьте интернет и попробуйте снова.", this.submitErrorTarget)
    } finally {
      button.disabled = false
      button.textContent = originalLabel
    }
  }

  goTo(step) {
    this.currentStep = step

    this.stepTargets.forEach((element) => {
      element.hidden = Number(element.dataset.step) !== step
    })

    this.stepDotTargets.forEach((element) => {
      const dotStep = Number(element.dataset.step)
      element.classList.toggle("is-active", dotStep === step)
      element.classList.toggle("is-done", dotStep < step)
    })

    this.progressTarget.style.width = `${Math.min(100, ((step - 1) / 3) * 100)}%`
    this.clearErrors()

    this.modalTarget.querySelector(".reg-modal__dialog").scrollTo({ top: 0, behavior: "smooth" })
  }

  showSuccess() {
    this.goTo(4)
    this.stepDotTargets.forEach((element) => element.classList.add("is-done"))
  }

  validateStep(step) {
    if (step === 1) {
      const selected = this.typeInputTargets.find((input) => input.checked)
      if (!selected) {
        this.showError("Выберите, как вы будете сотрудничать: парковый водитель, самозанятый или ИП.")
        return false
      }
      return true
    }

    if (step === 2) {
      const messages = []
      const nameParts = this.fullNameTarget.value.trim().split(/\s+/).filter(Boolean)
      if (nameParts.length < 2 || nameParts.some((part) => part.length < 2)) {
        messages.push("Укажите фамилию, имя и отчество полностью.")
      }

      if (!this.validPhone(this.phoneTarget.value)) {
        messages.push("Укажите российский номер телефона: +7 и 10 цифр.")
      }

      if (this.cityTarget.value.trim().length < 2) {
        messages.push("Укажите город.")
      }

      if (!this.consentTarget.checked) {
        messages.push("Подтвердите согласие на обработку персональных данных.")
      }

      if (this.licenseNumberTarget.value.trim().length < 4) {
        messages.push("Укажите серию и номер водительского удостоверения.")
      }

      const issueDate = this.licenseIssueDateTarget.value
      const expiryDate = this.licenseExpiryDateTarget.value
      const experienceSince = this.experienceSinceTarget.value
      const today = new Date().toISOString().slice(0, 10)

      if (!issueDate || !expiryDate || !experienceSince) {
        messages.push("Заполните даты водительского удостоверения и стажа.")
      } else {
        if (expiryDate <= issueDate) messages.push("Дата окончания ВУ должна быть позже даты выдачи.")
        if (expiryDate < today) messages.push("Срок действия водительского удостоверения истёк.")
        if (experienceSince > today) messages.push("Дата начала стажа не может быть в будущем.")
      }

      if (this.ipSelected()) {
        const digits = this.innTarget.value.replace(/\D/g, "")
        if (![ 10, 12 ].includes(digits.length)) {
          messages.push("Укажите ИНН из 10 или 12 цифр.")
        }
        if (!this.taxSystemTarget.value) {
          messages.push("Выберите налоговую систему для ИП.")
        }
        if (this.addressTarget.value.trim().length < 5) {
          messages.push("Укажите адрес регистрации ИП.")
        }
      }

      if (messages.length > 0) {
        this.showError(messages.join(" "))
        return false
      }
      return true
    }

    return true
  }

  renderSummary() {
    const type = this.typeInputTargets.find((input) => input.checked)
    const rows = [
      [ "Тип сотрудничества", type ? type.closest(".reg-type").querySelector("strong").textContent.trim() : "—" ],
      [ "ФИО", this.fullNameTarget.value.trim() ],
      [ "Телефон", this.phoneTarget.value.trim() ],
      [ "Город", this.cityTarget.value.trim() ],
      [ "Водительское удостоверение", this.licenseNumberTarget.value.trim() ],
      [ "Стаж с", this.experienceSinceTarget.value ],
      [ "ВУ действует до", this.licenseExpiryDateTarget.value ]
    ]

    if (this.ipSelected()) {
      rows.push([ "ИНН", this.innTarget.value.trim() ])
      const taxOption = this.taxSystemTarget.options[this.taxSystemTarget.selectedIndex]
      rows.push([ "Налоговая система", taxOption ? taxOption.textContent.trim() : "—" ])
      rows.push([ "Адрес регистрации", this.addressTarget.value.trim() ])
    }

    const nodes = []
    rows.forEach(([ label, value ]) => {
      const dt = document.createElement("dt")
      dt.textContent = label
      const dd = document.createElement("dd")
      dd.textContent = value
      nodes.push(dt, dd)
    })
    this.summaryTarget.replaceChildren(...nodes)
  }

  toggleIpFields() {
    if (!this.hasIpFieldsTarget) return
    this.ipFieldsTarget.hidden = !this.ipSelected()
  }

  ipSelected() {
    const selected = this.typeInputTargets.find((input) => input.checked)
    return selected && selected.value === "individual_entrepreneur"
  }

  validPhone(value) {
    const digits = value.replace(/\D/g, "").replace(/^8/, "7")
    return digits.length === 11 && digits.startsWith("7")
  }

  showError(message, target = null) {
    const element = target || this.visibleErrorTarget()
    if (!element) return
    element.textContent = message
    element.hidden = false
  }

  hideError(element) {
    if (!element) return
    element.textContent = ""
    element.hidden = true
  }

  clearErrors() {
    this.errorTargets.forEach((element) => this.hideError(element))
    if (this.hasSubmitErrorTarget) this.hideError(this.submitErrorTarget)
  }

  visibleErrorTarget() {
    const step = this.stepTargets.find((element) => !element.hidden)
    return step ? step.querySelector(".reg-error") : null
  }

  csrfToken() {
    const meta = document.querySelector("meta[name='csrf-token']")
    return meta ? meta.getAttribute("content") : ""
  }
}
