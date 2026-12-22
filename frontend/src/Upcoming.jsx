import { useEffect, useState } from 'react'
import { API } from './api.js'

const HOT = 34              // °C
const RAINY = 10            // mm in a day

// What sells more around some holidays. Others just show their date.
const HOLIDAY_CATEGORIES = [
  [/christmas|new year/i, 'Chocolates'],
  [/pongal|sankranti|onam/i, 'Grains & Pulses'],
  [/diwali|deepavali|holi$|raksha/i, 'Chocolates'],
  [/ramzan|ramadan|id-ul|eid/i, 'Grains & Pulses'],
]

function categoryFor(holidayName) {
  return HOLIDAY_CATEGORIES.find(([pattern]) => pattern.test(holidayName))?.[1]
}

// Ask our API for one extra. If it fails, return null, and that part is simply not shown.
async function fetchExtra(path) {
  try {
    const response = await fetch(API + path)
    return response.ok ? await response.json() : null
  } catch {
    return null
  }
}

function dayName(date) {
  return new Date(date + 'T00:00').toLocaleDateString('en-IN', { weekday: 'short' })
}

// The line under the counts: the weather and the next holidays, each with a hint
// when it could change what sells. Clicking a hint shows that category.
function Upcoming({ categories, onCategory }) {
  const [weather, setWeather] = useState(null)
  const [holidays, setHolidays] = useState(null)

  useEffect(() => {
    fetchExtra('/weather').then(setWeather)                         // GET /weather
    fetchExtra('/holidays').then(setHolidays)                       // GET /holidays
  }, [])

  function hint(text, category) {
    if (!categories.includes(category)) return null
    return <button className="quiet" onClick={() => onCategory(category)}>{text}: check {category}</button>
  }

  if (!weather && !holidays) return null
  const hot = weather?.days.some((day) => day.max >= HOT)
  const rainy = weather?.days.some((day) => day.rain >= RAINY)

  return (
    <div className="upcoming">
      {weather && (
        <p>
          <strong>{weather.city}</strong>
          {weather.days.map((day, i) => (
            <span key={day.date}>{i === 0 ? 'Today' : dayName(day.date)} {Math.round(day.max)}°{day.rain >= 1 && ' rain'}</span>
          ))}
          {hot && hint('Hot days ahead', 'Beverages')}
          {rainy && hint('Rain ahead', 'Tea')}
        </p>
      )}
      {holidays?.map((holiday) => (
        <p key={holiday.date + holiday.name}>
          <span>
            <strong>{holiday.name}</strong>{' '}
            {['today', 'tomorrow'][holiday.days_away] ?? 'in ' + holiday.days_away + ' days'}
          </span>
          {holiday.days_away <= 14 && hint('Stock up', categoryFor(holiday.name))}
        </p>
      ))}
    </div>
  )
}

export default Upcoming
