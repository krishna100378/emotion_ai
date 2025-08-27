import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'profile_controller.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  Uint8List? _localAvatar;
  bool _notifications = true;
  bool _isPrivate = false;
  String _language = 'en';

  @override
  void initState() {
    super.initState();
    final profile = userProfileNotifier.value;
    _nameController = TextEditingController(text: profile.displayName);
    _emailController = TextEditingController(text: profile.email ?? '');
    _localAvatar = profile.avatarBytes;
    _notifications = profile.notificationsEnabled;
    _isPrivate = profile.isPrivate;
    _language = profile.languageCode;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _save() {
    userProfileNotifier.value = userProfileNotifier.value.copyWith(
      displayName: _nameController.text.trim().isEmpty ? 'Your Name' : _nameController.text.trim(),
      email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
      avatarBytes: _localAvatar,
      notificationsEnabled: _notifications,
      isPrivate: _isPrivate,
      languageCode: _language,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Profile', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        actions: [
          TextButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Avatar picker not implemented yet')),
                );
              },
              child: CircleAvatar(
                radius: 44,
                backgroundImage: _localAvatar != null ? MemoryImage(_localAvatar!) : null,
                child: _localAvatar == null ? const Icon(Icons.person, size: 44) : null,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Display name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              value: _notifications,
              onChanged: (v) => setState(() => _notifications = v),
              title: Text('Notifications', style: GoogleFonts.poppins()),
              subtitle: Text('Receive analysis results and tips', style: GoogleFonts.poppins(fontSize: 12)),
            ),
            SwitchListTile(
              value: _isPrivate,
              onChanged: (v) => setState(() => _isPrivate = v),
              title: Text('Private profile', style: GoogleFonts.poppins()),
              subtitle: Text('Hide your activity from shared devices', style: GoogleFonts.poppins(fontSize: 12)),
            ),
            const SizedBox(height: 8),
            ListTile(
              title: Text('Language', style: GoogleFonts.poppins()),
              subtitle: Text(_language == 'en' ? 'English' : _language, style: GoogleFonts.poppins(fontSize: 12)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final chosen = await showModalBottomSheet<String>(
                  context: context,
                  builder: (context) => SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(title: Text('Choose language', style: GoogleFonts.poppins(fontWeight: FontWeight.w700))),
                        ListTile(title: const Text('English'), onTap: () => Navigator.pop(context, 'en')),
                        ListTile(title: const Text('Hindi'), onTap: () => Navigator.pop(context, 'hi')),
                      ],
                    ),
                  ),
                );
                if (chosen != null) setState(() => _language = chosen);
              },
            ),
            const Divider(height: 24),
            ListTile(
              leading: const Icon(Icons.download),
              title: Text('Export data', style: GoogleFonts.poppins()),
              subtitle: Text('Download your recordings and insights', style: GoogleFonts.poppins(fontSize: 12)),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Export not implemented yet')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text('Sign out', style: GoogleFonts.poppins()),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sign out not implemented yet')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}


