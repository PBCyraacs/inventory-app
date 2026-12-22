import { useState } from 'react'
import { API } from './api.js'

// A label to print and stick on the shelf. The QR code holds the product's name and ID.
function ShelfLabel({ item, onClose }) {
  const [status, setStatus] = useState('loading')                   // 'loading', 'ready' or 'failed'

  return (
    <>
      <div className="label">
        {status === 'failed'
          ? <p>The QR code couldn’t be loaded. Check your internet connection.</p>
          : <img src={API + '/items/' + item.id + '/label'} alt={'QR code for ' + item.name}
              onLoad={() => setStatus('ready')} onError={() => setStatus('failed')} />}
        <strong>{item.name}</strong>
        <span className="label-price">₹{Number(item.price).toFixed(2)}</span>
      </div>
      <div className="dialog-buttons">
        <button onClick={onClose}>Close</button>
        <button className="primary" disabled={status !== 'ready'} onClick={() => window.print()}>Print</button>
      </div>
    </>
  )
}

export default ShelfLabel
