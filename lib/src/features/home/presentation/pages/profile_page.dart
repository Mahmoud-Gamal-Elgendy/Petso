import 'dart:io';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../../../core/theme/theme_cubit.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isUploading = false;

  Future<void> _pickAndUploadImage() async {
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthAuthenticated) return;
    final uid = authState.user.uid;

    // Let the user choose source
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Upload profile photo',
              style: Theme.of(
                ctx,
              ).textTheme.headlineMedium?.copyWith(fontSize: 18.sp),
            ),
            SizedBox(height: 16.h),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 800,
    );
    if (picked == null || !mounted) return;

    setState(() => _isUploading = true);

    final url = await context.read<AuthCubit>().updateProfilePic(
      uid: uid,
      imageFile: File(picked.path),
    );

    if (!mounted) return;
    setState(() => _isUploading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          url != null
              ? 'Profile photo updated!'
              : 'Upload failed. Please try again.',
        ),
        backgroundColor: url != null ? AppColors.success : AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Switch theme',
            onPressed: () => context.read<ThemeCubit>().toggleTheme(),
            icon: Icon(
              context.watch<ThemeCubit>().state == ThemeMode.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(height: 24.h),
            Center(
              child: Stack(
                children: [
                  // ── Profile avatar ──────────────────────────────────────
                  CircleAvatar(
                    radius: 60.r,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    child: user?.profilePic != null
                        ? ClipOval(
                            child: CachedNetworkImage(
                              imageUrl: user!.profilePic!,
                              width: 120.r,
                              height: 120.r,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Icon(
                                Icons.person,
                                size: 60.w,
                                color: AppColors.primary,
                              ),
                              errorWidget: (context, url, error) => Icon(
                                Icons.person,
                                size: 60.w,
                                color: AppColors.primary,
                              ),
                            ),
                          )
                        : Icon(
                            Icons.person,
                            size: 60.w,
                            color: AppColors.primary,
                          ),
                  ),

                  // ── Camera button ───────────────────────────────────────
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _isUploading ? null : _pickAndUploadImage,
                      child: Container(
                        padding: EdgeInsets.all(8.w),
                        decoration: BoxDecoration(
                          color: _isUploading
                              ? AppColors.primary.withValues(alpha: 0.6)
                              : AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.4),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: _isUploading
                            ? SizedBox(
                                width: 16.w,
                                height: 16.w,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : Icon(
                                Icons.camera_alt,
                                size: 16.w,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              user?.name ?? 'Guest User',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text(
              user?.email ?? 'Not logged in',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppColors.textDisabled),
            ),
            SizedBox(height: 32.h),
            _buildProfileItem(
              context,
              Icons.pets_outlined,
              'Multi-pet Management',
              'Manage listed animals and care profiles',
              () => context.push('/add-pet'),
            ),
            _buildProfileItem(
              context,
              Icons.history_rounded,
              'Adoption History',
              'Your applications and handovers',
              () => context.push('/applications'),
            ),
            _buildProfileItem(
              context,
              Icons.notifications_none_rounded,
              'Smart Notifications',
              'Food, water, vaccine and play alerts',
              () => context.push('/reminders'),
            ),
            _buildProfileItem(
              context,
              Icons.record_voice_over_outlined,
              'Voice Assistant',
              'Quick care actions by spoken intent',
              () => _showVoiceAssistant(context),
            ),
            _buildProfileItem(
              context,
              Icons.local_hospital_outlined,
              'Emergency Vet Access',
              'Contacts and urgent care checklist',
              () => _showEmergencyAccess(context),
            ),
            SizedBox(height: 24.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: OutlinedButton(
                onPressed: () async {
                  await context.read<AuthCubit>().logout();
                  if (context.mounted) {
                    context.go('/login');
                  }
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  minimumSize: Size(double.infinity, 50.h),
                ),
                child: const Text('Logout'),
              ),
            ),
            SizedBox(height: 48.h),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileItem(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 8.h),
      leading: Container(
        padding: EdgeInsets.all(10.w),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primary),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.textDisabled),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textDisabled),
      onTap: onTap,
    );
  }

  void _showVoiceAssistant(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _VoiceAssistantSheet(
        onNavigate: (route) {
          Navigator.pop(ctx);
          if (route == 'emergency') {
            _showEmergencyAccess(context);
          } else if (route == '/' ||
              route == '/chat' ||
              route == '/favorites') {
            context.go(route);
          } else {
            context.push(route);
          }
        },
      ),
    );
  }

  void _showEmergencyAccess(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Emergency access',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontSize: 20.sp),
            ),
            SizedBox(height: 12.h),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.phone_in_talk, color: AppColors.error),
              title: Text('Primary vet'),
              subtitle: Text('+20 100 000 0000'),
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.medical_information_outlined),
              title: Text('Urgent checklist'),
              subtitle: Text(
                'Breathing, bleeding, temperature, toxin exposure, transport.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Voice Assistant Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _VoiceAssistantSheet extends StatefulWidget {
  const _VoiceAssistantSheet({required this.onNavigate});

  final void Function(String route) onNavigate;

  @override
  State<_VoiceAssistantSheet> createState() => _VoiceAssistantSheetState();
}

