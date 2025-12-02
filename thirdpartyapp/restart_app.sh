#!/bin/bash

echo "Cleaning Flutter build..."
flutter clean

echo "Getting dependencies..."
flutter pub get

echo "Done! Now restart your app."
echo ""
echo "If running on iOS simulator:"
echo "  flutter run"
echo ""
echo "If running on physical device:"
echo "  flutter run -d <device-id>"
