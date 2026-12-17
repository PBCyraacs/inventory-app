import { useState } from 'react'

// Type or scan a barcode to fill in the form. onFound is called with { name, category }.
function BarcodeLookup({ onFound }) {
  const [code, setCode] = useState('')
  const [note, setNote] = useState('')

  async function lookUp() {
    if (!/^\d{8,14}$/.test(code.trim())) {
      setNote('A barcode has 8 to 14 digits.')
      return
    }
    setNote('Looking…')
    try {
      const response = await fetch('/barcode/' + code.trim())       // GET /barcode/8901058000290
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
        <input id="barcode" inputMode="numeric" placeholder="Type or scan it"
          value={code} onChange={(e) => setCode(e.target.value)} onKeyDown={handleKeyDown} />
        <button type="button" onClick={lookUp} disabled={note === 'Looking…'}>Look up</button>
      </div>
      <p role="status">{note}</p>
    </div>
  )
}

export default BarcodeLookup
