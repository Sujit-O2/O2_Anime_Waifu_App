import 'package:flutter/material.dart';
import 'package:anime_waifu/services/memory_context/pinboard_service.dart';
import 'package:anime_waifu/core/widgets/optimized_image.dart';

/// Grid of pinned conversation moments.
///
/// Moved out of `lib/services/memory_context/pinboard_service.dart`
/// per completed issue #133 so the service stays pure logic. The service file
/// re-exports this widget for backward compatibility.
class PinboardWidget extends StatelessWidget {
  final List<PinnedMoment> moments;
  const PinboardWidget({super.key, required this.moments});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.8,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: moments.length,
      itemBuilder: (context, index) {
        final moment = moments[index];
        return GestureDetector(
          onTap: () => _showMomentDialog(context, moment),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [
                  Colors.pink.withAlpha(50),
                  Colors.purple.withAlpha(30),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: Colors.white.withAlpha(30)),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: switch (moment.imageUrl) {
                      final imageUrl? => Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          // AQ67: full-bleed card image — cap the decode at
                          // one screen width instead of the source size.
                          cacheWidth: ImageDecodeBudget.widthFor(
                            MediaQuery.sizeOf(context).width,
                            devicePixelRatio: MediaQuery.devicePixelRatioOf(
                              context,
                            ),
                          ),
                        ),
                      _ => Container(color: Colors.transparent),
                    },
                  ),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.black87, Colors.transparent],
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                      ),
                    ),
                    child: Text(
                      moment.content,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMomentDialog(BuildContext context, PinnedMoment moment) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          '${moment.sender} • ${moment.timestamp.toString().split(' ')[0]}',
        ),
        content: Text(moment.content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
