import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _index = 0;

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_seen', true);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  Widget _slide({required String title, required String subtitle, required IconData icon}) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 120),
          const SizedBox(height: 24),
          Text(title, style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text(subtitle, style: GoogleFonts.poppins(fontSize: 14), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == 2;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _index = i),
                children: [
                  _slide(
                    title: 'Understand Emotions with AI',
                    subtitle: 'Record or upload audio to detect emotions instantly.',
                    icon: Icons.psychology_alt,
                  ),
                  _slide(
                    title: 'Your Emotions, Your Journey',
                    subtitle: 'View past recordings and analyze your emotional trends.',
                    icon: Icons.timeline,
                  ),
                  _slide(
                    title: 'Discover Emotional Insights',
                    subtitle: 'See your emotions over time and gain self-awareness.',
                    icon: Icons.insights,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _finish,
                    child: const Text('Skip'),
                  ),
                  Row(
                    children: List.generate(3, (i) {
                      final active = i == _index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 18 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? Theme.of(context).colorScheme.primary : Colors.grey.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  ),
                  isLast
                      ? ElevatedButton(
                          onPressed: _finish,
                          child: const Text('Get Started'),
                        )
                      : ElevatedButton(
                          onPressed: () {
                            _controller.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
                          },
                          child: const Text('Next'),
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


