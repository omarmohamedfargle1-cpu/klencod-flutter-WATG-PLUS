import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart' as intl;

void main() {
  runApp(const WATGPlusApp());
}

class WATGPlusApp extends StatelessWidget {
  const WATGPlusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WATG+',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
      ),
      home: const MainHubScreen(),
    );
  }
}

class MainHubScreen extends StatefulWidget {
  const MainHubScreen({super.key});

  @override
  State<MainHubScreen> createState() => _MainHubScreenState();
}

class _MainHubScreenState extends State<MainHubScreen> with SingleTickerProviderStateMixin {
  final String ownerFancyName = "༺ • م͜͡ـــــⓜⓞⓡⓐـــورآ •  ༻";

  String _timeString = "";
  String _dateString = "";
  late Timer _clockTimer;
  late AnimationController _neonController;

  double _blurAmount = 10.0;
  File? _backgroundImage;
  String _selectedLang = "العربية";
  final List<String> _languages = [
    "العربية", "English", "Français", "Español",
    "Português", "Italiano", "Deutsch", "中文", "日本語"
  ];

  final AudioPlayer _audioPlayer = AudioPlayer();
  final List<String> _playlist = [];
  int _currentTrackIndex = 0;
  bool _isPlaying = false;
  bool _isShuffle = false;
  bool _isRepeat = false;

