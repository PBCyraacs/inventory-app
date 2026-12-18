import { useState } from 'react'

// Shown when a scanned barcode belongs to an item we already have: offer to add to its quantity.
function AlreadyStocked({ item, onAdd, onBack }) {
  const [amount, setAmount] = useState('1')

  function handleSubmit(event) {
    event.preventDefault()
    onAdd(item, Number(amount))
  }

  return (
    <form onSubmit={handleSubmit}>
      <p role="alert"><strong>{item.name}</strong> is already in stock, with {item.quantity} on the shelf.
        Would you like to update its quantity?</p>
      <label>How many to add
        <input type="number" min="1" max={999999 - item.quantity} required autoFocus
          value={amount} onChange={(e) => setAmount(e.target.value)} />
      </label>
      <p>New quantity: <strong>{item.quantity + (Number(amount) || 0)}</strong></p>
      <div className="dialog-buttons">
        <button type="button" onClick={onBack}>No, scan another</button>
        <button type="submit" className="primary">Update quantity</button>
      </div>
    </form>
  )
}

export default AlreadyStocked
