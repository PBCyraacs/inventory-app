// Search, category and sort. onChange is called with only the part that changed.
function Toolbar({ view, categories, onChange }) {
  return (
    <div className="toolbar">
      <input type="search" className="search" aria-label="Search products" placeholder="Search products"
        value={view.search} onChange={(e) => onChange({ search: e.target.value })} />
      <select aria-label="Category" value={view.category} onChange={(e) => onChange({ category: e.target.value })}>
        <option value="">All categories</option>
        {categories.map((category) => <option key={category}>{category}</option>)}
      </select>
      <select aria-label="Sort by" value={view.sort} onChange={(e) => onChange({ sort: e.target.value })}>
        <option value="lowest">Lowest stock first</option>
        <option value="highest">Highest stock first</option>
        <option value="name">Name, A to Z</option>
        <option value="price">Highest price first</option>
      </select>
    </div>
  )
}

export default Toolbar