class _VoiceAssistantSheetState extends State<_VoiceAssistantSheet>
    with TickerProviderStateMixin {
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _isAvailable = false;
  bool _isListening = false;
  bool _hasNavigated = false;
  String _transcribed = '';
  String _statusText = 'Tap the mic to speak';
  String? _matchedAction;
  double _soundLevel = 0.0;

  late final AnimationController _pulseCtrl;
  late final AnimationController _waveCtrl;
  late final Animation<double> _pulseAnim;

  // Intent → route map
  static const _intents = <String, String>{
    'food': '/reminders',
    'feed': '/reminders',
    'eating': '/reminders',
    'water': '/reminders',
    'drink': '/reminders',
    'play': '/reminders',
    'exercise': '/reminders',
    'reminder': '/reminders',
    'remind': '/reminders',
    'vaccine': '/reminders',
    'vaccination': '/reminders',
    'pet': '/add-pet',
    'add pet': '/add-pet',
    'new pet': '/add-pet',
    'adopt': '/applications',
    'adoption': '/applications',
    'application': '/applications',
    'history': '/applications',
    'emergency': 'emergency',
    'vet': 'emergency',
    'doctor': 'emergency',
    'urgent': 'emergency',
    'hospital': 'emergency',
    'favorite': '/favorites',
    'favorites': '/favorites',
    'saved pets': '/favorites',
    'saved': '/favorites',
    'chat': '/chat',
    'message': '/chat',
    'messages': '/chat',
    'conversation': '/chat',
    'lost': '/lost-found',
    'found': '/lost-found',
    'missing': '/lost-found',
    'report missing': '/lost-found',
    'verify': '/verification',
    'verification': '/verification',
    'badge': '/verification',
    'home': '/',
    'browse': '/',
    'explore': '/',
    'offer pet': '/add-pet',
    'list pet': '/add-pet',
    'rehome': '/add-pet',
  };

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _pulseAnim = Tween<double>(
      begin: 1.0,
      end: 1.18,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    final available = await _speech.initialize(
      onStatus: _onStatus,
      onError: (e) {
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _statusText = 'Error: ${e.errorMsg}';
        });
      },
    );
    if (mounted) {
      setState(() {
        _isAvailable = available;
        if (!available) _statusText = 'Microphone not available';
      });
    }
  }

  void _onStatus(String status) {
    if (!mounted) return;
    if (status == 'done' || status == 'notListening') {
      setState(() {
        _isListening = false;
        _soundLevel = 0;
        if (_transcribed.isEmpty) _statusText = 'Tap the mic to speak';
      });
      _tryMatchIntent();
    }
  }

  Future<void> _toggleListening() async {
    if (!_isAvailable) return;
    if (_isListening) {
      await _speech.stop();
      setState(() {
        _isListening = false;
        _soundLevel = 0;
      });
      _tryMatchIntent();
      return;
    }

    setState(() {
      _transcribed = '';
      _matchedAction = null;
      _hasNavigated = false;
      _statusText = 'Listening…';
      _isListening = true;
    });

    await _speech.listen(
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _transcribed = result.recognizedWords;
        });
        if (result.finalResult) {
          _tryMatchIntent();
        }
      },
      onSoundLevelChange: (level) {
        if (!mounted) return;
        setState(() => _soundLevel = (level + 2) / 12); // normalise 0..1
      },
      listenOptions: stt.SpeechListenOptions(
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: false,
      ),
    );
  }

  void _tryMatchIntent() {
    if (_transcribed.isEmpty || _hasNavigated) return;
    final lower = _transcribed.toLowerCase();
    String? route;
    String? action;
    for (final entry in _intents.entries) {
      if (lower.contains(entry.key)) {
        route = entry.value;
        action = _actionLabel(route);
        break;
      }
    }
    if (route != null) {
      _hasNavigated = true;
      _matchedAction = action;
      setState(() => _statusText = 'Got it! Opening…');
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) widget.onNavigate(route!);
      });
    } else {
      setState(() => _statusText = "Sorry, I didn't recognise that command.");
    }
  }

  String _actionLabel(String route) {
    return switch (route) {
      '/reminders' => 'reminders',
      '/add-pet' => 'add pet',
      '/applications' => 'adoption requests',
      '/favorites' => 'favorites',
      '/chat' => 'chat',
      '/lost-found' => 'lost and found',
      '/verification' => 'verification',
      '/' => 'home',
      'emergency' => 'emergency vet',
      _ => 'screen',
    };
  }

  @override
  void dispose() {
    _speech.cancel();
    _pulseCtrl.dispose();
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C2E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 40.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Title ──────────────────────────────────────────────────────
          Row(
            children: [
              Icon(
                Icons.record_voice_over_outlined,
                color: AppColors.primary,
                size: 22.sp,
              ),
              SizedBox(width: 8.w),
              Text(
                'Voice Assistant',
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(fontSize: 20.sp),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            'Speak a care command and I\'ll take you there.',
            style: TextStyle(color: AppColors.textDisabled, fontSize: 13.sp),
          ),
          SizedBox(height: 28.h),

          // ── Mic button + wave ───────────────────────────────────────────
          GestureDetector(
            onTap: _toggleListening,
            child: AnimatedBuilder(
              animation: _pulseCtrl,
              builder: (_, child) {
                final scale = _isListening ? _pulseAnim.value : 1.0;
                return Transform.scale(scale: scale, child: child);
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer glow ring
                  if (_isListening)
                    AnimatedBuilder(
                      animation: _waveCtrl,
                      builder: (context, child) => CustomPaint(
                        size: Size(130.r, 130.r),
                        painter: _WaveRingPainter(
                          progress: _waveCtrl.value,
                          soundLevel: _soundLevel,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  Container(
                    width: 90.r,
                    height: 90.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: _isListening
                            ? [
                                AppColors.primary,
                                AppColors.primary.withValues(alpha: 0.75),
                              ]
                            : [
                                AppColors.primary.withValues(alpha: 0.15),
                                AppColors.primary.withValues(alpha: 0.05),
                              ],
                      ),
                      boxShadow: _isListening
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.5),
                                blurRadius: 24,
                                spreadRadius: 4,
                              ),
                            ]
                          : [],
                    ),
                    child: Icon(
                      _isListening ? Icons.mic : Icons.mic_none_outlined,
                      size: 38.sp,
                      color: _isListening ? Colors.white : AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 20.h),

          // ── Status / transcription ──────────────────────────────────────
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _transcribed.isNotEmpty
                ? Container(
                    key: const ValueKey('transcript'),
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      '"$_transcribed"',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontStyle: FontStyle.italic,
                        color: scheme.onSurface,
                      ),
                    ),
                  )
                : Text(
                    _statusText,
                    key: const ValueKey('status'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textDisabled,
                      fontSize: 14.sp,
                    ),
                  ),
          ),
          if (_matchedAction != null) ...[
            SizedBox(height: 10.h),
            Chip(
              avatar: const Icon(Icons.navigation_outlined, size: 16),
              label: Text('Matched: $_matchedAction'),
              backgroundColor: AppColors.success.withValues(alpha: 0.12),
            ),
          ],
          SizedBox(height: 28.h),

          // ── Example commands ────────────────────────────────────────────
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Try saying:',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.sp),
            ),
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: const [
              _SampleChip('"Log food"', Icons.restaurant),
              _SampleChip('"Water reminder"', Icons.water_drop_outlined),
              _SampleChip('"Play time"', Icons.sports_tennis),
              _SampleChip('"Add a pet"', Icons.pets_outlined),
              _SampleChip('"Favorites"', Icons.favorite_border_rounded),
              _SampleChip('"Open chat"', Icons.chat_bubble_outline),
              _SampleChip('"Lost and found"', Icons.manage_search),
              _SampleChip('"Emergency vet"', Icons.local_hospital_outlined),
              _SampleChip('"Adoption history"', Icons.history_rounded),
            ],
          ),

          // Not-available warning
          if (!_isAvailable && _statusText.contains('not'))
            Padding(
              padding: EdgeInsets.only(top: 16.h),
              child: Text(
                '⚠️ Microphone not available on this device/emulator.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: 12.sp,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sample command chip
// ─────────────────────────────────────────────────────────────────────────────

class _SampleChip extends StatelessWidget {
  const _SampleChip(this.label, this.icon);
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 16.sp, color: AppColors.primary),
      label: Text(label, style: TextStyle(fontSize: 12.sp)),
      backgroundColor: AppColors.primary.withValues(alpha: 0.08),
      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.2)),
      padding: EdgeInsets.symmetric(horizontal: 4.w),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Wave ring painter (animated listening indicator)
