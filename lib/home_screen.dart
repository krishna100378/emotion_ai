import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'theme_controller.dart';
import 'profile_controller.dart';
import 'profile_screen.dart';
import 'auth/auth_service.dart';
import 'auth/sign_in_screen.dart';
import 'recorder_screen.dart';
import 'history_controller.dart';
import 'history_detail_screen.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'services/api_client.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _HomeTab(onShowHistory: () => setState(() => _currentIndex = 1)),
      const _HistoryTab(),
      const _InsightsTab(),
      const _SettingsTab(),
    ];

    final gradients = Theme.of(context).extension<AppGradients>() ??
        AppGradients.fromSeed(Theme.of(context).colorScheme.primary);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Emotion Ai',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                gradients.startColor.withOpacity(0.06),
                gradients.endColor.withOpacity(0.10),
              ],
            ),
          ),
          child: pages[_currentIndex],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.insights), label: 'Insights'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  final VoidCallback onShowHistory;

  const _HomeTab({
    required this.onShowHistory,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          Text(
            'What would you like to do?',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          _PrimaryButton(
            icon: Icons.mic,
            label: 'Record an audio',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RecorderScreen()),
              );
            },
          ),
          const SizedBox(height: 14),
          _PrimaryButton(
            icon: Icons.upload_file,
            label: 'Import audio from device',
            onPressed: () async {
              try {
                final result = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: ['wav', 'mp3', 'm4a', 'aac'],
                );
                if (result == null || result.files.single.path == null) return;
                
                final path = result.files.single.path!;
                final file = File(path);
                final fileName = result.files.single.name;

                // Show loading dialog
                if (context.mounted) {
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => const AlertDialog(
                      content: Row(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(width: 16),
                          Text('Processing audio...'),
                        ],
                      ),
                    ),
                  );
                }

                // Get audio duration
                int duration = -1;
                try {
                  final player = AudioPlayer();
                  await player.setSource(DeviceFileSource(path));
                  final durationResult = await player.getDuration();
                  duration = durationResult?.inSeconds ?? -1;
                  await player.dispose();
                } catch (e) {
                  print('Could not get audio duration: $e');
                }

                // Create history item
                final item = AudioHistoryItem(
                  filePath: file.path,
                  fileName: fileName,
                  recordedAt: DateTime.now(),
                  lengthSeconds: duration,
                );
                historyController.add(item);

                // Upload to Firebase if user is authenticated
                final user = authService.currentUser;
                if (user != null) {
                  try {
                    await historyController.uploadToFirebase(item);
                  } catch (e) {
                    print('Failed to upload to Firebase: $e');
                  }
                }

                // Analyze audio
                try {
                  final audioBytes = await file.readAsBytes();
                  final res = await ApiClient().analyzeAudioBytes(audioBytes, fileName);
                  
                  // Update item with analysis result
                  final items = List<AudioHistoryItem>.from(historyController.items.value);
                  final idx = items.lastIndexWhere((e) => e.filePath == file.path);
                  if (idx != -1) {
                    final updatedItem = items[idx].copyWith(
                      emotion: res.emotion,
                      confidence: res.confidence,
                    );
                    historyController.updateAt(idx, updatedItem);
                    
                    // Update Firebase if authenticated
                    if (user != null) {
                      await historyController.updateAnalysisInFirebase(updatedItem);
                    }
                  }

                  if (context.mounted) {
                    Navigator.of(context).pop(); // Close loading dialog
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Imported: ${res.emotion} ${(res.confidence * 100).toStringAsFixed(0)}%'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    Navigator.of(context).pop(); // Close loading dialog
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Analysis failed: ${e.toString()}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              } catch (e) {
                if (context.mounted) {
                  Navigator.of(context).pop(); // Close loading dialog if open
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Import failed: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
          ),
          const SizedBox(height: 14),
          _PrimaryButton(
            icon: Icons.library_music,
            label: 'Recorded audios',
            onPressed: onShowHistory,
          ),
        ],
      ),
    );
  }
}

