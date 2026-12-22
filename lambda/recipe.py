# AWS Lambda function behind a public function URL: GET ?dish=chocolate cake
# Looks the dish up on TheMealDB (free, no key) and answers with its ingredients:
# {"dish": "Vegan Chocolate Cake", "ingredients": [{"name": "Self-raising Flour", "amount": "1 1/4 cup"}, ...]}
import json
import re
import urllib.parse
import urllib.request

SEARCH = "https://www.themealdb.com/api/json/v1/1/search.php?s="


def answer(status, body):
    return {"statusCode": status, "headers": {"Content-Type": "application/json"}, "body": json.dumps(body)}


def handler(event, context):
    dish = ((event.get("queryStringParameters") or {}).get("dish") or "").strip()
    if not re.fullmatch(r"[A-Za-z][A-Za-z '\-]{1,59}", dish):        # letters only, 2 to 60 characters
        return answer(400, {"detail": "Type a dish name, like chocolate cake"})

    with urllib.request.urlopen(SEARCH + urllib.parse.quote(dish), timeout=4) as response:
        meals = json.load(response)["meals"] or []
    if not meals:
        return answer(404, {"detail": "No recipe found for " + dish})

    meal = meals[0]
    ingredients = [
        {"name": meal[f"strIngredient{i}"].strip(), "amount": (meal.get(f"strMeasure{i}") or "").strip()}
        for i in range(1, 21)
        if (meal.get(f"strIngredient{i}") or "").strip()
    ]
    return answer(200, {"dish": meal["strMeal"], "ingredients": ingredients})
