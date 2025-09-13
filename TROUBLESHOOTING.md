# Text Field Troubleshooting Guide

## 🔍 **Steps to Test Text Fields**

### 1. **Launch the App**
```bash
swift run
```

### 2. **Test Each Field Systematically**

#### **Subreddit Name Field (Left Panel)**
1. Click on the "Enter subreddit name" field
2. Try typing immediately
3. If no response, try these fixes:
   - Press `Cmd+A` (Select All) then type
   - Press `Tab` to cycle focus
   - Click and hold for 1 second, then type

#### **Post Title Field (Right Panel)**
1. Click on "Enter your post title..." field
2. Try typing
3. Same fixes if needed

#### **Post Content Area (Right Panel)**
1. Click in the large text area
2. Try typing
3. Same fixes if needed

### 3. **Manual Focus Fixes**

If typing doesn't work immediately:

**Method 1: Command+A Trick**
1. Click in field
2. Press `Cmd+A` 
3. Start typing (this often activates the field)

**Method 2: Tab Navigation**
1. Click anywhere in the app
2. Press `Tab` repeatedly to cycle through fields
3. When you see the focus ring around a field, start typing

**Method 3: Double-Click**
1. Double-click in the text field
2. This sometimes forces focus better than single-click

### 4. **Expected Behavior**

When working correctly, you should see:
- Blue focus ring around the active field
- Cursor blinking in the field
- Characters appearing as you type
- Placeholder text disappearing when you start typing

## 🐛 **Common Issues & Solutions**

### **Issue: Fields appear dead/unresponsive**
**Solution**: This is a SwiftUI focus management bug. Try:
1. `Cmd+A` trick (most reliable)
2. Tab navigation
3. Double-click instead of single-click

### **Issue: Can paste but can't type**
**Solution**: Focus isn't properly transferred. Try:
1. Click field, press `Cmd+A`, then type
2. Use Tab to navigate to the field

### **Issue: Only first character works**
**Solution**: Field lost focus after first keystroke. Try:
1. Click and hold in field for 1 second
2. Use `Cmd+A` then continue typing

## 🔧 **Debug Information**

If text fields still don't work, check:

1. **macOS Version**: Requires macOS 13.0+
2. **SwiftUI Version**: Using SwiftUI with @FocusState
3. **Keyboard Layout**: Some international keyboards may behave differently

## 💡 **Workarounds That Always Work**

If you can't get direct typing to work:
1. **Copy/Paste Method**: Type in another app, copy, paste into field
2. **Voice Dictation**: Press `Fn` twice, speak your text
3. **Character Viewer**: Edit → Emoji & Symbols

## 🎯 **Testing Checklist**

- [ ] Subreddit field accepts typing
- [ ] Post title field accepts typing  
- [ ] Post content area accepts typing
- [ ] Tab navigation works between fields
- [ ] Focus indicators (blue rings) appear
- [ ] Placeholder text behaves correctly
- [ ] Cmd+A selects field contents
- [ ] Copy/paste works in all fields

## 📞 **If All Else Fails**

The text fields are using standard SwiftUI TextField and TextEditor components with focus management. If they're completely non-responsive, it may be a system-level issue with:

1. **Input methods** (check System Settings → Keyboard → Input Sources)
2. **Accessibility settings** that might be intercepting input
3. **Third-party keyboard software** that might interfere

Try testing with a simple text editor like TextEdit to see if the issue is system-wide or app-specific.