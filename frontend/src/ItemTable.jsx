import StockBadge from './StockBadge.jsx'

// Shows the items it is given as a table. It does not fetch anything itself:
// App passes the list in, like this: <ItemTable items={items} />
function ItemTable({ items }) {
  return (
    <div className="card">
      <h2>Items</h2>
      <table>
        <thead>
          <tr>
            <th className="num">ID</th>
            <th>Name</th>
            <th>Category</th>
            <th className="num">Quantity</th>
            <th className="num">Price</th>
            <th>Stock</th>
          </tr>
        </thead>
        <tbody>
          {items.map((item) => (
            <tr key={item.id}>
              <td className="num">{item.id}</td>
              <td>{item.name}</td>
              <td>{item.category}</td>
              <td className="num">{item.quantity}</td>
              <td className="num">₹{Number(item.price).toFixed(2)}</td>
              <td><StockBadge quantity={item.quantity} /></td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}

export default ItemTable
