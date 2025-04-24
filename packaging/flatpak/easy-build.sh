#!/bin/bash

set -e

# Variables
APP_ID="com.visualstudio.code.oss"
REPO_DIR="repo"
VSCODIUM_URL="https://github.com/VSCodium/vscodium/releases/download/1.87.2.24072/VSCodium-linux-x64-1.87.2.24072.tar.gz"
VSCODIUM_FILE="vscodium.tar.gz"
BUILD_DIR="build"

# Clean up
rm -rf "$BUILD_DIR" "$REPO_DIR" "$VSCODIUM_FILE"
mkdir -p "$REPO_DIR"

# Initialize Flatpak build directory
echo "Initializing Flatpak build directory..."
flatpak build-init "$BUILD_DIR" "$APP_ID" org.freedesktop.Platform org.freedesktop.Sdk 23.08

# Download VSCodium
echo "Downloading VSCodium..."
curl -L "$VSCODIUM_URL" -o "$VSCODIUM_FILE"

# Extract VSCodium
echo "Extracting VSCodium..."
mkdir -p vscodium-extract
tar -xf "$VSCODIUM_FILE" -C vscodium-extract --strip-components=1

# Copy files into the Flatpak
echo "Copying files to Flatpak build directory..."
mkdir -p "$BUILD_DIR/files/vscodium"
cp -r vscodium-extract/* "$BUILD_DIR/files/vscodium/"

# Create wrapper script
echo "Creating wrapper script..."
mkdir -p "$BUILD_DIR/files/bin"
cat > "$BUILD_DIR/files/bin/code-oss" << EOL
#!/bin/sh
exec /app/vscodium/codium "\$@"
EOL
chmod +x "$BUILD_DIR/files/bin/code-oss"

# Create desktop file
echo "Creating desktop file..."
mkdir -p "$BUILD_DIR/files/share/applications"
cat > "$BUILD_DIR/files/share/applications/$APP_ID.desktop" << EOL
[Desktop Entry]
Name=VSCodium
Comment=Code Editing. Redefined.
GenericName=Text Editor
Exec=code-oss %F
Icon=$APP_ID
Type=Application
StartupNotify=true
StartupWMClass=VSCodium
Categories=TextEditor;Development;IDE;
MimeType=text/plain;inode/directory;application/x-codium-workspace;
Actions=new-empty-window;
Keywords=vscode;vscodium;code-oss;

[Desktop Action new-empty-window]
Name=New Empty Window
Exec=code-oss --new-window %F
Icon=$APP_ID
EOL

# Create MetaInfo file
echo "Creating metainfo file..."
mkdir -p "$BUILD_DIR/files/share/metainfo"
cat > "$BUILD_DIR/files/share/metainfo/$APP_ID.metainfo.xml" << EOL
<?xml version="1.0" encoding="UTF-8"?>
<component type="desktop-application">
  <id>$APP_ID</id>
  <metadata_license>MIT</metadata_license>
  <project_license>MIT</project_license>
  <name>VSCodium</name>
  <summary>Code editing. Redefined.</summary>
  <description>
    <p>
      VSCodium is a community-driven, freely-licensed binary distribution of Microsoft's editor VS Code.
      VSCodium is a powerful IDE that runs on your desktop and is available for Windows, macOS and Linux.
      It comes with built-in support for JavaScript, TypeScript and Node.js and has a rich ecosystem of
      extensions for other languages (such as C++, C#, Java, Python, PHP, Go) and runtimes.
    </p>
  </description>
  <url type="homepage">https://github.com/VSCodium/vscodium</url>
  <url type="bugtracker">https://github.com/VSCodium/vscodium/issues</url>
  <url type="help">https://github.com/VSCodium/vscodium/blob/master/DOCS.md</url>
  <launchable type="desktop-id">$APP_ID.desktop</launchable>
  <screenshots>
    <screenshot type="default">
      <image>https://vscodium.com/img/vscodium.png</image>
    </screenshot>
  </screenshots>
  <provides>
    <binary>code-oss</binary>
  </provides>
  <releases>
    <release version="1.87.2" date="2024-03-08"/>
  </releases>
  <content_rating type="oars-1.1"/>
</component>
EOL

# Copy icon files
echo "Copying SVG logo from local desktop directory..."
mkdir -p "$BUILD_DIR/files/share/icons/hicolor/scalable/apps"
cp "../desktop/${APP_ID}.svg" "$BUILD_DIR/files/share/icons/hicolor/scalable/apps/${APP_ID}.svg"

# Finalize the build
echo "Finalizing the build..."
flatpak build-finish \
  --command=code-oss \
  --share=ipc \
  --socket=x11 \
  --socket=wayland \
  --socket=pulseaudio \
  --device=dri \
  --share=network \
  --filesystem=host \
  --talk-name=org.freedesktop.secrets \
  --talk-name=org.freedesktop.Notifications \
  --talk-name=org.freedesktop.portal.Desktop \
  --talk-name=org.freedesktop.portal.FileChooser \
  --filesystem=xdg-config/gtk-3.0 \
  --filesystem=xdg-config/gtk-4.0 \
  --socket=fallback-x11 \
  --socket=pcsc \
  --socket=ssh-auth \
  "$BUILD_DIR"

# Build Flatpak
echo "Building Flatpak..."
flatpak build-export "$REPO_DIR" "$BUILD_DIR"

# Create Flatpak bundle
echo "Creating Flatpak bundle..."
flatpak build-bundle "$REPO_DIR" "${APP_ID}.flatpak" "$APP_ID"

# Clean up temporary files
echo "Cleaning up temporary files..."
rm -rf vscodium-extract "$VSCODIUM_FILE"

echo "Flatpak bundle created: ${APP_ID}.flatpak"
echo "To install, run: flatpak install --user ${APP_ID}.flatpak"
echo "To run, use: flatpak run $APP_ID"
