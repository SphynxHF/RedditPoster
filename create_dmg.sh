#!/bin/bash

# Reddit Poster - DMG Creator
# This script creates a distributable DMG file

set -e

APP_NAME="Reddit Poster"
APP_VERSION="1.0.0"
BUILD_DIR=".build"
APP_DIR="$BUILD_DIR/$APP_NAME.app"
DMG_NAME="RedditPoster-v$APP_VERSION"
DMG_DIR="$BUILD_DIR/dmg"
FINAL_DMG="$BUILD_DIR/$DMG_NAME.dmg"

echo "💿 Creating DMG for Reddit Poster..."

# Check if app bundle exists
if [ ! -d "$APP_DIR" ]; then
    echo "❌ App bundle not found. Please run ./build_app.sh first"
    exit 1
fi

# Clean previous DMG build
rm -rf "$DMG_DIR"
rm -f "$FINAL_DMG"

# Create DMG directory
echo "📁 Setting up DMG contents..."
mkdir -p "$DMG_DIR"

# Copy app to DMG directory
cp -R "$APP_DIR" "$DMG_DIR/"

# Create a symbolic link to Applications folder
ln -s /Applications "$DMG_DIR/Applications"

# Create a background image (optional)
mkdir -p "$DMG_DIR/.background"

# Create a README file for the DMG
cat > "$DMG_DIR/README.txt" << EOF
Reddit Poster v$APP_VERSION
===========================

Thank you for downloading Reddit Poster!

INSTALLATION:
1. Drag "Reddit Poster.app" to the Applications folder
2. Launch Reddit Poster from your Applications folder
3. Grant necessary permissions when prompted

FEATURES:
• Post to multiple subreddits simultaneously
• Support for text, link, and image posts
• Native Reddit image uploads with body text
• Import/export subreddit lists
• Automatic authentication with Reddit
• Professional macOS interface

SYSTEM REQUIREMENTS:
• macOS 13.0 (Ventura) or later
• Internet connection for Reddit API access

SUPPORT:
For help and updates, visit: https://github.com/redditposter

PRIVACY:
Reddit Poster stores your authentication tokens securely in the macOS Keychain. 
No personal data is collected or transmitted except as required for Reddit API communication.

© 2025 Reddit Poster. All rights reserved.
EOF

# Create the DMG
echo "🔨 Creating DMG file..."
hdiutil create -volname "$APP_NAME v$APP_VERSION" \
    -srcfolder "$DMG_DIR" \
    -ov -format UDZO \
    -imagekey zlib-level=9 \
    "$FINAL_DMG"

# Clean up temporary directory
rm -rf "$DMG_DIR"

echo "✅ DMG creation complete!"
echo "📦 DMG file: $FINAL_DMG"
echo ""
echo "🎉 Reddit Poster is ready for distribution!"
echo ""
echo "File size:"
ls -lh "$FINAL_DMG" | awk '{print $5 "  " $9}'
echo ""
echo "To test the DMG:"
echo "   open '$FINAL_DMG'"
echo ""
echo "To distribute:"
echo "   1. Test the DMG on a clean system"
echo "   2. Upload to your preferred distribution platform"
echo "   3. Share with users!"