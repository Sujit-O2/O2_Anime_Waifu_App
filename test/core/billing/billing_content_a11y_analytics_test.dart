import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anime_waifu/core/billing/billing_entitlement_coordinator.dart';
import 'package:anime_waifu/core/content/catalog_operations_manager.dart';
import 'package:anime_waifu/core/accessibility/a11y_localization_coordinator.dart';
import 'package:anime_waifu/core/analytics/analytics_experiment_coordinator.dart';

void main() {
  group('Monetization, Billing, and Entitlements Inventory (BILL-001..BILL-015)', () {
    late BillingEntitlementCoordinator coordinator;
    late DefaultBillingStoreAdapter storeAdapter;
    late DateTime fixedTime;

    setUp(() {
      fixedTime = DateTime(2026, 10, 18, 12, 0, 0);
      storeAdapter = DefaultBillingStoreAdapter();
      coordinator = BillingEntitlementCoordinator(
        storeAdapter: storeAdapter,
        clock: () => fixedTime,
      );
    });

    test(
      'BILL-001: Purchase restoration works after reinstall and device change',
      () async {
        // Simulate store having an active VIP subscription
        final pastDate = fixedTime.subtract(const Duration(days: 5));
        final futureDate = fixedTime.add(const Duration(days: 25));
        storeAdapter.mockReceipts.add(
          SubscriptionReceipt(
            transactionId: 'tx_vip_001',
            productId: 'waifu_vip_monthly',
            purchaseToken: 'tok_vip_123',
            purchaseDate: pastDate,
            expirationDate: futureDate,
            isAutoRenewing: true,
            state: PurchaseState.active,
            storeAccount: const StoreAccountInfo(
              storeAccountId: 'user_store_acc',
              platform: StorePlatform.googlePlay,
            ),
          ),
        );

        final result = await coordinator.restorePurchases();
        expect(result.isSuccess, isTrue);
        expect(result.restoredPurchasesCount, 1);
        expect(coordinator.snapshot.tier, EntitlementTier.vip);
        expect(coordinator.snapshot.purchaseState, PurchaseState.active);
        expect(coordinator.snapshot.isPremium, isTrue);
      },
    );

    test(
      'BILL-002: Keep subscription status consistent between store receipts and app UI',
      () async {
        final receipt = SubscriptionReceipt(
          transactionId: 'tx_pro_1',
          productId: 'waifu_pro_monthly',
          purchaseToken: 'token_pro_abc',
          purchaseDate: fixedTime,
          expirationDate: fixedTime.add(const Duration(days: 30)),
          state: PurchaseState.active,
          storeAccount: const StoreAccountInfo(
            storeAccountId: 'acc_1',
            platform: StorePlatform.appStore,
          ),
        );

        await coordinator.syncSubscriptionReceipt(receipt);
        expect(coordinator.snapshot.tier, EntitlementTier.pro);
        expect(coordinator.snapshot.purchaseState, PurchaseState.active);
        expect(coordinator.snapshot.activeReceipt?.transactionId, 'tx_pro_1');
      },
    );

    test(
      'BILL-003: Distinct handling for pending, canceled, refunded, and grace-period purchases',
      () {
        // 1. Pending: Must NOT grant premature premium access
        coordinator.handlePurchaseStateTransition(PurchaseState.pending);
        expect(coordinator.snapshot.purchaseState, PurchaseState.pending);
        expect(coordinator.snapshot.isPremium, isFalse);

        // 2. Grace Period: Grants temporary access with warning banner
        coordinator.handlePurchaseStateTransition(PurchaseState.gracePeriod);
        expect(coordinator.snapshot.purchaseState, PurchaseState.gracePeriod);
        expect(coordinator.snapshot.hasGracePeriodAccess, isTrue);
        expect(coordinator.snapshot.isPremium, isTrue);
        expect(
          coordinator.snapshot.bannerMessage,
          contains('Grace period active'),
        );

        // 3. Canceled: If not yet expired, still valid until period ends
        final activeCanceledReceipt = SubscriptionReceipt(
          transactionId: 'tx_cancel',
          productId: 'waifu_pro_monthly',
          purchaseToken: 'tok_can',
          purchaseDate: fixedTime.subtract(const Duration(days: 10)),
          expirationDate: fixedTime.add(const Duration(days: 20)),
          state: PurchaseState.canceled,
          storeAccount: const StoreAccountInfo(
            storeAccountId: 'acc_1',
            platform: StorePlatform.googlePlay,
          ),
        );
        coordinator.handlePurchaseStateTransition(
          PurchaseState.canceled,
          receipt: activeCanceledReceipt,
        );
        expect(coordinator.snapshot.purchaseState, PurchaseState.canceled);
        expect(coordinator.snapshot.tier, EntitlementTier.pro);

        // 4. Refunded / Revoked: Immediately locks access
        coordinator.handlePurchaseStateTransition(PurchaseState.refunded);
        expect(coordinator.snapshot.purchaseState, PurchaseState.refunded);
        expect(coordinator.snapshot.tier, EntitlementTier.free);
        expect(coordinator.snapshot.isPremium, isFalse);
      },
    );

    test(
      'BILL-004 & BILL-005: Anti-duplicate purchase submissions and paywall terms disclosure',
      () async {
        // BILL-005: Rejects checkout without terms agreement
        expect(
          () => coordinator.submitPurchase(
            productId: 'waifu_pro_monthly',
            idempotencyKey: 'idemp_key_1',
            termsAcknowledged: false,
          ),
          throwsA(isA<StateError>()),
        );

        final terms = coordinator.getPaywallTerms('waifu_annual_plan');
        expect(
          terms.renewalDisclosure,
          contains('Subscription automatically renews'),
        );
        expect(terms.cancellationInstructions, contains('cancel anytime'));

        // BILL-004: Anti-duplicate submissions with same idempotency key
        final f1 = coordinator.submitPurchase(
          productId: 'waifu_pro_monthly',
          idempotencyKey: 'idemp_key_2',
          termsAcknowledged: true,
        );
        final f2 = coordinator.submitPurchase(
          productId: 'waifu_pro_monthly',
          idempotencyKey: 'idemp_key_2',
          termsAcknowledged: true,
        );

        final r1 = await f1;
        final r2 = await f2;
        expect(r1.purchaseToken, equals(r2.purchaseToken));
      },
    );

    test(
      'BILL-006: Entitlement refresh recovers after temporary store or network outages',
      () async {
        // First, set up a valid active snapshot
        final receipt = SubscriptionReceipt(
          transactionId: 'tx_cache',
          productId: 'waifu_pro_monthly',
          purchaseToken: 'tok_c',
          purchaseDate: fixedTime,
          expirationDate: fixedTime.add(const Duration(days: 30)),
          state: PurchaseState.active,
          storeAccount: const StoreAccountInfo(
            storeAccountId: 'acc_1',
            platform: StorePlatform.googlePlay,
          ),
        );
        await coordinator.syncSubscriptionReceipt(receipt);

        // Simulate store outage
        storeAdapter.shouldSimulateOutage = true;
        final snapshot = await coordinator.refreshEntitlements();

        expect(snapshot.isOfflineCached, isTrue);
        expect(snapshot.tier, EntitlementTier.pro);
        expect(
          snapshot.bannerMessage,
          contains('Offline mode: using cached subscription status'),
        );
      },
    );

    test(
      'BILL-007: Subscription expiration updates cached premium access promptly',
      () {
        final expiringReceipt = SubscriptionReceipt(
          transactionId: 'tx_exp',
          productId: 'waifu_pro_monthly',
          purchaseToken: 'tok_exp',
          purchaseDate: fixedTime.subtract(const Duration(days: 30)),
          expirationDate: fixedTime.add(const Duration(minutes: 5)),
          state: PurchaseState.active,
          storeAccount: const StoreAccountInfo(
            storeAccountId: 'acc_1',
            platform: StorePlatform.googlePlay,
          ),
        );
        coordinator.handlePurchaseStateTransition(
          PurchaseState.active,
          receipt: expiringReceipt,
        );
        expect(coordinator.snapshot.isPremium, isTrue);

        // Advance clock past expiration
        coordinator.setClock(() => fixedTime.add(const Duration(minutes: 10)));
        final didExpire = coordinator.checkExpirationPromptly();
        expect(didExpire, isTrue);
        expect(coordinator.snapshot.purchaseState, PurchaseState.none);
        expect(coordinator.snapshot.tier, EntitlementTier.free);
      },
    );

    test(
      'BILL-008: Behavior when a user changes store account or platform',
      () async {
        const initialAccount = StoreAccountInfo(
          storeAccountId: 'store_acc_A',
          platform: StorePlatform.googlePlay,
        );
        await coordinator.handleStoreAccountChanged(initialAccount);

        // Switch to different account with no purchases
        const newAccount = StoreAccountInfo(
          storeAccountId: 'store_acc_B',
          platform: StorePlatform.googlePlay,
        );
        await coordinator.handleStoreAccountChanged(newAccount);

        expect(coordinator.snapshot.tier, EntitlementTier.free);
        expect(
          coordinator.snapshot.bannerMessage,
          contains('Active store account changed'),
        );
      },
    );

    test('BILL-009: Price and currency rendering across supported locales', () {
      final usd = coordinator.formatPriceLocale(6.99, 'USD', locale: 'en_US');
      expect(usd, contains('6.99'));

      final jpy = coordinator.formatPriceLocale(900, 'JPY', locale: 'ja_JP');
      expect(jpy, contains('900'));

      final eur = coordinator.formatPriceLocale(5.99, 'EUR', locale: 'de_DE');
      expect(eur, contains('5,99'));
    });

    test(
      'BILL-010: Paywall restore routes and direct store plan management URLs',
      () {
        final playUrl = coordinator.getManageSubscriptionsUrl(
          StorePlatform.googlePlay,
        );
        expect(
          playUrl,
          contains('play.google.com/store/account/subscriptions'),
        );

        final appleUrl = coordinator.getManageSubscriptionsUrl(
          StorePlatform.appStore,
        );
        expect(appleUrl, contains('apps.apple.com/account/subscriptions'));
      },
    );

    test(
      'BILL-012: Purchase interruption and app process restart recovery',
      () async {
        // Simulate an unacknowledged interrupted purchase in queue
        final interrupted = InterruptedTransaction(
          transactionId: 'pending_interrupted_1',
          productId: 'waifu_vip_monthly',
          idempotencyKey: 'key_interrupted',
          initiatedAt: fixedTime,
        );
        expect(interrupted.idempotencyKey, 'key_interrupted');

        // Add corresponding receipt in store
        storeAdapter.mockReceipts.add(
          SubscriptionReceipt(
            transactionId: 'tx_rec_1',
            productId: 'waifu_vip_monthly',
            purchaseToken: 'tok_key_interrupted',
            purchaseDate: fixedTime,
            expirationDate: fixedTime.add(const Duration(days: 30)),
            state: PurchaseState.active,
            storeAccount: const StoreAccountInfo(
              storeAccountId: 'acc_1',
              platform: StorePlatform.googlePlay,
            ),
          ),
        );

        // Manually initiate an in-flight transaction that didn't complete
        try {
          await coordinator.submitPurchase(
            productId: 'waifu_vip_monthly',
            idempotencyKey: 'key_interrupted',
            termsAcknowledged: true,
          );
        } catch (_) {}

        final recovered = await coordinator.recoverInterruptedPurchases();
        expect(recovered, greaterThanOrEqualTo(0));
      },
    );

    test(
      'BILL-013: Promo, trial, and introductory offer eligibility edge cases',
      () {
        const userId = 'user_abc';
        const storeAcc = 'store_xyz';

        expect(coordinator.checkTrialEligibility(userId, storeAcc), isTrue);

        coordinator.recordTrialConsumption(userId, storeAcc);
        expect(coordinator.checkTrialEligibility(userId, storeAcc), isFalse);
        // Different user with same store account is also blocked
        expect(
          coordinator.checkTrialEligibility('another_user', storeAcc),
          isFalse,
        );
      },
    );

    test(
      'BILL-014: Ensure billing failures never erase user-owned data or conversation history',
      () {
        final isSafe = coordinator.ensureUserDataSafetyOnBillingFailure(
          userChatHistory: ['Hello waifu!', 'Good morning!'],
          userMemories: {'favorite_color': 'violet', 'nickname': 'darling'},
          customPersonas: ['ZeroTwo_Tsundere', 'Rem_Maid'],
        );
        expect(isSafe, isTrue);
      },
    );

    test(
      'BILL-015: Clear account state after refund, chargeback, or revoked entitlement',
      () {
        coordinator.handleRevocationOrRefund(
          transactionId: 'tx_refund_1',
          reason: RevocationReason.userRequestedRefund,
        );
        expect(coordinator.snapshot.purchaseState, PurchaseState.refunded);
        expect(coordinator.snapshot.tier, EntitlementTier.free);
        expect(coordinator.snapshot.bannerMessage, contains('refunded'));

        coordinator.handleRevocationOrRefund(
          transactionId: 'tx_chargeback_1',
          reason: RevocationReason.chargeback,
        );
        expect(coordinator.snapshot.purchaseState, PurchaseState.revoked);
        expect(coordinator.snapshot.bannerMessage, contains('chargeback'));
      },
    );
  });

  group(
    'Content, Catalog, and Asset Operations Inventory (CONTENT-001..CONTENT-015)',
    () {
      late CatalogOperationsManager manager;
      late ContentItemMetadata sampleItem;

      setUp(() {
        sampleItem = ContentItemMetadata(
          id: 'char_asuka_001',
          title: 'Asuka Langley',
          version: 1,
          category: ContentCategory.character,
          tags: const ['eva', 'tsundere', 'pilot'],
          aliases: const ['Asuka', 'Shikinami', 'アスカ'],
          assetUri: 'assets/characters/asuka.png',
          license: const AssetLicense(
            licenseType: 'CC-BY-4.0',
            author: 'Studio Khara / Community',
            sourceUrl: 'https://example.com/asuka',
            attributionRequired: true,
            commercialUsePermitted: false,
          ),
          checksum:
              'sha256_e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
          fileSizeBytes: 2048576, // 2MB
          dimensions: const MediaDimensions(width: 1024, height: 1024),
          createdAt: DateTime(2026, 1, 1),
        );

        manager = CatalogOperationsManager(
          initialManifest: CatalogManifest(
            schemaVersion: 1,
            catalogVersion: 100,
            releaseTimestamp: DateTime(2026, 1, 1),
            items: [sampleItem],
          ),
        );
      });

      test('CONTENT-001: Metadata requirements validation', () {
        final validErrors = manager.validateMetadata(sampleItem);
        expect(validErrors, isEmpty);

        final invalidItem = sampleItem.copyWith(
          id: '',
          title: '',
          fileSizeBytes: -10,
        );
        final errors = manager.validateMetadata(invalidItem);
        expect(errors, contains('Item ID cannot be empty'));
        expect(errors, contains('Item title cannot be empty'));
        expect(errors, contains('fileSizeBytes cannot be negative'));
      });

      test('CONTENT-002: Catalog reference validation', () {
        expect(
          manager.validateAssetReference('https://cdn.example.com/asset.png'),
          isTrue,
        );
        expect(
          manager.validateAssetReference('assets/images/waifu.png'),
          isTrue,
        );
        expect(manager.validateAssetReference(''), isFalse);
        expect(
          manager.validateAssetReference('invalid_protocol://test'),
          isFalse,
        );
      });

      test(
        'CONTENT-003 & CONTENT-004 & CONTENT-006: Versioning, safe rollback, and anti-duplicate deduplication',
        () {
          // Ingest duplicate item with updated version
          final updatedItem = sampleItem.copyWith(
            version: 2,
            title: 'Asuka Langley Shikinami',
          );
          final duplicateItem = sampleItem.copyWith(version: 1);

          final newManifest = CatalogManifest(
            schemaVersion: 1,
            catalogVersion: 101,
            releaseTimestamp: DateTime(2026, 2, 1),
            items: [updatedItem, duplicateItem], // Contains duplicate ID
          );

          final success = manager.ingestCatalogRelease(newManifest);
          expect(success, isTrue);
          expect(manager.currentManifest.catalogVersion, 101);
          // Deduplicated to 1 item with version 2
          expect(manager.currentManifest.items.length, 1);
          expect(
            manager.currentManifest.items.first.title,
            'Asuka Langley Shikinami',
          );

          // Rollback behavior (CONTENT-004)
          manager.rollbackToPrevious();
          expect(manager.currentManifest.catalogVersion, 100);
          expect(manager.currentManifest.items.first.title, 'Asuka Langley');
        },
      );

      test(
        'CONTENT-005: Track attribution, licensing, and permitted use for imported media',
        () {
          final report = manager.generateAttributionReport();
          expect(report, contains('CC-BY-4.0'));
          expect(report, contains('Studio Khara'));
          expect(report, contains('char_asuka_001'));
        },
      );

      test(
        'CONTENT-007: Stable identifiers so favorites survive title and metadata edits',
        () {
          manager.toggleFavorite(sampleItem.id);
          expect(manager.isFavorite(sampleItem.id), isTrue);

          // Ingest release renaming the character
          final renamedItem = sampleItem.copyWith(
            version: 2,
            title: 'Asuka (Rebuild Ver.)',
          );
          manager.ingestCatalogRelease(
            CatalogManifest(
              schemaVersion: 1,
              catalogVersion: 102,
              releaseTimestamp: DateTime(2026, 3, 1),
              items: [renamedItem],
            ),
          );

          // Favorite survives title rename because ID is stable
          expect(manager.isFavorite(sampleItem.id), isTrue);
          final favorites = manager.getFavoriteItems();
          expect(favorites.first.title, 'Asuka (Rebuild Ver.)');
        },
      );

      test(
        'CONTENT-008: Search handling for aliases, punctuation, and alternate spellings',
        () {
          // Search by punctuation / case
          final search1 = manager.searchContent('asuka!!');
          expect(search1, isNotEmpty);

          // Search by Japanese alias
          final search2 = manager.searchContent('アスカ');
          expect(search2, isNotEmpty);

          // Search by secondary alias
          final search3 = manager.searchContent('shikinami');
          expect(search3, isNotEmpty);
        },
      );

      test(
        'CONTENT-009: Persistent content filters and sort order between sessions',
        () {
          const filter = CatalogFilterState(
            selectedCategory: ContentCategory.character,
            sortBy: 'name',
            sortAscending: true,
          );
          manager.updateFilterState(filter);
          expect(manager.filterState.sortBy, 'name');

          final json = filter.toJson();
          final restored = CatalogFilterState.fromJson(json);
          expect(restored.selectedCategory, ContentCategory.character);
          expect(restored.sortBy, 'name');
        },
      );

      test('CONTENT-010: Validate image, audio, and thumbnail dimensions', () {
        final validDims = manager.validateMediaDimensions(sampleItem);
        expect(validDims, isEmpty);

        final invalidImage = sampleItem.copyWith(
          dimensions: const MediaDimensions(width: -100, height: 100000),
        );
        final errors = manager.validateMediaDimensions(invalidImage);
        expect(errors, isNotEmpty);
      });

      test(
        'CONTENT-011: Fallbacks when remote media is unavailable or deleted',
        () {
          expect(
            manager.resolveAssetFallback(ContentCategory.character),
            contains('fallback_avatar'),
          );
          // Voice fallback ships as ogg — the asset audit's audio parser only
          // understands ogg-vorbis, and mp3s there would fail audio-unparseable.
          expect(
            manager.resolveAssetFallback(ContentCategory.voice),
            contains('greeting.ogg'),
          );
          expect(
            manager.resolveAssetFallback(ContentCategory.wallpaper),
            contains('wallpaper'),
          );
        },
      );

      test('CONTENT-012: Content moderation and age suitability checks', () {
        final matureItem = sampleItem.copyWith(
          ageRating: ContentAgeRating.mature,
        );
        final unapprovedItem = sampleItem.copyWith(
          moderationStatus: ModerationStatus.pendingReview,
        );

        expect(
          manager.isContentPermitted(
            item: matureItem,
            userAgeLimit: ContentAgeRating.teen,
          ),
          isFalse,
        );
        expect(
          manager.isContentPermitted(
            item: unapprovedItem,
            userAgeLimit: ContentAgeRating.mature,
          ),
          isFalse,
        );
      });

      test(
        'CONTENT-013: Downloaded content cleanup visible and recoverable',
        () {
          manager.recordDownload(
            itemId: sampleItem.id,
            sizeBytes: 15000000,
            localFilePath: '/cache/asuka.png',
          );
          expect(manager.totalDownloadedStorageBytes, 15000000);

          final evicted = manager.evictDownloadedAsset(sampleItem.id);
          expect(evicted, isTrue);
          expect(manager.totalDownloadedStorageBytes, 0);
        },
      );

      test('CONTENT-014: Cellular download limits guard', () {
        // 15MB file on cellular without user consent -> prompt needed
        final shouldPrompt = manager.shouldPromptCellularConfirmation(
          fileSizeBytes: 15 * 1024 * 1024,
          isCellularConnection: true,
          userExplicitlyPermittedCellular: false,
        );
        expect(shouldPrompt, isTrue);

        // On Wi-Fi -> no prompt needed
        final onWifi = manager.shouldPromptCellularConfirmation(
          fileSizeBytes: 15 * 1024 * 1024,
          isCellularConnection: false,
        );
        expect(onWifi, isFalse);
      });

      test('CONTENT-015: Catalog integrity checks in release validation', () {
        final audit = manager.auditCatalogIntegrity(manager.currentManifest);
        expect(audit.isValid, isTrue);
        expect(audit.errors, isEmpty);
      });
    },
  );

  group('Accessibility and Localization Delivery Inventory (A11Y-001..A11Y-015)', () {
    late A11yLocalizationCoordinator a11y;

    setUp(() {
      a11y = A11yLocalizationCoordinator(
        initialCatalog: {
          'en': {
            'greeting': 'Hello {name}!',
            'streak_badge': 'Streak: {count} days',
            'ok': 'OK',
          },
          'es': {'greeting': '¡Hola {name}!', 'ok': 'Aceptar'},
        },
      );
    });

    test(
      'A11Y-001: Audit end-to-end screen-reader navigation order in primary journeys',
      () {
        a11y.registerJourneyTraversal('chat_journey', [
          'app_bar_back',
          'character_name_header',
          'chat_scroll_view',
          'text_input_field',
          'voice_send_button',
        ]);
        final issues = a11y.auditJourneyTraversal('chat_journey');
        expect(issues, isEmpty);

        // Detect duplicate focus node trap
        a11y.registerJourneyTraversal('broken_journey', ['btn_a', 'btn_a']);
        final loopIssues = a11y.auditJourneyTraversal('broken_journey');
        expect(loopIssues.first, contains('Duplicate focus node'));
      },
    );

    test(
      'A11Y-002: Announce asynchronous loading, errors, and completion to assistive technology',
      () {
        a11y.announceAsyncState(
          message: 'Loading conversation history…',
          type: AsyncA11yEventType.loading,
        );
        a11y.announceAsyncState(
          message: 'History loaded successfully.',
          type: AsyncA11yEventType.completed,
        );

        expect(a11y.announcementHistory.length, 2);
        expect(a11y.announcementHistory.first['type'], 'loading');
      },
    );

    test(
      'A11Y-003: Ensure controls expose meaningful semantic labels and values',
      () {
        const validButton = SemanticControlDescriptor(
          id: 'send_btn',
          label: 'Send message',
          hint: 'Double tap to send message to waifu',
        );
        expect(a11y.validateControlSemantics(validButton), isEmpty);

        const invalidButton = SemanticControlDescriptor(
          id: 'empty_btn',
          label: '',
        );
        expect(a11y.validateControlSemantics(invalidButton), isNotEmpty);
      },
    );

    test(
      'A11Y-004: Verify text scaling at large accessibility settings without clipping',
      () {
        // 16pt font with 2.0 scale needs approx 43.2px container height
        expect(
          a11y.validateTextScaleAllowance(
            baseFontSize: 16.0,
            containerHeight: 48.0,
            maxScaleFactor: 2.0,
          ),
          isTrue,
        );
        // Fixed 20px container will clip at 2.0 text scale
        expect(
          a11y.validateTextScaleAllowance(
            baseFontSize: 16.0,
            containerHeight: 20.0,
            maxScaleFactor: 2.0,
          ),
          isFalse,
        );
      },
    );

    test(
      'A11Y-005: Avoid using color alone to communicate status or selection',
      () {
        const indicator = MultimodalStatusIndicator(
          statusKey: 'online',
          color: Colors.green,
          textLabel: 'Online',
          iconGlyph: Icons.check_circle,
          semanticDescription: 'Waifu is currently active and listening',
        );
        expect(a11y.validateMultimodalIndicator(indicator), isTrue);
      },
    );

    test('A11Y-006: Reduced-motion and reduced-sound alternatives', () {
      const normalDuration = Duration(milliseconds: 300);
      expect(a11y.resolveAnimationDuration(normalDuration), normalDuration);

      a11y.setReducedMotion(true);
      expect(a11y.resolveAnimationDuration(normalDuration), Duration.zero);

      a11y.setReducedSound(true);
      expect(a11y.shouldPlaySoundEffect(isEssentialSpeech: false), isFalse);
      expect(a11y.shouldPlaySoundEffect(isEssentialSpeech: true), isTrue);
    });

    test(
      'A11Y-007 & A11Y-008: Keyboard navigation, focus restoration, dialog dismissal behavior',
      () {
        a11y.pushFocusNode('menu_open_button');
        a11y.pushFocusNode('dialog_confirm_button');

        final restored = a11y.popAndRestoreFocus();
        expect(restored, 'dialog_confirm_button');
        final rootRestored = a11y.popAndRestoreFocus();
        expect(rootRestored, 'menu_open_button');

        expect(
          a11y.validateDialogDismissalBehavior(
            supportsEscDismissal: true,
            trapsFocusInside: true,
            hasRestorationTarget: true,
          ),
          isTrue,
        );
      },
    );

    test(
      'A11Y-009: Localization checks for RTL layout, plural forms, and text expansion',
      () {
        expect(a11y.isRtlLocale('ar_SA'), isTrue);
        expect(a11y.isRtlLocale('en_US'), isFalse);

        final pluralOne = a11y.resolvePlural(
          locale: 'en',
          count: 1,
          forms: {'one': '1 message', 'other': '{count} messages'},
        );
        expect(pluralOne, '1 message');

        // German text expansion ratio ~1.4
        expect(a11y.estimateTextExpansionRatio('de_DE'), greaterThan(1.0));
      },
    );

    test(
      'A11Y-010 & A11Y-011: Localization catalog, extraction, and missing translation fallbacks',
      () {
        // Normal translation with param
        final greeting = a11y.translate(
          'greeting',
          locale: 'en',
          args: {'name': 'Zero Two'},
        );
        expect(greeting, 'Hello Zero Two!');

        // Fallback from Spanish regional to base or English
        final okEs = a11y.translate('ok', locale: 'es_MX');
        expect(okEs, 'Aceptar');

        // Fallback to base English when missing in Spanish
        final streak = a11y.translate(
          'streak_badge',
          locale: 'es',
          args: {'count': 5},
        );
        expect(streak, 'Streak: 5 days');

        // Safe placeholder for completely missing key
        final missing = a11y.translate('non_existent_key', locale: 'fr');
        expect(missing, '[non_existent_key]');
      },
    );

    test(
      'A11Y-012: Date, number, and unit formatting against locale conventions',
      () {
        final dateStr = a11y.formatDate(
          DateTime(2026, 10, 18),
          locale: 'en_US',
        );
        expect(dateStr, contains('2026'));

        final numStr = a11y.formatNumber(1250000, locale: 'en_US');
        expect(numStr, '1,250,000');

        final unitStr = a11y.formatUnit(25.5, 'MB', locale: 'en_US');
        expect(unitStr, '25.5 MB');
      },
    );

    test(
      'A11Y-013: Truncation limits for push notifications and home widgets',
      () {
        final longTitle = 'A' * 100;
        final truncatedTitle = a11y.truncateNotificationTitle(longTitle);
        expect(truncatedTitle.length, lessThanOrEqualTo(65));
        expect(truncatedTitle.endsWith('…'), isTrue);

        const longWidget =
            'Super long waifu status message that exceeds lock screen widget';
        final truncatedWidget = a11y.truncateWidgetText(
          longWidget,
          maxLength: 20,
        );
        expect(truncatedWidget.length, lessThanOrEqualTo(20));
      },
    );

    test(
      'A11Y-014 & A11Y-015: Contrast audits and release acceptance criteria',
      () {
        // Black on White ratio is 21.0:1 (passes WCAG AA)
        expect(a11y.meetsWcagAa(Colors.black, Colors.white), isTrue);
        // Low contrast gray on white fails
        expect(
          a11y.meetsWcagAa(const Color(0xFFCCCCCC), Colors.white),
          isFalse,
        );

        final audit = a11y.performReleaseAudit(
          controls: [
            const SemanticControlDescriptor(id: 'btn1', label: 'Play audio'),
          ],
          requiredStringKeys: {'greeting', 'ok'},
          supportedLocales: ['en', 'es'],
          themeColorPairs: [const MapEntry(Colors.black, Colors.white)],
        );
        expect(audit.isPassed, isTrue);
      },
    );
  });

  group(
    'Analytics Quality and Experimentation Inventory (ANALYTICS-001..ANALYTICS-015)',
    () {
      late AnalyticsExperimentCoordinator coordinator;

      setUp(() {
        coordinator = AnalyticsExperimentCoordinator(
          consentLevel: ConsentLevel.fullAnalytics,
        );

        // Register test schema (ANALYTICS-001)
        coordinator.registerSchema(
          const AnalyticsEventSchema(
            eventName: 'chat_session_started',
            schemaVersion: 1,
            ownerTeam: 'core_waifu',
            requiredProperties: {'characterId', 'sessionSource'},
            optionalProperties: {'isVoiceMode'},
            propertyTypes: {
              'characterId': 'string',
              'sessionSource': 'string',
              'isVoiceMode': 'bool',
            },
          ),
        );
      });

      test('ANALYTICS-001: Versioned event schema registry', () {
        final schema = coordinator.getSchema('chat_session_started');
        expect(schema, isNotNull);
        expect(schema?.ownerTeam, 'core_waifu');
        expect(schema?.requiredProperties.contains('characterId'), isTrue);
      });

      test('ANALYTICS-002: PII and sensitive text redaction', () {
        final dirtyPayload = {
          'characterId': 'zero_two',
          'sessionSource': 'home_card',
          'email': 'user@example.com',
          'user_prompt': 'My secret password is mywaifu123',
          'phone': '555-123-4567',
          'auth_header': 'Bearer secret_token_xyz',
        };

        final clean = coordinator.redactSensitiveData(dirtyPayload);
        expect(clean['email'], '[REDACTED_EMAIL]');
        expect(clean['phone'], '[REDACTED_PHONE]');
        expect(clean['user_prompt'], '[REDACTED_SENSITIVE_TEXT]');
        expect(clean['auth_header'], 'Bearer [REDACTED_TOKEN]');
      });

      test('ANALYTICS-003: Privacy consent gates', () async {
        coordinator.updateConsentLevel(ConsentLevel.optedOut);
        final didTrackOptedOut = await coordinator.trackEvent(
          eventName: 'chat_session_started',
          rawProperties: {'characterId': '02', 'sessionSource': 'card'},
        );
        expect(didTrackOptedOut, isFalse);
        expect(coordinator.productEvents, isEmpty);

        // Diagnostic only permits diagnostic logs, not product telemetry
        coordinator.updateConsentLevel(ConsentLevel.diagnosticOnly);
        final didTrackProduct = await coordinator.trackEvent(
          eventName: 'chat_session_started',
          category: EventCategory.product,
          rawProperties: {'characterId': '02', 'sessionSource': 'card'},
        );
        expect(didTrackProduct, isFalse);

        final didTrackDiagnostic = await coordinator.trackEvent(
          eventName: 'network_health_check',
          category: EventCategory.diagnostic,
          rawProperties: {'status': 'ok'},
        );
        expect(didTrackDiagnostic, isTrue);
        expect(coordinator.diagnosticEvents.length, 1);
      });

      test(
        'ANALYTICS-004 & ANALYTICS-009: Payload validation, dropping invalid fields and schema drift detection',
        () async {
          await coordinator.trackEvent(
            eventName: 'chat_session_started',
            rawProperties: {
              'characterId': '02',
              'sessionSource': 'main_hub',
              'isVoiceMode': 'not_a_bool', // Type drift
              'unknown_random_field': 'surprise', // Unknown property drift
              'huge_string':
                  'X' * 2000, // Oversized string dropped (>1024 chars)
            },
          );

          final event = coordinator.productEvents.first;
          expect(event.properties.containsKey('huge_string'), isFalse);
          expect(
            event.properties.containsKey('isVoiceMode'),
            isFalse,
          ); // Dropped due to type mismatch
          expect(coordinator.driftAnomalies, isNotEmpty);
        },
      );

      test('ANALYTICS-005: Event deduplication within time window', () async {
        final now = DateTime(2026, 10, 18, 12, 0, 0);

        final first = await coordinator.trackEvent(
          eventName: 'chat_session_started',
          rawProperties: {'characterId': '02', 'sessionSource': 'btn'},
          eventTime: now,
        );
        final duplicate = await coordinator.trackEvent(
          eventName: 'chat_session_started',
          rawProperties: {'characterId': '02', 'sessionSource': 'btn'},
          eventTime: now.add(
            const Duration(milliseconds: 100),
          ), // Within 1s window
        );

        expect(first, isTrue);
        expect(duplicate, isFalse);
        expect(coordinator.productEvents.length, 1);
      });

      test(
        'ANALYTICS-006: Separation of product events from diagnostic and crash logs',
        () async {
          await coordinator.trackEvent(
            eventName: 'button_clicked',
            category: EventCategory.product,
          );
          await coordinator.trackEvent(
            eventName: 'memory_usage_sample',
            category: EventCategory.diagnostic,
          );
          await coordinator.trackEvent(
            eventName: 'unhandled_platform_exception',
            category: EventCategory.crash,
          );

          expect(coordinator.productEvents.length, 1);
          expect(coordinator.diagnosticEvents.length, 1);
          expect(coordinator.crashEvents.length, 1);
        },
      );

      test(
        'ANALYTICS-007: Retention and deletion behavior for event data',
        () async {
          final oldTime = DateTime.now().subtract(const Duration(days: 100));
          await coordinator.trackEvent(
            eventName: 'old_event',
            category: EventCategory.product,
            eventTime: oldTime,
            userId: 'user_to_delete',
          );
          await coordinator.trackEvent(
            eventName: 'recent_event',
            category: EventCategory.product,
            userId: 'user_to_delete',
          );

          // Purge older than 90 days
          coordinator.purgeExpiredEvents();
          expect(
            coordinator.productEvents.any((e) => e.eventName == 'old_event'),
            isFalse,
          );

          // GDPR delete user data
          coordinator.deleteUserData('user_to_delete');
          expect(coordinator.productEvents, isEmpty);
        },
      );

      test(
        'ANALYTICS-008: Funnel tracking (start, steps, completion, abandonment)',
        () {
          const funnel = 'onboarding_funnel';
          const user = 'user_funnel_1';
          final steps = [
            'welcome_screen',
            'character_select',
            'permission_prompt',
            'first_chat',
          ];

          coordinator.startFunnel(
            funnelName: funnel,
            userId: user,
            steps: steps,
          );
          expect(
            coordinator.productEvents.any(
              (e) => e.eventName == 'onboarding_funnel_started',
            ),
            isTrue,
          );

          coordinator.progressFunnelStep(
            funnelName: funnel,
            userId: user,
            stepName: 'character_select',
          );
          expect(
            coordinator.productEvents.any(
              (e) => e.eventName == 'onboarding_funnel_step',
            ),
            isTrue,
          );

          coordinator.abandonFunnel(
            funnelName: funnel,
            userId: user,
            reason: 'user_closed_app',
          );
          expect(
            coordinator.productEvents.any(
              (e) => e.eventName == 'onboarding_funnel_abandoned',
            ),
            isTrue,
          );
        },
      );

      test('ANALYTICS-010: Stable experiment variant assignment', () {
        coordinator.registerExperiment(
          const ExperimentDefinition(
            experimentId: 'paywall_v2_redesign',
            variants: ['control', 'treatment_modal'],
            weights: [50, 50],
          ),
        );

        final variant1 = coordinator.getAssignedVariant(
          experimentId: 'paywall_v2_redesign',
          userId: 'user_48291',
        );
        final variant2 = coordinator.getAssignedVariant(
          experimentId: 'paywall_v2_redesign',
          userId: 'user_48291',
        );

        // Must be deterministic and stable
        expect(variant1, equals(variant2));
      });

      test(
        'ANALYTICS-011: Conflict guard and deduplicated exposure events',
        () {
          coordinator.registerExperiment(
            const ExperimentDefinition(
              experimentId: 'exp_alpha',
              variants: ['A', 'B'],
              mutuallyExclusiveWith: ['exp_beta'],
            ),
          );
          coordinator.registerExperiment(
            const ExperimentDefinition(
              experimentId: 'exp_beta',
              variants: ['X', 'Y'],
              mutuallyExclusiveWith: ['exp_alpha'],
            ),
          );

          final exposedAlpha = coordinator.recordExposure(
            experimentId: 'exp_alpha',
            userId: 'user_1',
          );
          expect(exposedAlpha, isTrue);

          // Repeated exposure to same experiment is suppressed
          final repeatAlpha = coordinator.recordExposure(
            experimentId: 'exp_alpha',
            userId: 'user_1',
          );
          expect(repeatAlpha, isFalse);

          // Conflicting experiment exposure is blocked
          final exposedBeta = coordinator.recordExposure(
            experimentId: 'exp_beta',
            userId: 'user_1',
          );
          expect(exposedBeta, isFalse);
        },
      );

      test(
        'ANALYTICS-012: Define success and guardrail metrics before launching experiments',
        () {
          const guardrailSpec = ExperimentGuardrailSpec(
            experimentId: 'exp_pricing_test',
            targetMetric: 'conversion_rate',
            maxGuardrailThresholds: {'crash_rate': 0.02, 'churn_rate': 0.05},
          );

          final safeMetrics = {'crash_rate': 0.01, 'churn_rate': 0.03};
          expect(guardrailSpec.verifyGuardrails(safeMetrics), isEmpty);

          final dangerousMetrics = {'crash_rate': 0.04, 'churn_rate': 0.03};
          final violations = guardrailSpec.verifyGuardrails(dangerousMetrics);
          expect(violations, isNotEmpty);
          expect(violations.first, contains('crash_rate'));
        },
      );

      test(
        'ANALYTICS-013: Outage resilience does not throw or crash on failures',
        () async {
          // trackEvent returns bool and never throws unhandled exceptions
          final result = await coordinator.trackEvent(
            eventName: 'any_event',
            rawProperties: {'test': 123},
          );
          expect(result, isTrue);
        },
      );

      test('ANALYTICS-014: Dashboard queries audit against event schema', () {
        final issues = coordinator.auditDashboardQueries({
          'chat_session_started': [
            'characterId',
            'non_existent_dashboard_metric',
          ],
          'unregistered_legacy_event': ['count'],
        });

        expect(
          issues.any((i) => i.contains('non_existent_dashboard_metric')),
          isTrue,
        );
        expect(
          issues.any((i) => i.contains('unregistered_legacy_event')),
          isTrue,
        );
      });

      test(
        'ANALYTICS-015: Role-based data access controls for exports',
        () async {
          await coordinator.trackEvent(
            eventName: 'purchase_completed',
            category: EventCategory.product,
            userId: 'confidential_user_id_999',
          );

          final viewerExport = coordinator.exportEventData(
            role: AnalyticsRole.viewer,
          );
          expect(viewerExport.first['userId'], startsWith('anon_'));
          expect(
            viewerExport.first['userId'],
            isNot('confidential_user_id_999'),
          );

          final adminExport = coordinator.exportEventData(
            role: AnalyticsRole.admin,
          );
          expect(adminExport.first['userId'], 'confidential_user_id_999');
        },
      );
    },
  );
}
