import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// ChatUiHelpers — UI helpers extracted from `lib/main.dart`
/// as part of the God Object split (ALL_ISSUES.md:307 / #5).
///
/// These helpers are **static widget builders** that mirror the private
/// instance methods on `_ChatHomePageState` (≈3500 lines) in `lib/main.dart`:
///
///   * `_buildDeleteActionBar`  → [buildDeleteActionBar] (`main.dart:6216`)
///   * `_buildNavBody`          → [buildNavBody] / [buildChatTabBody] (`main.dart:6723`)
///
/// Extraction is **non-breaking**: the original private methods are still
/// present in `main.dart` with a forwarding `NOTE` comment. New code should
/// call the static helpers here, injecting state via parameters so the
/// builders stay **pure** (no `State` read, no `setState` inside).
///
/// Example:
///
/// ```dart
/// // Delete bar — caller injects selection state + callbacks:
/// if (_isMultiSelectMode)
///   ChatUiHelpers.buildDeleteActionBar(
///     selectedCount: _selectedMessageIds.length,
///     onCancel: () => setState(() {
///       _isMultiSelectMode = false;
///       _selectedMessageIds.clear();
///     }),
///     onDelete: _deleteSelectedMessages,
///   );
///
/// // Nav body — caller injects already-built page widgets:
/// ChatUiHelpers.buildNavBody(
///   context: context,
///   navIndex: _navIndex,
///   avatarArea: _buildAvatarArea(),
///   chatList: _buildChatList(),
///   inputArea: _buildInputArea(),
///   showScrollToBottom: _showScrollToBottom,
///   onScrollToBottom: _scrollToBottom,
///   notificationsPage: _buildNotificationsPage(),
///   featuresHubPage: FeaturesHubPage(...),
///   settingsPage: _buildSettingsPage(),
///   themesPage: const ThemesPage(),
///   devConfigPage: _buildDevConfigPage(),
///   debugPage: _buildDebugPage(),
///   aboutPage: _buildAboutPage(),
///   comingSoonPage: _buildComingSoonPage(),
/// );
/// ```
///
/// Pure where possible: the builders take `BuildContext` only for
/// `MediaQuery` / `Theme` reads; all mutable state (`_navIndex`,
/// `_selectedMessageIds`, `_showScrollToBottom`, etc.) is passed in.
/// Side-effects (`HapticFeedback`, navigation) are delegated to the
/// caller-supplied callbacks so the helpers remain testable without
/// pumping `_ChatHomePageState`.
///
/// Next steps (not done here):
///   1. Migrate call sites in `main.dart` to delegate to `ChatUiHelpers`.
///   2. Delete the private duplicates in `main.dart`.
///   3. Move `ChatHomePage` itself out of `main.dart` into
///      `lib/screens/chat/chat_home_page.dart`.
class ChatUiHelpers {
  const ChatUiHelpers._();

  // ──────────────────────────────────────────────────────────────────────────
  // Delete action bar (multi-select)
  // ──────────────────────────────────────────────────────────────────────────

