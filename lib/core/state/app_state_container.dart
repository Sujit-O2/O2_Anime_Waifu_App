/// C8 — App State Container & Separation of App State from UI Rendering Logic.
///
/// Provides a unified, decoupled architecture that isolates core application
/// state management from UI rendering trees. UI components declare how to
/// render for a given [AppState] snapshot and dispatch intents/actions to
/// the [AppStateController], rather than directly coupling to multiple low-level
/// services, asynchronous initializers, or ad-hoc providers.
///
/// Features:
/// * [AppState]: Immutable application state snapshot with fine-grained equality.
/// * [AppStateController]: Safe controller extending [SafeChangeNotifier] (AL21).
/// * [AppStateContainer]: InheritedModel-backed container with O(aspect) rebuilds.
/// * [AppStateBuilder]: Builder widget reacting to full state or specific aspects.
/// * [AppStateSelector]: Fine-grained selector preventing unnecessary subtree rebuilds.
/// * [AppStateListener]: Side-effect executor (dialogs, toasts, analytics, routing).
/// * [AppStateView]: Clean state-branching presenter integrating with [AppStateWidgets] (AL5).
/// * [AppStateContextExtension]: Convenient context extensions for clean UI code.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:anime_waifu/core/state/state_management_guide.dart';
import 'package:anime_waifu/core/widgets/app_state_factory.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// Lifecycle and operational phases for [AppState].
enum AppStatePhase {
  /// Initial uninitialized state before bootstrap has commenced.
  initial,

  /// App or module is loading / initializing resources.
  loading,

  /// App is ready and operating normally.
  ready,

  /// App or module has encountered a blocking error.
  error,

  /// App is in maintenance or restricted access mode.
  maintenance,
}

/// Slices of [AppState] for selective widget rebuilds via [InheritedModel].
enum AppStateAspect {
  /// Overall operational phase ([AppStatePhase]).
  phase,

  /// Network connectivity status ([AppState.isOnline]).
  connectivity,

  /// Authentication status ([AppState.isAuthenticated]).
  auth,

  /// Active persona identifier ([AppState.activePersonaId]).
  persona,

  /// Application theme mode ([AppState.themeMode]).
  theme,

  /// Active application locale ([AppState.locale]).
  locale,

  /// Error message and details ([AppState.errorMessage], [AppState.errorDetails]).
  error,

  /// Custom metadata and dynamic state attributes ([AppState.extra]).
  extra,
}

/// Immutable snapshot representing top-level application state.
@immutable
class AppState {
  /// The operational phase of the application.
  final AppStatePhase phase;

  /// Whether network connectivity is active.
  final bool isOnline;

  /// Whether the user has an active authenticated session.
  final bool isAuthenticated;

  /// Currently selected persona or companion ID.
  final String? activePersonaId;

  /// Active theme mode.
  final ThemeMode themeMode;

  /// Active user locale, if explicitly configured.
  final Locale? locale;

  /// Human-readable error message when in [AppStatePhase.error] or warning state.
  final String? errorMessage;

  /// Underlying error or exception object for diagnostic purposes.
  final Object? errorDetails;

  /// Extensible key-value store for feature-specific state flags.
  final Map<String, dynamic> extra;

  /// Default constructor for [AppState].
  const AppState({
    this.phase = AppStatePhase.initial,
    this.isOnline = true,
    this.isAuthenticated = false,
    this.activePersonaId,
    this.themeMode = ThemeMode.system,
    this.locale,
    this.errorMessage,
    this.errorDetails,
    this.extra = const <String, dynamic>{},
  });

  /// Canonical initial uninitialized state.
  const AppState.initial()
      : phase = AppStatePhase.initial,
        isOnline = true,
        isAuthenticated = false,
        activePersonaId = null,
        themeMode = ThemeMode.system,
        locale = null,
        errorMessage = null,
        errorDetails = null,
        extra = const <String, dynamic>{};

