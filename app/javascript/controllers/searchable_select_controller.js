import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["input", "hidden", "results", "status", "error", "clearButton"];

  static values = {
    mode: String,
    searchUrl: String,
    searchParams: { type: Object, default: {} },
    options: { type: Array, default: [] },
    debounce: { type: Number, default: 250 },
    minLength: { type: Number, default: 2 },
    emptyMessage: { type: String, default: "Nenhum resultado encontrado." }
  };

  connect() {
    // Turbo may reconnect the same controller; avoid registering duplicate listeners.
    if (this.connected) return;

    this.connected = true;
    this.requestId = 0;
    this.form = this.element.closest("form");
    this.submitHandler = this.handleSubmit.bind(this);
    this.outsideClickHandler = this.handleOutsideClick.bind(this);
    this.form?.addEventListener("submit", this.submitHandler);
    document.addEventListener("click", this.outsideClickHandler);
    this.updateClearButton();
  }

  disconnect() {
    if (!this.connected) return;

    this.connected = false;
    this.cancelPendingSearch();
    this.form?.removeEventListener("submit", this.submitHandler);
    document.removeEventListener("click", this.outsideClickHandler);
    this.form = null;
  }

  handleOutsideClick(event) {
    if (!this.element.contains(event.target)) {
      this.closeResults();
      this.statusTarget.textContent = "";
    }
  }

  input() {
    this.hiddenTarget.value = "";
    this.updateClearButton();
    this.clearError();

    const query = this.inputTarget.value.trim();
    this.cancelPendingSearch();

    if (!query) {
      this.closeResults();
      this.statusTarget.textContent = "";
      return;
    }

    if (this.modeValue === "remote") {
      if (!this.hasSearchUrlValue || !this.searchUrlValue) {
        this.closeResults();
        this.statusTarget.textContent = "A busca remota não está configurada.";
        return;
      }

      if (query.length < this.minLengthValue) {
        this.closeResults();
        this.statusTarget.textContent = `Digite pelo menos ${this.minLengthValue} caracteres para buscar.`;
        return;
      }

      this.statusTarget.textContent = "Buscando...";
      this.searchTimeout = window.setTimeout(() => this.searchRemotely(query), this.debounceValue);
      return;
    }

    this.searchLocally(query);
  }

  onKeydown(event) {
    if (event.key === "Escape") {
      event.preventDefault();
      this.closeResults();
      this.statusTarget.textContent = "";
    } else if (event.key === "ArrowDown" && !this.resultsTarget.hidden) {
      const firstOption = this.resultsTarget.querySelector('[role="option"]');
      if (firstOption) {
        event.preventDefault();
        firstOption.focus();
      }
    }
  }

  onOptionKeydown(event) {
    const options = Array.from(this.resultsTarget.querySelectorAll('[role="option"]'));
    const currentIndex = options.indexOf(event.currentTarget);

    if (event.key === "Enter") {
      event.preventDefault();
      this.select(event);
    } else if (event.key === "ArrowDown" && options[currentIndex + 1]) {
      event.preventDefault();
      options[currentIndex + 1].focus();
    } else if (event.key === "ArrowUp") {
      event.preventDefault();
      if (options[currentIndex - 1]) {
        options[currentIndex - 1].focus();
      } else {
        this.inputTarget.focus();
      }
    } else if (event.key === "Escape") {
      event.preventDefault();
      this.inputTarget.focus();
      this.closeResults();
      this.statusTarget.textContent = "";
    }
  }

  select(event) {
    const option = event.currentTarget;
    this.hiddenTarget.value = option.dataset.id;
    this.inputTarget.value = option.dataset.label;
    this.clearError();
    this.closeResults();
    this.statusTarget.textContent = `${option.dataset.label} selecionado.`;
    this.updateClearButton();
    this.inputTarget.focus();
  }

  clear() {
    this.inputTarget.value = "";
    this.hiddenTarget.value = "";
    this.cancelPendingSearch();
    this.closeResults();
    this.clearError();
    this.statusTarget.textContent = "";
    this.updateClearButton();
    this.inputTarget.focus();
  }

  handleSubmit(event) {
    // The visible text is not a chemical selection; only the hidden ID confirms one.
    if (this.inputTarget.value.trim() && !this.hiddenTarget.value) {
      event.preventDefault();
      this.showError("Selecione um item da lista.");
      this.inputTarget.focus();
    }
  }

  searchLocally(query) {
    const normalizedQuery = this.normalizeSearchText(query);
    const matches = this.optionsValue
      .map((option) => this.normalizeOption(option))
      .filter((option) => option && this.normalizeSearchText(option.label).includes(normalizedQuery));

    this.showOptions(matches);
  }

  normalizeSearchText(value) {
    // Keep local matching consistent with the server's `unaccent` query.
    return String(value).normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLocaleLowerCase();
  }

  searchRemotely(query) {
    const requestId = ++this.requestId;
    this.abortController = new AbortController();
    const url = new URL(this.searchUrlValue, window.location.origin);

    // Field parameters must not replace q, which always comes from the current input.
    Object.entries(this.searchParamsValue).forEach(([key, value]) => {
      if (Array.isArray(value)) {
        value.forEach((item) => url.searchParams.append(key, item));
      } else if (value !== null && value !== undefined) {
        url.searchParams.set(key, value);
      }
    });
    url.searchParams.set("q", query);

    fetch(url, {
      headers: { Accept: "application/json" },
      signal: this.abortController.signal
    })
      .then((response) => {
        if (!response.ok) throw new Error("Search request failed");
        return response.json();
      })
      .then((items) => {
        if (requestId !== this.requestId) return;

        const options = Array.isArray(items)
          ? items.map((item) => this.normalizeOption(item)).filter(Boolean)
          : [];
        this.showOptions(options);
      })
      .catch((error) => {
        if (error.name === "AbortError" || requestId !== this.requestId) return;

        this.closeResults();
        this.statusTarget.textContent = "Não foi possível carregar os resultados. Tente novamente.";
      });
  }

  normalizeOption(option) {
    if (Array.isArray(option)) {
      const [label, id] = option;
      return label !== undefined && id !== undefined ? { label: String(label), id: String(id) } : null;
    }

    if (!option || typeof option !== "object") return null;

    const id = option.id ?? option.value;
    const label = option.label ?? option.product_name ?? option.name;
    return id !== undefined && label !== undefined ? { id: String(id), label: String(label) } : null;
  }

  showOptions(options) {
    this.resultsTarget.replaceChildren();

    if (!options.length) {
      this.closeResults();
      this.statusTarget.textContent = this.emptyMessageValue;
      return;
    }

    const fragment = document.createDocumentFragment();
    options.forEach(({ id, label }) => {
      const option = document.createElement("button");
      option.type = "button";
      option.setAttribute("role", "option");
      option.setAttribute("aria-selected", "false");
      option.setAttribute("data-action", "click->searchable-select#select keydown->searchable-select#onOptionKeydown");
      option.dataset.id = id;
      option.dataset.label = label;
      option.className = "list-group-item list-group-item-action";
      // Treat database labels as text, never as executable markup.
      option.textContent = label;
      fragment.append(option);
    });

    this.resultsTarget.append(fragment);
    this.resultsTarget.hidden = false;
    this.inputTarget.setAttribute("aria-expanded", "true");
    const resultLabel = options.length === 1 ? "resultado disponível." : "resultados disponíveis.";
    this.statusTarget.textContent = `${options.length} ${resultLabel}`;
  }

  closeResults() {
    this.resultsTarget.replaceChildren();
    this.resultsTarget.hidden = true;
    this.inputTarget.setAttribute("aria-expanded", "false");
  }

  cancelPendingSearch() {
    window.clearTimeout(this.searchTimeout);
    this.abortController?.abort();
    this.abortController = null;
    // The counter also discards stale responses if fetch doesn't honor the abort.
    this.requestId += 1;
  }

  updateClearButton() {
    this.clearButtonTarget.hidden = !this.hiddenTarget.value;
  }

  clearError() {
    this.errorTarget.textContent = "";
    this.errorTarget.hidden = true;
    this.inputTarget.removeAttribute("aria-invalid");
    this.inputTarget.removeAttribute("aria-errormessage");
  }

  showError(message) {
    this.errorTarget.textContent = message;
    this.errorTarget.hidden = false;
    this.inputTarget.setAttribute("aria-invalid", "true");
    this.inputTarget.setAttribute("aria-errormessage", this.errorTarget.id);
  }
}
