import { LEVEL_LABELS, stockLevel } from './stock.js'

// The big numbers at the top. Each one is also a button that filters the list.
function StockTiles({ items, selected, onSelect }) {
  const counts = { all: items.length, out: 0, low: 0, ok: 0 }
  for (const item of items) counts[stockLevel(item.quantity)]++

  return (
    <div className="tiles" role="group" aria-label="Filter by stock level">
      {['all', 'out', 'low', 'ok'].map((level) => (
        <button key={level} className={'tile ' + level} aria-pressed={selected === level}
          onClick={() => onSelect(level)}>
          <span className="tile-label">{level === 'all' ? 'All products' : LEVEL_LABELS[level]}</span>
          <span className="tile-value">{counts[level]}</span>
        </button>
      ))}
    </div>
  )
}

export default StockTiles