  /// Builds the multi-select delete action bar.
  ///
  /// Mirrors `_ChatHomePageState._buildDeleteActionBar` in `lib/main.dart:6216`.
  /// Pure widget builder — selection state is injected via [selectedCount];
  /// side-effects are delegated to [onCancel] / [onDelete].
  ///
  /// Returns a [Positioned] widget intended to be placed inside a [Stack]
  /// (same as the original, which was `if (_isMultiSelectMode) _buildDeleteActionBar()`
  /// inside the `Scaffold.body` stack at `main.dart:5970`).
  static Widget buildDeleteActionBar({
    required BuildContext context,
    required int selectedCount,
    required VoidCallback onCancel,
    required VoidCallback onDelete,
  }) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        top: false,
        child: buildDeleteActionBarContent(
          context: context,
          selectedCount: selectedCount,
          onCancel: onCancel,
          onDelete: onDelete,
        ),
      ),
    );
  }

  /// Inner content of the delete action bar (without [Positioned]/[SafeArea]).
  ///
  /// Exposed separately so callers that already handle positioning or want
  /// to test the inner layout can use it directly. Mirrors the `Container`
  /// at `lib/main.dart:6224`.
  static Widget buildDeleteActionBarContent({
    required BuildContext context,
    required int selectedCount,
    required VoidCallback onCancel,
    required VoidCallback onDelete,
  }) {
    final count = selectedCount;
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
        border: Border.all(
          color: theme.colorScheme.error.withValues(alpha: 0.5),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.error.withValues(alpha: 0.18),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          // Cancel — mirrors `main.dart:6243`
          GestureDetector(
            onTap: onCancel,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
                border: Border.all(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.24),
                ),
              ),
              child: Text(
                'Cancel',
                style: GoogleFonts.outfit(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.70),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Count indicator — mirrors `main.dart:6267`
          Expanded(
            child: Text(
              '$count message${count == 1 ? '' : 's'} selected',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: theme.colorScheme.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Delete — mirrors `main.dart:6279`
          GestureDetector(
            onTap: count == 0 ? null : onDelete,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: theme.colorScheme.error.withValues(alpha: 0.18),
                border: Border.all(
                  color: theme.colorScheme.error.withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.delete_rounded,
                    color: theme.colorScheme.error,
                    size: 16,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Delete',
                    style: GoogleFonts.outfit(
                      color: theme.colorScheme.error,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Scroll-to-bottom button
  // ──────────────────────────────────────────────────────────────────────────

  /// Builds the animated scroll-to-bottom button used inside the chat tab.
  ///
  /// Mirrors the `Positioned` → `AnimatedSlide` → `AnimatedOpacity` →
  /// `FloatingActionButton.small` tree at `lib/main.dart:6749`.
  /// Pure — visibility is injected via [visible]; tap side-effect via [onPressed].
  ///
  /// The button's bottom offset adapts to keyboard visibility using
  /// `MediaQuery.viewInsetsOf(context).bottom`, matching `main.dart:6752`.
  /// Haptic feedback (`HapticFeedback.selectionClick`) is triggered inside
  /// the helper before invoking [onPressed], mirroring `main.dart:6766`.
  static Widget buildScrollToBottomButton({
    required BuildContext context,
    required bool visible,
    required VoidCallback onPressed,
    double composerHeight = 72,
  }) {
    final theme = Theme.of(context);
    final navPadding = MediaQuery.paddingOf(context).bottom;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottom = keyboardInset > 0
        ? keyboardInset + composerHeight + 12
        : composerHeight + navPadding + 16;
    return Positioned(
      right: 16,
      bottom: bottom,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 2),
        duration: const Duration(milliseconds: 200),
        child: AnimatedOpacity(
          opacity: visible ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 200),
          child: IgnorePointer(
            ignoring: !visible,
            child: FloatingActionButton.small(
              heroTag: 'scroll_to_bottom',
              backgroundColor: theme.colorScheme.onSurface.withValues(
                alpha: 0.15,
              ),
              onPressed: () {
                HapticGate.run(HapticFeedback.selectionClick);
                onPressed();
              },
              child: Icon(
                Icons.arrow_downward_rounded,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.70),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Chat tab body (navIndex == 0)
  // ──────────────────────────────────────────────────────────────────────────

  /// Builds the chat tab body for `navIndex == 0`.
  ///
  /// Mirrors `case 0` of `_ChatHomePageState._buildNavBody` in
  /// `lib/main.dart:6725`. The original composed:
  ///
  ///   `SlideTransition` → `FadeTransition` → `SafeArea` → `Stack` →
  ///   ` Column( SizedBox(topInset) + avatarArea + chatList + inputArea )` +
  ///   ` scrollToBottom button`
  ///
  /// All mutable state is injected:
  ///   * [avatarArea], [chatList], [inputArea] — already-built widgets from
  ///     `_buildAvatarArea()` / `_buildChatList()` / `_buildInputArea()`.
  ///   * [showScrollToBottom] + [onScrollToBottom] — scroll-button state.
  ///
  /// Pure widget builder — no `State` read; `BuildContext` is only used for
  /// `MediaQuery.paddingOf` / `viewInsetsOf` (same as original).
  static Widget buildChatTabBody({
    required BuildContext context,
    required Widget avatarArea,
    required Widget chatList,
    required Widget inputArea,
    required bool showScrollToBottom,
    required VoidCallback onScrollToBottom,
    double composerHeight = 72,
  }) {
    return SlideTransition(
      position: const AlwaysStoppedAnimation(Offset.zero),
      child: FadeTransition(
        opacity: const AlwaysStoppedAnimation(1.0),
        child: SafeArea(
          top: false,
          bottom: false,
          child: Stack(
            children: [
              Column(
                children: [
                  SizedBox(height: MediaQuery.paddingOf(context).top + 30),
                  avatarArea,
                  Expanded(child: chatList),
                  AnimatedPadding(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: inputArea,
                  ),
                ],
              ),
              buildScrollToBottomButton(
                context: context,
                visible: showScrollToBottom,
                onPressed: onScrollToBottom,
                composerHeight: composerHeight,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Nav body switcher
  // ──────────────────────────────────────────────────────────────────────────

  /// Switches between nav destinations.
  ///
  /// Mirrors `_ChatHomePageState._buildNavBody` in `lib/main.dart:6723`.
  /// The original `switch (_navIndex)` returned:
  ///
  ///   0 → chat tab (avatar + list + input + scroll button)
  ///   1 → notifications, 2 → features hub, 3 → settings,
  ///   4 → themes, 5 → dev config, 6 → debug, 7 → about,
  ///   12 → coming-soon, default → empty.
  ///
  /// This helper is **pure**: it does not read `_navIndex` from `State`;
  /// the caller passes [navIndex] and already-built page widgets. Navigation
  /// side-effects (`setState(() => _navIndex = …)`) that the original
  /// `FeaturesHubPage` callbacks performed are delegated to the caller via
  /// the injected widgets (e.g. pass `FeaturesHubPage(onBack: …, onOpenCloudinary: …)`
  /// as [featuresHubPage]).
  ///
  /// Callers in `main.dart` can migrate incrementally:
  ///
  /// ```dart
  /// Widget _buildNavBody() {
  ///   return ChatUiHelpers.buildNavBody(
  ///     context: context,
  ///     navIndex: _navIndex,
  ///     avatarArea: _buildAvatarArea(),
  ///     chatList: _buildChatList(),
  ///     inputArea: _buildInputArea(),
  ///     showScrollToBottom: _showScrollToBottom,
  ///     onScrollToBottom: _scrollToBottom,
  ///     notificationsPage: _buildNotificationsPage(),
  ///     featuresHubPage: FeaturesHubPage(
  ///       onBack: () => setState(() => _navIndex = 0),
  ///       onOpenCloudinary: () => setState(() => _navIndex = 12),
  ///     ),
  ///     settingsPage: _buildSettingsPage(),
  ///     themesPage: const ThemesPage(),
  ///     devConfigPage: _buildDevConfigPage(),
  ///     debugPage: _buildDebugPage(),
  ///     aboutPage: _buildAboutPage(),
  ///     comingSoonPage: _buildComingSoonPage(),
  ///   );
  /// }
  /// ```
  static Widget buildNavBody({
    required BuildContext context,
    required int navIndex,
    required Widget avatarArea,
    required Widget chatList,
    required Widget inputArea,
    required bool showScrollToBottom,
    required VoidCallback onScrollToBottom,
    required Widget notificationsPage,
    required Widget featuresHubPage,
    required Widget settingsPage,
    required Widget themesPage,
    required Widget devConfigPage,
    required Widget debugPage,
    required Widget aboutPage,
    required Widget comingSoonPage,
    double composerHeight = 72,
  }) {
    Widget child;
    switch (navIndex) {
      case 0:
        child = buildChatTabBody(
          context: context,
          avatarArea: avatarArea,
          chatList: chatList,
          inputArea: inputArea,
          showScrollToBottom: showScrollToBottom,
          onScrollToBottom: onScrollToBottom,
          composerHeight: composerHeight,
        );
        break;
      case 1:
        child = notificationsPage;
        break;
      case 2:
        child = featuresHubPage;
        break;
      case 3:
        child = settingsPage;
        break;
      case 4:
        child = themesPage;
        break;
      case 5:
        child = devConfigPage;
        break;
      case 6:
        child = debugPage;
        break;
      case 7:
        child = aboutPage;
        break;
      case 12:
        child = comingSoonPage;
        break;
      default:
        child = const SizedBox.shrink();
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 150),
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: KeyedSubtree(key: ValueKey<int>(navIndex), child: child),
    );
  }
}