  /// Whether the state is in the initial phase.
  bool get isInitial => phase == AppStatePhase.initial;

  /// Whether the state is actively loading or initializing.
  bool get isLoading => phase == AppStatePhase.loading;

  /// Whether the state is ready for user interaction.
  bool get isReady => phase == AppStatePhase.ready;

  /// Whether the state has encountered an error.
  bool get isError => phase == AppStatePhase.error;

  /// Whether the state is in maintenance mode.
  bool get isMaintenance => phase == AppStatePhase.maintenance;

  /// Whether any error message or details are attached.
  bool get hasError => errorMessage != null || errorDetails != null;

  /// Retrieves an attribute from the [extra] map with typed casting.
  T? getExtra<T>(String key) {
    final value = extra[key];
    if (value is T) return value;
    return null;
  }

  /// Creates a copy of this [AppState] with specific fields updated.
  AppState copyWith({
    AppStatePhase? phase,
    bool? isOnline,
    bool? isAuthenticated,
    String? activePersonaId,
    bool clearActivePersona = false,
    ThemeMode? themeMode,
    Locale? locale,
    bool clearLocale = false,
    String? errorMessage,
    bool clearError = false,
    Object? errorDetails,
    Map<String, dynamic>? extra,
  }) {
    return AppState(
      phase: phase ?? this.phase,
      isOnline: isOnline ?? this.isOnline,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      activePersonaId: clearActivePersona
          ? null
          : (activePersonaId ?? this.activePersonaId),
      themeMode: themeMode ?? this.themeMode,
      locale: clearLocale ? null : (locale ?? this.locale),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      errorDetails: clearError ? null : (errorDetails ?? this.errorDetails),
      extra: extra ?? this.extra,
    );
  }

  /// Creates a copy of this [AppState] with an added or updated extra entry.
  AppState setExtra(String key, dynamic value) {
    final updated = Map<String, dynamic>.from(extra);
    updated[key] = value;
    return copyWith(extra: updated);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AppState) return false;
    return other.phase == phase &&
        other.isOnline == isOnline &&
        other.isAuthenticated == isAuthenticated &&
        other.activePersonaId == activePersonaId &&
        other.themeMode == themeMode &&
        other.locale == locale &&
        other.errorMessage == errorMessage &&
        other.errorDetails == errorDetails &&
        mapEquals(other.extra, extra);
  }

  @override
  int get hashCode => Object.hash(
        phase,
        isOnline,
        isAuthenticated,
        activePersonaId,
        themeMode,
        locale,
        errorMessage,
        errorDetails,
        Object.hashAll(extra.entries),
      );

  @override
  String toString() =>
      'AppState(phase: $phase, online: $isOnline, auth: $isAuthenticated, '
      'persona: $activePersonaId, theme: $themeMode, error: $errorMessage)';
}

/// State controller that manages and mutates [AppState] safely (AL21).
///
/// Decouples business logic, synchronization, and updates from UI widgets.
class AppStateController extends SafeChangeNotifier {
  AppState _state;

  /// Creates a controller with an optional [initialState].
  AppStateController({AppState? initialState})
      : _state = initialState ?? const AppState.initial();

  /// Current immutable snapshot of the application state.
  AppState get state => _state;

  /// Atomically updates state through a transformer function.
  void updateState(AppState Function(AppState current) updater) {
    if (isDisposed) return;
    final newState = updater(_state);
    if (newState != _state) {
      _state = newState;
      _logStateTransition('updateState', _state);
      notifyListeners();
    }
  }

  /// Sets the operational phase of the application.
  void setPhase(AppStatePhase phase) {
    if (isDisposed || _state.phase == phase) return;
    _state = _state.copyWith(phase: phase);
    _logStateTransition('setPhase($phase)', _state);
    notifyListeners();
  }

