import { useState } from 'react'
import { API } from './api.js'
import AlreadyStocked from './AlreadyStocked.jsx'
import BarcodeLookup from './BarcodeLookup.jsx'

// One form for both Add and Edit. `item` is the item being edited, or null when adding.
// onSaved, onAddStock and onCancel are functions from App, so the form can tell App what happened.
function ItemForm({ item, categories, onSaved, onAddStock, onCancel }) {
  // What is typed in the boxes right now. Starts with the item's values when editing.
  const empty = {
    name: item?.name ?? '',
    category: item?.category ?? '',
    quantity: item?.quantity ?? '',
    price: item?.price ?? '',
    barcode: item?.barcode ?? '',
  }
  const [fields, setFields] = useState(empty)
  const [existing, setExisting] = useState(null)  // an item we already stock, found by its barcode
  const [error, setError] = useState(null)
  const [saving, setSaving] = useState(false)

  // Runs on every keystroke: copy the fields, replacing the one that changed.
  function handleChange(event) {
    setFields({ ...fields, [event.target.name]: event.target.value })
  }

  // CREATE (no item) or UPDATE (has an item) when the form is submitted.
  async function handleSubmit(event) {
    event.preventDefault()                      // stop the browser reloading the page
    setSaving(true)
    setError(null)
    try {
      const response = await fetch(API + (item ? '/items/' + item.id : '/items'), {
        method: item ? 'PUT' : 'POST',          // PUT /items/5  or  POST /items
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          name: fields.name,
          category: fields.category || null,
          quantity: Number(fields.quantity),    // inputs give text, the API wants numbers
          price: Number(fields.price),
          barcode: fields.barcode.trim() || null,
        }),
      })
      if (response.status === 409) throw new Error('another product already has this barcode')
      if (!response.ok) throw new Error('the API answered with status ' + response.status)
      onSaved(await response.json())
    } catch (err) {
      setError(err.message)                     // keep what was typed, so it can be tried again
      setSaving(false)
    }
  }

  if (existing) {
    return <AlreadyStocked item={existing} onAdd={onAddStock}
      onBack={() => { setExisting(null); setFields(empty) }} />
  }

  return (
    <form onSubmit={handleSubmit}>
      {item ? (
        <label>Barcode
          <input name="barcode" value={fields.barcode} onChange={handleChange} inputMode="numeric"
            pattern="\d{8,14}" title="8 to 14 digits" placeholder="Optional" />
        </label>
      ) : (
        <BarcodeLookup value={fields.barcode} onChange={(barcode) => setFields({ ...fields, barcode })}
          onExisting={setExisting}
          onFound={(product) => setFields({
            ...fields, name: product.name, category: product.category ?? fields.category,
          })} />
      )}
      <label>Product name
        <input name="name" value={fields.name} onChange={handleChange} required
          pattern=".*\S.*" title="Type a name, not just spaces" placeholder="Toned Milk 1L" />
      </label>
      <label>Category
        <input name="category" value={fields.category} onChange={handleChange} list="categories"
          placeholder="Pick one or type a new one" />
        <datalist id="categories">
          {categories.map((category) => <option key={category} value={category} />)}
        </datalist>
      </label>
      <div className="form-pair">
        <label>Quantity
          <input name="quantity" value={fields.quantity} onChange={handleChange}
            type="number" min="0" max="999999" required placeholder="0" />
        </label>
        <label>Price (₹)
          <input name="price" value={fields.price} onChange={handleChange}
            type="number" min="0" max="9999999" step="0.01" required placeholder="0.00" />
        </label>
      </div>
      {error && <p className="error" role="alert">Could not save: {error}</p>}
      <div className="dialog-buttons">
        <button type="button" onClick={onCancel}>Cancel</button>
        <button type="submit" className="primary" disabled={saving}>{item ? 'Save changes' : 'Add product'}</button>
      </div>
    </form>
  )
}

export default ItemForm
