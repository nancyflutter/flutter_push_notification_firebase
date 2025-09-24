import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_push_notification_firebase/screens/notification_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final NotificationService _notificationService = NotificationService();
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  final FirebaseRemoteConfig _remoteConfig = FirebaseRemoteConfig.instance;
  final StreamController<FirebaseRemoteConfig> _streamController = StreamController.broadcast();
  bool isLoading = false;
  Timer? _timer;
  bool _isWelcomeSelected = false;
  bool _isRemoteConfigSelected = false;

  @override
  void initState() {
    super.initState();
    _notificationService.initFCM();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();
    _initRemoteConfig();
  }

  Future<void> _initRemoteConfig() async {
    setState(() => isLoading = true);

    await _remoteConfig.setDefaults({
      'id': 0,
      'name': 'Guest',
      'image': "https://plus.unsplash.com/premium_photo-1673697239981-389164b7b87f?fm=jpg&q=60&w=3000&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxzZWFyY2h8OXx8bmF0dXJlfGVufDB8fDB8fHww",
    });

    await _remoteConfig.setConfigSettings(RemoteConfigSettings(
      fetchTimeout: const Duration(seconds: 10),
      minimumFetchInterval: const Duration(seconds: 5),
    ));

    await _remoteConfig.fetchAndActivate();
    _streamController.add(_remoteConfig);

    setState(() => isLoading = false);

    _timer = Timer.periodic(const Duration(seconds: 10), (_) async {
      await _remoteConfig.fetchAndActivate();
      _streamController.add(_remoteConfig);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _timer?.cancel();
    _streamController.close();
    super.dispose();
  }

  Widget _buildAnimatedTitle(String text, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? Colors.deepPurpleAccent : Colors.white12,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: AnimatedScale(
          scale: isSelected ? 1.1 : 1.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFFE0E0E0),
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Push Notifications & Remote Config")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: _buildAnimatedTitle(
                        "Welcome to Push Notifications",
                        _isWelcomeSelected,
                        () {
                          setState(() {
                            _isWelcomeSelected = !_isWelcomeSelected;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 50),

                  // Divider line
                  Divider(color: Colors.grey.shade700, thickness: 1),
                  const SizedBox(height: 50),
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: _buildAnimatedTitle(
                        "Remote Config Example",
                        _isRemoteConfigSelected,
                        () {
                          setState(() {
                            _isRemoteConfigSelected = !_isRemoteConfigSelected;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 50),
                  StreamBuilder<FirebaseRemoteConfig>(
                    stream: _streamController.stream,
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }

                      final config = snapshot.data!;
                      return Card(
                        color: Theme.of(context).colorScheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 4,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 50,
                                backgroundImage: NetworkImage(config.getString("image")),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                "ID: ${config.getInt("id")}",
                                style: const TextStyle(fontSize: 16, color: Colors.white70),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Name: ${config.getString("name")}",
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
    );
  }
}

Future<void> handleBackgroundMessage(RemoteMessage message) async {
  print('Message: ${message.notification?.title}');
}
