import { useState } from 'react'
import { API } from './api.js'

const ALERTS = [
  ['cpu', 'CPU high'],
  ['memory', 'Memory (RAM) high'],
  ['disk', 'Disk almost full'],
  ['status', 'Server health check failed'],
]

// Buttons that force one CloudWatch alarm into ALARM, so its real email is sent.
// Nothing is actually loaded: the alarm goes back to OK by itself and sends a second email.
function AlertTest({ onClose }) {
  const [status, setStatus] = useState('')
  const [busy, setBusy] = useState(false)

  async function test(name, label) {
    setBusy(true)
    setStatus('Sending…')
    try {
      const response = await fetch(API + '/alerts/' + name, { method: 'POST' })   // POST /alerts/cpu
      const body = await response.json()
      setStatus(response.ok ? label + ' alarm sent. Check your email in a minute; an "OK" email follows.' : body.detail)
    } catch {
      setStatus('Could not reach the server.')
    }
    setBusy(false)
  }

  return (
    <>
      <p>Each button sends a real alarm email. One test a minute.</p>
      <div className="alert-buttons">
        {ALERTS.map(([name, label]) => (
          <button key={name} disabled={busy} onClick={() => test(name, label)}>{label}</button>
        ))}
      </div>
      <p role="status">{status}</p>
      <div className="dialog-buttons">
        <button onClick={onClose}>Close</button>
      </div>
    </>
  )
}

export default AlertTest
