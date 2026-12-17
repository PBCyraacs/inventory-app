import { LOW_STOCK_LIMIT } from './stock.js'

// A coloured label for one item's stock level: <StockBadge quantity={5} />
function StockBadge({ quantity }) {
  if (quantity === 0) return <span className="badge out">Out of stock</span>
  if (quantity < LOW_STOCK_LIMIT) return <span className="badge low">Low stock</span>
  return <span className="badge ok">In stock</span>
}

export default StockBadge
