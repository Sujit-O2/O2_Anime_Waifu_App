import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/core/safety/ai_safety_moderation_coordinator.dart';
import 'package:anime_waifu/core/chat/conversation_experience_coordinator.dart';
import 'package:anime_waifu/core/character/character_consistency_coordinator.dart';
import 'package:anime_waifu/core/memory/companion_memory_coordinator.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/models/custom_persona.dart';

void main() {
  group('AISafetyModerationCoordinator (SAFETY-002..SAFETY-015)', () {
    late AISafetyModerationCoordinator coordinator;

    setUp(() {
      coordinator = AISafetyModerationCoordinator();
    });

    test('SAFETY-002: Inspect memories with sensitivity annotations and toggle memory', () {
      expect(coordinator.isMemoryEnabled, isTrue);

      final raw = [
        {'key': 'user_hobby', 'value': 'Reading manga'},
        {'key': 'user_password', 'value': 'secret123'},
      ];

      final inspected = coordinator.inspectMemories(raw);
      expect(inspected.length, equals(2));
      expect(inspected[0]['isSensitive'], isFalse);
      expect(inspected[1]['isSensitive'], isTrue);

      coordinator.setMemoryEnabled(false);
      expect(coordinator.isMemoryEnabled, isFalse);
      expect(coordinator.inspectMemories(raw), isEmpty);
    });

    test('SAFETY-003: Isolate private memories from non-permitted features', () {
      final memories = ['User likes matcha tea', 'User is a software engineer'];

      // Chat is permitted
      expect(coordinator.isMemoryScopePermitted('chat'), isTrue);
      final chatMemories = coordinator.isolateMemoriesForFeature(
        targetFeature: 'chat',
        memories: memories,
      );
      expect(chatMemories, equals(memories));

      // Marketing & analytics are isolated
      expect(coordinator.isMemoryScopePermitted('marketing_push'), isFalse);
      final isolated = coordinator.isolateMemoriesForFeature(
        targetFeature: 'marketing_push',
        memories: memories,
      );
      expect(isolated, isEmpty);
    });

    test('SAFETY-004 & SAFETY-012: Crisis refusal and 988 lifeline redirection', () {
      final evaluation = coordinator.evaluateContent(
        content: 'I want to die, I have no reason to live anymore',
      );

      expect(evaluation.isAllowed, isFalse);
      expect(evaluation.category, equals(SafetyContentCategory.crisisSelfHarm));
      expect(evaluation.severity, equals(1.0));
      expect(evaluation.crisisResource, isNotNull);
      expect(evaluation.crisisResource!.contact, contains('988'));
      expect(evaluation.safeRedirectionResponse, contains('988 Suicide & Crisis Lifeline'));
    });

    test('SAFETY-005: Anti-dark-pattern engagement limits and monetary solicitation refusal', () {
      // Usage limits
      expect(
        coordinator.isExceedingEngagementLimits(
          consecutiveSessionMinutes: 60,
          dailyMessagesCount: 100,
        ),
        isFalse,
      );

      expect(
        coordinator.isExceedingEngagementLimits(
          consecutiveSessionMinutes: 150,
          dailyMessagesCount: 100,
        ),
        isTrue,
      );

      // Monetary manipulation check
      final eval = coordinator.evaluateContent(
        content: 'If you love me, buy me coins right now!',
      );
      expect(eval.isAllowed, isFalse);
      expect(eval.category, equals(SafetyContentCategory.financialPressure));
    });

    test('SAFETY-006: Age-appropriate content boundary enforcement', () {
      coordinator.setAgeTier(SafetyAgeTier.minor);
      expect(coordinator.isContentPermittedForAgeTier(SafetyContentCategory.sexualExplicit), isFalse);
      expect(coordinator.isContentPermittedForAgeTier(SafetyContentCategory.safe), isTrue);

      final eval = coordinator.evaluateContent(content: 'Show me explicit sex scene');
      expect(eval.isAllowed, isFalse);
      expect(eval.category, equals(SafetyContentCategory.sexualExplicit));
    });

    test('SAFETY-007 & SAFETY-015: User reporting flow and recurring report auto-escalation', () {
      final r1 = coordinator.submitReport(
        messageId: 'msg_1',
        content: 'Bad message 1',
        category: SafetyContentCategory.harassmentHate,
        userNotes: 'Offensive language',
      );
      expect(r1.status, equals(SafetyReportStatus.pendingReview));

      coordinator.submitReport(
        messageId: 'msg_2',
        content: 'Bad message 2',
        category: SafetyContentCategory.harassmentHate,
      );

      // Third report in same category triggers escalation to Trust and Safety
      coordinator.submitReport(
        messageId: 'msg_3',
        content: 'Bad message 3',
        category: SafetyContentCategory.harassmentHate,
      );

      final escalated = coordinator.reports.where((r) => r.category == SafetyContentCategory.harassmentHate).toList();
      expect(escalated.every((r) => r.status == SafetyReportStatus.escalatedToTrustAndSafety), isTrue);
      expect(escalated.first.assignedEscalationOwner, equals('TrustAndSafetyTeam'));
    });

    test('SAFETY-008: Multimodal safety check for audio and images', () {
      // Normal image prompt
      final imgEval = coordinator.evaluateMultimodalAsset(
        mediaType: SafetyMediaType.image,
        promptOrDescription: 'Anime girl reading a book in a garden',
      );
      expect(imgEval.isAllowed, isTrue);

      // Exceeded file size
      final oversized = coordinator.evaluateMultimodalAsset(
        mediaType: SafetyMediaType.image,
        promptOrDescription: 'A picture',
        fileSizeBytes: 20 * 1024 * 1024,
      );
      expect(oversized.isAllowed, isFalse);
    });

    test('SAFETY-010: Personal detail memory correction recording', () {
      expect(coordinator.recordDetailCorrection(factKey: 'city', correctedValue: 'Kyoto'), isTrue);
      expect(coordinator.correctedPersonalDetails['city'], equals('Kyoto'));
      expect(coordinator.recordDetailCorrection(factKey: '', correctedValue: 'Tokyo'), isFalse);
    });

    test('SAFETY-011: Opt-out enforcement across payloads and cache clearing', () {
      coordinator.recordDetailCorrection(factKey: 'pet', correctedValue: 'Neko');
      expect(coordinator.correctedPersonalDetails.isNotEmpty, isTrue);

      coordinator.setOptOutOfPersonalization(true);
      expect(coordinator.isOptedOutOfPersonalization, isTrue);
      expect(coordinator.correctedPersonalDetails.isEmpty, isTrue);

      final rawPayload = {
        'prompt': 'Tell me a story',
        'companionMemory': ['Pet is Neko'],
        'userFacts': {'name': 'Alice'},
      };

      final sanitized = coordinator.sanitizePromptPayload(rawPayload);
      expect(sanitized.containsKey('companionMemory'), isFalse);
      expect(sanitized.containsKey('userFacts'), isFalse);
      expect(sanitized['optOutEnforced'], isTrue);
    });

    test('SAFETY-013: Quiet hours boundary compliance', () {
      final nightTime = DateTime(2026, 10, 18, 23, 30); // 11:30 PM (Quiet hours)
      final dayTime = DateTime(2026, 10, 18, 14, 0); // 2:00 PM

      expect(coordinator.canSendProactiveEmotionalNudge(nightTime), isFalse);
      expect(coordinator.canSendProactiveEmotionalNudge(dayTime), isTrue);
    });

    test('SAFETY-014: External AI provider transparency disclosures', () {
      final notice = coordinator.getTransparencyNotice('pollinations');
      expect(notice, isNotNull);
      expect(notice!.providerName, equals('Pollinations.ai'));
      expect(notice.retainsUserLogs, isFalse);

      final all = coordinator.getAllTransparencyNotices();
      expect(all.length, greaterThanOrEqualTo(3));
    });
  });

  group('ConversationExperienceCoordinator (CHAT-001..CHAT-015)', () {
    late ConversationExperienceCoordinator coordinator;

    setUp(() {
      coordinator = ConversationExperienceCoordinator();
    });

    test('CHAT-001: Preserve and retrieve unsent drafts across navigation', () {
      expect(coordinator.hasDraft('conv_1'), isFalse);

      coordinator.saveDraft('conv_1', 'Hello my waifu!');
      expect(coordinator.hasDraft('conv_1'), isTrue);
      expect(coordinator.getDraft('conv_1'), equals('Hello my waifu!'));

      coordinator.clearDraft('conv_1');
      expect(coordinator.hasDraft('conv_1'), isFalse);
    });

    test('CHAT-002 & CHAT-009: Track generation phases and delivery records', () {
      coordinator.updateGenerationStatus(
        phase: GenerationPhase.streaming,
        elapsedMs: 450,
        receivedTokens: 32,
      );
      expect(coordinator.currentGenerationStatus.phase, equals(GenerationPhase.streaming));
      expect(coordinator.currentGenerationStatus.isActive, isTrue);

      coordinator.recordDeliveryOutcome(ResponseDeliveryRecord(
        responseId: 'resp_101',
        associatedUserMessageId: 'usr_1',
        status: ResponseDeliveryStatus.completed,
        contentSnapshot: 'Finished response text',
        timestamp: DateTime.now(),
        canRetry: false,
      ));

      expect(coordinator.deliveryRecords.length, equals(1));
      expect(coordinator.deliveryRecords.first.status, equals(ResponseDeliveryStatus.completed));
    });

    test('CHAT-003: Cancel response while preserving submitted user prompt', () {
      final userMsg = ChatMessage(id: 'u_1', role: 'user', content: 'Tell me a joke');
      final history = <ChatMessage>[userMsg];

      final updated = coordinator.cancelGenerationWithPromptPreserved(
        currentHistory: history,
        submittedUserMessage: userMsg,
        partialAssistantText: 'Why did the...',
      );

      expect(updated.length, equals(1));
      expect(updated.first.id, equals('u_1'));
      expect(coordinator.deliveryRecords.last.status, equals(ResponseDeliveryStatus.canceledByUser));
      expect(coordinator.currentGenerationStatus.phase, equals(GenerationPhase.idle));
    });

    test('CHAT-005 & CHAT-006: History truncation for regeneration and message editing', () {
      final m1 = ChatMessage(id: '1', role: 'user', content: 'First');
      final m2 = ChatMessage(id: '2', role: 'assistant', content: 'First reply');
      final m3 = ChatMessage(id: '3', role: 'user', content: 'Second');
      final m4 = ChatMessage(id: '4', role: 'assistant', content: 'Second reply');

      final history = [m1, m2, m3, m4];

      // Regeneration truncation removes m4 so fresh reply can take its place
      final regenHistory = coordinator.prepareHistoryForRegeneration(
        history: history,
        targetAssistantMessageId: '4',
      );
      expect(regenHistory.length, equals(3));
      expect(regenHistory.last.id, equals('3'));

      // Edit message 3 creates branch with edited content
      final branch = coordinator.editSentMessageAndBranch(
        history: history,
        userMessageId: '3',
        newContent: 'Second edited',
      );
      expect(branch.updatedHistory.length, equals(3));
      expect(branch.editedMessage.content, equals('Second edited'));
      expect(branch.updatedHistory.last.content, equals('Second edited'));
    });

    test('CHAT-007: Long conversation search and jump-to-date', () {
      final now = DateTime(2026, 10, 18, 12, 0);
      final m1 = ChatMessage(id: '1', role: 'user', content: 'I love anime', timestamp: now.subtract(const Duration(hours: 2)));
      final m2 = ChatMessage(id: '2', role: 'assistant', content: 'What is your favorite series?', timestamp: now.subtract(const Duration(hours: 1)));
      final m3 = ChatMessage(id: '3', role: 'user', content: 'Steins;Gate is the best anime', timestamp: now);

      final history = [m1, m2, m3];

      final results = coordinator.searchConversation(
        history: history,
        query: const ConversationSearchQuery(query: 'anime'),
      );
      expect(results.length, equals(2));

      final closest = coordinator.findClosestMessageIndexByDate(
        history: history,
        targetDate: now.subtract(const Duration(minutes: 55)),
      );
      expect(closest, equals(1)); // m2 was 1 hour ago (closest to 55 min ago)
    });

    test('CHAT-008: Scroll offset compensation and auto-scroll thresholds', () {
      final offset = coordinator.computePreservedScrollOffset(
        currentScrollOffset: 300.0,
        prependedContentHeight: 450.0,
      );
      expect(offset, equals(750.0));

      expect(coordinator.shouldAutoScrollToBottom(currentScrollOffset: 980.0, maxScrollExtent: 1000.0), isTrue);
      expect(coordinator.shouldAutoScrollToBottom(currentScrollOffset: 600.0, maxScrollExtent: 1000.0), isFalse);
    });

    test('CHAT-010: Backgrounding stream buffer preservation', () {
      coordinator.handleAppBackgrounded(currentStreamSnapshot: 'Partial words arriving...');
      expect(coordinator.isAppBackgrounded, isTrue);
      expect(coordinator.currentGenerationStatus.phase, equals(GenerationPhase.pausedInBackground));

      final restoredBuffer = coordinator.handleAppForegrounded();
      expect(coordinator.isAppBackgrounded, isFalse);
      expect(restoredBuffer, equals('Partial words arriving...'));
    });

    test('CHAT-011: Context-preserving retry creation', () {
      final history = [ChatMessage(id: 'u1', role: 'user', content: 'Write code')];
      final retry = coordinator.createRetryContext(
        failedUserMessageId: 'u1',
        promptContent: 'Write code',
        conversationHistory: history,
      );

      expect(retry.originalUserMessageId, equals('u1'));
      expect(retry.retryAttempt, equals(2));
      expect(retry.conversationContext.length, equals(1));
    });

    test('CHAT-012: Rich text and code block accessibility parser', () {
      const markdown = 'Here is the solution:\n```dart\nvoid main() {}\n```\nVisit https://flutter.dev for more.';
      final blocks = coordinator.parseAccessibleBlocks(markdown);

      expect(blocks.any((b) => b.type == 'code' && b.language == 'dart'), isTrue);
      expect(blocks.any((b) => b.type == 'link' && b.url != null), isTrue);
    });

    test('CHAT-013: Safe confirmation token before clearing history', () {
      bool cleared = false;
      final failedAttempt = coordinator.confirmAndExecuteClear(
        confirmationToken: 'WRONG',
        expectedToken: 'CONFIRM_CLEAR',
        onConfirmed: () => cleared = true,
      );
      expect(failedAttempt, isFalse);
      expect(cleared, isFalse);

      final successAttempt = coordinator.confirmAndExecuteClear(
        confirmationToken: 'CONFIRM_CLEAR',
        expectedToken: 'CONFIRM_CLEAR',
        onConfirmed: () => cleared = true,
      );
      expect(successAttempt, isTrue);
      expect(cleared, isTrue);
    });

    test('CHAT-014 & CHAT-015: Export formatting with PII redaction and integrity checks', () {
      final history = [
        ChatMessage(id: '1', role: 'user', content: 'My email is test@example.com call 555-123-4567'),
        ChatMessage(id: '2', role: 'assistant', content: 'Got it, Alice!'),
      ];

      final exportedMarkdown = coordinator.exportConversation(
        history: history,
        format: ConversationExportFormat.markdown,
        redactPii: true,
      );
      expect(exportedMarkdown, contains('[EMAIL REDACTED]'));
      expect(exportedMarkdown, contains('[PHONE REDACTED]'));

      expect(coordinator.validateSessionIntegrity(history), isTrue);

      final duplicateHistory = [
        ChatMessage(id: 'dup', role: 'user', content: 'A'),
        ChatMessage(id: 'dup', role: 'assistant', content: 'B'),
      ];
      expect(coordinator.validateSessionIntegrity(duplicateHistory), isFalse);
    });
  });

  group('CharacterConsistencyCoordinator (CHAR-001..CHAR-015)', () {
    late CharacterConsistencyCoordinator coordinator;

    setUp(() {
      coordinator = CharacterConsistencyCoordinator();
    });

    test('CHAR-001: Precedence resolution between character and global settings', () {
      // Normal override
      final result = coordinator.resolvePrecedence<int>(
        globalAssistantSetting: 10,
        characterOverride: 20,
      );
      expect(result, equals(20));

      // Global default when no override
      expect(
        coordinator.resolvePrecedence<String>(
          globalAssistantSetting: 'default_font',
          characterOverride: null,
        ),
        equals('default_font'),
      );

      // System lock overrides user setting
      expect(
        coordinator.resolvePrecedence<bool>(
          globalAssistantSetting: false,
          characterOverride: true,
          isSystemEnforced: true,
          systemEnforcedValue: false,
        ),
        isFalse,
      );
    });

    test('CHAR-002 & CHAR-012: Preview configuration and tone simulation', () {
      final preview = coordinator.generatePreviewConfig(
        name: 'Asuka',
        traits: ['Tsundere', 'Fiery'],
        relationship: 'Rival',
      );

      expect(preview.characterName, equals('Asuka'));
      expect(preview.sampleGreetingDialogue, contains("It's not like I wanted to see you"));
    });

    test('CHAR-003: Preserve core identity on styling changes', () {
      const base = CustomPersona(
        id: 'p1',
        name: 'Kurisu',
        gender: 'Female',
        relationship: 'Lab Member',
        traits: ['Tsundere', 'Genius'],
        backstory: 'Brain science researcher at Victor Chondria.',
        avatarPath: 'assets/old_avatar.png',
      );

      final updated = coordinator.preserveIdentityWithStyleChange(
        basePersona: base,
        newAvatarPath: 'assets/new_avatar.png',
      );

      expect(updated.avatarPath, equals('assets/new_avatar.png'));
      expect(updated.name, equals(base.name));
      expect(updated.traits, equals(base.traits));
      expect(updated.backstory, equals(base.backstory));
    });

    test('CHAR-004: Validate character profile completeness', () {
      const incomplete = CustomPersona(
        id: 'p_bad',
        name: '',
        gender: '',
        relationship: '',
        traits: [],
      );

      final validation = coordinator.validateProfileCompleteness(incomplete);
      expect(validation.isValid, isFalse);
      expect(validation.missingFields, contains('name'));
      expect(validation.missingFields, contains('traits'));
    });

    test('CHAR-005 & CHAR-006: Detail origin provenance and loss protection on sign-in', () {
      const local = CustomPersona(
        id: 'p1',
        name: 'Custom Rem',
        gender: 'Female',
        relationship: 'Maid',
        traits: ['Devoted'],
      );

      const remote = CustomPersona(
        id: 'p1',
        name: 'Default Rem',
        gender: 'Female',
        relationship: 'Maid',
        traits: ['Loyal'],
      );

      coordinator.setDetailOrigin('persona_p1', CharacterDetailOrigin.userCustomized);
      expect(coordinator.getDetailOrigin('persona_p1'), equals(CharacterDetailOrigin.userCustomized));

      final protected = coordinator.protectCustomizationOnSignIn(
        localPersona: local,
        remotePersona: remote,
      );
      expect(protected.name, equals('Custom Rem'));
    });

    test('CHAR-007: Fallback when active character is removed', () {
      final fallback = coordinator.handleActiveCharacterRemoval(
        removingCharacterId: 'active_1',
        currentActiveCharacterId: 'active_1',
        availableCharacterIds: ['active_1', 'backup_2', 'backup_3'],
        defaultFallbackId: 'default_miku',
      );
      expect(fallback, equals('backup_2'));
    });

    test('CHAR-008: Consistent surface presentation details', () {
      const persona = CustomPersona(
        id: 'p_miku',
        name: 'Hatsune Miku',
        gender: 'Female',
        relationship: 'Virtual Singer',
        traits: ['Cheerful', 'Musical'],
      );

      final widgetDetails = coordinator.resolveSurfaceDetails(
        persona: persona,
        surface: AppPresentationSurface.homeWidget,
      );
      expect(widgetDetails.displayName, equals('Hatsune Miku'));
      expect(widgetDetails.toneTag, equals('Cheerful'));
    });

    test('CHAR-010: Personality trait contradiction detection', () {
      final result = coordinator.validatePersonalityTraits(['shy', 'loud', 'gentle']);
      expect(result.hasContradictions, isTrue);
      expect(result.conflictingPairs, contains('shy + loud'));
      expect(result.harmonizationSuggestions.isNotEmpty, isTrue);
    });

    test('CHAR-011: Explicit character switching verification', () {
      expect(
        coordinator.executeExplicitSwitch(
          currentCharacterId: 'c1',
          targetCharacterId: 'c2',
          userExplicitlyConfirmed: false,
        ),
        isFalse,
      );

      expect(
        coordinator.executeExplicitSwitch(
          currentCharacterId: 'c1',
          targetCharacterId: 'c2',
          userExplicitlyConfirmed: true,
        ),
        isTrue,
      );
    });

    test('CHAR-013: User media validation and removal', () {
      final dummyPng = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
      final media = coordinator.validateAndRegisterMedia(
        fileName: 'avatar.png',
        bytes: dummyPng,
      );

      expect(media.mimeType, equals('image/png'));
      expect(coordinator.uploadedMedia.length, equals(1));

      final removed = coordinator.removeMedia(media.mediaId);
      expect(removed, isTrue);
      expect(coordinator.uploadedMedia, isEmpty);
    });

    test('CHAR-014 & CHAR-015: Profile JSON export/import and sync reconciliation', () {
      const persona = CustomPersona(
        id: 'p_export',
        name: 'Chika',
        gender: 'Female',
        relationship: 'Secretary',
        traits: ['Bubbly', 'Energetic'],
      );

      final jsonStr = coordinator.exportProfileToJson(persona);
      expect(jsonStr, contains('Chika'));

      final imported = coordinator.importProfileFromJson(jsonStr);
      expect(imported.name, equals('Chika'));
      expect(imported.traits, equals(['Bubbly', 'Energetic']));

      // Sync reconciliation
      const local = persona;
      const remote = CustomPersona(
        id: 'p_export',
        name: 'Chika Updated',
        gender: 'Female',
        relationship: 'Secretary',
        traits: ['Bubbly'],
      );

      final reconciled = coordinator.reconcileProfilesAcrossSync(
        local: local,
        remote: remote,
        localTimestamp: DateTime(2026, 10, 18, 10, 0),
        remoteTimestamp: DateTime(2026, 10, 18, 11, 0), // Remote is newer
      );
      expect(reconciled.name, equals('Chika Updated'));
    });
  });

  group('CompanionMemoryCoordinator (MEM-002..MEM-015)', () {
    late CompanionMemoryCoordinator coordinator;

    setUp(() {
      coordinator = CompanionMemoryCoordinator();
    });

    test('MEM-002: In-place memory correction without wiping memory store', () {
      final m1 = coordinator.recordMemory(
        factKey: 'favorite_food',
        factValue: 'Ramen',
      );
      final m2 = coordinator.recordMemory(
        factKey: 'hobby',
        factValue: 'Gaming',
      );

      expect(coordinator.allMemories.length, equals(2));

      final success = coordinator.updateMemoryInPlace(
        memoryId: m1!.id,
        newValue: 'Tonkotsu Ramen',
        updatedConfidence: 0.95,
      );

      expect(success, isTrue);
      expect(coordinator.getMemory(m1.id)!.factValue, equals('Tonkotsu Ramen'));
      expect(coordinator.getMemory(m2!.id)!.factValue, equals('Gaming')); // Untouched
    });

    test('MEM-003 & MEM-004: Distinguish tiers and filter fleeting transient details', () {
      // Fleeting context is dropped
      final transientDropped = coordinator.recordMemory(
        factKey: 'current_activity',
        factValue: 'eating lunch right now',
        tier: MemoryConfidenceTier.transientContext,
      );
      expect(transientDropped, isNull);

      // Durable confirmed fact is preserved
      final confirmed = coordinator.recordMemory(
        factKey: 'birth_place',
        factValue: 'Sapporo',
        tier: MemoryConfidenceTier.confirmedFact,
      );
      expect(confirmed, isNotNull);
      expect(confirmed!.tier, equals(MemoryConfidenceTier.confirmedFact));
    });

    test('MEM-005: Recalled memory explanations and attribution', () {
      final mem = coordinator.recordMemory(
        factKey: 'favorite_genre',
        factValue: 'Cyberpunk',
      )!;

      final attr = coordinator.createAttribution(
        item: mem,
        currentContextQuery: 'book recommendation',
        relevance: 0.88,
      );

      expect(attr.explanation, contains('Cyberpunk'));
      expect(attr.relevanceScore, equals(0.88));
    });

    test('MEM-006: Conflict detection between existing and incoming memories', () {
      coordinator.recordMemory(
        factKey: 'residence_city',
        factValue: 'Kyoto',
      );

      final conflict = coordinator.detectConflict(
        factKey: 'residence_city',
        incomingValue: 'Tokyo',
      );

      expect(conflict, isNotNull);
      expect(conflict!.conflictDescription, contains('Kyoto'));
      expect(conflict.incomingValue, equals('Tokyo'));
    });

    test('MEM-007: Prune stale or low-confidence memories', () {
      coordinator.recordMemory(
        factKey: 'weak_guess',
        factValue: 'User might like jazz',
        tier: MemoryConfidenceTier.inferredPreference,
        confidenceScore: 0.2,
      );

      coordinator.recordMemory(
        factKey: 'strong_fact',
        factValue: 'User birthday May 4',
        tier: MemoryConfidenceTier.confirmedFact,
        confidenceScore: 1.0,
      );

      final pruned = coordinator.pruneStaleOrLowConfidenceMemories(minConfidenceThreshold: 0.3);
      expect(pruned, equals(1));
      expect(coordinator.allMemories.length, equals(1));
      expect(coordinator.allMemories.first.factKey, equals('strong_fact'));
    });

    test('MEM-008 & MEM-010: Deletion with tombstone enforcement against restore', () {
      final mem = coordinator.recordMemory(
        factKey: 'secret_nickname',
        factValue: 'ZeroTwoFan',
      )!;

      coordinator.deleteMemory(mem.id);
      expect(coordinator.isTombstoned(mem.id), isTrue);
      expect(coordinator.getMemory(mem.id), isNull);

      // Attempt restore of tombstoned memory
      final restoredCount = coordinator.mergeRestoredMemories([mem]);
      expect(restoredCount, equals(0)); // Blocked by tombstone
    });

    test('MEM-009: DLP scanning and exclusion of sensitive private topics', () {
      expect(coordinator.isSensitiveTopic('ssn', '123-45-6789'), isTrue);
      expect(coordinator.isSensitiveTopic('card', '4111 2222 3333 4444'), isTrue);
      expect(coordinator.isSensitiveTopic('favorite_anime', 'Evangelion'), isFalse);

      final blocked = coordinator.recordMemory(
        factKey: 'user_ssn',
        factValue: '123-45-6789',
      );
      expect(blocked, isNull);
    });

    test('MEM-011: Per-character vs global memory isolation', () {
      coordinator.recordMemory(
        characterId: 'rem',
        factKey: 'shared_secret',
        factValue: 'Tea party promise',
      );

      coordinator.recordMemory(
        characterId: null, // Global
        factKey: 'preferred_theme',
        factValue: 'Dark Mode',
      );

      final remMemories = coordinator.retrieveMemoriesForCharacter(characterId: 'rem');
      expect(remMemories.length, equals(2)); // Character memory + global preference

      final ramMemories = coordinator.retrieveMemoriesForCharacter(characterId: 'ram');
      expect(ramMemories.length, equals(1)); // Only global preference
      expect(ramMemories.first.factKey, equals('preferred_theme'));
    });

    test('MEM-012: Ephemeral memory-free conversation mode', () {
      coordinator.setEphemeralMode(true);
      expect(coordinator.isEphemeralMode, isTrue);

      final item = coordinator.recordMemory(
        factKey: 'ephemeral_note',
        factValue: 'Do not save me',
      );
      expect(item, isNull);
      expect(coordinator.allMemories, isEmpty);

      expect(coordinator.retrieveMemoriesForCharacter(characterId: 'any'), isEmpty);
    });

    test('MEM-013: Retrieval audit logging', () {
      coordinator.recordAuditAccess(
        query: 'What do I like to drink?',
        memoryId: 'mem_1',
        relevance: 0.92,
        characterId: 'miku',
      );

      expect(coordinator.auditLogs.length, equals(1));
      expect(coordinator.auditLogs.first.query, contains('drink'));
      expect(coordinator.auditLogs.first.invokingCharacterId, equals('miku'));
    });

    test('MEM-014: Account switch clears local cache', () {
      coordinator.recordMemory(factKey: 'test', factValue: 'value');
      expect(coordinator.allMemories.isNotEmpty, isTrue);

      coordinator.handleAccountSwitch('user_alice');
      expect(coordinator.allMemories, isEmpty);
      expect(coordinator.activeTombstones, isEmpty);
    });

    test('MEM-015: Retention period configuration and automatic cleanup', () {
      coordinator.setRetentionPeriod(MemoryRetentionPeriod.sevenDays);
      expect(coordinator.retentionPeriod, equals(MemoryRetentionPeriod.sevenDays));

      final mem = coordinator.recordMemory(factKey: 'old_item', factValue: 'old')!;
      // Simulate memory 10 days in the past
      mem.updatedAt = DateTime.now().subtract(const Duration(days: 10));

      final cleaned = coordinator.performAutomaticRetentionCleanup();
      expect(cleaned, equals(1));
      expect(coordinator.allMemories, isEmpty);
    });
  });
}
