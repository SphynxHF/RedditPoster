# 🐛 JSON Parsing Error - Debug Guide

## 🎯 **The Error: "data could not be read because it isn't in the right format"**

This typically means the Reddit API returned JSON in a different format than expected.

## ✅ **What I Fixed:**

1. **Added comprehensive debug logging** - Now you'll see exactly what Reddit returns
2. **Made JSON parsing more flexible** - Handle missing or null fields gracefully  
3. **Better error messages** - See exactly what went wrong and why

## 🔍 **How to Debug:**

### 1. **Run the App with Debug Output**
```bash
swift run
```

### 2. **Try to Authenticate**
- Click "Connect to Reddit"
- Go through the OAuth flow
- **Watch the terminal output** for debug messages

### 3. **Look for These Debug Messages:**

#### **Authentication Debug:**
```
Token Exchange Status: 200
Token Exchange Response: {"access_token":"...", "token_type":"bearer", ...}
```

#### **If Authentication Fails:**
```
Token Exchange Status: 400
Token Exchange Response: {"error":"invalid_grant", "description":"..."}
JSON Decode Error: ...
```

#### **Post Submission Debug:**
```
Reddit API Status: 200
Reddit API Response: {"json":{"errors":[],"data":{"url":"...","id":"..."}}}
```

### 4. **Common Error Scenarios:**

#### **Scenario A: Invalid Client Credentials**
**Debug Output:**
```
Token Exchange Status: 401
Token Exchange Response: {"error":"invalid_client"}
```
**Solution:** Check that your Client ID and Secret are correct

#### **Scenario B: Invalid Auth Code**
**Debug Output:**
```
Token Exchange Status: 400
Token Exchange Response: {"error":"invalid_grant"}
```
**Solution:** The authorization code expired or was used already. Get a new one.

#### **Scenario C: API Response Format Changed**
**Debug Output:**
```
Reddit API Status: 200
Reddit API Response: {"different":"structure","than":"expected"}
Failed to decode submission response: keyNotFound(...)
```
**Solution:** The API response structure changed, need to update data models

## 🛠️ **Step-by-Step Testing:**

### **Step 1: Test Authentication**
1. Run `swift run`
2. Click "Connect to Reddit"
3. Complete OAuth in browser
4. **Check terminal for:**
   - "Token Exchange Status: 200" ✅
   - "User Info Status: 200" ✅
   - No JSON decode errors ✅

### **Step 2: Test Posting (if auth works)**
1. Add a subreddit (like "test")
2. Enter title and content
3. Click "Submit Posts"
4. **Check terminal for:**
   - "Reddit API Status: 200" ✅
   - Valid JSON response ✅
   - No decode errors ✅

## 📋 **Debug Information to Collect:**

When you see the JSON error, please share:

1. **Exact error message** from the app
2. **Debug output** from terminal, especially:
   - HTTP status codes
   - Raw JSON responses
   - JSON decode error details
3. **What action triggered it** (auth, posting, etc.)

## 🔧 **Possible Solutions:**

### **Solution 1: Update Client Credentials**
If you see authentication errors:
1. Go to reddit.com/prefs/apps
2. Verify your app settings
3. Make sure redirect URI is exactly: `http://localhost:8080`

### **Solution 2: API Structure Changed**
If you see decode errors with 200 status:
1. The Reddit API might have changed
2. I'll need to update the data models
3. Share the raw JSON response from debug output

### **Solution 3: Network/Connectivity Issues**
If you see connection errors:
1. Check internet connection
2. Try again in a few minutes
3. Reddit API might be temporarily down

## 🎯 **Next Steps:**

1. **Run the app**: `swift run`
2. **Try the OAuth flow**
3. **Share the debug output** - this will tell us exactly what's wrong
4. **I'll fix the specific issue** based on the debug information

The enhanced error handling will now show us exactly what Reddit is returning, making it much easier to fix! 🚀