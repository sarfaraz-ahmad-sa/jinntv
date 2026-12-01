#!/bin/bash
# JinnTV App Store Connect Upload Script

echo "=== JinnTV iOS App Upload ==="
echo "IPA File: jinntv.ipa"
echo "Bundle ID: com.cartzlinkv2.jinntv"
echo "Account: sarfaraz@cartzlink.com"
echo ""

# Method 1: Use Xcode Organizer (Recommended)
echo "1. Open Xcode"
echo "2. Go to Window > Organizer"
echo "3. Select Archives tab"
echo "4. Find JinnTV archive and click Distribute App"
echo "5. Choose App Store Connect"
echo "6. Follow the prompts to upload"

# Method 2: Use Transporter from App Store
echo ""
echo "2. Install Transporter from Mac App Store"
echo "3. Open Transporter and sign in with sarfaraz@cartzlink.com"
echo "4. Drag and drop jinntv.ipa to Transporter"
echo "5. Click Deliver"

# Method 3: Use altool with app-specific password
echo ""
echo "3. Generate app-specific password from appleid.apple.com"
echo "4. Run: xcrun altool --upload-app --type ios --file jinntv.ipa --username sarfaraz@cartzlink.com --password [APP_PASSWORD]"

echo ""
echo "IPA Location: /Users/imac/jinntv/jinntv.ipa"
echo "File Size: 38MB"
echo "Ready for upload!"

