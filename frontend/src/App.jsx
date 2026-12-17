import { useEffect, useState } from 'react'
import ItemTable from './ItemTable.jsx'
import LowStockBanner from './LowStockBanner.jsx'

// The top-level component: it holds the list of items and passes it to the banner and the table.
function App() {
  const [items, setItems] = useState([])        // empty until the API answers
  const [error, setError] = useState(null)

  // READ: ask the API for every item, once, when the page first opens.
  useEffect(() => {
    async function loadItems() {
      try {
        const response = await fetch('/items')  // GET /items
        if (!response.ok) throw new Error('The API answered with status ' + response.status)
        setItems(await response.json())         // changing state makes React redraw the page
      } catch (err) {
        setError(err.message)
      }
    }
    loadItems()
  }, [])

  return (
    <div className="container">
      <h1>🛒 Supermarket Inventory</h1>
      <p className="subtitle">{items.length} products in stock records</p>
      {error && <p className="error">Could not load items: {error}. Is the backend running?</p>}
      <LowStockBanner items={items} />
      <ItemTable items={items} />
    </div>
  )
}

export default App
