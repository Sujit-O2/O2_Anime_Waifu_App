import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';

/// Agent Manager — Routes user intents to specialized AI agents.
///
/// Each agent has specific capabilities and tools. The manager
/// classifies user intent and delegates to the right agent, which
/// can execute actions and return results.
class AgentManager {
  AgentManager._();
  static final AgentManager instance = AgentManager._();

  final Map<String, O2Agent> _agents = {};
  bool _initialized = false;

  // ── Initialization ──────────────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    _agents['device'] = DeviceAgent();
    _agents['calendar'] = CalendarAgent();
    _agents['notification'] = NotificationAgent();
    _agents['planner'] = PlannerAgent();
    _agents['coding'] = CodingAgent();
    _agents['search'] = SearchAgent();

    for (final agent in _agents.values) {
      await agent.initialize();
    }

    AppLogger.info('AgentManager', 'Initialized ${_agents.length} agents');
  }

  // ── Intent Classification & Routing ─────────────────────────────────────

  /// Classify a user message and route to the best agent.
  /// Returns the agent response or null if no agent handled it.
  Future<AgentResponse?> processIntent(String userMessage) async {
    final intent = _classifyIntent(userMessage);

    if (intent == null) return null;

    final agent = _agents[intent.agentType];
    if (agent == null) return null;

    AppLogger.info(
      'AgentManager',
      'Routing to ${intent.agentType} (confidence: ${intent.confidence.toStringAsFixed(2)})',
    );

    try {
      final response = await agent.handle(intent);
      return response;
    } catch (e) {
      AppLogger.info('AgentManager', 'Agent ${intent.agentType} failed: $e');
      return null;
    }
  }

  /// Classify intent using pattern matching + LLM fallback.
  UserIntent? _classifyIntent(String message) {
    final lower = message.toLowerCase();
    if (_isConversationalQuery(lower)) return null;

    // ── Fast pattern matching (no LLM needed) ─────────────────────────
    // Device control
    if (_matchesAny(lower, [
      'open ',
      'launch ',
      'start ',
      'close ',
      'flashlight',
      'torch',
      'wifi',
      'bluetooth',
      'volume',
      'brightness',
      'battery',
      'call ',
      'dial ',
      'sms ',
      'text ',
      'clipboard',
      'copy',
      'paste',
      'alarm',
      'timer',
      'media',
      'play ',
      'pause ',
      'next track',
      'previous track',
    ])) {
      return UserIntent(
        agentType: 'device',
        action: _extractDeviceAction(lower),
        rawMessage: message,
        confidence: 0.85,
      );
    }

    // Calendar
    if (_matchesAny(lower, [
      'calendar',
      'event',
      'meeting',
      'schedule',
      'appointment',
      'deadline',
      'reminder',
      'today',
      'tomorrow',
      'this week',
    ])) {
      return UserIntent(
        agentType: 'calendar',
        action: _extractCalendarAction(lower),
        rawMessage: message,
        confidence: 0.80,
      );
    }

    // Notifications
    if (_matchesAny(lower, [
      'notification',
      'message came',
      'messages came',
      'what messages',
      'recent notifications',
      'summary of notif',
      'summarize notif',
    ])) {
      return UserIntent(
        agentType: 'notification',
        action: 'read',
        rawMessage: message,
        confidence: 0.85,
      );
    }

    // Planner
    if (_matchesAny(lower, [
      'plan',
      'task',
      'todo',
      'study',
      'routine',
      'remind me',
      'set a reminder',
      'add task',
      'daily plan',
      'weekly plan',
      'focus on ',
    ])) {
      return UserIntent(
        agentType: 'planner',
        action: _extractPlannerAction(lower),
        rawMessage: message,
        confidence: 0.75,
      );
    }

    // Coding
    if (_matchesAny(lower, [
      'leetcode',
      'code',
      'coding',
      'programming',
      'github',
      'git ',
      'commit',
      'push',
      'algorithm',
      'data structure',
      'dsa',
      'debug',
      'function',
      'class ',
    ])) {
      return UserIntent(
        agentType: 'coding',
        action: _extractCodingAction(lower),
        rawMessage: message,
        confidence: 0.70,
      );
    }

    // Search
    if (RegExp(
      r'^(?:please\s+)?(?:(?:can|could|would|will)\s+you\s+)?'
      r'(?:search|google|look\s+up|find\s+out|latest\s+news|news|today.s\s+news)\b',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return UserIntent(
        agentType: 'search',
        action: 'search',
        rawMessage: message,
        confidence: 0.65,
      );
    }

    return null;
  }

  bool _isConversationalQuery(String lower) {
    final explicitCommand = RegExp(
      r'^(?:(?:hey|ok|okay|please)\s+)*'
      r'(?:(?:can|could|would|will)\s+you\s+|i\s+(?:want|need)\s+you\s+to\s+)?'
      r'(?:please\s+)?'
      r'(?:open|launch|start|run|turn|switch|set|play|pause|stop|call|dial|navigate|remind|translate|send|search|google|check|mute|enable|disable|plan|add|create)\b',
      caseSensitive: false,
    ).hasMatch(lower);
    if (explicitCommand) return false;
    if (lower.contains('?')) return true;
    const starters = <String>[
      'who ',
      'what ',
      'where ',
      'when ',
      'why ',
      'how ',
      'is ',
      'are ',
      'do ',
      'does ',
      'did ',
      'can ',
      'could ',
      'would ',
      'will ',
      'should ',
      'tell me ',
      'explain ',
      'describe ',
    ];
    if (starters.any(lower.startsWith)) return true;
    return lower.contains(' call me ') ||
        lower.contains(' play with me') ||
        lower.contains('roleplay') ||
        lower.contains('your daddy') ||
        lower.contains('your mommy');
  }

  bool _matchesAny(String input, List<String> patterns) {
    return patterns.any((p) => input.contains(p));
  }

  String _extractDeviceAction(String lower) {
    if (lower.contains('open ') || lower.contains('launch ')) return 'open_app';
    if (lower.contains('flashlight') || lower.contains('torch'))
      return 'flashlight';
    if (lower.contains('wifi')) return 'wifi';
    if (lower.contains('bluetooth')) return 'bluetooth';
    if (lower.contains('volume')) return 'volume';
    if (lower.contains('brightness')) return 'brightness';
    if (lower.contains('battery')) return 'battery';
    if (lower.contains('call ') || lower.contains('dial ')) return 'call';
    if (lower.contains('sms') || lower.contains('text ')) return 'sms';
    if (lower.contains('alarm')) return 'alarm';
    if (lower.contains('clipboard') || lower.contains('copy'))
      return 'clipboard';
    if (lower.contains('play')) return 'media_play';
    if (lower.contains('pause')) return 'media_pause';
    return 'open_app';
  }

  String _extractCalendarAction(String lower) {
    if (lower.contains('add') ||
        lower.contains('create') ||
        lower.contains('new'))
      return 'add_event';
    if (lower.contains('today')) return 'today_events';
    if (lower.contains('tomorrow')) return 'tomorrow_events';
    return 'read_events';
  }

  String _extractPlannerAction(String lower) {
    if (lower.contains('add') ||
        lower.contains('create') ||
        lower.contains('new'))
      return 'add_task';
    if (lower.contains('today') || lower.contains('daily')) return 'daily_plan';
    if (lower.contains('weekly') || lower.contains('this week'))
      return 'weekly_plan';
    return 'read_tasks';
  }

  String _extractCodingAction(String lower) {
    if (lower.contains('leetcode') ||
        lower.contains('dsa') ||
        lower.contains('algorithm'))
      return 'study';
    if (lower.contains('github') || lower.contains('git')) return 'git';
    return 'general';
  }

  // ── Getters ─────────────────────────────────────────────────────────

  O2Agent? getAgent(String type) => _agents[type];
  List<String> get agentTypes => _agents.keys.toList();
}

