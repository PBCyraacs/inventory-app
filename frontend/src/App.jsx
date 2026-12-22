import { useEffect, useRef, useState } from 'react'
import AlertTest from './AlertTest.jsx'
import { API } from './api.js'
import ItemForm from './ItemForm.jsx'
import ItemTable from './ItemTable.jsx'
import Modal from './Modal.jsx'
import Recipe from './Recipe.jsx'
import ShelfLabel from './ShelfLabel.jsx'
import StockTiles from './StockTiles.jsx'
import Toolbar from './Toolbar.jsx'
import Upcoming from './Upcoming.jsx'
import { stockLevel } from './stock.js'

// Which items the list shows, and in what order.
const START_VIEW = { level: 'all', search: '', category: '', sort: 'lowest' }

// Talk to the API: send a request, and turn a bad answer into an error.
async function api(path, options) {
  const response = await fetch(API + path, options)
  if (!response.ok) throw new Error('the API answered with status ' + response.status)
  return response.json()
}

// The top-level component: it holds the data and passes it down to the other components.
function App() {
  const [items, setItems] = useState(null)      // null until the API answers
  const [error, setError] = useState(null)
  const [view, setView] = useState(START_VIEW)
  const [held, setHeld] = useState({})          // see changeQuantity
  const [popup, setPopup] = useState(null)      // { kind: 'form', 'label' or 'delete', item }
  const [message, setMessage] = useState(null)  // short note at the bottom, e.g. "Added Tea"
  const queue = useRef(Promise.resolve())       // quantity changes wait here for their turn

  // READ: fetch the list and show it, or show what went wrong.
  function loadItems() {
    return api('/items')                        // GET /items
      .then((data) => {
        setItems(data)                          // changing state makes React redraw the page
        setError(null)
      })
      .catch((err) => setError(err.message))
  }

  // Load the items once, when the page first opens.
  useEffect(() => {
    loadItems()
  }, [])

  // Hide the message after 4 seconds.
  useEffect(() => {
    if (!message) return
    const timer = setTimeout(() => setMessage(null), 4000)
    return () => clearTimeout(timer)
  }, [message])

  function changeView(change) {
    setView({ ...view, ...change })
    setHeld({})
  }

  // Put one saved item into the list: replace the old copy, or add it if it is new.
  function putItem(saved) {
    setItems((old) => old.some((item) => item.id === saved.id)
      ? old.map((item) => (item.id === saved.id ? saved : item))
      : [...old, saved])
  }

  // UPDATE just the quantity. `change` turns the current quantity into the new one.
  // `held` remembers the quantity from before, and the list is sorted and filtered by that,
  // so a row doesn't jump away while you are still clicking on it.
  function changeQuantity(item, change) {
    setHeld((old) => ({ [item.id]: item.quantity, ...old }))
    queue.current = queue.current.then(async () => {
      try {
        const latest = await api('/items/' + item.id)               // GET /items/5
        putItem(await api('/items/' + item.id, {                    // PUT /items/5
          method: 'PUT',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ ...latest, quantity: change(latest.quantity) }),
        }))
      } catch (err) {
        setMessage('Could not change ' + item.name + ': ' + err.message)
      }
    })
  }

  // DELETE: runs after the user confirms in the pop-up.
  async function deleteItem(item) {
    setPopup(null)
    try {
      await api('/items/' + item.id, { method: 'DELETE' })          // DELETE /items/5
      setMessage('Deleted ' + item.name)
    } catch (err) {
      setMessage('Could not delete ' + item.name + ': ' + err.message)
    }
    loadItems()
  }

  // A scanned item we already stock: add to its quantity instead of making a second copy.
  function addStock(item, amount) {
    setPopup(null)
    setMessage('Added ' + amount + ' to ' + item.name)
    changeQuantity(item, (quantity) => quantity + amount)
  }

  function handleSaved(saved) {
    setMessage((popup.item ? 'Saved ' : 'Added ') + saved.name)
    setPopup(null)
    putItem(saved)
  }

  const all = items ?? []
  const categories = [...new Set(all.map((item) => item.category).filter(Boolean))].sort()
  const needRestock = all.filter((item) => stockLevel(item.quantity) !== 'ok').length

  // The items to show, worked out again on every redraw.
  const quantityOf = (item) => held[item.id] ?? item.quantity
  const search = view.search.trim().toLowerCase()
  const byName = (a, b) => a.name.localeCompare(b.name)
  const order = {
    lowest: (a, b) => quantityOf(a) - quantityOf(b) || byName(a, b),
    highest: (a, b) => quantityOf(b) - quantityOf(a) || byName(a, b),
    name: byName,
    price: (a, b) => b.price - a.price || byName(a, b),
  }
  const shown = all
    .filter((item) => view.level === 'all' || stockLevel(quantityOf(item)) === view.level)
    .filter((item) => !view.category || item.category === view.category)
    .filter((item) => (item.name + ' ' + (item.category ?? '')).toLowerCase().includes(search))
    .sort(order[view.sort])
  const filtered = view.level !== 'all' || view.category || search

  return (
    <div className="container">
      <header>
        <div>
          <h1>Supermarket Inventory</h1>
          {items && (
            <p className="subtitle">
              {needRestock === 0 ? 'Everything is well stocked'
                : needRestock + (needRestock === 1 ? ' product needs' : ' products need') + ' restocking'}
            </p>
          )}
        </div>
        <div className="header-buttons">
          <button onClick={() => setPopup({ kind: 'alerts' })}>Test alerts</button>
          <button className="primary" disabled={!items} onClick={() => setPopup({ kind: 'form', item: null })}>
            Add product
          </button>
        </div>
      </header>

      {error && (
        <div className="problem" role="alert">
          <span>Could not load the products: {error}. Is the backend running?</span>
          <button onClick={loadItems}>Try again</button>
        </div>
      )}
      {!items && !error && <p className="empty">Loading products…</p>}

      {items && (
        <main>
          <StockTiles items={items} selected={view.level} onSelect={(level) => changeView({ level })} />
          <Upcoming categories={categories} onCategory={(category) => changeView({ ...START_VIEW, category })} />
          <section className="card">
            <Toolbar view={view} categories={categories} onChange={changeView} />
            {search.length >= 3 && <Recipe key={search} dish={view.search.trim()} items={all} />}
            {filtered && shown.length > 0 && (
              <p className="showing">
                Showing {shown.length} of {items.length} products
                <button className="quiet" onClick={() => changeView({ ...START_VIEW, sort: view.sort })}>Clear filters</button>
              </p>
            )}
            {shown.length > 0 ? (
              <ItemTable items={shown} onQuantity={changeQuantity}
                onLabel={(item) => setPopup({ kind: 'label', item })}
                onEdit={(item) => setPopup({ kind: 'form', item })}
                onDelete={(item) => setPopup({ kind: 'delete', item })} />
            ) : (
              <div className="empty">
                <p>{filtered ? 'No products match these filters.' : 'No products yet. Add your first one.'}</p>
                {filtered && <button onClick={() => changeView({ ...START_VIEW, sort: view.sort })}>Clear filters</button>}
              </div>
            )}
          </section>
          <footer>
            Weather from <a href="https://open-meteo.com">Open-Meteo</a>, barcodes
            from <a href="https://openfoodfacts.org">Open Food Facts</a>
          </footer>
        </main>
      )}

      {popup?.kind === 'form' && (
        <Modal title={popup.item ? 'Edit product' : 'Add product'} onClose={() => setPopup(null)}>
          <ItemForm item={popup.item} categories={categories} onSaved={handleSaved} onAddStock={addStock}
            onCancel={() => setPopup(null)} />
        </Modal>
      )}
      {popup?.kind === 'label' && (
        <Modal title="Shelf label" onClose={() => setPopup(null)}>
          <ShelfLabel item={popup.item} onClose={() => setPopup(null)} />
        </Modal>
      )}
      {popup?.kind === 'alerts' && (
        <Modal title="Test email alerts" onClose={() => setPopup(null)}>
          <AlertTest onClose={() => setPopup(null)} />
        </Modal>
      )}
      {popup?.kind === 'delete' && (
        <Modal title={'Delete ' + popup.item.name + '?'} onClose={() => setPopup(null)}>
          <p>It will be removed from your inventory. This can’t be undone.</p>
          <div className="dialog-buttons">
            <button onClick={() => setPopup(null)}>Cancel</button>
            <button className="delete" onClick={() => deleteItem(popup.item)}>Delete</button>
          </div>
        </Modal>
      )}

      <div className="message" role="status">{message && <span>{message}</span>}</div>
    </div>
  )
}

export default App
