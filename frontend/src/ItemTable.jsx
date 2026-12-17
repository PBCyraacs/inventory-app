import QuantityControl from './QuantityControl.jsx'
import StockBadge from './StockBadge.jsx'

const rupees = new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR' })   // ₹1,250.00

// Shows the items it is given as a table. The on... props are functions from App,
// called with the item whose control was used.
function ItemTable({ items, onQuantity, onLabel, onEdit, onDelete }) {
  return (
    <table>
      <thead>
        <tr>
          <th>Product</th>
          <th>Status</th>
          <th className="center">Quantity</th>
          <th className="num">Price</th>
          <th><span className="sr-only">Actions</span></th>
        </tr>
      </thead>
      <tbody>
        {items.map((item) => (
          <tr key={item.id}>
            <td className="product">
              <span className="name">{item.name}</span>
              <span className="category">{item.category}</span>
            </td>
            <td className="status"><StockBadge quantity={item.quantity} /></td>
            <td className="stock"><QuantityControl item={item} onChange={(change) => onQuantity(item, change)} /></td>
            <td className="num price">{rupees.format(item.price)}</td>
            <td className="actions">
              <button className="quiet" aria-label={'Label for ' + item.name} onClick={() => onLabel(item)}>Label</button>
              <button className="quiet" aria-label={'Edit ' + item.name} onClick={() => onEdit(item)}>Edit</button>
              <button className="quiet danger" aria-label={'Delete ' + item.name} onClick={() => onDelete(item)}>Delete</button>
            </td>
          </tr>
        ))}
      </tbody>
    </table>
  )
}

export default ItemTable
