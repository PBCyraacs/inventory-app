import { useState } from 'react'

// The − 12 + control in each row. Click the buttons, or type a number and press Enter.
// onChange gets a function that turns the current quantity into the new one.
function QuantityControl({ item, onChange }) {
  const [typed, setTyped] = useState(null)      // what is being typed, or null when not typing

  // Save the typed number when leaving the box. Anything that isn't a whole number is ignored.
  function save() {
    if (typed !== null && /^\d{1,6}$/.test(typed) && Number(typed) !== item.quantity) {
      onChange(() => Number(typed))
    }
    setTyped(null)
  }

  return (
    <div className="quantity">
      <button aria-label={'Remove one ' + item.name} disabled={item.quantity === 0}
        onClick={() => onChange((quantity) => Math.max(0, quantity - 1))}>−</button>
      <input aria-label={'Quantity of ' + item.name} inputMode="numeric"
        value={typed ?? item.quantity}
        onFocus={(e) => e.target.select()}
        onChange={(e) => setTyped(e.target.value)}
        onBlur={save}
        onKeyDown={(e) => { if (e.key === 'Enter') e.target.blur() }} />
      <button aria-label={'Add one ' + item.name}
        onClick={() => onChange((quantity) => quantity + 1)}>+</button>
    </div>
  )
}

export default QuantityControl
