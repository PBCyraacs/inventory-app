import { useState } from 'react'
import { API } from './api.js'

// Type or scan a barcode. The form keeps the barcode (value/onChange), so it is saved with the item.
// If we already stock it, onExisting is called with that item. If not, Open Food Facts is asked,
// and onFound is called with { name, category }.
function BarcodeLookup({ value, onChange, onFound, onExisting }) {
  const [note, setNote] = useState('')

  async function lookUp() {
    const code = value.trim()
    if (!/^\d{8,14}$/.test(code)) {
      setNote('A barcode has 8 to 14 digits.')
      return
    }
    setNote('Looking…')
    try {
      // 1. Do we already have it?  GET /items?barcode=8901058000290 gives [] or [item]
      const ours = await fetch(API + '/items?barcode=' + code)
      if (!ours.ok) throw new Error()
      const [existing] = await ours.json()
      if (existing) {
        setNote('')
        onExisting(existing)
        return
      }
      // 2. If not, ask Open Food Facts what it is.  GET /barcode/8901058000290
      const response = await fetch(API + '/barcode/' + code)
      if (response.status === 404) {
        setNote('This barcode isn’t known. Type the details below.')
      } else if (!response.ok) {
        throw new Error()
      } else {
        onFound(await response.json())
        setNote('Found. Check the details below.')
      }
    } catch {
      setNote('Look-up isn’t working right now. Type the details below.')
    }
  }

  // Barcode scanners press Enter after the number, so Enter looks it up instead of saving the form.
  function handleKeyDown(event) {
    if (event.key !== 'Enter') return
    event.preventDefault()
    lookUp()
  }

  return (
    <div className="barcode">
      <label htmlFor="barcode"><span><strong>Barcode</strong> (optional, fills in the details)</span></label>
      <div className="barcode-row">
        <input id="barcode" inputMode="numeric" placeholder="Type or scan it" autoFocus
          pattern="\d{8,14}" title="8 to 14 digits"
          value={value} onChange={(e) => onChange(e.target.value)} onKeyDown={handleKeyDown} />
        <button type="button" onClick={lookUp} disabled={note === 'Looking…'}>Look up</button>
      </div>
      <p role="status">{note}</p>
    </div>
  )
}

export default BarcodeLookup
