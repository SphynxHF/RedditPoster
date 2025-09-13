# 📦 Reddit Poster Installation Guide

## 🚀 Quick Install (Recommended)

### For End Users
1. **Download** `RedditPoster-v1.0.0.dmg` from releases
2. **Double-click** the DMG file to mount it
3. **Drag** `Reddit Poster.app` to the `Applications` folder
4. **Launch** Reddit Poster from Applications
5. **Authenticate** with your Reddit account when prompted
6. **Start posting!** 🎉

---

## 🛠️ Development Setup

### Building from Source
```bash
# Clone or navigate to the project directory
cd /Users/owner/RedditPoster

# Build and run in development mode
swift run

# Or build for release
swift build -c release
```

### Creating Distribution Packages
```bash
# Build the app bundle
./build_app.sh

# Create a DMG for distribution
./create_dmg.sh
```

---

## ⚙️ System Requirements

### Minimum Requirements
- **macOS:** 13.0 (Ventura) or later
- **RAM:** 4GB (8GB recommended)
- **Storage:** 50MB free space
- **Network:** Internet connection for Reddit API

### Supported Hardware
- ✅ **Intel Macs** (2019 and later)
- ✅ **Apple Silicon** (M1, M2, M3 series)
- ✅ **MacBook Pro/Air, iMac, Mac Studio, Mac Pro**

---

## 🔐 First Launch Setup

### 1. Security Permissions
- macOS may show "Reddit Poster cannot be opened" warning
- **Right-click** the app and select "Open"
- Click "Open" in the security dialog
- Or go to **System Preferences > Security & Privacy** and click "Open Anyway"

### 2. Network Permissions
- Reddit Poster needs network access for Reddit API
- macOS will automatically prompt for permission
- Click "Allow" when prompted

### 3. Reddit Authentication
- Click "Connect to Reddit" in the app
- Your browser will open to Reddit's OAuth page
- Click "Allow" to grant Reddit Poster access
- Return to the app - authentication is automatic!

---

## 📁 File Structure

### App Bundle Contents
```
Reddit Poster.app/
├── Contents/
│   ├── Info.plist          # App metadata
│   ├── MacOS/
│   │   └── RedditPoster    # Main executable
│   ├── PkgInfo             # Package info
│   └── Resources/          # App resources
```

### User Data Locations
- **Preferences:** `~/Library/Preferences/com.redditposter.app.plist`
- **Keychain:** Secure credential storage (managed by macOS)
- **Subreddit Lists:** Stored in app preferences

---

## 🔧 Troubleshooting

### Common Issues

#### "App is damaged and can't be opened"
**Solution:** This is a Gatekeeper warning for unsigned apps
```bash
# Remove quarantine attribute
xattr -d com.apple.quarantine "/Applications/Reddit Poster.app"
```

#### "Reddit Poster quit unexpectedly"
**Solutions:**
1. Check Console app for crash logs
2. Ensure macOS is up to date
3. Try rebuilding from source
4. Clear app preferences

#### Authentication Problems
**Solutions:**
1. Clear saved credentials: Disconnect and reconnect
2. Check internet connection
3. Verify Reddit account is in good standing
4. Try authenticating in a different browser

#### Network Connection Issues
**Solutions:**
1. Check firewall settings
2. Verify internet connectivity
3. Try on a different network
4. Check for corporate network restrictions

---

## 🔄 Updates

### Automatic Updates
- Reddit Poster currently uses manual updates
- Check releases page for new versions
- Download and install new DMG files

### Migrating Settings
- Subreddit lists are preserved between updates
- Authentication tokens may need refresh
- Export/import subreddit lists for backup

---

## 🗑️ Uninstalling

### Complete Removal
1. **Delete app:** Move `Reddit Poster.app` to Trash
2. **Clear preferences:** Delete `~/Library/Preferences/com.redditposter.app.plist`
3. **Clear keychain:** Delete Reddit Poster entries from Keychain Access
4. **Empty Trash**

### Keeping Settings
- Just delete the app to keep preferences for future reinstall
- Keychain entries will remain for seamless re-authentication

---

## 📞 Getting Help

### Support Channels
- **Documentation:** Check README.md and RELEASE_NOTES.md
- **Issues:** Report bugs via GitHub issues
- **Community:** Join user discussions

### Before Reporting Issues
1. **Update macOS** to the latest version
2. **Try the latest version** of Reddit Poster
3. **Check the logs** in Console app
4. **Include system info** when reporting

---

## ✅ Verification

### Testing Your Installation
1. **Launch** Reddit Poster
2. **Authenticate** with Reddit
3. **Add** r/test subreddit  
4. **Create** a simple text post
5. **Submit** and verify success

### Success Indicators
- ✅ App launches without errors
- ✅ Authentication completes smoothly
- ✅ Subreddits can be added and managed
- ✅ Posts submit successfully
- ✅ Real-time feedback shows results

---

**🎉 Congratulations! Reddit Poster is now installed and ready to use!**

*Happy posting to your favorite subreddits!* 🚀