// Turns long <select> lists into a search field. The real select stays in the form (visually hidden),
// so submitting, required checks and "change" listeners keep working.
const MIN_OPTIONS = 12
const RENDER_LIMIT = 200
const LOOKALIKES = { "а": "a", "в": "b", "е": "e", "к": "k", "м": "m", "н": "h", "о": "o", "р": "p", "с": "c", "т": "t", "у": "y", "х": "x" }
const TEXTS = {
  ru: { placeholder: "Начните вводить для поиска…", empty: "Ничего не найдено" },
  en: { placeholder: "Type to search…", empty: "Nothing found" }
}

function texts() {
  return TEXTS[document.documentElement.lang] || TEXTS.ru
}

// Lowercase, ё → е, and Cyrillic letters that look Latin mapped to Latin on both sides,
// so "a123" finds the plate "А123ВС".
function normalize(text) {
  return text.toLowerCase().replace(/ё/g, "е").replace(/[авекмнорстух]/g, (c) => LOOKALIKES[c])
}

function shouldEnhance(select) {
  if (select.multiple || select.dataset.searchable === "off" || select.closest(".searchable")) return false
  if (select.dataset.searchable === "on") return true
  const options = [...select.options].filter((o) => o.value !== "")
  return options.length >= MIN_OPTIONS
}

let counter = 0

function enhance(select) {
  const wrapper = document.createElement("div")
  wrapper.className = "searchable"
  select.parentNode.insertBefore(wrapper, select)
  wrapper.appendChild(select)
  select.classList.add("searchable-native")
  select.tabIndex = -1

  const listId = `searchable-list-${++counter}`
  const input = document.createElement("input")
  input.type = "text"
  input.className = "searchable-input"
  input.autocomplete = "off"
  input.setAttribute("role", "combobox")
  input.setAttribute("aria-autocomplete", "list")
  input.setAttribute("aria-expanded", "false")
  input.setAttribute("aria-controls", listId)
  input.placeholder = texts().placeholder
  if (select.id) {
    const label = document.querySelector(`label[for="${select.id}"]`)
    if (label) {
      label.htmlFor = `${select.id}_search`
      input.id = `${select.id}_search`
    }
  }
  if (select.getAttribute("aria-label")) input.setAttribute("aria-label", select.getAttribute("aria-label"))
  wrapper.insertBefore(input, select)

  const list = document.createElement("ul")
  list.className = "searchable-list"
  list.id = listId
  list.setAttribute("role", "listbox")
  list.hidden = true
  wrapper.appendChild(list)

  const items = [...select.options].map((option) => {
    const group = option.parentElement.tagName === "OPTGROUP" ? option.parentElement.label : ""
    return { option, value: option.value, text: option.text, group, key: normalize(`${option.text} ${group}`) }
  })

  let visible = []
  let active = -1

  const selectedText = () => {
    const option = select.selectedOptions[0]
    return option && option.value !== "" ? option.text : ""
  }
  input.value = selectedText()

  function render(query) {
    const tokens = normalize(query).split(/\s+/).filter(Boolean)
    visible = items.filter((item) => !item.option.disabled && tokens.every((t) => item.key.includes(t)))
    list.replaceChildren()
    let lastGroup = null
    visible.slice(0, RENDER_LIMIT).forEach((item, index) => {
      if (item.group && item.group !== lastGroup) {
        const header = document.createElement("li")
        header.className = "searchable-group"
        header.textContent = item.group
        list.appendChild(header)
        lastGroup = item.group
      }
      const li = document.createElement("li")
      li.className = "searchable-option"
      li.setAttribute("role", "option")
      li.dataset.index = index
      li.textContent = item.value === "" ? "—" : item.text
      if (item.value === select.value) li.setAttribute("aria-selected", "true")
      li.addEventListener("mousedown", (event) => {
        event.preventDefault()
        choose(item)
      })
      list.appendChild(li)
    })
    if (visible.length === 0) {
      const empty = document.createElement("li")
      empty.className = "searchable-empty"
      empty.textContent = texts().empty
      list.appendChild(empty)
    }
    setActive(visible.findIndex((item) => item.value === select.value && item.value !== ""))
  }

  function setActive(index) {
    active = index
    list.querySelectorAll(".searchable-option").forEach((li) => {
      const on = Number(li.dataset.index) === index
      li.classList.toggle("active", on)
      if (on) li.scrollIntoView({ block: "nearest" })
    })
  }

  function open(query = "") {
    render(query)
    list.hidden = false
    input.setAttribute("aria-expanded", "true")
  }

  function close() {
    list.hidden = true
    input.setAttribute("aria-expanded", "false")
  }

  function choose(item) {
    const changed = select.value !== item.value
    select.value = item.value
    input.value = item.value === "" ? "" : item.text
    wrapper.classList.remove("invalid")
    close()
    if (changed) select.dispatchEvent(new Event("change", { bubbles: true }))
  }

  input.addEventListener("focus", () => {
    input.select()
    open("")
  })
  input.addEventListener("click", () => {
    if (list.hidden) open("")
  })
  input.addEventListener("input", () => open(input.value))
  input.addEventListener("blur", () => {
    close()
    input.value = selectedText()
  })
  input.addEventListener("keydown", (event) => {
    const count = Math.min(visible.length, RENDER_LIMIT)
    if (event.key === "ArrowDown") {
      event.preventDefault()
      if (list.hidden) open(input.value)
      setActive(Math.min(active + 1, count - 1))
    } else if (event.key === "ArrowUp") {
      event.preventDefault()
      setActive(Math.max(active - 1, 0))
    } else if (event.key === "Enter") {
      if (!list.hidden && active >= 0 && visible[active]) {
        event.preventDefault()
        choose(visible[active])
      }
    } else if (event.key === "Escape") {
      close()
      input.value = selectedText()
    }
  })
  select.addEventListener("invalid", (event) => {
    event.preventDefault()
    wrapper.classList.add("invalid")
    input.focus()
  })
}

function enhanceAll() {
  document.querySelectorAll("main select").forEach((select) => {
    if (shouldEnhance(select)) enhance(select)
  })
}

document.addEventListener("turbo:load", enhanceAll)
document.addEventListener("turbo:render", enhanceAll)
