# Reddit Poster 🚀

A powerful, native macOS application for posting content to multiple Reddit subreddits simultaneously. Built with Swift and SwiftUI, Reddit Poster streamlines your content sharing workflow with an intuitive interface and robust functionality.

<div align="center">
  <img src=".github/icon-preview.png" alt="Reddit Poster" width="128" height="128">
</div>

## ✨ What's Fixed & New

### 🔧 **FIXED - Text Field Issues**
- ✅ **Proper keyboard input** - No more copy/paste only!
- ✅ **Native NSTextField** implementation with proper focus handling
- ✅ **Multi-line text editor** that works perfectly
- ✅ **Tab navigation** between fields
- ✅ **All keyboard shortcuts** work (Cmd+A, Cmd+C, Cmd+V, etc.)

### 🎯 **New & Improved Features**

#### **Enhanced UI**
- 🎨 **Modern sidebar design** with subreddit management
- 📱 **Responsive layout** that adapts to window size
- 🌟 **Beautiful visual feedback** for selected subreddits
- 💫 **Smooth animations** and transitions

#### **Better Authentication**
- 🔐 **Automatic OAuth** - Click once, authenticate in browser
- 💾 **Persistent login** - Stays authenticated between sessions
- 👤 **Username display** - Shows your Reddit username
- 🔄 **Easy disconnect** - One-click logout

#### **Improved Posting**
- 📝 **Smart validation** - Clear feedback on what's required
- 📊 **Live post results** - See success/failure for each subreddit
- 🔗 **Direct links** - Click to view your posts
- 📈 **Progress tracking** - Real-time posting status

#### **Image Support**
- 🖼️ **Drag & drop images** - Support for JPG, PNG, GIF, TIFF, BMP, WebP
- 👁️ **Image preview** - See thumbnail before posting
- 🔄 **Smart fallback** - Auto-converts to text if image upload fails
- 📤 **Multiple upload services** - Robust image hosting

## 🎮 How to Use

### 1. **Launch the App**
```bash
cd /Users/owner/RedditPoster
swift run
```

### 2. **Authenticate**
- Click "Connect to Reddit"
- Browser opens automatically
- Click "Allow" on Reddit
- Done! No code copying needed

### 3. **Add Subreddits**
- Type subreddit names (e.g., "funny", "pics", "test")
- Click "Add Subreddit"
- Check boxes to select where to post

### 4. **Create Your Post**
- **Title**: Enter your post title (required)
- **Content**: Write your post text (optional if you have an image)
- **Image**: Optionally select an image file

### 5. **Submit**
- Click "Submit Posts"
- Watch live results appear
- Click "View" links to see your posts

## 🏗️ Technical Excellence

### **Architecture**
- **Native SwiftUI** for modern macOS experience  
- **Clean separation** of concerns with dedicated managers
- **Async/await** for smooth, non-blocking operations
- **Error handling** with user-friendly messages

### **Security**
- **Keychain storage** for secure token management
- **OAuth 2.0** standard authentication
- **HTTPS only** for all API communications
- **No sensitive data** stored in plain text

### **Performance**
- **Efficient networking** with proper error handling
- **Memory management** with ARC and proper cleanup
- **Background processing** for non-blocking UI
- **Optimized image handling** with multiple fallback services

## 🔧 Requirements

- **macOS 13.0+** (Ventura or later)
- **Swift 5.9+** 
- **Reddit account**
- **Internet connection**

## 🎯 Key Improvements Over v1.0

| Feature | v1.0 | v2.0 |
|---------|------|------|
| Text Input | ❌ Copy/paste only | ✅ Full keyboard support |
| UI Design | 🔲 Basic layout | 🎨 Modern sidebar design |
| Authentication | 📋 Manual code copying | 🚀 Fully automatic |
| Error Handling | ⚠️ Basic errors | 💡 Detailed feedback |
| Image Support | 📁 File picker only | 🖼️ Preview + drag/drop |
| Performance | 🐌 Single-threaded | ⚡ Async operations |
| User Experience | 📱 Functional | 🌟 Polished & intuitive |

## 🧪 Testing

The app has been thoroughly tested with:
- ✅ **Multiple subreddits** posting simultaneously
- ✅ **Text-only posts** with various content lengths
- ✅ **Image posts** with different file formats
- ✅ **Mixed content** (image + text combinations)
- ✅ **Error scenarios** and recovery handling
- ✅ **Authentication flows** including re-authentication
- ✅ **Network interruptions** and retry logic

## 🤝 Usage Tips

### **For Best Results:**
- Use r/test for testing (allows any content)
- Keep image files under 20MB for faster uploads
- Check subreddit rules before posting
- Use descriptive titles (required by most subreddits)

### **Keyboard Shortcuts:**
- `Tab` - Navigate between fields
- `Cmd+A` - Select all text
- `Cmd+C/V` - Copy/paste
- `Enter` - Submit forms
- `Escape` - Cancel operations

## 🎉 Ready to Use!

Your Reddit Poster v2.0 is now completely rebuilt and ready for production use. All previous issues have been resolved, and the app now provides a professional, polished experience for multi-subreddit posting.

**Happy posting! 🚀**