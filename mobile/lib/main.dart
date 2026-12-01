import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models/session_models.dart';
import 'screens/breathe_screen.dart';
import 'screens/focus_screen.dart';
import 'screens/rhythm_screen.dart';
import 'screens/soundscape_screen.dart';
import 'state/solstice_controller.dart';
import 'widgets/atmospheric_canvas.dart';
import 'widgets/glass_surface.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const SolsticeMobileApp());
}

class SolsticeMobileApp extends StatelessWidget {
  const SolsticeMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Solstice',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0A0E17),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF8FCCF5),
          secondary: Color(0xFFF5BD70),
          surface: Color(0xFF0F1724),
        ),
      ),
      home: const SolsticeHomeShell(),
    );
  }
}

class SolsticeHomeShell extends StatefulWidget {
  const SolsticeHomeShell({super.key});

  @override
  State<SolsticeHomeShell> createState() => _SolsticeHomeShellState();
}

class _SolsticeHomeShellState extends State<SolsticeHomeShell> {
  late final SolsticeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SolsticeController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final atm = _controller.atmosphere;
        final zen = _controller.zenModeActive;

        return Scaffold(
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              Positioned.fill(
                child: AtmosphericCanvas(
                  atmosphere: atm,
                  audioLevel: _controller.isSoundPlaying ? _controller.liveAudioLevel : 0.0,
                ),
              ),

              SafeArea(
                child: Column(
                  children: [
                    AnimatedOpacity(
                      opacity: zen ? 0.0 : 1.0,
                      duration: const Duration(milliseconds: 520),
                      child: IgnorePointer(
                        ignoring: zen,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(22, 12, 22, 4),
                          child: Row(
                            children: [
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => showAtmospherePickerSheet(context, _controller),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const AtelierAstraMark(size: 26),
                                      const SizedBox(width: 10),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                atm.name,
                                                style: solsticeSerifStyle(
                                                  fontSize: 17,
                                                  letterSpacing: 0.3,
                                                  color: Colors.white.withValues(alpha: 0.94),
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              Icon(
                                                CupertinoIcons.chevron_down,
                                                size: 11.5,
                                                color: Colors.white.withValues(alpha: 0.45),
                                              ),
                                            ],
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.only(top: 1.5),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  'ATELIER ASTRA',
                                                  style: TextStyle(
                                                    fontSize: 8.5,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: 1.1,
                                                    color: const Color(0xFF3FF2FF)
                                                        .withValues(alpha: 0.72),
                                                  ),
                                                ),
                                                if (_controller.showAmbientClock) ...[
                                                  Padding(
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 5,
                                                    ),
                                                    child: Text(
                                                      '·',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        color: Colors.white.withValues(alpha: 0.28),
                                                      ),
                                                    ),
                                                  ),
                                                  Text(
                                                    _controller.currentTimeString,
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w300,
                                                      color: Colors.white.withValues(alpha: 0.48),
                                                      fontFeatures: const [
                                                        FontFeature.tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                                if (_controller.weatherEnabled &&
                                                    _controller.weatherSnapshot != null) ...[
                                                  Padding(
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 5,
                                                    ),
                                                    child: Text(
                                                      '·',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        color: Colors.white.withValues(alpha: 0.28),
                                                      ),
                                                    ),
                                                  ),
                                                  Icon(
                                                    _controller.weatherSnapshot!.icon,
                                                    size: 10,
                                                    color: atm.accent.withValues(alpha: 0.74),
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    _controller.weatherSnapshot!
                                                        .formattedTemperature(
                                                      useFahrenheit:
                                                          _controller.weatherUseFahrenheit,
                                                    ),
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w300,
                                                      color: Colors.white.withValues(alpha: 0.48),
                                                      fontFeatures: const [
                                                        FontFeature.tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const Spacer(),

                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  GestureDetector(
                                    onTap: _controller.toggleSound,
                                    child: GlassSurface(
                                      borderRadius: BorderRadius.circular(22),
                                      tintColor: atm.accent,
                                      fillColor: Colors.white.withValues(alpha: 0.055),
                                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                                      child: _MiniAcousticBars(
                                        isPlaying: _controller.isSoundPlaying,
                                        level: _controller.liveAudioLevel,
                                        accent: atm.accent,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => showMobileSettingsSheet(context, _controller),
                                    child: GlassSurface(
                                      borderRadius: BorderRadius.circular(22),
                                      tintColor: atm.accent,
                                      fillColor: Colors.white.withValues(alpha: 0.055),
                                      padding: const EdgeInsets.all(9),
                                      child: Icon(
                                        CupertinoIcons.gear_alt,
                                        size: 16,
                                        color: Colors.white.withValues(alpha: 0.78),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 280),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: switch (_controller.selectedTab) {
                          StudioTab.focus => FocusScreen(key: const ValueKey('focus'), controller: _controller),
                          StudioTab.sound => SoundscapeScreen(key: const ValueKey('sound'), controller: _controller),
                          StudioTab.breathe => BreatheScreen(key: const ValueKey('breathe'), controller: _controller),
                          StudioTab.rhythm => RhythmScreen(key: const ValueKey('rhythm'), controller: _controller),
                        },
                      ),
                    ),

                    AnimatedOpacity(
                      opacity: zen ? 0.0 : 1.0,
                      duration: const Duration(milliseconds: 520),
                      child: IgnorePointer(
                        ignoring: zen,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(22, 6, 22, 14),
                          child: GlassSurface(
                            borderRadius: BorderRadius.circular(32),
                            tintColor: atm.accent,
                            fillColor: Colors.black.withValues(alpha: 0.34),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                            child: Row(
                              children: StudioTab.values.map((tab) {
                                final selected = _controller.selectedTab == tab;
                                return Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _controller.selectTab(tab),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 260),
                                      curve: Curves.easeOutCubic,
                                      padding: const EdgeInsets.symmetric(vertical: 9),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(24),
                                        gradient: selected
                                            ? LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  atm.accent.withValues(alpha: 0.22),
                                                  atm.accent.withValues(alpha: 0.07),
                                                ],
                                              )
                                            : null,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            tab.icon,
                                            size: 17,
                                            color: selected
                                                ? Colors.white
                                                : Colors.white.withValues(alpha: 0.45),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            tab.title,
                                            style: TextStyle(
                                              color: selected
                                                  ? Colors.white.withValues(alpha: 0.96)
                                                  : Colors.white.withValues(alpha: 0.44),
                                              fontSize: 10.5,
                                              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                              letterSpacing: 0.3,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniAcousticBars extends StatelessWidget {
  final bool isPlaying;
  final double level;
  final Color accent;

  const _MiniAcousticBars({
    required this.isPlaying,
    required this.level,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    if (!isPlaying) {
      return Icon(
        CupertinoIcons.speaker_slash,
        size: 15,
        color: Colors.white.withValues(alpha: 0.42),
      );
    }
    final heights = [
      (6.0 + level * 11.0).clamp(5.0, 15.0),
      (10.0 + level * 14.0).clamp(7.0, 16.0),
      (7.5 + level * 12.0).clamp(5.0, 15.0),
      (5.0 + level * 9.0).clamp(4.0, 13.0),
    ];
    return SizedBox(
      height: 16,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: heights.map((h) {
          return AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            width: 2.2,
            height: h,
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: accent.withValues(alpha: 0.92),
              boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.55), blurRadius: 4)],
            ),
          );
        }).toList(),
      ),
    );
  }
}