  /// Updates network connectivity status.
  void setOnline(bool isOnline) {
    if (isDisposed || _state.isOnline == isOnline) return;
    _state = _state.copyWith(isOnline: isOnline);
    _logStateTransition('setOnline($isOnline)', _state);
    notifyListeners();
  }

  /// Updates authenticated session state.
  void setAuthenticated(bool isAuthenticated) {
    if (isDisposed || _state.isAuthenticated == isAuthenticated) return;
    _state = _state.copyWith(isAuthenticated: isAuthenticated);
    _logStateTransition('setAuthenticated($isAuthenticated)', _state);
    notifyListeners();
  }

  /// Updates the active persona identifier.
  void setActivePersona(String? personaId) {
    if (isDisposed || _state.activePersonaId == personaId) return;
    _state = _state.copyWith(
      activePersonaId: personaId,
      clearActivePersona: personaId == null,
    );
    _logStateTransition('setActivePersona($personaId)', _state);
    notifyListeners();
  }

  /// Updates the active theme mode.
  void setThemeMode(ThemeMode themeMode) {
    if (isDisposed || _state.themeMode == themeMode) return;
    _state = _state.copyWith(themeMode: themeMode);
    _logStateTransition('setThemeMode($themeMode)', _state);
    notifyListeners();
  }

  /// Updates the active application locale.
  void setLocale(Locale? locale) {
    if (isDisposed || _state.locale == locale) return;
    _state = _state.copyWith(
      locale: locale,
      clearLocale: locale == null,
    );
    _logStateTransition('setLocale($locale)', _state);
    notifyListeners();
  }

  /// Sets an error message and optional diagnostic details.
  void setError(String? message, [Object? details]) {
    if (isDisposed) return;
    _state = _state.copyWith(
      phase: message != null ? AppStatePhase.error : _state.phase,
      errorMessage: message,
      errorDetails: details,
      clearError: message == null && details == null,
    );
    _logStateTransition('setError($message)', _state);
    notifyListeners();
  }

  /// Clears any existing error and restores [AppStatePhase.ready] if needed.
  void clearError({AppStatePhase restoredPhase = AppStatePhase.ready}) {
    if (isDisposed || !_state.hasError) return;
    _state = _state.copyWith(
      phase: _state.isError ? restoredPhase : _state.phase,
      clearError: true,
    );
    _logStateTransition('clearError', _state);
    notifyListeners();
  }

  /// Sets or updates a custom key-value pair in [AppState.extra].
  void setExtra(String key, dynamic value) {
    if (isDisposed) return;
    final updated = Map<String, dynamic>.from(_state.extra);
    updated[key] = value;
    _state = _state.copyWith(extra: updated);
    _logStateTransition('setExtra($key)', _state);
    notifyListeners();
  }

  /// Resets state back to initial or a provided [newState].
  void reset([AppState? newState]) {
    if (isDisposed) return;
    _state = newState ?? const AppState.initial();
    _logStateTransition('reset', _state);
    notifyListeners();
  }

  void _logStateTransition(String action, AppState nextState) {
    assert(() {
      AppLogger.debug('AppState', '$action -> ${nextState.phase}');
      return true;
    }());
  }
}

/// InheritedModel-based widget hosting the [AppStateController].
///
/// Injects application state into the widget tree and enables selective,
/// aspect-based rebuilds so subtrees only rebuild when their observed slice changes.
class AppStateContainer extends StatefulWidget {
  /// Optional external controller. If omitted, [AppStateContainer] creates
  /// and automatically disposes its own [AppStateController].
  final AppStateController? controller;

  /// Initial state if controller is created internally.
  final AppState? initialState;

  /// The subtree below the container.
  final Widget child;

  /// Creates an [AppStateContainer].
  const AppStateContainer({
    super.key,
    this.controller,
    this.initialState,
    required this.child,
  });

