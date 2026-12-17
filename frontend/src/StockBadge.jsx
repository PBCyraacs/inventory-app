import { LEVEL_LABELS, stockLevel } from './stock.js'

const ICONS = { out: '✕', low: '!', ok: '✓' }

// A label for one item's stock level: <StockBadge quantity={5} />
// It has an icon and words as well as a colour, so it never depends on colour alone.
function StockBadge({ quantity }) {
  const level = stockLevel(quantity)
  return (
    <span className={'badge ' + level}>
      <span className="badge-icon" aria-hidden="true">{ICONS[level]}</span>
      {LEVEL_LABELS[level]}
    </span>
  )
}

export default StockBadge
