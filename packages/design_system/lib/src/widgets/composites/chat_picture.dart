import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Displays a participant-authorized picture without exposing storage URLs.
class ChatPicture extends StatefulWidget {
  const ChatPicture({super.key, required this.load});

  final Future<Uint8List> Function() load;

  @override
  State<ChatPicture> createState() => _ChatPictureState();
}

class _ChatPictureState extends State<ChatPicture> {
  late Future<Uint8List> _picture = widget.load();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      height: 180,
      child: FutureBuilder<Uint8List>(
        future: _picture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => _picture = widget.load()),
                child: const Text('Retry picture'),
              ),
            );
          }
          final bytes = snapshot.data;
          if (bytes == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return Semantics(
            label: 'Picture. Tap to enlarge',
            button: true,
            child: InkWell(
              onTap: () => showDialog<void>(
                context: context,
                builder: (context) => Dialog.fullscreen(
                  child: Scaffold(
                    appBar: AppBar(title: const Text('Picture')),
                    body: Center(
                      child: InteractiveViewer(
                        maxScale: 5,
                        child: Image.memory(bytes, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                ),
              ),
              child: Image.memory(
                bytes,
                fit: BoxFit.cover,
                cacheWidth: 660,
                errorBuilder: (_, _, _) =>
                    const Center(child: Text('Picture unavailable')),
              ),
            ),
          );
        },
      ),
    );
  }
}