// ═══════════════════════════════════════════════════════════════════════════
// Intent & Response Models
// ═══════════════════════════════════════════════════════════════════════════

class UserIntent {
  final String agentType;
  final String action;
  final String rawMessage;
  final double confidence;
  final Map<String, dynamic> parameters;

  const UserIntent({
    required this.agentType,
    required this.action,
    required this.rawMessage,
    this.confidence = 0.5,
    this.parameters = const {},
  });
}

class AgentResponse {
  final String text;
  final bool success;
  final Map<String, dynamic>? data;

  const AgentResponse({required this.text, this.success = true, this.data});
}

// ═══════════════════════════════════════════════════════════════════════════
// Base Agent
// ═══════════════════════════════════════════════════════════════════════════

abstract class O2Agent {
  final String name;
  final List<String> capabilities;

  O2Agent({required this.name, required this.capabilities});

  Future<void> initialize() async {}
  Future<void> dispose() async {}

  Future<AgentResponse> handle(UserIntent intent);
}

// ═══════════════════════════════════════════════════════════════════════════
// Device Agent
// ═══════════════════════════════════════════════════════════════════════════

class DeviceAgent extends O2Agent {
  DeviceAgent()
    : super(
        name: 'DeviceAgent',
        capabilities: [
          'open_app',
          'flashlight',
          'wifi',
          'bluetooth',
          'volume',
          'brightness',
          'battery',
          'call',
          'sms',
          'alarm',
          'clipboard',
          'media',
        ],
      );

