import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class LinuxShellPage extends StatefulWidget {
  const LinuxShellPage({super.key});

  @override
  State<LinuxShellPage> createState() => _LinuxShellPageState();
}

class _LinuxShellPageState extends State<LinuxShellPage> {
  static const _termuxChannel = MethodChannel('anime_waifu/assistant_mode');
  static const _termuxPackageUrl = 'https://f-droid.org/packages/com.termux/';

  final _commandController = TextEditingController(text: '');
  bool _keyboardVisible = true;
  String _consoleMessage = 'Install Termux to start a Linux userland.';

  static const _distros = <_LinuxDistro>[
    _LinuxDistro(
      name: 'Ubuntu',
      release: '24.04 LTS',
      icon: Icons.circle,
      color: Color(0xFFE95420),
      command: 'proot-distro install ubuntu:24.04 --name ubuntu',
      loginCommand: 'proot-distro login ubuntu',
    ),
    _LinuxDistro(
      name: 'Fedora',
      release: 'Latest image',
      icon: Icons.all_inclusive_rounded,
      color: Color(0xFF51A2DA),
      command: 'proot-distro install fedora:latest --name fedora',
      loginCommand: 'proot-distro login fedora',
    ),
    _LinuxDistro(
      name: 'Kali Linux',
      release: 'Kali Rolling',
      icon: Icons.security_rounded,
      color: Color(0xFF557C94),
      command: 'proot-distro install kalilinux/kali-rolling:latest --name kali',
      loginCommand: 'proot-distro login kali',
    ),
  ];

  static const _keyboardRows = <List<String>>[
    ['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'],
    ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l'],
    ['z', 'x', 'c', 'v', 'b', 'n', 'm', '-', '_'],
    ['/', ':', '.', '@', '1', '2', '3', '4', '5', '6', '7', '8', '9', '0'],
  ];

  @override
  void dispose() {
    _commandController.dispose();
    super.dispose();
  }