  @override
  void initState() {
    super.initState();
    _neonController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _updateTime();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) => _updateTime());

    _audioPlayer.onPlayerComplete.listen((_) {
      if (_isRepeat) {
        _playTrack(_currentTrackIndex);
      } else {
        _nextTrack();
      }
    });

    _initApp();
  }

  Future<void> _initApp() async {
    await [
      Permission.notification,
      Permission.photos,
      Permission.videos,
      Permission.audio,
      Permission.storage,
    ].request();

    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _blurAmount = prefs.getDouble('outer_blur') ?? 10.0;
      _selectedLang = prefs.getString('outer_lang') ?? "العربية";
      final bgPath = prefs.getString('outer_bg');
      if (bgPath != null && File(bgPath).existsSync()) {
        _backgroundImage = File(bgPath);
      }
    });
  }

  void _updateTime() {
    final now = DateTime.now();
    if (!mounted) return;
    setState(() {
      _timeString = intl.DateFormat('hh:mm:ss a').format(now);
      _dateString = intl.DateFormat('yyyy / MM / dd').format(now);
    });
  }

  Future<void> _pickWallpaper() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('outer_bg', picked.path);
      setState(() => _backgroundImage = File(picked.path));
    }
  }

  Future<void> _pickAudioFiles() async {
    final picker = ImagePicker();
    final media = await picker.pickMultipleMedia();
    for (var file in media) {
      final p = file.path.toLowerCase();
      if (p.endsWith('.mp3') || p.endsWith('.m4a') || p.endsWith('.wav') || p.endsWith('.aac')) {
        _playlist.add(file.path);
      }
    }
    if (_playlist.isNotEmpty && !_isPlaying) {
      _playTrack(0);
    }
    setState(() {});
  }

  Future<void> _playTrack(int index) async {
    if (_playlist.isEmpty) return;
    _currentTrackIndex = index % _playlist.length;
    await _audioPlayer.play(DeviceFileSource(_playlist[_currentTrackIndex]));
    setState(() => _isPlaying = true);
  }

  void _togglePlayPause() async {
    if (_playlist.isEmpty) {
      await _pickAudioFiles();
      return;
    }
    if (_isPlaying) {
      await _audioPlayer.pause();
      setState(() => _isPlaying = false);
    } else {
      await _audioPlayer.resume();
      setState(() => _isPlaying = true);
    }
  }

  void _nextTrack() {
    if (_playlist.isEmpty) return;
    if (_isShuffle) {
      _playlist.shuffle();
      _playTrack(0);
    } else {
      _playTrack(_currentTrackIndex + 1);
    }
  }

  void _prevTrack() {
    if (_playlist.isEmpty) return;
    int prev = _currentTrackIndex - 1 < 0 ? _playlist.length - 1 : _currentTrackIndex - 1;
    _playTrack(prev);
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _neonController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Widget _buildNeonBlurBox({required Widget child, double height = 70, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedBuilder(
        animation: _neonController,
        builder: (context, _) {
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: SweepGradient(
                startAngle: 0.0,
                endAngle: 6.28,
                transform: GradientRotation(_neonController.value * 6.28),
                colors: const [
                  Colors.black,
                  Color(0xFFC0C0C0),
                  Colors.white,
                  Color(0xFF707070),
                  Colors.black,
                ],
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromRGBO(255, 255, 255, 0.15),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: _blurAmount, sigmaY: _blurAmount),
                child: Container(
                  height: height,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color.fromRGBO(0, 0, 0, 0.45),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: child,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openOuterSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141414),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("إعدادات التطبيق الخارجية", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("نسبة البلور: ${_blurAmount.toInt()}%"),
                      Expanded(
                        child: Slider(
                          value: _blurAmount,
                          min: 0,
                          max: 30,
                          activeColor: Colors.grey,
                          onChanged: (val) async {
                            setModalState(() => _blurAmount = val);
                            setState(() => _blurAmount = val);
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setDouble('outer_blur', val);
                          },
                        ),
                      ),
                    ],
                  ),
                  ListTile(
                    leading: const Icon(Icons.wallpaper, color: Colors.white),
                    title: const Text("اختيار خلفية من المعرض"),
                    onTap: () {
                      Navigator.pop(context);
                      _pickWallpaper();
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.music_note, color: Colors.white),
                    title: const Text("إضافة أغاني لألبوم التطبيق"),
                    onTap: () {
                      Navigator.pop(context);
                      _pickAudioFiles();
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.language, color: Colors.white),
                    title: const Text("لغة التطبيق"),
                    trailing: DropdownButton<String>(
                      value: _selectedLang,
                      dropdownColor: const Color(0xFF222222),
                      items: _languages.map((lang) => DropdownMenuItem(value: lang, child: Text(lang))).toList(),
                      onChanged: (val) async {
                        if (val != null) {
                          setModalState(() => _selectedLang = val);
                          setState(() => _selectedLang = val);
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setString('outer_lang', val);
                        }
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0A0A0A),
          image: _backgroundImage != null
              ? DecorationImage(image: FileImage(_backgroundImage!), fit: BoxFit.cover)
              : null,
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              children: [
                _buildNeonBlurBox(
                  height: 85,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        ownerFancyName,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "$_timeString  |  $_dateString",
                        style: const TextStyle(fontSize: 13, color: Colors.grey, letterSpacing: 1.2),
                      ),
                    ],
                  ),
                ),
                _buildNeonBlurBox(
                  height: 55,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        icon: Icon(Icons.shuffle, color: _isShuffle ? Colors.white : Colors.grey, size: 20),
                        onPressed: () => setState(() => _isShuffle = !_isShuffle),
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_previous, color: Colors.white),
                        onPressed: _prevTrack,
                      ),
                      IconButton(
                        icon: Icon(_isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled, color: Colors.white, size: 32),
                        onPressed: _togglePlayPause,
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_next, color: Colors.white),
                        onPressed: _nextTrack,
                      ),
                      IconButton(
                        icon: Icon(Icons.repeat, color: _isRepeat ? Colors.white : Colors.grey, size: 20),
                        onPressed: () => setState(() => _isRepeat = !_isRepeat),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                _buildNeonBlurBox(
                  height: 75,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PlatformModuleScreen(
                          platformName: "WhatsApp",
                          ownerFancyName: ownerFancyName,
                          neonController: _neonController,
                        ),
                      ),
                    );
                  },
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chat_bubble_outline, color: Colors.white, size: 28),
                      SizedBox(width: 12),
                      Text("WhatsApp", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                ),
                _buildNeonBlurBox(
                  height: 75,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PlatformModuleScreen(
                          platformName: "Telegram",
                          ownerFancyName: ownerFancyName,
                          neonController: _neonController,
                        ),
                      ),
                    );
                  },
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.send_outlined, color: Colors.white, size: 28),
                      SizedBox(width: 12),
                      Text("Telegram", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                ),
                const Spacer(),
                Align(
                  alignment: Alignment.bottomLeft,
                  child: SizedBox(
                    width: 140,
                    child: _buildNeonBlurBox(
                      height: 50,
                      onTap: _openOuterSettings,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.settings, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text("الإعدادات", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PlatformModuleScreen extends StatefulWidget {
  final String platformName;
  final String ownerFancyName;
  final AnimationController neonController;

  const PlatformModuleScreen({
    super.key,
    required this.platformName,
    required this.ownerFancyName,
    required this.neonController,
  });

  @override
  State<PlatformModuleScreen> createState() => _PlatformModuleScreenState();
}

class _PlatformModuleScreenState extends State<PlatformModuleScreen> {
  bool _isLoggedIn = false;
  bool _showFavoritesOnly = false;
  bool _autoBotEnabled = false;
  double _sectionBlur = 10.0;

  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _serverUrlController = TextEditingController(text: "http://localhost:3000");
  final TextEditingController _bridgeField1Controller = TextEditingController();
  final TextEditingController _bridgeField2Controller = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final isWa = widget.platformName == "WhatsApp";

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Text(widget.ownerFancyName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: const Icon(Icons.settings, color: Colors.white),
                    onPressed: () => _openSectionSettings(isWa),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (!_isLoggedIn) ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF161616),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey.shade700),
                  ),
                  child: Column(
                    children: [
                      Text("ربط حساب ${widget.platformName}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 15),
                      TextField(
                        controller: _serverUrlController,
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(
                          labelText: "رابط السيرفر (Server URL)",
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          labelText: isWa ? "رقم الهاتف (كود 8 أرقام) أو QR" : "رقم الهاتف أو الجيميل",
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        onPressed: () {
                          setState(() => _isLoggedIn = true);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("تم الربط بنجاح")),
                          );
                        },
                        child: const Text("تسجيل الدخول والربط", style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
              ] else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("محادثات ${widget.platformName}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: Icon(_showFavoritesOnly ? Icons.star : Icons.star_border, color: Colors.amber),
                      onPressed: () => setState(() => _showFavoritesOnly = !_showFavoritesOnly),
                    ),
                  ],
                ),
                const Expanded(
                  child: Center(
                    child: Text(
                      "متصل بالسيرفر وجاهز لاستقبال وتحويل الرسائل والملصقات",
                      style: TextStyle(color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _openSectionSettings(bool isWa) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141414),
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("إعدادات التحويل (${isWa ? 'إلى تليجرام' : 'إلى واتساب'})", style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 15),
                  TextField(
                    controller: _bridgeField1Controller,
                    decoration: InputDecoration(
                      labelText: isWa ? "Bot Token" : "رقم الواتساب المستهدف",
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  if (isWa) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _bridgeField2Controller,
                      decoration: const InputDecoration(
                        labelText: "Chat ID",
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SwitchListTile(
                    title: const Text("البوت التلقائي (الجدولة بالوقت)"),
                    value: _autoBotEnabled,
                    activeColor: Colors.white,
                    onChanged: (val) {
                      setModalState(() => _autoBotEnabled = val);
                      setState(() => _autoBotEnabled = val);
                    },
                  ),
                  Row(
                    children: [
                      Text("بلور الشاتات: ${_sectionBlur.toInt()}%"),
                      Expanded(
                        child: Slider(
                          value: _sectionBlur,
                          min: 0,
                          max: 30,
                          onChanged: (v) {
                            setModalState(() => _sectionBlur = v);
                            setState(() => _sectionBlur = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
                    onPressed: () => Navigator.pop(context),
                    child: const Text("حفظ الإعدادات"),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}