import { useState } from 'react'
import StockBadge from './StockBadge.jsx'

// The AWS Lambda function URL (lambda/recipe.py). It looks a dish up on TheMealDB.
const RECIPE_URL = 'https://gmxtzctaesiheszoryd2jblzk40xhdxz.lambda-url.ap-southeast-2.on.aws/'

// Words too common to match a product by: "baking powder" should not match "Chilli Powder".
const SKIP = new Set(['powder', 'fresh', 'ground', 'chopped', 'large', 'small', 'whole', 'sauce', 'boiling'])

// Our products whose name contains every key word of the ingredient: "Sunflower Oil" matches
// "Fortune Sunflower Oil 1L", but "Green Chilli" does not match "Lipton Green Tea".
function matchesFor(ingredient, items) {
  const words = ingredient.toLowerCase().split(/[^a-z]+/).filter((word) => word.length >= 4 && !SKIP.has(word))
  if (words.length === 0) return []
  return items.filter((item) => words.every((word) => item.name.toLowerCase().includes(word)))
}

// Under the search box: "Ingredients for chocolate cake", then each ingredient and whether we stock it.
function Recipe({ dish, items }) {
  const [recipe, setRecipe] = useState(null)        // { dish, ingredients } once loaded
  const [status, setStatus] = useState('')

  async function load() {
    setStatus('Looking up ' + dish + '…')
    setRecipe(null)
    try {
      const response = await fetch(RECIPE_URL + '?dish=' + encodeURIComponent(dish))
      const body = await response.json()
      if (response.ok) { setRecipe(body); setStatus('') } else setStatus(body.detail)
    } catch {
      setStatus('The recipe service could not be reached.')
    }
  }

  return (
    <div className="recipe">
      <button className="quiet" onClick={load}>Ingredients for “{dish}”</button>
      {status && <p>{status}</p>}
      {recipe && (
        <>
          <h3>{recipe.dish}</h3>
          <ul>
            {recipe.ingredients.map(({ name, amount }, i) => {
              const matches = matchesFor(name, items)
              return (
                <li key={i}>
                  <span><strong>{name}</strong> {amount}</span>
                  {matches.length === 0
                    ? <span className="not-stocked">Not stocked</span>
                    : matches.slice(0, 2).map((item) => (
                      <span key={item.id}>{item.name} · {item.quantity} <StockBadge quantity={item.quantity} /></span>
                    ))}
                </li>
              )
            })}
          </ul>
        </>
      )}
    </div>
  )
}

export default Recipe
