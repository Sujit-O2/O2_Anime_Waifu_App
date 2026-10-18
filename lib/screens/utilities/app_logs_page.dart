import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:anime_waifu/services/app_log.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class AppLogsPage extends StatefulWidget {
  const AppLogsPage({super.key});

  @override
  State<AppLogsPage> createState() => _AppLogsPageState();
}

class _AppLogsPageState extends State<AppLogsPage> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  final Set<LogLevel> _selectedLevels = {
    LogLevel.debug,
    LogLevel.info,
    LogLevel.warn,
    LogLevel.error,
  };

  String? _selectedTag;
  bool _autoScroll = true;
  bool _isUserScrolledUp = false;
  int _unseenNewLogsCount = 0;
  bool _isLiveStreamingPaused = false;
  bool _isSearchVisible = false;
  String _searchQuery = '';
  int _currentTab = 0; // 0: Live Feed, 1: Archived Previous Hour
  bool _newestFirst = false;

  late final StreamSubscription<LogEntry> _streamSub;
  late final StreamSubscription<void> _rotationSub;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    _streamSub = AppLog.instance.stream.listen((entry) {
      if (!mounted) return;

      if (_isLiveStreamingPaused) {
        // Paused: don't trigger rebuild, increment badge
        _unseenNewLogsCount++;
        setState(() {});
        return;
      }

      final matches = _matchesFilter(entry);

      if (_isUserScrolledUp && matches) {
        _unseenNewLogsCount++;
      }

      setState(() {});

      if (_autoScroll &&
          !_isUserScrolledUp &&
          _currentTab == 0 &&
          matches &&
          !_newestFirst) {
        _scrollToBottom();
      }
    });

    _rotationSub = AppLog.instance.rotationStream.listen((_) {
      if (mounted) setState(() {});
    });

    // Initial scroll to bottom after initial build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_autoScroll && !_newestFirst) {
        _scrollToBottom(force: true, animated: false);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    _streamSub.cancel();
    _rotationSub.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (!_scrollController.position.hasContentDimensions) return;

    if (_newestFirst) {
      // In newest-first, "bottom" is the top (offset 0)
      final isAtTop = _scrollController.offset <= 40;
      if (isAtTop) {
        if (_isUserScrolledUp || _unseenNewLogsCount > 0) {
          setState(() {
            _isUserScrolledUp = false;
            _unseenNewLogsCount = 0;
          });
        }
      } else {
        if (!_isUserScrolledUp) {
          setState(() => _isUserScrolledUp = true);
        }
      }
    } else {
      // In chronological order, latest logs are at maxScrollExtent
      final max = _scrollController.position.maxScrollExtent;
      final current = _scrollController.offset;
      final isNearBottom = current >= (max - 60);

      if (isNearBottom) {
        if (_isUserScrolledUp || _unseenNewLogsCount > 0) {
          setState(() {
            _isUserScrolledUp = false;
            _unseenNewLogsCount = 0;
          });
        }
      } else {
        if (!_isUserScrolledUp) {
          setState(() => _isUserScrolledUp = true);
        }
      }
    }
  }

  void _scrollToBottom({bool force = false, bool animated = true}) {
    if (!_autoScroll && !force) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      if (!_scrollController.position.hasContentDimensions) return;

      final target = _newestFirst
          ? 0.0
          : _scrollController.position.maxScrollExtent;

      if (animated) {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(target);
      }
    });
  }

  bool _matchesFilter(LogEntry entry) {
    if (!_selectedLevels.contains(entry.level)) return false;
    if (_selectedTag != null && entry.tag != _selectedTag) return false;

    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      final inMsg = entry.message.toLowerCase().contains(q);
      final inTag = entry.tag.toLowerCase().contains(q);
      final inLevel = entry.levelLabel.toLowerCase().contains(q);
      if (!inMsg && !inTag && !inLevel) return false;
    }
    return true;
  }

  List<LogEntry> _getVisibleLogs() {
    final rawList = _currentTab == 0
        ?AppLog.instance.live
        : AppLog.instance.previous;

    final filtered = rawList.where(_matchesFilter).toList();

    if (_newestFirst) {
      return filtered.reversed.toList();
    }
    return filtered;
  }

  Color _levelColor(LogLevel level) {
    switch (level) {
      case LogLevel.debug:
        return const Color(0xFF8B949E);
      case LogLevel.info:
        return const Color(0xFF58A6FF);
      case LogLevel.warn:
        return const Color(0xFFE3B341);
      case LogLevel.error:
        return const Color(0xFFF85149);
    }
  }

  Color _levelBg(LogLevel level) {
    switch (level) {
      case LogLevel.debug:
        return const Color(0xFF21262D);
      case LogLevel.info:
        return const Color(0xFF1F3554);
      case LogLevel.warn:
        return const Color(0xFF382914);
      case LogLevel.error:
        return const Color(0xFF3C1E20);
    }
  }

  int _countForLevel(LogLevel level) {
    final list = _currentTab == 0
        ?AppLog.instance.live
        : AppLog.instance.previous;
    return list.where((e) => e.level == level).length;
  }

  void _copyEntry(LogEntry entry) {
    Clipboard.setData(ClipboardData(text: entry.fullFormatted));
    HapticGate.run(HapticFeedback.lightImpact);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Log copied to clipboard', style: GoogleFonts.outfit()),
        duration: const Duration(milliseconds: 1400),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _copyAllVisible() {
    final logs = _getVisibleLogs();
    if (logs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No visible logs to copy', style: GoogleFonts.outfit()),
          duration: const Duration(seconds: 1),
        ),
      );
      return;
    }
    final text = logs.map((e) => e.fullFormatted).join('\n');
    Clipboard.setData(ClipboardData(text: text));
    HapticGate.run(HapticFeedback.mediumImpact);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied ${logs.length} logs to clipboard',
          style: GoogleFonts.outfit(),
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _shareVisibleLogs() async {
    final logs = _getVisibleLogs();
    if (logs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No visible logs to share',
            style: GoogleFonts.outfit(),
          ),
        ),
      );
      return;
    }
    final report = AppLog.instance.createSupportReport(entries: logs);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Share diagnostic report?'),
        content: SizedBox(
          width: 560,
          height: 260,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'The report includes event categories, severity, timing, and safe fields. '
                'It excludes log messages and conversation content.',
              ),
              const SizedBox(height: 12),
              Expanded(child: SingleChildScrollView(child: SelectableText(report))),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.share_rounded),
            label: const Text('Share'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await Share.share(
      report,
      subject: 'O2 Anime Waifu App Diagnostic Report (${logs.length} events)',
    );
  }

  void _showDetailSheet(LogEntry entry) {
    HapticGate.run(HapticFeedback.lightImpact);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF161B22),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        final color = _levelColor(entry.level);
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollCtrl) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _levelBg(entry.level),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: color.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          entry.levelLabel,
                          style: TextStyle(
                            color: color,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF21262D),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          entry.tag,
                          style: const TextStyle(
                            color: Color(0xFF56D4DD),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        entry.timeFormatted,
                        style: const TextStyle(
                          color: Color(0xFF8B949E),
                          fontSize: 12,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'RAW LOG CONTENT',
                    style: GoogleFonts.outfit(
                      color: Colors.white38,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D1117),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF30363D)),
                      ),
                      child: SingleChildScrollView(
                        controller: scrollCtrl,
                        child: SelectableText(
                          entry.message,
                          style: const TextStyle(
                            color: Color(0xFFE6EDF3),
                            fontSize: 12.5,
                            height: 1.45,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFF30363D)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: entry.message),
                            );
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Message text copied',
                                  style: GoogleFonts.outfit(),
                                ),
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Copy Text'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF238636),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            setState(() {
                              _selectedTag = entry.tag;
                            });
                          },
                          icon: const Icon(Icons.filter_alt_rounded, size: 16),
                          label: Text(
                            'Filter Tag: ${entry.tag}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final logs = _getVisibleLogs();
    final availableTags = AppLog.instance.availableTags;

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117), // Obsidian terminal dark
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isLiveStreamingPaused
                    ? Colors.amberAccent
                    : const Color(0xFF39D353),
                boxShadow: [
                  BoxShadow(
                    color:
                        (_isLiveStreamingPaused
                                ? Colors.amberAccent
                                : const Color(0xFF39D353))
                            .withValues(alpha: 0.6),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Live App Logs',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isSearchVisible
                  ? Icons.search_off_rounded
                  : Icons.search_rounded,
              color: _isSearchVisible ? Colors.cyanAccent : Colors.white70,
            ),
            tooltip: 'Search logs',
            onPressed: () {
              setState(() {
                _isSearchVisible = !_isSearchVisible;
                if (!_isSearchVisible) {
                  _searchQuery = '';
                  _searchController.clear();
                }
              });
            },
          ),
          IconButton(
            icon: Icon(
              _isLiveStreamingPaused
                  ? Icons.play_circle_fill_rounded
                  : Icons.pause_circle_outline_rounded,
              color: _isLiveStreamingPaused
                  ? Colors.amberAccent
                  : Colors.white70,
            ),
            tooltip: _isLiveStreamingPaused
                ? 'Resume live stream'
                : 'Pause live stream',
            onPressed: () {
              setState(() {
                _isLiveStreamingPaused = !_isLiveStreamingPaused;
                if (!_isLiveStreamingPaused) {
                  _unseenNewLogsCount = 0;
                  if (_autoScroll) _scrollToBottom(force: true);
                }
              });
            },
          ),
          IconButton(
            icon: Icon(
              _autoScroll
                  ? Icons.vertical_align_bottom_rounded
                  : Icons.pan_tool_alt_rounded,
              color: _autoScroll ? const Color(0xFF58A6FF) : Colors.white38,
            ),
            tooltip: _autoScroll ? 'Auto-scroll ON' : 'Auto-scroll OFF',
            onPressed: () {
              setState(() {
                _autoScroll = !_autoScroll;
                if (_autoScroll) {
                  _isUserScrolledUp = false;
                  _unseenNewLogsCount = 0;
                  _scrollToBottom(force: true);
                }
              });
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
            color: const Color(0xFF1F242C),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (val) {
              switch (val) {
                case 'copy_all':
                  _copyAllVisible();
                  break;
                case 'share':
                  _shareVisibleLogs();
                  break;
                case 'test_logs':
                  AppLog.instance.injectTestLogs();
                  _scrollToBottom(force: true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Injected 4 test logs (DEBUG, INFO, WARN, ERROR)',
                        style: GoogleFonts.outfit(),
                      ),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                  break;
                case 'sort_order':
                  setState(() {
                    _newestFirst = !_newestFirst;
                    _scrollToBottom(force: true, animated: false);
                  });
                  break;
                case 'clear_live':
                  AppLog.instance.clearLive();
                  setState(() {});
                  break;
                case 'clear_all':
                  AppLog.instance.clearAll();
                  setState(() {});
                  break;
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'copy_all',
                child: Row(
                  children: [
                    const Icon(
                      Icons.copy_all_rounded,
                      color: Colors.white70,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Copy Visible Logs (${logs.length})',
                      style: GoogleFonts.outfit(color: Colors.white),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'share',
                child: Row(
                  children: [
                    const Icon(
                      Icons.share_rounded,
                      color: Colors.white70,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Share Visible Logs',
                      style: GoogleFonts.outfit(color: Colors.white),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'test_logs',
                child: Row(
                  children: [
                    const Icon(
                      Icons.science_rounded,
                      color: Colors.cyanAccent,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Inject Test Logs',
                      style: GoogleFonts.outfit(color: Colors.white),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'sort_order',
                child: Row(
                  children: [
                    Icon(
                      _newestFirst
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded,
                      color: Colors.amberAccent,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _newestFirst
                          ? 'Order: Newest First'
                          : 'Order: Chronological',
                      style: GoogleFonts.outfit(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(height: 8),
              PopupMenuItem(
                value: 'clear_live',
                child: Row(
                  children: [
                    const Icon(
                      Icons.delete_sweep_rounded,
                      color: Colors.orangeAccent,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Clear Live Buffer',
                      style: GoogleFonts.outfit(color: Colors.white),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'clear_all',
                child: Row(
                  children: [
                    const Icon(
                      Icons.delete_forever_rounded,
                      color: Colors.redAccent,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Clear All Logs',
                      style: GoogleFonts.outfit(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Search Input Bar
              if (_isSearchVisible)
                Container(
                  color: const Color(0xFF161B22),
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search message, tag, or level...',
                      hintStyle: const TextStyle(
                        color: Colors.white38,
                        fontSize: 13,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Colors.white54,
                        size: 18,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                color: Colors.white54,
                                size: 16,
                              ),
                              onPressed: () {
                                setState(() {
                                  _searchQuery = '';
                                  _searchController.clear();
                                });
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      isDense: true,
                      filled: true,
                      fillColor: const Color(0xFF0D1117),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF30363D)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF30363D)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF58A6FF)),
                      ),
                    ),
                    onChanged: (val) {
                      setState(() => _searchQuery = val);
                    },
                  ),
                ),

              // Segmented Buffer Switcher (Live vs Archived)
              Container(
                color: const Color(0xFF161B22),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          if (_currentTab != 0) {
                            setState(() {
                              _currentTab = 0;
                              _unseenNewLogsCount = 0;
                            });
                            _scrollToBottom(force: true, animated: false);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: _currentTab == 0
                                ? const Color(0xFF21262D)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _currentTab == 0
                                  ? const Color(0xFF58A6FF)
                                  : Colors.transparent,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Live Buffer (${AppLog.instance.live.length})',
                            style: GoogleFonts.outfit(
                              color: _currentTab == 0
                                  ? Colors.white
                                  : Colors.white60,
                              fontSize: 12,
                              fontWeight: _currentTab == 0
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          if (_currentTab != 1) {
                            setState(() {
                              _currentTab = 1;
                              _unseenNewLogsCount = 0;
                            });
                            _scrollToBottom(force: true, animated: false);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: _currentTab == 1
                                ? const Color(0xFF21262D)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _currentTab == 1
                                  ? const Color(0xFF58A6FF)
                                  : Colors.transparent,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Archived Hour (${AppLog.instance.previous.length})',
                            style: GoogleFonts.outfit(
                              color: _currentTab == 1
                                  ? Colors.white
                                  : Colors.white60,
                              fontSize: 12,
                              fontWeight: _currentTab == 1
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Level Filter Chips & Tag Filter
              Container(
                color: const Color(0xFF161B22),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  child: Row(
                    children: [
                      // Log level chips
                      ...LogLevel.values.map((lvl) {
                        final isSelected = _selectedLevels.contains(lvl);
                        final color = _levelColor(lvl);
                        final count = _countForLevel(lvl);

                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 0,
                            ),
                            labelPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                            ),
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            selected: isSelected,
                            backgroundColor: const Color(0xFF21262D),
                            selectedColor: _levelBg(lvl),
                            side: BorderSide(
                              color: isSelected
                                  ? color.withValues(alpha: 0.8)
                                  : const Color(0xFF30363D),
                            ),
                            label: Text(
                              '${lvl.name.toUpperCase()} ($count)',
                              style: TextStyle(
                                color: isSelected ? color : Colors.white60,
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                              ),
                            ),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _selectedLevels.add(lvl);
                                } else {
                                  if (_selectedLevels.length > 1) {
                                    _selectedLevels.remove(lvl);
                                  }
                                }
                              });
                            },
                          ),
                        );
                      }),

                      // Tag Filter Chip / Dropdown
                      if (availableTags.isNotEmpty) ...[
                        const SizedBox(width: 4),
                        PopupMenuButton<String?>(
                          color: const Color(0xFF1F242C),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          onSelected: (tag) {
                            setState(() => _selectedTag = tag);
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem<String?>(
                              value: null,
                              child: Text(
                                'All Tags',
                                style: GoogleFonts.outfit(color: Colors.white),
                              ),
                            ),
                            ...availableTags.map(
                              (t) => PopupMenuItem<String?>(
                                value: t,
                                child: Text(
                                  t,
                                  style: GoogleFonts.outfit(
                                    color: const Color(0xFF56D4DD),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _selectedTag != null
                                  ? const Color(0xFF1C3238)
                                  : const Color(0xFF21262D),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _selectedTag != null
                                    ? const Color(0xFF56D4DD)
                                    : const Color(0xFF30363D),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.tag_rounded,
                                  size: 13,
                                  color: _selectedTag != null
                                      ? const Color(0xFF56D4DD)
                                      : Colors.white60,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _selectedTag != null
                                      ? 'Tag: $_selectedTag'
                                      : 'Filter Tag',
                                  style: TextStyle(
                                    color: _selectedTag != null
                                        ? const Color(0xFF56D4DD)
                                        : Colors.white70,
                                    fontSize: 11,
                                    fontWeight: _selectedTag != null
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.arrow_drop_down,
                                  size: 14,
                                  color: _selectedTag != null
                                      ? const Color(0xFF56D4DD)
                                      : Colors.white54,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      // Clear tag filter button
                      if (_selectedTag != null)
                        GestureDetector(
                          onTap: () => setState(() => _selectedTag = null),
                          child: const Padding(
                            padding: EdgeInsets.only(left: 6),
                            child: Icon(
                              Icons.cancel_rounded,
                              color: Colors.white54,
                              size: 16,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Live Paused Notification Banner
              if (_isLiveStreamingPaused)
                Container(
                  width: double.infinity,
                  color: const Color(0xFF382914),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.pause_circle_filled_rounded,
                        color: Colors.amberAccent,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Live streaming is paused. ($_unseenNewLogsCount new events buffered)',
                          style: const TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _isLiveStreamingPaused = false;
                            _unseenNewLogsCount = 0;
                          });
                          _scrollToBottom(force: true);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amberAccent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'RESUME',
                            style: TextStyle(
                              color: Colors.amberAccent,
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Virtualized Log Content
              Expanded(
                child: logs.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.terminal_rounded,
                                size: 48,
                                color: Colors.white24,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _searchQuery.isNotEmpty || _selectedTag != null
                                    ? 'No logs matching current filters'
                                    : 'No logs recorded in this buffer yet',
                                style: GoogleFonts.outfit(
                                  color: Colors.white60,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (_searchQuery.isNotEmpty ||
                                  _selectedTag != null)
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.cyanAccent,
                                    side: const BorderSide(
                                      color: Colors.cyanAccent,
                                    ),
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _searchQuery = '';
                                      _searchController.clear();
                                      _selectedTag = null;
                                      _selectedLevels.addAll(LogLevel.values);
                                    });
                                  },
                                  child: const Text('Reset Filters'),
                                )
                              else
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF238636),
                                  ),
                                  onPressed: () {
                                    AppLog.instance.injectTestLogs();
                                    _scrollToBottom(force: true);
                                  },
                                  icon: const Icon(
                                    Icons.science_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Generate Sample Logs'),
                                ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        // AL31: rows are cheap Text/InkWell — skip per-row
                        // RepaintBoundaries to cut layer/memory overhead on
                        // 1000+ line logs. Keep `true` for animated/complex
                        // children (chat bubbles, Dismissibles, cards).
                        addRepaintBoundaries: false,
                        itemCount: logs.length,
                        itemBuilder: (ctx, index) {
                          final entry = logs[index];
                          final lvlColor = _levelColor(entry.level);

                          return InkWell(
                            onTap: () => _showDetailSheet(entry),
                            onLongPress: () => _copyEntry(entry),
                            splashColor: Colors.white10,
                            borderRadius: BorderRadius.circular(4),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 2.5,
                                horizontal: 4,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Timestamp
                                  Text(
                                    entry.timeFormatted,
                                    style: const TextStyle(
                                      color: Color(0xFF6E7681),
                                      fontSize: 11.5,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                  const SizedBox(width: 8),

                                  // Level indicator pill
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 0.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _levelBg(entry.level),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                    child: Text(
                                      entry.levelLabel.padRight(5),
                                      style: TextStyle(
                                        color: lvlColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),

                                  // Tag
                                  Text(
                                    '[${entry.tag}]',
                                    style: const TextStyle(
                                      color: Color(0xFF56D4DD),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                  const SizedBox(width: 6),

                                  // Message
                                  Expanded(
                                    child: Text(
                                      entry.message,
                                      maxLines: 4,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFE6EDF3),
                                        fontSize: 11.5,
                                        height: 1.35,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),

              // Bottom Status Bar
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                color: const Color(0xFF161B22),
                child: Row(
                  children: [
                    Text(
                      'Showing ${logs.length} / ${_currentTab == 0 ? AppLog.instance.previous.length : logs.length} logs',
                      style: const TextStyle(
                        color: Color(0xFF8B949E),
                        fontSize: 11,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _autoScroll ? 'AUTO-SCROLL ON' : 'AUTO-SCROLL PAUSED',
                      style: TextStyle(
                        color: _autoScroll
                            ? const Color(0xFF58A6FF)
                            : Colors.white38,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Floating Scroll-To-Bottom Pill when user scrolled up
          if (_isUserScrolledUp && _autoScroll)
            Positioned(
              bottom: 40,
              right: 16,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _isUserScrolledUp = false;
                      _unseenNewLogsCount = 0;
                    });
                    _scrollToBottom(force: true);
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F6FEB),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _newestFirst
                              ? Icons.arrow_upward_rounded
                              : Icons.arrow_downward_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _unseenNewLogsCount > 0
                              ? '$_unseenNewLogsCount new • Jump to ${_newestFirst ? 'top' : 'latest'}'
                              : 'Jump to ${_newestFirst ? 'top' : 'latest'}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
