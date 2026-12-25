import 'dart:convert';
import 'package:flutter/material.dart';
import 'design.dart';
import 'photo_picker.dart';
import 'store.dart';

class ProfileAvatar extends StatelessWidget {
  final String name, photo;
  final double radius;
  const ProfileAvatar({
    super.key,
    required this.name,
    this.photo = '',
    this.radius = 20,
  });
  @override
  Widget build(BuildContext context) {
    Widget fallback = Text(
      name.isEmpty ? '?' : name.characters.first.toUpperCase(),
      style: TextStyle(color: accent(context), fontSize: radius * .8),
    );
    if (photo.startsWith('data:image/jpeg;base64,') && photo.length <= 120000) {
      try {
        fallback = ClipOval(
          child: Image.memory(
            base64Decode(photo.substring(23)),
            width: radius * 2,
            height: radius * 2,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(Icons.person_outline),
          ),
        );
      } catch (_) {
        /* Corrupt cached images fall back to initials. */
      }
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: accent(context).withValues(alpha: .12),
      child: fallback,
    );
  }
}

class ProfilePhotoScreen extends StatefulWidget {
  final AppStore store;
  const ProfilePhotoScreen({super.key, required this.store});
  @override
  State<ProfilePhotoScreen> createState() => _ProfilePhotoScreenState();
}

class _ProfilePhotoScreenState extends State<ProfilePhotoScreen> {
  final picker = PhotoPicker();
  bool busy = false;
  String? error;
  Future<void> change({bool remove = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = remove ? '' : await picker.pick();
      if (result != null && mounted) await widget.store.setPhoto(result);
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Could not save your photo. Choose a JPEG, PNG or WebP under 8 MB, then retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profile photo')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ProfileAvatar(
              name: widget.store.profile!.name,
              photo: widget.store.profile!.photo,
              radius: 64,
            ),
          ),
          const SizedBox(height: 24),
          body(
            widget.store.online
                ? 'Visible to your current crew. Only a resized square photo is saved; the original file and its metadata stay off the server. It is never sent to AI.'
                : 'Saved in this browser. Only a resized square is kept. It is never sent to AI.',
          ),
          const SizedBox(height: 24),
          if (picker.supported)
            Primary(
              busy ? 'Saving photo…' : 'Choose a photo',
              icon: Icons.add_photo_alternate_outlined,
              onTap: busy ? null : change,
            ),
          if (!picker.supported)
            body('Photo uploads are available in the web preview.'),
          if (widget.store.profile!.photo.isNotEmpty)
            TextButton(
              onPressed: busy ? null : () => change(remove: true),
              child: const Text('Remove photo'),
            ),
          if (error != null) errorNotice(error!),
        ],
      ),
    ),
  );
}