  /// Reads the [AppStateController] and registers an aspect dependency.
  static AppStateController of(BuildContext context, {AppStateAspect? aspect}) {
    final scope = InheritedModel.inheritFrom<_AppStateScope>(
      context,
      aspect: aspect,
    );
    if (scope == null) {
      throw StateError(
        'No AppStateContainer found in context. Ensure AppStateContainer wraps your widget tree.',
      );
    }
    return scope.controller;
  }

  /// Reads the [AppStateController] and registers an aspect dependency, returning null if missing.
  static AppStateController? maybeOf(BuildContext context,
      {AppStateAspect? aspect}) {
    final scope = InheritedModel.inheritFrom<_AppStateScope>(
      context,
      aspect: aspect,
    );
    return scope?.controller;
  }

  /// Reads the [AppStateController] WITHOUT registering a rebuild dependency.
  static AppStateController read(BuildContext context) {
    final scope =
        context.getInheritedWidgetOfExactType<_AppStateScope>();
    if (scope == null) {
      throw StateError(
        'No AppStateContainer found in context. Ensure AppStateContainer wraps your widget tree.',
      );
    }
    return scope.controller;
  }

  /// Watches and returns the full [AppState] snapshot (rebuilds on all state changes).
  static AppState watch(BuildContext context) {
    final scope = InheritedModel.inheritFrom<_AppStateScope>(context);
    if (scope == null) {
      throw StateError(
        'No AppStateContainer found in context. Ensure AppStateContainer wraps your widget tree.',
      );
    }
    return scope.state;
  }

  /// Watches only a specific [AppStateAspect], rebuilding only when that slice changes.
  static AppState aspectOf(BuildContext context, AppStateAspect aspect) {
    final scope = InheritedModel.inheritFrom<_AppStateScope>(
      context,
      aspect: aspect,
    );
    if (scope == null) {
      throw StateError(
        'No AppStateContainer found in context. Ensure AppStateContainer wraps your widget tree.',
      );
    }
    return scope.state;
  }

  /// Selects a specific value [R] from [AppState]. Rebuilds only when [R] changes.
  static R select<R>(BuildContext context, R Function(AppState state) selector) {
    final scope = InheritedModel.inheritFrom<_AppStateScope>(context);
    if (scope == null) {
      throw StateError(
        'No AppStateContainer found in context. Ensure AppStateContainer wraps your widget tree.',
      );
    }
    return selector(scope.state);
  }

  @override
  State<AppStateContainer> createState() => _AppStateContainerState();
}

class _AppStateContainerState extends State<AppStateContainer> {
  late AppStateController _controller;
  bool _ownsController = false;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  void _initController() {
    final ctrl = widget.controller;
    if (ctrl != null) {
      _controller = ctrl;
      _ownsController = false;
    } else {
      _controller = AppStateController(initialState: widget.initialState);
      _ownsController = true;
    }
    _controller.addListener(_onStateChanged);
  }

  void _onStateChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant AppStateContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?.removeListener(_onStateChanged);
      if (_ownsController) {
        _controller.dispose();
      }
      _initController();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onStateChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _AppStateScope(
      state: _controller.state,
      controller: _controller,
      child: widget.child,
    );
  }
}

class _AppStateScope extends InheritedModel<AppStateAspect> {
  final AppState state;
  final AppStateController controller;

  const _AppStateScope({
    required this.state,
    required this.controller,
    required super.child,
  });

  @override
  bool updateShouldNotify(_AppStateScope oldWidget) {
    return state != oldWidget.state;
  }

