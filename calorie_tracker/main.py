# main.py
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
import httpx
import os
import time
import base64
import hmac
import hashlib
import urllib.parse
import random
import string
from dotenv import load_dotenv
from typing import Dict, Any, List

# Load environment variables from .env file
load_dotenv()

app = FastAPI(title="FatSecret API OAuth 1.0 Proxy")

# Configure CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # In production, replace with your specific domains
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# FatSecret API credentials
CONSUMER_KEY = os.getenv("FATSECRET_CONSUMER_KEY")
CONSUMER_SECRET = os.getenv("FATSECRET_CONSUMER_SECRET")
FATSECRET_BASE_URL = "https://platform.fatsecret.com/rest/server.api"

print(f"CONSUMER_KEY: {CONSUMER_KEY}")
print(f"CONSUMER_SECRET: {CONSUMER_SECRET[:3]}***") if CONSUMER_SECRET else print("CONSUMER_SECRET not found")

def generate_nonce(length=8):
    """Generate a random nonce string."""
    return ''.join(random.choice(string.ascii_letters + string.digits) for _ in range(length))

def generate_oauth_signature(method, url, params, consumer_secret):
    """Generate OAuth 1.0 signature."""
    # Create a sorted list of encoded parameters
    param_string = "&".join([f"{k}={urllib.parse.quote(str(v), safe='')}" for k, v in sorted(params.items())])
    
    # Create the signature base string
    base_string = f"{method}&{urllib.parse.quote(url, safe='')}&{urllib.parse.quote(param_string, safe='')}"
    
    # Create the signing key
    signing_key = f"{urllib.parse.quote(consumer_secret, safe='')}&"
    
    # Create the signature
    signature = base64.b64encode(
        hmac.new(
            signing_key.encode('utf-8'),
            base_string.encode('utf-8'),
            hashlib.sha1
        ).digest()
    ).decode('utf-8')
    
    return signature

@app.get("/api/search")
async def search_foods(query: str):
    """Search foods by query using OAuth 1.0"""
    try:
        # Prepare OAuth parameters
        oauth_params = {
            "oauth_consumer_key": CONSUMER_KEY,
            "oauth_signature_method": "HMAC-SHA1",
            "oauth_timestamp": str(int(time.time())),
            "oauth_nonce": generate_nonce(),
            "oauth_version": "1.0",
            "format": "json",
            "method": "foods.search",
            "search_expression": query
        }
        
        # Generate signature
        oauth_params["oauth_signature"] = generate_oauth_signature(
            "GET", 
            FATSECRET_BASE_URL, 
            oauth_params, 
            CONSUMER_SECRET
        )
        
        # Make the API request
        async with httpx.AsyncClient() as client:
            print(f"Making request to FatSecret API with query: {query}")
            response = await client.get(
                FATSECRET_BASE_URL,
                params=oauth_params
            )
            
            print(f"FatSecret response status: {response.status_code}")
            if response.status_code == 200:
                data = response.json()
                results = []
                
                if data.get("foods") and data["foods"].get("food"):
                    foods = data["foods"]["food"]
                    
                    # Handle single result vs list of results
                    if isinstance(foods, dict):
                        # Single result
                        results.append(parse_food_data(foods))
                    elif isinstance(foods, list):
                        # Multiple results
                        for food in foods:
                            results.append(parse_food_data(food))
                
                return {"results": results}
            else:
                print(f"FatSecret API error: {response.text}")
                raise HTTPException(
                    status_code=response.status_code,
                    detail=f"Failed to search foods: {response.text}"
                )
    except Exception as e:
        import traceback
        print(f"Error in search_foods: {str(e)}")
        print(traceback.format_exc())
        raise HTTPException(status_code=500, detail=f"Error searching foods: {str(e)}")

@app.get("/api/food/{food_id}")
async def get_food_details(food_id: str):
    """Get food details by ID using OAuth 1.0"""
    try:
        # Prepare OAuth parameters
        oauth_params = {
            "oauth_consumer_key": CONSUMER_KEY,
            "oauth_signature_method": "HMAC-SHA1",
            "oauth_timestamp": str(int(time.time())),
            "oauth_nonce": generate_nonce(),
            "oauth_version": "1.0",
            "format": "json",
            "method": "food.get",
            "food_id": food_id
        }
        
        # Generate signature
        oauth_params["oauth_signature"] = generate_oauth_signature(
            "GET", 
            FATSECRET_BASE_URL, 
            oauth_params, 
            CONSUMER_SECRET
        )
        
        # Make the API request
        async with httpx.AsyncClient() as client:
            print(f"Making request to FatSecret API for food ID: {food_id}")
            response = await client.get(
                FATSECRET_BASE_URL,
                params=oauth_params
            )
            
            print(f"FatSecret response status: {response.status_code}")
            if response.status_code == 200:
                data = response.json()
                if data.get("food"):
                    return parse_food_details(data["food"])
                else:
                    raise HTTPException(status_code=404, detail="Food details not found")
            else:
                print(f"FatSecret API error: {response.text}")
                raise HTTPException(
                    status_code=response.status_code,
                    detail=f"Failed to get food details: {response.text}"
                )
    except Exception as e:
        import traceback
        print(f"Error in get_food_details: {str(e)}")
        print(traceback.format_exc())
        raise HTTPException(status_code=500, detail=f"Error getting food details: {str(e)}")

def parse_food_data(food: Dict[str, Any]) -> Dict[str, Any]:
    """Parse food search results"""
    return {
        "id": food.get("food_id"),
        "foodName": food.get("food_name"),
        "brand": food.get("brand_name", ""),
        "calories": extract_calories(food.get("food_description", "")),
        "description": food.get("food_description", ""),
    }

def parse_food_details(food: Dict[str, Any]) -> Dict[str, Any]:
    """Parse detailed food information"""
    servings = food.get("servings", {}).get("serving", {})
    
    # Handle case where multiple servings are returned
    serving_data = {}
    if isinstance(servings, list) and servings:
        serving_data = servings[0]
    elif isinstance(servings, dict):
        serving_data = servings
    
    return {
        "id": food.get("food_id"),
        "foodName": food.get("food_name"),
        "brand": food.get("brand_name", ""),
        "calories": serving_data.get("calories", "0"),
        "servingDescription": serving_data.get("serving_description", ""),
        "servingAmount": serving_data.get("number_of_units", "1"),
        "servingUnit": serving_data.get("measurement_description", ""),
        "carbs": serving_data.get("carbohydrate", "0"),
        "fat": serving_data.get("fat", "0"),
        "protein": serving_data.get("protein", "0"),
    }

def extract_calories(description: str) -> int:
    """Extract calories from food description"""
    try:
        import re
        calories_pattern = re.compile(r'Calories: (\d+)')
        match = calories_pattern.search(description)
        if match and len(match.groups()) >= 1:
            return int(match.group(1))
        return 0
    except:
        return 0

if __name__ == "__main__":
    import uvicorn
    
    # Check if environment variables are set
    if not CONSUMER_KEY or not CONSUMER_SECRET:
        print("ERROR: FATSECRET_CONSUMER_KEY or FATSECRET_CONSUMER_SECRET environment variables are not set.")
        print("Please set these in your .env file.")
        exit(1)
        
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)