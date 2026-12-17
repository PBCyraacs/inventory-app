import { LOW_STOCK_LIMIT } from './stock.js'

// The message above the table, e.g. "⚠ 12 items need restocking (fewer than 10): Croissant (0), ..."
function LowStockBanner({ items }) {
  if (items.length === 0) return null           // nothing loaded yet, so nothing to say

  const low = items
    .filter((item) => item.quantity < LOW_STOCK_LIMIT)
    .sort((a, b) => a.quantity - b.quantity)    // emptiest first

  if (low.length === 0) return <div className="notice all-good">✓ All items are well stocked.</div>

  return (
    <div className="notice">
      ⚠ {low.length} {low.length === 1 ? 'item needs' : 'items need'} restocking (fewer than {LOW_STOCK_LIMIT}):{' '}
      {low.map((item) => `${item.name} (${item.quantity})`).join(', ')}
    </div>
  )
}

export default LowStockBanner