  @override
  bool updateShouldNotifyDependent(
    _AppStateScope oldWidget,
    Set<AppStateAspect> dependencies,
  ) {
    for (final aspect in dependencies) {
      switch (aspect) {
        case AppStateAspect.phase:
          if (state.phase != oldWidget.state.phase) return true;
        case AppStateAspect.connectivity:
          if (state.isOnline != oldWidget.state.isOnline) return true;
        case AppStateAspect.auth:
          if (state.isAuthenticated != oldWidget.state.isAuthenticated) {
            return true;
          }
        case AppStateAspect.persona:
          if (state.activePersonaId != oldWidget.state.activePersonaId) {
            return true;
          }
        case AppStateAspect.theme:
          if (state.themeMode != oldWidget.state.themeMode) return true;
        case AppStateAspect.locale:
          if (state.locale != oldWidget.state.locale) return true;
        case AppStateAspect.error:
          if (state.errorMessage != oldWidget.state.errorMessage ||
              state.errorDetails != oldWidget.state.errorDetails) {
            return true;
          }
        case AppStateAspect.extra:
          if (!mapEquals(state.extra, oldWidget.state.extra)) return true;
      }
    }
    return false;
  }
}

/// Builds UI in response to state changes with optional aspect scoping.
class AppStateBuilder extends StatelessWidget {
  /// Builder callback that receives the current [AppState] and optional child.
  final Widget Function(BuildContext context, AppState state, Widget? child)
      builder;

  /// Specific aspect to observe. If null, observes the whole state.
  final AppStateAspect? aspect;

  /// Optional cached child widget.
  final Widget? child;

  /// Creates an [AppStateBuilder].
  const AppStateBuilder({
    super.key,
    required this.builder,
    this.aspect,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final asp = aspect;
    final state = asp != null
        ? AppStateContainer.aspectOf(context, asp)
        : AppStateContainer.watch(context);
    return builder(context, state, child);
  }
}

/// Selector widget that extracts a slice [T] from [AppState] and only rebuilds
/// when the extracted value changes (AL9 policy).
class AppStateSelector<T> extends StatefulWidget {
  /// Extracts the desired slice from [AppState].
  final T Function(AppState state) selector;

  /// Builds the widget tree using the selected value.
  final Widget Function(BuildContext context, T value, Widget? child) builder;

  /// Optional custom equality test. Defaults to `==`.
  final bool Function(T previous, T current)? shouldRebuild;

  /// Optional cached child widget.
  final Widget? child;

  /// Creates an [AppStateSelector].
  const AppStateSelector({
    super.key,
    required this.selector,
    required this.builder,
    this.shouldRebuild,
    this.child,
  });

  @override
  State<AppStateSelector<T>> createState() => _AppStateSelectorState<T>();
}

class _AppStateSelectorState<T> extends State<AppStateSelector<T>> {
  AppStateController? _controller;
  late T _value;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = AppStateContainer.read(context);
    if (_controller != controller) {
      _controller?.removeListener(_onControllerChanged);
      _controller = controller;
      _controller?.addListener(_onControllerChanged);
      _value = widget.selector(controller.state);
    }
  }

  void _onControllerChanged() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    final newValue = widget.selector(controller.state);
    final shouldRebuild = widget.shouldRebuild;
    final shouldUpdate = shouldRebuild != null
        ? shouldRebuild(_value, newValue)
        : _value != newValue;

    if (shouldUpdate) {
      setState(() {
        _value = newValue;
      });
    }
  }

  @override
  void didUpdateWidget(covariant AppStateSelector<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final ctrl = _controller;
    if (ctrl != null) {
      final newValue = widget.selector(ctrl.state);
      if (newValue != _value) {
        _value = newValue;
      }
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onControllerChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _value, widget.child);
  }
}

/// Executes side effects (snackbars, navigation, logging) in response to state transitions.
///
/// Separates imperative side effects from declarative UI rendering trees.
class AppStateListener extends StatefulWidget {
  /// Invoked when state changes satisfy [listenWhen].
  final void Function(BuildContext context, AppState state) listener;

  /// Condition to decide if [listener] should run. Defaults to running on all transitions.
  final bool Function(AppState previous, AppState current)? listenWhen;

  /// The child widget.
  final Widget child;