  @override
  Future<AgentResponse> handle(UserIntent intent) async {
    // Device actions are dispatched via AndroidBridge from the caller.
    // This agent provides the classification and response formatting.
    switch (intent.action) {
      case 'battery':
        return const AgentResponse(
          text: 'Checking battery status...',
          data: {'action': 'BATTERY_STATUS'},
        );
      case 'flashlight':
        return const AgentResponse(
          text: 'Toggling flashlight...',
          data: {'action': 'FLASHLIGHT_TOGGLE'},
        );
      case 'wifi':
        return const AgentResponse(
          text: 'Checking WiFi status...',
          data: {'action': 'WIFI_CHECK'},
        );
      case 'volume':
        return const AgentResponse(
          text: 'Adjusting volume...',
          data: {'action': 'VOLUME_SET'},
        );
      case 'open_app':
        return AgentResponse(
          text: 'Opening app...',
          data: {'action': 'OPEN_APP', 'message': intent.rawMessage},
        );
      default:
        return AgentResponse(
          text: 'Processing device action: ${intent.action}',
          data: {'action': intent.action.toUpperCase()},
        );
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Calendar Agent
// ═══════════════════════════════════════════════════════════════════════════

class CalendarAgent extends O2Agent {
  CalendarAgent()
    : super(
        name: 'CalendarAgent',
        capabilities: [
          'read_events',
          'add_event',
          'today_events',
          'tomorrow_events',
          'upcoming',
        ],
      );

  @override
  Future<AgentResponse> handle(UserIntent intent) async {
    return AgentResponse(
      text: 'Processing calendar request: ${intent.action}',
      data: {'action': intent.action, 'message': intent.rawMessage},
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Notification Agent
// ═══════════════════════════════════════════════════════════════════════════

class NotificationAgent extends O2Agent {
  NotificationAgent()
    : super(
        name: 'NotificationAgent',
        capabilities: ['read', 'summarize', 'filter', 'reply'],
      );

  @override
  Future<AgentResponse> handle(UserIntent intent) async {
    return AgentResponse(
      text: 'Processing notifications...',
      data: {'action': 'READ_NOTIFICATIONS', 'message': intent.rawMessage},
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Planner Agent
// ═══════════════════════════════════════════════════════════════════════════

class PlannerAgent extends O2Agent {
  final List<Map<String, dynamic>> _tasks = [];

  PlannerAgent()
    : super(
        name: 'PlannerAgent',
        capabilities: [
          'add_task',
          'read_tasks',
          'daily_plan',
          'weekly_plan',
          'set_reminder',
        ],
      );

  @override
  Future<AgentResponse> handle(UserIntent intent) async {
    switch (intent.action) {
      case 'add_task':
        final task = {
          'text': intent.rawMessage,
          'createdAt': DateTime.now().toIso8601String(),
          'completed': false,
        };
        _tasks.add(task);
        return AgentResponse(
          text: 'Task added: "${intent.rawMessage}"',
          data: {'taskCount': _tasks.length},
        );
      case 'daily_plan':
        final pending = _tasks.where((t) => !(t['completed'] as bool)).toList();
        if (pending.isEmpty) {
          return const AgentResponse(text: 'No pending tasks for today! 🎉');
        }
        final list = pending
            .asMap()
            .entries
            .map((e) => '${e.key + 1}. ${e.value['text']}')
            .join('\n');
        return AgentResponse(text: 'Today\'s plan:\n$list');
      default:
        return AgentResponse(
          text: 'Processing planner request...',
          data: {'action': intent.action},
        );
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Coding Agent
// ═══════════════════════════════════════════════════════════════════════════

class CodingAgent extends O2Agent {
  CodingAgent()
    : super(
        name: 'CodingAgent',
        capabilities: ['study', 'git', 'general', 'leetcode'],
      );

  @override
  Future<AgentResponse> handle(UserIntent intent) async {
    return AgentResponse(
      text: 'Processing coding request: ${intent.action}',
      data: {'action': intent.action, 'message': intent.rawMessage},
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Search Agent
// ═══════════════════════════════════════════════════════════════════════════

class SearchAgent extends O2Agent {
  SearchAgent()
    : super(name: 'SearchAgent', capabilities: ['search', 'news', 'lookup']);

  @override
  Future<AgentResponse> handle(UserIntent intent) async {
    return AgentResponse(
      text: 'Searching for: ${intent.rawMessage}',
      data: {'action': 'WEB_SEARCH', 'query': intent.rawMessage},
    );
  }
}
