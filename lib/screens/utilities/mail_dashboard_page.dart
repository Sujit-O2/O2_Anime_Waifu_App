import 'package:anime_waifu/services/email/email_service.dart';
import 'package:anime_waifu/services/user_profile/user_profile_service.dart';
import 'package:flutter/material.dart';

class MailDashboardPage extends StatefulWidget {
  const MailDashboardPage({super.key});

  @override
  State<MailDashboardPage> createState() => _MailDashboardPageState();
}

class _MailDashboardPageState extends State<MailDashboardPage> {
  bool _sending = false;
  late final TextEditingController _receiverController;

  @override
  void initState() {
    super.initState();
    _receiverController = TextEditingController(
      text: UserProfileService.instance.assistantOwnerEmail,
    );
  }

  @override
  void dispose() {
    _receiverController.dispose();
    super.dispose();
  }

  Future<void> _sendTest() async {
    setState(() => _sending = true);
    final recipient = _receiverController.text.trim();
    final result = await EmailService.instance.sendTestMail(
      recipient: recipient.isEmpty ? null : recipient,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.success
            ? Colors.green.shade800
            : Colors.red.shade800,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = EmailService.instance;
    final stats = email.stats;
    final history = email.recentDeliveries;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mail Dashboard')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.alternate_email, color: scheme.primary),
                      const SizedBox(width: 8),
                      const Text(
                        'MAIL IDENTITY',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _IdentityRow(
                    icon: Icons.send_rounded,
                    label: 'Sender',
                    value: email.configuredSenderEmail,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 12),
                  _EditableIdentityRow(
                    icon: Icons.inbox_rounded,
                    label: 'Receiver',
                    controller: _receiverController,
                    color: Colors.cyanAccent,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  label: 'Attempts',
                  value: '${stats.attempts}',
                  icon: Icons.outbox_rounded,
                  color: Colors.blueAccent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Metric(
                  label: 'Sent',
                  value: '${stats.sent}',
                  icon: Icons.mark_email_read_rounded,
                  color: Colors.greenAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  label: 'Failed',
                  value: '${stats.failed}',
                  icon: Icons.error_outline_rounded,
                  color: Colors.redAccent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Metric(
                  label: 'Queued',
                  value: '${stats.queued}',
                  icon: Icons.schedule_rounded,
                  color: Colors.orangeAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _SuccessCard(
            percent: (stats.successRate * 100).toStringAsFixed(0),
            lastSuccessAt: stats.lastSuccessAt,
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _sending ? null : _sendTest,
            icon: _sending
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded),
            label: const Text(
              'Send test email',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (stats.lastError.isNotEmpty) ...[
            const SizedBox(height: 10),
            _ErrorCard(message: stats.lastError),
          ],
          const SizedBox(height: 22),
          Row(
            children: [
              const Text(
                'RECENT MAIL',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              Text(
                '${history.length}',
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (history.isEmpty)
            const _EmptyMail()
          else
            ...history.map(
              (item) => _MailTile(
                item: item,
                time: _time(item.at),
              ),
            ),
        ],
      ),
    );
  }

  static String _time(DateTime time) =>
      '${time.day}/${time.month} ${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';
}

class _EditableIdentityRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final TextEditingController controller;
  final Color color;

  const _EditableIdentityRow({
    required this.icon,
    required this.label,
    required this.controller,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
              const SizedBox(height: 2),
              TextField(
                controller: controller,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                decoration: const InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IdentityRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _IdentityRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value.isEmpty ? 'Not set' : value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _Metric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuccessCard extends StatelessWidget {
  final String percent;
  final DateTime? lastSuccessAt;

  const _SuccessCard({required this.percent, this.lastSuccessAt});

  @override
  Widget build(BuildContext context) {
    final value = (int.tryParse(percent) ?? 0).clamp(0, 100);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.trending_up_rounded, size: 18),
                const SizedBox(width: 8),
                const Text(
                  'SUCCESS RATE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const Spacer(),
                Text(
                  '$percent%',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: value / 100,
                minHeight: 8,
              ),
            ),
            if (lastSuccessAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Last success: ${lastSuccessAt!.day}/${lastSuccessAt!.month} '
                '${lastSuccessAt!.hour.toString().padLeft(2, '0')}:'
                '${lastSuccessAt!.minute.toString().padLeft(2, '0')}',
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;

  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _MailTile extends StatelessWidget {
  final EmailDeliveryRecord item;
  final String time;

  const _MailTile({required this.item, required this.time});

  @override
  Widget build(BuildContext context) {
    final status = item.success
        ? 'Sent'
        : item.queued
        ? 'Queued'
        : 'Failed';
    final color = item.success
        ? Colors.green
        : item.queued
        ? Colors.orange
        : Colors.red;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.16),
          child: Icon(
            item.success ? Icons.mark_email_read : Icons.mail_outline,
            color: color,
            size: 20,
          ),
        ),
        title: Text(
          item.subject,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              '${item.from.isEmpty ? 'Sender not set' : item.from} → '
              '${item.to.isEmpty ? 'Receiver not set' : item.to}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${item.provider?.name ?? 'local'} · $time',
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
        trailing: Chip(
          label: Text(status),
          visualDensity: VisualDensity.compact,
        ),
        onTap: () => showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(status),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('From: ${item.from.isEmpty ? 'Not set' : item.from}'),
                Text('To: ${item.to}'),
                Text('Subject: ${item.subject}'),
                const SizedBox(height: 8),
                Text(item.message),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyMail extends StatelessWidget {
  const _EmptyMail();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.mark_email_unread_outlined,
              size: 32,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 8),
            const Text('No mail sent yet'),
          ],
        ),
      ),
    );
  }
}
