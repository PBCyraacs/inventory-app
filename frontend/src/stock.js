// Items with fewer than this many in stock count as running low.
export const LOW_STOCK_LIMIT = 10

// The name shown for each stock level.
export const LEVEL_LABELS = { out: 'Out of stock', low: 'Running low', ok: 'In stock' }

// Which level a quantity falls into. The tiles, the filter and the badges all use this, so they agree.
export function stockLevel(quantity) {
  if (quantity === 0) return 'out'
  if (quantity < LOW_STOCK_LIMIT) return 'low'
  return 'ok'
}