  /// Creates an [AppStateListener].
  const AppStateListener({
    super.key,
    required this.listener,
    this.listenWhen,
    required this.child,
  });

  @override
  State<AppStateListener> createState() => _AppStateListenerState();
}

class _AppStateListenerState extends State<AppStateListener> {
  AppStateController? _controller;
  AppState? _previousState;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = AppStateContainer.read(context);
    if (_controller != controller) {
      _controller?.removeListener(_onControllerChanged);
      _controller = controller;
      _controller?.addListener(_onControllerChanged);
      _previousState = controller.state;
    }
  }

  void _onControllerChanged() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    final currentState = controller.state;
    final previous = _previousState ?? currentState;

    final shouldTrigger =
        widget.listenWhen?.call(previous, currentState) ?? true;
    _previousState = currentState;

    if (shouldTrigger) {
      widget.listener(context, currentState);
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onControllerChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

/// High-level presentation widget that separates state-branching logic
/// (loading, error, empty, maintenance) from content rendering.
///
/// Integrates with [AppStateWidgets] (AL5) for unified error/loading presentations.
class AppStateView extends StatelessWidget {
  /// Main content builder rendered when [AppState.phase] is [AppStatePhase.ready].
  final Widget Function(BuildContext context, AppState state) builder;

  /// Custom loading widget builder. Defaults to [AppStateWidgets.loading].
  final Widget Function(BuildContext context)? loadingBuilder;

  /// Custom error widget builder. Defaults to [AppStateWidgets.error].
  final Widget Function(BuildContext context, String message, VoidCallback? onRetry)?
      errorBuilder;

  /// Custom initial widget builder. Defaults to [loadingBuilder].
  final Widget Function(BuildContext context)? initialBuilder;

  /// Custom maintenance widget builder.
  final Widget Function(BuildContext context)? maintenanceBuilder;

  /// Callback executed when user taps retry on standard error views.
  final VoidCallback? onRetry;

  /// Creates an [AppStateView].
  const AppStateView({
    super.key,
    required this.builder,
    this.loadingBuilder,
    this.errorBuilder,
    this.initialBuilder,
    this.maintenanceBuilder,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final state = AppStateContainer.aspectOf(context, AppStateAspect.phase);

    switch (state.phase) {
      case AppStatePhase.initial:
        if (initialBuilder != null) return initialBuilder!(context);
        return loadingBuilder?.call(context) ?? AppStateWidgets.loading();

      case AppStatePhase.loading:
        return loadingBuilder?.call(context) ?? AppStateWidgets.loading();

      case AppStatePhase.error:
        final msg = state.errorMessage ?? 'An unexpected error occurred.';
        if (errorBuilder case final eb?) {
          return eb(context, msg, onRetry);
        }
        return AppStateWidgets.error(
          message: msg,
          onRetry: onRetry,
        );

      case AppStatePhase.maintenance:
        if (maintenanceBuilder case final mb?) {
          return mb(context);
        }
        return AppStateWidgets.empty(
          message: 'System is under maintenance. Please check back shortly.',
          icon: Icons.build_circle_outlined,
        );

      case AppStatePhase.ready:
        return builder(context, state);
    }
  }
}

/// Convenience extensions on [BuildContext] for ergonomic state access.
extension AppStateContextExtension on BuildContext {
  /// Watches the complete [AppState], rebuilding on any state change.
  AppState get appState => AppStateContainer.watch(this);

  /// Reads the [AppStateController] without registering a rebuild dependency.
  AppStateController get appController => AppStateContainer.read(this);

  /// Watches a specific [AppStateAspect], rebuilding only when that slice changes.
  AppState watchAppStateAspect(AppStateAspect aspect) =>
      AppStateContainer.aspectOf(this, aspect);

  /// Selects a specific value [R] from [AppState], rebuilding only when the value changes.
  R selectAppState<R>(R Function(AppState state) selector) =>
      AppStateContainer.select(this, selector);
}