// ─────────────────────────────────────────────────────────────────────────────

class _WaveRingPainter extends CustomPainter {
  _WaveRingPainter({
    required this.progress,
    required this.soundLevel,
    required this.color,
  });

  final double progress;
  final double soundLevel;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width / 2;
    final paint = Paint()..style = PaintingStyle.stroke;

    for (int i = 0; i < 3; i++) {
      final phase = (progress + i * 0.33) % 1.0;
      final radius = baseRadius * (0.55 + phase * 0.45);
      final opacity = (1 - phase) * (0.25 + soundLevel * 0.4);
      paint
        ..color = color.withValues(alpha: opacity.clamp(0, 1))
        ..strokeWidth = 2 + soundLevel * 3;
      canvas.drawCircle(center, radius, paint);
    }

    // Bar equaliser at bottom
    final barCount = 5;
    final barW = 4.0;
    final barSpacing = 8.0;
    final totalW = barCount * barW + (barCount - 1) * barSpacing;
    final startX = center.dx - totalW / 2;
    final maxBarH = 20.0;

    final barPaint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = barW;

    for (int i = 0; i < barCount; i++) {
      final x = startX + i * (barW + barSpacing) + barW / 2;
      final barPhase = (progress * 2 + i * 0.4) % 1.0;
      final h =
          maxBarH *
          (0.2 + 0.8 * math.sin(barPhase * math.pi).abs()) *
          (0.3 + soundLevel * 0.7);
      final y = size.height - 8;
      canvas.drawLine(Offset(x, y), Offset(x, y - h), barPaint);
    }
  }

  @override
  bool shouldRepaint(_WaveRingPainter old) =>
      old.progress != progress ||
      old.soundLevel != soundLevel ||
      old.color != color;
}
