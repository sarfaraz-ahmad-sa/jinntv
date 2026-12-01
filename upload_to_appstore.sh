
#!/bin/bash
echo "🚀 JinnTV iOS App - App Store Upload"
echo "====================================="
echo "📁 IPA File: /Users/imac/jinntv/jinntv.ipa"
echo "👤 Account: sarfaraz@cartzlink.com"
echo ""
echo "📝 Please enter your Apple ID password when prompted:"
echo ""

cd /Users/imac/jinntv
xcrun altool --upload-app --type ios --file jinntv.ipa --username sarfaraz@cartzlink.com --verbose

