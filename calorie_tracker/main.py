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
import asyncio
import logging
from dotenv import load_dotenv
from typing import Dict, Any, List
from functools import lru_cache
import asyncio
from functools import wraps

# Loglama yapılandırması
logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(name)s - %(levelname)s - %(message)s')
logger = logging.getLogger(__name__)

# Load environment variables from .env file
load_dotenv()

app = FastAPI(title="FatSecret API OAuth 1.0 Proxy")

# Configure CORS - Geliştirme için tüm originlere izin ver
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Geliştirme sürecinde tüm originlere izin ver
    allow_credentials=True,
    allow_methods=["*"],  # Tüm HTTP metodlarına izin ver
    allow_headers=["*"],  # Tüm başlıklara izin ver
)

# FatSecret API credentials
CONSUMER_KEY = os.getenv("FATSECRET_CONSUMER_KEY")
CONSUMER_SECRET = os.getenv("FATSECRET_CONSUMER_SECRET")
FATSECRET_BASE_URL = "https://platform.fatsecret.com/rest/server.api"

logger.info(f"CONSUMER_KEY: {CONSUMER_KEY}")
logger.info(f"CONSUMER_SECRET: {CONSUMER_SECRET[:3]}***") if CONSUMER_SECRET else logger.warning("CONSUMER_SECRET not found")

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
        async with httpx.AsyncClient(timeout=10.0) as client:
            logger.info(f"Making request to FatSecret API with query: {query}")
            # Retry mekanizması ekle
            for attempt in range(3):  # 3 deneme
                try:
                    response = await client.get(
                        FATSECRET_BASE_URL,
                        params=oauth_params
                    )
                    # Başarılı yanıt
                    break
                except httpx.TimeoutException:
                    if attempt == 2:  # Son deneme
                        raise HTTPException(
                            status_code=504,
                            detail="FatSecret API'ye bağlanırken zaman aşımı"
                        )
                    await asyncio.sleep(1)  # 1 saniye bekle ve tekrar dene
            
            logger.info(f"FatSecret response status: {response.status_code}")
            # Yanıtı debug için yazdır
            logger.debug(f"FatSecret response: {response.text}")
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
                
                # CORS başlıklarını ekle
                response_data = {"results": results}
                logger.info(f"Returning {len(results)} results")
                return response_data
            else:
                logger.error(f"FatSecret API error: {response.text}")
                raise HTTPException(
                    status_code=response.status_code,
                    detail=f"Failed to search foods: {response.text}"
                )
    except Exception as e:
        import traceback
        logger.error(f"Error in search_foods: {str(e)}")
        logger.error(traceback.format_exc())
        raise HTTPException(status_code=500, detail=f"Error searching foods: {str(e)}")

# Async fonksiyonlar için özel önbellekleme dekoratörü
def async_lru_cache(maxsize=128):
    cache = {}
    
    def decorator(async_func):
        @wraps(async_func)
        async def wrapper(*args, **kwargs):
            key = str(args) + str(kwargs)
            if key in cache:
                logger.info(f"Cache hit for {key}")
                return cache[key]
            
            result = await async_func(*args, **kwargs)
            
            if len(cache) >= maxsize:
                # Basit bir LRU mantığı: En eski öğeyi kaldır
                if cache:
                    cache.pop(next(iter(cache)))
            
            cache[key] = result
            return result
        return wrapper
    return decorator

# Önbellekli fonksiyon
@async_lru_cache(maxsize=100)
async def cached_food_details(food_id: str):
    """Get food details with caching"""
    # get_food_details fonksiyonunun içeriği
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
        async with httpx.AsyncClient(timeout=10.0) as client:
            logger.info(f"Making request to FatSecret API for food ID: {food_id}")
            # Retry mekanizması ekle
            for attempt in range(3):  # 3 deneme
                try:
                    response = await client.get(
                        FATSECRET_BASE_URL,
                        params=oauth_params
                    )
                    # Başarılı yanıt
                    break
                except httpx.TimeoutException:
                    if attempt == 2:  # Son deneme
                        raise HTTPException(
                            status_code=504,
                            detail="FatSecret API'ye bağlanırken zaman aşımı"
                        )
                    await asyncio.sleep(1)  # 1 saniye bekle ve tekrar dene
            
            logger.info(f"FatSecret response status: {response.status_code}")
            # Yanıtı debug için yazdır
            logger.debug(f"FatSecret response: {response.text}")
            if response.status_code == 200:
                data = response.json()
                if data.get("food"):
                    result = parse_food_details(data["food"])
                    logger.info(f"Returning food details for ID: {food_id}")
                    return result
                else:
                    raise HTTPException(status_code=404, detail="Food details not found")
            else:
                logger.error(f"FatSecret API error: {response.text}")
                raise HTTPException(
                    status_code=response.status_code,
                    detail=f"Failed to get food details: {response.text}"
                )
    except Exception as e:
        import traceback
        logger.error(f"Error in get_food_details: {str(e)}")
        logger.error(traceback.format_exc())
        raise HTTPException(status_code=500, detail=f"Error getting food details: {str(e)}")

@app.get("/api/food/{food_id}")
async def get_food_details(food_id: str):
    """Get food details by ID using OAuth 1.0 with caching"""
    try:
        # Önbelleklenmiş fonksiyonu çağır
        result = await cached_food_details(food_id)
        return result
    except Exception as e:
        logger.error(f"Error in get_food_details API endpoint: {str(e)}")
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
        logger.error("ERROR: FATSECRET_CONSUMER_KEY or FATSECRET_CONSUMER_SECRET environment variables are not set.")
        logger.error("Please set these in your .env file.")
        exit(1)
        
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)