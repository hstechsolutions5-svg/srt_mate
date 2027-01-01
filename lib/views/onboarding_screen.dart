import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/huzentra_theme.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  /// Shared storage key checked by main.dart on launch.
  static const String completedKey = 'onboarding_completed';

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _saving = false;

  static const int _totalPages = 3;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    if (_saving) return;
    setState(() => _saving = true);

    final prefs = SharedPreferencesAsync();
    await prefs.setBool(OnboardingScreen.completedKey, true);

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _totalPages - 1;

    return Scaffold(
      backgroundColor: HuzentraColors.softIce,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with subtle brand mark and Skip button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7EFFD),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_currentPage + 1} / $_totalPages',
                      style: GoogleFonts.manrope(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: HuzentraColors.royalBlue,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (!isLastPage)
                    TextButton(
                      onPressed: _saving ? null : _completeOnboarding,
                      child: Text(
                        'Skip',
                        style: GoogleFonts.manrope(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: HuzentraColors.mutedText,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 40),
                ],
              ),
            ),

            // 3-page swipeable onboarding content
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                children: const [
                  _HuzentraIntroPage(),
                  _SubtitleWorkspacePage(),
                  _AiAndExportPage(),
                ],
              ),
            ),

            // Bottom indicator + navigation buttons
            Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              decoration: const BoxDecoration(
                color: HuzentraColors.surfaceWhite,
                border: Border(
                  top: BorderSide(color: HuzentraColors.borderSubtle),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Animated page indicator dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_totalPages, (index) {
                      final active = index == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: active ? 28 : 8,
                        decoration: BoxDecoration(
                          color: active
                              ? HuzentraColors.royalBlue
                              : HuzentraColors.borderSubtle,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),

                  // Action row
                  Row(
                    children: [
                      if (_currentPage > 0) ...[
                        OutlinedButton(
                          onPressed: _saving ? null : _previousPage,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: HuzentraColors.midnightNavy,
                            side: const BorderSide(
                              color: HuzentraColors.borderSubtle,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Back',
                            style: GoogleFonts.manrope(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _saving ? null : _nextPage,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: HuzentraColors.royalBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _saving
                              ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                              : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isLastPage ? 'Get Started' : 'Next',
                                style: GoogleFonts.manrope(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                isLastPage
                                    ? Icons.check_circle_outline_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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

/// Page 1: Short introduction to Huzentra Technologies.
class _HuzentraIntroPage extends StatelessWidget {
  const _HuzentraIntroPage();

  @override
  Widget build(BuildContext context) {
    return _OnboardingPageLayout(
      hero: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [HuzentraColors.midnightNavy, HuzentraColors.royalBlue],
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                'assets/images/Huzentra Technologies Primary Logo - Transparent.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(
                  child: Text(
                    'HZ',
                    style: GoogleFonts.sora(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: HuzentraColors.royalBlue,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'HUZENTRA TECHNOLOGIES',
              textAlign: TextAlign.center,
              style: GoogleFonts.sora(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0x3318C6C8),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: HuzentraColors.brightCyan),
              ),
              child: Text(
                'Building Technology. Creating Possibilities.',
                textAlign: TextAlign.center,
                style: GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: HuzentraColors.brightCyan,
                ),
              ),
            ),
          ],
        ),
      ),
      title: 'Welcome to SRT Mate',
      subtitle:
      'Crafted by Huzentra Technologies — a Pakistan-based software studio '
          'building clean, reliable digital tools that simplify everyday workflows.',
      features: const [
        _FeatureTile(
          icon: Icons.bolt_rounded,
          accent: HuzentraColors.horizonBlue,
          title: 'Built for Speed',
          description: 'Lightweight utility designed for smooth mobile performance.',
        ),
        _FeatureTile(
          icon: Icons.verified_user_outlined,
          accent: HuzentraColors.aquaTeal,
          title: 'Quality First',
          description: 'Clean interface, accurate parsing, and dependable exports.',
        ),
        _FeatureTile(
          icon: Icons.subtitles_outlined,
          accent: HuzentraColors.royalBlue,
          title: 'Made for Creators & Teams',
          description: 'Open, review, refine, and share subtitles right from your phone.',
        ),
      ],
    );
  }
}

/// Page 2: App overview — opening, searching, editing, and history.
class _SubtitleWorkspacePage extends StatelessWidget {
  const _SubtitleWorkspacePage();

  @override
  Widget build(BuildContext context) {
    return _OnboardingPageLayout(
      hero: _IconHeroBanner(
        icon: Icons.subtitles_rounded,
        badgeLabel: 'VIEW & EDIT',
        colors: const [HuzentraColors.royalBlue, HuzentraColors.horizonBlue],
        previewChips: const ['00:01:12 → 00:01:16', 'Live Search', 'Inline Edit'],
      ),
      title: 'Open, Search & Edit Effortlessly',
      subtitle:
      'Load any .srt file in seconds and browse every subtitle cue in clean, '
          'timestamped cards without worrying about broken formatting.',
      features: const [
        _FeatureTile(
          icon: Icons.folder_open_rounded,
          accent: HuzentraColors.royalBlue,
          title: 'Instant SRT Import',
          description: 'Pick subtitle files directly from your device storage.',
        ),
        _FeatureTile(
          icon: Icons.search_rounded,
          accent: HuzentraColors.horizonBlue,
          title: 'Fast Search & Editing',
          description: 'Jump to specific lines and update dialogue text inline.',
        ),
        _FeatureTile(
          icon: Icons.history_rounded,
          accent: HuzentraColors.aquaTeal,
          title: 'Recent Files History',
          description: 'Reopen your previously viewed subtitle files with one tap.',
        ),
      ],
    );
  }
}

/// Page 3: App overview — translation, tone detection, summary, and export.
class _AiAndExportPage extends StatelessWidget {
  const _AiAndExportPage();

  @override
  Widget build(BuildContext context) {
    return _OnboardingPageLayout(
      hero: _IconHeroBanner(
        icon: Icons.auto_awesome_rounded,
        badgeLabel: 'ANALYZE & EXPORT',
        colors: const [HuzentraColors.midnightNavy, HuzentraColors.aquaTeal],
        previewChips: const ['6 Languages', 'Tone Badges', 'PDF & SRT'],
      ),
      title: 'Translate, Summarize & Export',
      subtitle:
      'Turn raw subtitle scripts into multilingual, insight-ready documents '
          'with built-in tone detection, key highlights, and polished exports.',
      features: const [
        _FeatureTile(
          icon: Icons.translate_rounded,
          accent: HuzentraColors.horizonBlue,
          title: 'Multilingual Translation',
          description: 'Translate cues across English, Urdu, Hindi, Spanish, French, and German.',
        ),
        _FeatureTile(
          icon: Icons.psychology_outlined,
          accent: HuzentraColors.aquaTeal,
          title: 'Tone & Smart Summary',
          description: 'Automatically tag emotional tone and extract key highlights in any supported language.',
        ),
        _FeatureTile(
          icon: Icons.picture_as_pdf_outlined,
          accent: HuzentraColors.royalBlue,
          title: 'Executive PDF & SRT Export',
          description: 'Share formatted summary reports or clean updated .srt files anytime.',
        ),
      ],
    );
  }
}

class _OnboardingPageLayout extends StatelessWidget {
  final Widget hero;
  final String title;
  final String subtitle;
  final List<_FeatureTile> features;

  const _OnboardingPageLayout({
    required this.hero,
    required this.title,
    required this.subtitle,
    required this.features,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                hero,
                const SizedBox(height: 24),
                Text(
                  title,
                  style: GoogleFonts.sora(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    color: HuzentraColors.midnightNavy,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  subtitle,
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    height: 1.55,
                    color: HuzentraColors.mutedText,
                  ),
                ),
                const SizedBox(height: 20),
                ...features.map(
                      (f) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: f,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _IconHeroBanner extends StatelessWidget {
  final IconData icon;
  final String badgeLabel;
  final List<Color> colors;
  final List<String> previewChips;

  const _IconHeroBanner({
    required this.icon,
    required this.badgeLabel,
    required this.colors,
    required this.previewChips,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0x2EFFFFFF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0x55FFFFFF)),
            ),
            child: Icon(icon, size: 38, color: Colors.white),
          ),
          const SizedBox(height: 14),
          Text(
            badgeLabel,
            style: GoogleFonts.sora(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: HuzentraColors.brightCyan,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: previewChips
                .map(
                  (chip) => Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0x24FFFFFF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  chip,
                  style: GoogleFonts.manrope(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String description;

  const _FeatureTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HuzentraColors.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HuzentraColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: HuzentraColors.softIce,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.sora(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: HuzentraColors.midnightNavy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: GoogleFonts.manrope(
                    fontSize: 12.5,
                    height: 1.4,
                    color: HuzentraColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}