class _HistoryTab extends StatefulWidget {
  const _HistoryTab();

  @override
  State<_HistoryTab> createState() => _HistoryTabState();
}

enum _SortBy { date, name, length }

class _AudioItem {
  final String fileName;
  final DateTime recordedAt;
  final String emotion;
  final double confidence;
  final int lengthSeconds;

  const _AudioItem({
    required this.fileName,
    required this.recordedAt,
    required this.emotion,
    required this.confidence,
    required this.lengthSeconds,
  });
}

class _HistoryTabState extends State<_HistoryTab> {
  _SortBy _sortBy = _SortBy.date;

  @override
  void initState() {
    super.initState();
    _applySort();
  }

  void _applySort() {
    // Sorting is applied to mapped data in build(); trigger rebuild only.
    setState(() {});
  }

  String _formatDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  String _formatLength(int seconds) {
    final minutes = seconds ~/ 60;
    final rem = seconds % 60;
    if (minutes == 0) return '${rem}s';
    return '${minutes}m ${rem}s';
  }

  Future<void> _showFilterSheet() async {
    final choice = await showModalBottomSheet<_SortBy>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text('Sort by', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
              ),
              RadioListTile<_SortBy>(
                value: _SortBy.date,
                groupValue: _sortBy,
                title: Text('Date', style: GoogleFonts.poppins()),
                onChanged: (v) => Navigator.pop(context, v),
              ),
              RadioListTile<_SortBy>(
                value: _SortBy.name,
                groupValue: _sortBy,
                title: Text('Name', style: GoogleFonts.poppins()),
                onChanged: (v) => Navigator.pop(context, v),
              ),
              RadioListTile<_SortBy>(
                value: _SortBy.length,
                groupValue: _sortBy,
                title: Text('Length', style: GoogleFonts.poppins()),
                onChanged: (v) => Navigator.pop(context, v),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (choice != null && choice != _sortBy) {
      _sortBy = choice;
      _applySort();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('History', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700)),
              OutlinedButton.icon(
                onPressed: _showFilterSheet,
                icon: const Icon(Icons.filter_list),
                label: Text('Filter', style: GoogleFonts.poppins()),
              ),
            ],
          ),
        ),
        Expanded(
          child: ValueListenableBuilder(
            valueListenable: historyController.items,
            builder: (context, items, _) {
              // Map to local view model
              final mapped = items
                  .map((e) => _AudioItem(
                        fileName: e.fileName,
                        recordedAt: e.recordedAt,
                        emotion: (e.emotion ?? 'Unknown'),
                        confidence: (e.confidence ?? 0.0),
                        lengthSeconds: e.lengthSeconds,
                      ))
                  .toList();

              if (mapped.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.history, size: 64, color: Colors.grey),
                        const SizedBox(height: 12),
                        Text(
                          'No recordings yet',
                          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Record audio or import a file to see it here.',
                          style: GoogleFonts.poppins(fontSize: 13, color: Colors.black54),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }

              // Apply sorting
              switch (_sortBy) {
                case _SortBy.date:
                  mapped.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
                  break;
                case _SortBy.name:
                  mapped.sort((a, b) => a.fileName.toLowerCase().compareTo(b.fileName.toLowerCase()));
                  break;
                case _SortBy.length:
                  mapped.sort((a, b) => b.lengthSeconds.compareTo(a.lengthSeconds));
                  break;
              }

              return ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: mapped.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = mapped[index];
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.audiotrack),
                      title: Text(item.fileName, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${_formatDate(item.recordedAt)}  •  Emotion: ${item.emotion}\nConfidence: ${(item.confidence * 100).toStringAsFixed(0)}%  •  Length: ${_formatLength(item.lengthSeconds)}',
                        style: GoogleFonts.poppins(fontSize: 12),
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => HistoryDetailScreen(
                              filePath: historyController.items.value[index].filePath,
                              title: item.fileName,
                              subtitle: 'Emotion: ${item.emotion} • Confidence: ${(item.confidence * 100).toStringAsFixed(0)}%',
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _InsightsTab extends StatelessWidget {
  const _InsightsTab();

  @override
  Widget build(BuildContext context) {
    Widget bar(String label, int count, int total, Color color) {
      final value = total == 0 ? 0.0 : count / total;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              Text('$count', style: GoogleFonts.poppins()),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 12,
              backgroundColor: color.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: ValueListenableBuilder(
        valueListenable: historyController.items,
        builder: (context, items, _) {
          final emotions = items
              .map((e) => (e.emotion ?? '').toLowerCase())
              .where((e) => e.isNotEmpty)
              .toList();
          final happy = emotions.where((e) => e == 'happy').length;
          final sad = emotions.where((e) => e == 'sad').length;
          final angry = emotions.where((e) => e == 'angry').length;
          final total = happy + sad + angry;

          // Pie chart data
          final sections = [
            if (happy > 0)
              PieChartSectionData(
                value: happy.toDouble(),
                color: const Color(0xFF34C759),
                title: 'Happy',
                radius: 48,
                titleStyle: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            if (sad > 0)
              PieChartSectionData(
                value: sad.toDouble(),
                color: const Color(0xFFFF3B30),
                title: 'Sad',
                radius: 48,
                titleStyle: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            if (angry > 0)
              PieChartSectionData(
                value: angry.toDouble(),
                color: const Color(0xFFFF9F0A),
                title: 'Angry',
                radius: 48,
                titleStyle: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700),
              ),
          ];

          // Weekly mood trend (mock counts by day: 7 points)
          final weekly = [
            (day: 'Mon', score: 2.0),
            (day: 'Tue', score: 1.0),
            (day: 'Wed', score: 3.0),
            (day: 'Thu', score: 2.5),
            (day: 'Fri', score: 4.0),
            (day: 'Sat', score: 3.5),
            (day: 'Sun', score: 2.0),
          ];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Insights', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                total == 0
                    ? 'No analyzed recordings yet.'
                    : 'Analyzed $total recordings',
                style: GoogleFonts.poppins(),
              ),
              const SizedBox(height: 24),
              // Summary card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    total == 0
                        ? 'No data yet'
                        : 'This week you were ${_pct(happy, total)} happy, ${_pct(sad, total)} sad, ${_pct(angry, total)} angry.',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Pie chart of emotion distribution
              if (total > 0)
                SizedBox(
                  height: 220,
                  child: PieChart(
                    PieChartData(
                      sections: sections,
                      sectionsSpace: 2,
                      centerSpaceRadius: 32,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              bar('Happy', happy, total, const Color(0xFF34C759)),
              const SizedBox(height: 14),
              bar('Sad', sad, total, const Color(0xFFFF3B30)),
              const SizedBox(height: 14),
              bar('Angry', angry, total, const Color(0xFFFF9F0A)),
              const SizedBox(height: 24),
              // Weekly trend line (mock)
              SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final i = value.toInt();
                            if (i < 0 || i >= weekly.length) return const SizedBox.shrink();
                            return Text(weekly[i].day, style: GoogleFonts.poppins(fontSize: 10));
                          },
                          interval: 1,
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    minX: 0,
                    maxX: (weekly.length - 1).toDouble(),
                    minY: 0,
                    maxY: 5,
                    gridData: FlGridData(show: true, drawVerticalLine: false),
                    lineBarsData: [
                      LineChartBarData(
                        isCurved: true,
                        color: Theme.of(context).colorScheme.primary,
                        barWidth: 3,
                        dotData: FlDotData(show: false),
                        spots: [
                          for (var i = 0; i < weekly.length; i++) FlSpot(i.toDouble(), weekly[i].score),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

String _pct(int part, int total) => total == 0 ? '0%' : '${((part / total) * 100).toStringAsFixed(0)}%';

class _SettingsTab extends StatefulWidget {
  const _SettingsTab();

  @override
  State<_SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<_SettingsTab> {
  ThemeMode _mode = ThemeMode.system;
  Color _customColor = Colors.deepPurple;

  @override
  void initState() {
    super.initState();
    _mode = themeConfigNotifier.value.themeMode;
    _customColor = themeConfigNotifier.value.seedColor;
  }

  void _applyTheme() {
    themeConfigNotifier.value = themeConfigNotifier.value.copyWith(
      themeMode: _mode,
      seedColor: _customColor,
    );
  }

  Future<void> _pickColor() async {
    // Simple color picker via a few presets; can be expanded later
    final presets = [
      Colors.deepPurple,
      Colors.blue,
      Colors.teal,
      Colors.green,
      Colors.orange,
      Colors.red,
      Colors.pink,
      Colors.brown,
      Colors.indigo,
    ];
    final choice = await showModalBottomSheet<Color>(
      context: context,
      builder: (context) => SafeArea(
        child: GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: presets.length,
          itemBuilder: (context, index) {
            final color = presets[index];
            return GestureDetector(
              onTap: () => Navigator.pop(context, color),
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            );
          },
        ),
      ),
    );
    if (choice != null) {
      setState(() => _customColor = choice);
      _applyTheme();
    }
  }

  void _confirmDeleteAccount() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete account?', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Text(
          'This action is irreversible and will remove your data from this device.',
          style: GoogleFonts.poppins(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Account deletion triggered (placeholder)')),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder(
            valueListenable: userProfileNotifier,
            builder: (context, profile, _) {
              return Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundImage: profile.avatarBytes != null ? MemoryImage(profile.avatarBytes!) : null,
                    child: profile.avatarBytes == null ? const Icon(Icons.person) : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(profile.displayName, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700)),
                  ),
                  ValueListenableBuilder(
                    valueListenable: authService.authState,
                    builder: (context, user, _) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const ProfileScreen()),
                              );
                            },
                            icon: const Icon(Icons.edit),
                            label: const Text('Profile'),
                          ),
                          const SizedBox(width: 8),
                          if (user == null)
                            OutlinedButton(
                              onPressed: () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const SignInScreen()),
                                );
                                setState(() {});
                              },
                              child: const Text('Sign in'),
                            )
                          else
                            OutlinedButton(
                              onPressed: () async {
                                await authService.signOut();
                                setState(() {});
                              },
                              child: const Text('Sign out'),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          Text('Theme', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                RadioListTile<ThemeMode>(
                  value: ThemeMode.light,
                  groupValue: _mode,
                  title: Text('Light', style: GoogleFonts.poppins()),
                  onChanged: (v) {
                    setState(() => _mode = v!);
                    _applyTheme();
                  },
                ),
                RadioListTile<ThemeMode>(
                  value: ThemeMode.dark,
                  groupValue: _mode,
                  title: Text('Dark', style: GoogleFonts.poppins()),
                  onChanged: (v) {
                    setState(() => _mode = v!);
                    _applyTheme();
                  },
                ),
                ListTile(
                  leading: CircleAvatar(backgroundColor: _customColor),
                  title: Text('Custom color', style: GoogleFonts.poppins()),
                  subtitle: Text('Pick an accent color for the app', style: GoogleFonts.poppins(fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _pickColor,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('About app', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Emotion Ai helps analyze emotions from audio recordings. This is a preview build with basic navigation and theming. More features coming soon.',
                style: GoogleFonts.poppins(),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Danger zone', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.red)),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: Text('Delete account', style: GoogleFonts.poppins(color: Colors.red)),
              subtitle: Text('Remove your account and local data', style: GoogleFonts.poppins(fontSize: 12)),
              onTap: _confirmDeleteAccount,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _PrimaryButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 24),
      label: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      style: ElevatedButton.styleFrom(
        elevation: 2,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}


