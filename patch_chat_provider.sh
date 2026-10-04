#!/bin/bash
sed -i 's/final List<ChatMessage> messages = \[\];/final List<ChatMessage> _messages = [];\n  List<ChatMessage> get messages => List.unmodifiable(_messages);/g' lib/core/providers/chat_provider.dart

sed -i 's/final List<ChatMessage> pastMessages = \[\];/final List<ChatMessage> _pastMessages = [];\n  List<ChatMessage> get pastMessages => List.unmodifiable(_pastMessages);/g' lib/core/providers/chat_provider.dart

sed -i 's/final List<ChatMessage> pinnedMessages = \[\];/final List<ChatMessage> _pinnedMessages = [];\n  List<ChatMessage> get pinnedMessages => List.unmodifiable(_pinnedMessages);/g' lib/core/providers/chat_provider.dart

sed -i 's/messages\.add(msg);/_messages.add(msg);/g' lib/core/providers/chat_provider.dart
sed -i 's/messages\.clear();/_messages.clear();/g' lib/core/providers/chat_provider.dart
sed -i 's/pastMessages\.clear();/_pastMessages.clear();/g' lib/core/providers/chat_provider.dart
sed -i 's/pinnedMessages\.clear();/_pinnedMessages.clear();/g' lib/core/providers/chat_provider.dart
sed -i 's/messages\.removeWhere(/_messages.removeWhere(/g' lib/core/providers/chat_provider.dart
sed -i 's/pastMessages\.removeWhere(/_pastMessages.removeWhere(/g' lib/core/providers/chat_provider.dart
sed -i 's/pinnedMessages\.removeWhere(/_pinnedMessages.removeWhere(/g' lib/core/providers/chat_provider.dart
sed -i 's/messages\.insertAll(0, pastMessages);/_messages.insertAll(0, _pastMessages);/g' lib/core/providers/chat_provider.dart
sed -i 's/if (pastMessages\.isNotEmpty)/if (_pastMessages.isNotEmpty)/g' lib/core/providers/chat_provider.dart