  void _insert(String value) {
    final text = _commandController.text;
    final selection = _commandController.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final updated = text.replaceRange(start, end, value);
    _commandController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + value.length),
    );
  }

  void _backspace() {
    final text = _commandController.text;
    final selection = _commandController.selection;
    if (selection.isValid && !selection.isCollapsed) {
      _insert('');
    } else if (text.isNotEmpty) {
      final caret = selection.isValid ? selection.start : text.length;
      if (caret > 0) {
        _commandController.value = TextEditingValue(
          text: text.replaceRange(caret - 1, caret, ''),
          selection: TextSelection.collapsed(offset: caret - 1),
        );
      }
    }
  }

  void _clearCommand() {
    _commandController.clear();
    _commandController.selection = const TextSelection.collapsed(offset: 0);
  }

  void _setCommand(String command) {
    setState(() {
      _commandController.text = command;
      _commandController.selection = TextSelection.collapsed(
        offset: command.length,
      );
      _consoleMessage = 'Command loaded · review, then send to Termux';
      _keyboardVisible = false;
    });
  }

  Future<void> _sendToTermux() async {
    final command = _commandController.text.trim();
    if (command.isEmpty) {
      _toast('Enter or choose a command first');
      return;
    }
    await Clipboard.setData(ClipboardData(text: command));
    try {
      final opened = await _termuxChannel.invokeMethod<bool>(
        'openAppByPackage',
        {'package': 'com.termux'},
      );
      if (opened == true) {
        if (!mounted) return;
        setState(() {
          _consoleMessage = 'Command copied · paste it in Termux to run';
        });
        _toast('Copied. Paste in Termux to run the command.');
        return;
      }
    } on MissingPluginException {
      // This screen can be opened on desktop builds too.
    } on PlatformException {
      // Non-Android and devices without Termux use the install guide below.
    }
    if (!mounted) return;
    setState(() => _consoleMessage = 'Termux is not installed yet');
    _toast('Install Termux first, then return here.');
  }

  Future<void> _openTermuxDownload() async {
    final uri = Uri.parse(_termuxPackageUrl);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      _toast('Could not open the Termux download page.');
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return Scaffold(
      backgroundColor: const Color(0xFF080B10),
      appBar: AppBar(
        title: Text(
          'Linux Shell',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w800),
        ),
        backgroundColor: const Color(0xFF080B10),
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                children: [
                  _buildConsole(accent),
                  const SizedBox(height: 14),
                  _buildSetupCard(accent),
                  const SizedBox(height: 10),
                  Text(
                    'CHOOSE A DISTRO',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._distros.map(_buildDistroCard),
                  const SizedBox(height: 10),
                  _buildLimitationsCard(),
                ],
              ),
            ),
            _buildKeyboard(accent),
          ],
        ),
      ),
    );
  }

  Widget _buildConsole(Color accent) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF101820),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.07),
            blurRadius: 24,
            spreadRadius: -8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.terminal_rounded, color: Color(0xFF65E6A6)),
              const SizedBox(width: 9),
              Text(
                'LINUX USERLAND • PROOT',
                style: GoogleFonts.robotoMono(
                  color: const Color(0xFF65E6A6),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const Spacer(),
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFF65E6A6),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'TERMUX REQUIRED',
                style: GoogleFonts.robotoMono(
                  color: Colors.white54,
                  fontSize: 9,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            _consoleMessage,
            style: GoogleFonts.robotoMono(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '\$ ',
                style: GoogleFonts.robotoMono(
                  color: const Color(0xFF65E6A6),
                  fontWeight: FontWeight.w800,
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _commandController,
                  readOnly: true,
                  showCursor: true,
                  onTap: () => setState(() => _keyboardVisible = true),
                  style: GoogleFonts.robotoMono(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: 'tap keys below to enter a command',
                    hintStyle: GoogleFonts.robotoMono(
                      color: Colors.white.withValues(alpha: 0.32),
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _openTermuxDownload,
                  icon: const Icon(Icons.download_rounded, size: 17),
                  label: const Text('Get Termux'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _sendToTermux,
                  icon: const Icon(Icons.north_east_rounded, size: 17),
                  label: const Text('Open Termux'),
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSetupCard(Color accent) {
    return _Panel(
      child: Row(
        children: [
          Icon(Icons.tips_and_updates_outlined, color: accent),
          const SizedBox(width: 11),
          const Expanded(
            child: Text(
              'First, install Termux. Then install the distro manager with this command:',
              style: TextStyle(color: Colors.white70, height: 1.35),
            ),
          ),
          IconButton(
            tooltip: 'Copy setup command',
            onPressed: () => _setCommand('pkg install proot-distro -y'),
            icon: const Icon(Icons.copy_rounded, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildDistroCard(_LinuxDistro distro) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF111720),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: distro.color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: distro.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(distro.icon, color: distro.color, size: 22),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      distro.name,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      distro.release,
                      style: GoogleFonts.outfit(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Load install command',
                onPressed: () => _setCommand(distro.command),
                icon: Icon(Icons.content_copy_rounded, color: distro.color),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              distro.command,
              style: GoogleFonts.robotoMono(
                color: Colors.white.withValues(alpha: 0.68),
                fontSize: 10,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _setCommand(distro.loginCommand),
              icon: const Icon(Icons.login_rounded, size: 16),
              label: Text('Load ${distro.name} login command'),
              style: TextButton.styleFrom(foregroundColor: distro.color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLimitationsCard() {
    return const _Panel(
      child: Text(
        'These are rootless userlands running through PRoot. They do not include a separate Linux kernel or real root access, and some system services and low-level tools will not work.',
        style: TextStyle(color: Colors.white60, height: 1.4, fontSize: 12),
      ),
    );
  }

  Widget _buildKeyboard(Color accent) {
    return AnimatedCrossFade(
      duration: const Duration(milliseconds: 180),
      crossFadeState: _keyboardVisible
          ? CrossFadeState.showSecond
          : CrossFadeState.showFirst,
      firstChild: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => setState(() => _keyboardVisible = true),
            icon: const Icon(Icons.keyboard_alt_outlined),
            label: const Text('Show Linux keyboard'),
            style: OutlinedButton.styleFrom(foregroundColor: accent),
          ),
        ),
      ),
      secondChild: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(7, 8, 7, 10),
        decoration: const BoxDecoration(
          color: Color(0xFF171D27),
          border: Border(top: BorderSide(color: Color(0xFF2A3442))),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final row in _keyboardRows)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: row.map((key) => _key(key, accent)).toList(),
                ),
              ),
            Row(
              children: [
                _key('Clear', accent, onPressed: _clearCommand, flex: 2),
                _key('Tab', accent, onPressed: () => _insert('\t'), flex: 2),
                _key('Space', accent, onPressed: () => _insert(' '), flex: 5),
                _key('⌫', accent, onPressed: _backspace, flex: 2),
                _key('↵', accent, onPressed: _sendToTermux, flex: 2),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() => _keyboardVisible = false),
                child: const Text('Hide keyboard'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _key(
    String value,
    Color accent, {
    VoidCallback? onPressed,
    int flex = 1,
  }) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: SizedBox(
          height: 37,
          child: Material(
            color: const Color(0xFF242D39),
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onPressed ?? () => _insert(value),
              child: Center(
                child: Text(
                  value,
                  style: GoogleFonts.robotoMono(
                    color: value == '↵' ? accent : Colors.white,
                    fontSize: value.length > 1 ? 10 : 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LinuxDistro {
  final String name;
  final String release;
  final IconData icon;
  final Color color;
  final String command;
  final String loginCommand;

  const _LinuxDistro({
    required this.name,
    required this.release,
    required this.icon,
    required this.color,
    required this.command,
    required this.loginCommand,
  });
}

class _Panel extends StatelessWidget {
  final Widget child;

  const _Panel({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFF111720),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: LauncherColors.secondary.withValues(alpha: 0.16),
      ),
    ),
    child: child,
  );
}
