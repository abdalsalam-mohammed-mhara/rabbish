import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'api_client.dart';
import 'i18n.dart';
import 'theme.dart';
import 'widgets.dart';

/// Camera/gallery sheet. Photos are resized so they upload quickly on mobile data.
Future<List<UploadFile>> pickPhotos(BuildContext context, {int max = 6, bool cameraOnly = false}) async {
  final source = cameraOnly
      ? ImageSource.camera
      : await showModalBottomSheet<ImageSource>(
          context: context,
          builder: (c) => SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(leading: const Icon(Icons.photo_camera_outlined), title: Text(c.t('photo.camera')), onTap: () => Navigator.pop(c, ImageSource.camera)),
              ListTile(leading: const Icon(Icons.photo_library_outlined), title: Text(c.t('photo.gallery')), onTap: () => Navigator.pop(c, ImageSource.gallery)),
              const SizedBox(height: 8),
            ]),
          ),
        );
  if (source == null) return const [];
  try {
    final picker = ImagePicker();
    final List<XFile> files;
    if (source == ImageSource.gallery && max > 1) {
      files = await picker.pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 82, limit: max);
    } else {
      final f = await picker.pickImage(source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 82);
      files = [if (f != null) f];
    }
    return [for (final f in files.take(max)) UploadFile(f.name.contains('.') ? f.name : '${f.name}.jpg', await f.readAsBytes())];
  } catch (_) {
    if (context.mounted) toast(context, context.t('photo.failed'));
    return const [];
  }
}

/// Chosen photos with add/remove. [existing] shows photos already on the server.
class PhotoGrid extends StatelessWidget {
  const PhotoGrid({super.key, required this.files, required this.onChanged, this.max = 6, this.addLabel, this.existing = const [], this.onRemoveExisting});
  final List<UploadFile> files;
  final ValueChanged<List<UploadFile>> onChanged;
  final int max;
  final String? addLabel;
  final List<({int id, String url})> existing;
  final ValueChanged<int>? onRemoveExisting;

  static const _size = 88.0;

  @override
  Widget build(BuildContext context) {
    final left = max - files.length - existing.length;
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final e in existing) _tile(PartImage(e.url, size: _size), onRemoveExisting == null ? null : () => onRemoveExisting!(e.id)),
      for (final f in files)
        _tile(
          ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(f.bytes, width: _size, height: _size, fit: BoxFit.cover)),
          () => onChanged([...files]..remove(f)),
        ),
      if (left > 0)
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () async {
            final picked = await pickPhotos(context, max: left);
            if (picked.isNotEmpty) onChanged([...files, ...picked]);
          },
          child: Container(
            width: _size,
            height: _size,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: RC.surface2, borderRadius: BorderRadius.circular(10), border: Border.all(color: RC.lineStrong)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.add_a_photo_outlined, color: RC.accentInk, size: 22),
              const SizedBox(height: 5),
              Text(addLabel ?? context.t('app.addDoc'), style: const TextStyle(fontSize: 11.5, color: RC.text2), textAlign: TextAlign.center, maxLines: 2),
            ]),
          ),
        ),
    ]);
  }

  Widget _tile(Widget image, VoidCallback? remove) => Stack(clipBehavior: Clip.none, children: [
        SizedBox(width: _size, height: _size, child: image),
        if (remove != null)
          PositionedDirectional(
            top: 2,
            end: 2,
            child: GestureDetector(
              onTap: remove,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: Color(0xCC15171A), shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
              ),
            ),
          ),
      ]);
}
