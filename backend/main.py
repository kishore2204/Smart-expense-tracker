from fastapi import FastAPI
from datetime import datetime
import re

app = FastAPI()

@app.get("/")
def home():
    return {"message":"API running"}

@app.post("/parse_sms")
def parse_sms(data: dict):
    message = data.get("body", "")

    # Look for "Rs. X.XX" or "Rs X.XX" pattern specifically
    amount_match = re.search(r'Rs\.?\s*(\d+(?:\.\d+)?)', message)
    amount = float(amount_match.group(1)) if amount_match else 0
    
    print(f"📝 Parsing message: {message}")
    print(f"💰 Extracted amount: {amount}")

    if "debited" in message.lower():
        txn_type = "debit"
    elif "credited" in message.lower():
        txn_type = "credit"
    else:
        txn_type = "unknown"

    # Extract sender/receiver based on transaction type
    party = "Unknown"

    msg = message.lower()

    if txn_type == "credit":
        # Look for VPA (UPI sender)
        vpa_match = re.search(r'vpa\s+([a-zA-Z0-9@._-]+)', msg)
        if vpa_match:
            party = vpa_match.group(1)
        else:
            # fallback: try "by <name>"
            by_match = re.search(r'by\s+([a-zA-Z0-9\s@._-]+)', msg)
            if by_match:
                party = by_match.group(1).strip()

    elif txn_type == "debit":
        # Look for "to <name>"
        to_match = re.search(r'to\s+([a-zA-Z\s]+)', message)
        if to_match:
            party = to_match.group(1).strip()

    
    #date and time

    timestamp = data.get("timestamp")

    date = None
    time = None
    datetime_str = None

    if timestamp:
        # Convert string → int → datetime
        dt = datetime.fromtimestamp(int(timestamp) / 1000)

        date = dt.strftime("%Y-%m-%d")       # 2026-03-29
        time = dt.strftime("%H:%M:%S")       # 14:16:14
        datetime_str = dt.strftime("%Y-%m-%d %H:%M:%S")

    return {
        "amount": amount,
        "type": txn_type,
        "party": party,
        "date": date,
        "time": time,
    }