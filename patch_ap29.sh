#!/bin/bash
sed -i '/int swipeCount = 0;/d' lib/core/providers/chat_provider.dart
sed -i '/swipeCount = 0;/d' lib/core/providers/chat_provider.dart
