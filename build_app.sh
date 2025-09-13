#!/bin/bash

# Reddit Poster - macOS App Builder
# This script builds a distributable macOS application bundle

set -e

APP_NAME="Reddit Poster"
APP_VERSION="1.0.0"
BUNDLE_ID="com.redditposter.app"
EXECUTABLE_NAME="RedditPoster"
BUILD_DIR=".build"
APP_DIR="$BUILD_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "🚀 Building Reddit Poster for macOS..."

# Clean previous build
rm -rf "$APP_DIR"

# Build the Swift executable
echo "📦 Building Swift executable..."
swift build -c release

# Create app bundle structure
echo "🏗️ Creating app bundle structure..."
mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"

# Copy the executable
echo "📋 Copying executable..."
cp ".build/release/$EXECUTABLE_NAME" "$MACOS_DIR/$EXECUTABLE_NAME"

# Make executable
chmod +x "$MACOS_DIR/$EXECUTABLE_NAME"

# Create Info.plist
echo "📄 Creating Info.plist..."
cat > "$CONTENTS_DIR/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>$EXECUTABLE_NAME</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$APP_VERSION</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHumanReadableCopyright</key>
    <string>© 2025 Reddit Poster. All rights reserved.</string>
    <key>NSMainStoryboardFile</key>
    <string>Main</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.social-networking</string>
    <key>NSAppTransportSecurity</key>
    <dict>
        <key>NSAllowsArbitraryLoads</key>
        <true/>
    </dict>
    <key>NSNetworkVolumesUsageDescription</key>
    <string>Reddit Poster needs network access to connect to Reddit's API and upload images.</string>
    <key>NSDesktopFolderUsageDescription</key>
    <string>Reddit Poster needs access to select images for posting to Reddit.</string>
    <key>NSDownloadsFolderUsageDescription</key>
    <string>Reddit Poster needs access to select images for posting to Reddit.</string>
</dict>
</plist>
EOF

# Create a basic app icon (you can replace this with a proper icon later)
echo "🎨 Creating app icon..."
# Create a simple icon using SF Symbols or text
# For now, we'll create a placeholder - you can add a proper .icns file later

# Create PkgInfo file
echo "📝 Creating PkgInfo..."
echo -n "APPL????" > "$CONTENTS_DIR/PkgInfo"

# Set bundle permissions
echo "🔒 Setting permissions..."
chmod -R 755 "$APP_DIR"

# Code signing (optional - for distribution)
if command -v codesign &> /dev/null; then
    echo "✍️ Code signing (ad-hoc)..."
    codesign --force --deep --sign - "$APP_DIR" || echo "⚠️ Code signing failed (this is okay for testing)"
else
    echo "⚠️ codesign not found - skipping code signing"
fi

echo "✅ Build complete!"
echo "📁 App bundle created at: $APP_DIR"
echo ""
echo "🎉 Reddit Poster is ready for distribution!"
echo ""
echo "To test the app:"
echo "   open '$APP_DIR'"
echo ""
echo "To create a DMG for distribution:"
echo "   ./create_dmg.sh"