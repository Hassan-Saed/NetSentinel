import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

void main() {
  runApp(const NetSentinelApp());
}

class NetSentinelApp extends StatelessWidget {
  const NetSentinelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NetSentinel',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.dark,
          surface: AppColors.surface,
        ),
        fontFamily: 'Roboto',
      ),
      home: const NetSentinelClientScreen(),
    );
  }
}

class NetSentinelClientScreen extends StatefulWidget {
  const NetSentinelClientScreen({super.key});

  @override
  State<NetSentinelClientScreen> createState() =>
      _NetSentinelClientScreenState();
}

class _NetSentinelClientScreenState extends State<NetSentinelClientScreen> {
  final NetSentinelController controller = NetSentinelController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (!controller.isConnected) {
          return ConnectView(controller: controller);
        }

        return HomeShell(controller: controller);
      },
    );
  }
}

class NetSentinelController extends ChangeNotifier {
  Socket? _socket;
  StreamSubscription<String>? _subscription;
  Timer? _reconnectTimer;

  String host = '10.0.2.2';
  int port = 20197;
  String deviceName = '${Platform.localHostname} Phone';
  String statusText = 'Disconnected';
  String? errorMessage;
  bool isConnecting = false;
  bool isConnected = false;
  bool autoReconnectEnabled = true;
  DateTime? connectedAt;
  int reconnectAttempts = 0;
  bool _manualDisconnect = false;

  final List<NetworkMessage> messages = [];
  final List<NetworkAlert> alerts = [];
  final List<ClientDevice> onlineUsers = [];

  Future<void> connect({
    required String targetHost,
    required int targetPort,
    required String name,
  }) async {
    _reconnectTimer?.cancel();
    _manualDisconnect = false;
    await disconnect(notifyAfter: false);
    host = targetHost.trim();
    port = targetPort;
    deviceName = name.trim().isEmpty ? 'Flutter Mobile' : name.trim();
    isConnecting = true;
    statusText = 'Connecting';
    errorMessage = null;
    notifyListeners();

    try {
      final socket = await Socket.connect(
        host,
        port,
        timeout: const Duration(seconds: 6),
      );

      _socket = socket;
      isConnected = true;
      isConnecting = false;
      reconnectAttempts = 0;
      connectedAt = DateTime.now();
      statusText = 'Connected';
      _upsertCurrentDevice();
      _addSystemMessage('Connected to $host:$port');
      notifyListeners();

      final serverLines = utf8.decoder
          .bind(socket)
          .transform(const LineSplitter());
      _subscription = serverLines.listen(
        _handleServerLine,
        onError: _handleSocketError,
        onDone: () {
          _handleDisconnect('Server closed the connection.');
        },
      );

      sendPacket(_serverMessagePayload('AUTH', 'LOGIN'));
    } on Object catch (error) {
      isConnecting = false;
      isConnected = false;
      statusText = 'Disconnected';
      errorMessage = _friendlySocketError(error);
      _scheduleReconnect(errorMessage!);
      notifyListeners();
    }
  }

  Future<void> disconnect({bool notifyAfter = true}) async {
    if (notifyAfter) {
      _manualDisconnect = true;
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
    }
    await _subscription?.cancel();
    _subscription = null;
    _socket?.destroy();
    _socket = null;
    isConnecting = false;
    isConnected = false;
    statusText = 'Disconnected';
    connectedAt = null;
    onlineUsers.removeWhere((client) => client.name == deviceName);
    if (notifyAfter) {
      _addSystemMessage('Disconnected from server');
      notifyListeners();
    }
  }

  void sendChat(String text) {
    final content = text.trim();
    if (content.isEmpty || !isConnected) return;

    final message = NetworkMessage(
      sender: deviceName,
      content: content,
      time: DateTime.now(),
      incoming: false,
      type: MessageType.chat,
    );
    messages.insert(0, message);
    sendPacket(_serverMessagePayload('CHAT', content));
    notifyListeners();
  }

  void sendStatusUpdate() {
    if (!isConnected) return;
    sendPacket(_serverMessagePayload('SYSTEM', '$deviceName is ONLINE'));
    _addSystemMessage('Status update sent');
    notifyListeners();
  }

  Map<String, Object?> _serverMessagePayload(String type, String content) {
    return {'type': type, 'sender': deviceName, 'content': content};
  }

  void sendPacket(Map<String, Object?> packet) {
    final socket = _socket;
    if (socket == null) return;
    socket.write('${jsonEncode(packet)}\n');
  }

  void _handleServerLine(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return;

    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        _handleJsonMessage(decoded);
        notifyListeners();
        return;
      }
    } on FormatException {
      // Plain-text Java socket messages are still useful to the client UI.
    }

    final lower = trimmed.toLowerCase();
    if (lower.contains('alert') ||
        lower.contains('warning') ||
        lower.contains('disconnect')) {
      alerts.insert(
        0,
        NetworkAlert(
          title: 'Server Alert',
          body: trimmed,
          time: DateTime.now(),
          severity: lower.contains('disconnect')
              ? AlertSeverity.danger
              : AlertSeverity.warning,
        ),
      );
    } else {
      messages.insert(
        0,
        NetworkMessage(
          sender: 'Server',
          content: trimmed,
          time: DateTime.now(),
          incoming: true,
          type: MessageType.server,
        ),
      );
    }
    notifyListeners();
  }

  void _handleJsonMessage(Map<String, dynamic> data) {
    final type = '${data['type'] ?? data['messageType'] ?? ''}'.toUpperCase();
    final sender = '${data['sender'] ?? data['from'] ?? 'Server'}';
    final content =
        '${data['content'] ?? data['message'] ?? data['body'] ?? ''}';

    switch (type) {
      case 'USERS':
      case 'ONLINE_USERS':
      case 'CLIENTS':
        _replaceUsers(
          data['users'] ?? data['clients'] ?? _decodeUsers(content),
        );
        break;
      case 'ALERT':
      case 'BROADCAST_ALERT':
        alerts.insert(
          0,
          NetworkAlert(
            title: '${data['title'] ?? 'Network Alert'}',
            body: content.isEmpty ? '${data['alert'] ?? data}' : content,
            time: _parseTime(data['timestamp']),
            severity: _parseSeverity(data['severity']),
          ),
        );
        break;
      case 'CHAT':
      case 'MESSAGE':
      case 'BROADCAST':
        messages.insert(
          0,
          NetworkMessage(
            sender: sender,
            content: content.isEmpty ? '$data' : content,
            time: _parseTime(data['timestamp']),
            incoming: true,
            type: MessageType.chat,
          ),
        );
        break;
      case 'SYSTEM':
      case 'AUTH':
        final systemText = content.isEmpty ? 'Server OK' : content;
        _syncUserFromSystemContent(systemText);
        messages.insert(
          0,
          NetworkMessage(
            sender: sender,
            content: systemText,
            time: _parseTime(data['timestamp']),
            incoming: true,
            type: MessageType.server,
          ),
        );
        break;
      case 'ERROR':
        errorMessage = content.isEmpty ? 'Server returned an error.' : content;
        _manualDisconnect = true;
        alerts.insert(
          0,
          NetworkAlert(
            title: 'Server Error',
            body: errorMessage!,
            time: DateTime.now(),
            severity: AlertSeverity.danger,
          ),
        );
        _handleDisconnect(errorMessage!);
        break;
      case 'STATUS':
      case 'ACK':
        _addSystemMessage(content.isEmpty ? 'Server OK' : content);
        break;
      default:
        messages.insert(
          0,
          NetworkMessage(
            sender: sender,
            content: content.isEmpty ? '$data' : content,
            time: _parseTime(data['timestamp']),
            incoming: true,
            type: MessageType.server,
          ),
        );
    }
  }

  void _replaceUsers(Object? rawUsers) {
    if (rawUsers is! List) return;
    onlineUsers
      ..clear()
      ..addAll(
        rawUsers.map((raw) {
          if (raw is Map<String, dynamic>) {
            return ClientDevice(
              name: '${raw['name'] ?? raw['deviceName'] ?? 'Unknown Device'}',
              ipAddress: '${raw['ip'] ?? raw['ipAddress'] ?? '-'}',
              status: '${raw['status'] ?? 'Online'}',
              lastSeen: _parseTime(raw['lastSeen']),
            );
          }
          return ClientDevice(
            name: '$raw',
            ipAddress: '-',
            status: 'Online',
            lastSeen: DateTime.now(),
          );
        }),
      );
    _upsertCurrentDevice();
  }

  Object? _decodeUsers(String content) {
    if (content.isEmpty) return null;
    try {
      return jsonDecode(content);
    } on FormatException {
      return content
          .split(',')
          .map((name) => name.trim())
          .where((name) => name.isNotEmpty)
          .toList();
    }
  }

  void _syncUserFromSystemContent(String content) {
    const joinedChat = ' joined the chat!';
    const joinedServer = ' joined the server.';
    const leftChat = ' left the chat!';

    if (content.endsWith(joinedChat)) {
      _upsertUser(content.replaceFirst(joinedChat, ''));
      return;
    }
    if (content.endsWith(joinedServer)) {
      _upsertUser(content.replaceFirst(joinedServer, ''));
      return;
    }
    if (content.endsWith(leftChat)) {
      final username = content.replaceFirst(leftChat, '');
      onlineUsers.removeWhere((client) => client.name == username);
    }
  }

  void _upsertCurrentDevice() {
    _upsertUser(deviceName, ipAddress: host);
  }

  void _upsertUser(String username, {String ipAddress = '-'}) {
    final cleanName = username.trim();
    if (cleanName.isEmpty || cleanName.toLowerCase() == 'null') return;

    final current = ClientDevice(
      name: cleanName,
      ipAddress: ipAddress,
      status: 'Online',
      lastSeen: DateTime.now(),
    );
    final index = onlineUsers.indexWhere((client) => client.name == cleanName);
    if (index == -1) {
      onlineUsers.insert(0, current);
    } else {
      onlineUsers[index] = current;
    }
  }

  void _handleSocketError(Object error) {
    errorMessage = _friendlySocketError(error);
    _handleDisconnect(errorMessage ?? 'Socket error');
  }

  void _handleDisconnect(String reason) {
    if (!isConnected && _socket == null) return;
    _socket?.destroy();
    _socket = null;
    isConnected = false;
    isConnecting = false;
    statusText = 'Disconnected';
    onlineUsers.removeWhere((client) => client.name == deviceName);
    alerts.insert(
      0,
      NetworkAlert(
        title: 'Connection Lost',
        body: reason,
        time: DateTime.now(),
        severity: AlertSeverity.danger,
      ),
    );
    _scheduleReconnect(reason);
    notifyListeners();
  }

  void _scheduleReconnect(String reason) {
    if (_manualDisconnect || !autoReconnectEnabled) return;

    _reconnectTimer?.cancel();
    reconnectAttempts += 1;
    final delaySeconds = (2 + reconnectAttempts * 2).clamp(3, 30);
    statusText = 'Reconnecting in ${delaySeconds}s';

    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
      connect(targetHost: host, targetPort: port, name: deviceName);
    });

    if (!reason.toLowerCase().contains('reconnect')) {
      _addSystemMessage('Auto reconnect scheduled in ${delaySeconds}s.');
    }
  }

  @override
  void dispose() {
    _manualDisconnect = true;
    _reconnectTimer?.cancel();
    _socket?.destroy();
    super.dispose();
  }

  void _addSystemMessage(String content) {
    messages.insert(
      0,
      NetworkMessage(
        sender: 'System',
        content: content,
        time: DateTime.now(),
        incoming: true,
        type: MessageType.server,
      ),
    );
  }

  DateTime _parseTime(Object? value) {
    if (value is String) {
      return DateTime.tryParse(value)?.toLocal() ?? DateTime.now();
    }
    return DateTime.now();
  }

  AlertSeverity _parseSeverity(Object? value) {
    final severity = '$value'.toLowerCase();
    if (severity.contains('danger') || severity.contains('high')) {
      return AlertSeverity.danger;
    }
    if (severity.contains('success') || severity.contains('info')) {
      return AlertSeverity.success;
    }
    return AlertSeverity.warning;
  }

  String _friendlySocketError(Object error) {
    final text = '$error';
    if (text.contains('Connection refused')) {
      return 'Connection refused. Make sure the Java server is running on $host:$port.';
    }
    if (text.contains('timed out')) {
      return 'Connection timed out. Check the host IP, port, and firewall.';
    }
    return text;
  }
}

class ConnectView extends StatefulWidget {
  const ConnectView({super.key, required this.controller});

  final NetSentinelController controller;

  @override
  State<ConnectView> createState() => _ConnectViewState();
}

class _ConnectViewState extends State<ConnectView> {
  late final TextEditingController hostController;
  late final TextEditingController portController;
  late final TextEditingController nameController;

  @override
  void initState() {
    super.initState();
    hostController = TextEditingController(text: widget.controller.host);
    portController = TextEditingController(text: '${widget.controller.port}');
    nameController = TextEditingController(text: widget.controller.deviceName);
  }

  @override
  void dispose() {
    hostController.dispose();
    portController.dispose();
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          children: [
            const SizedBox(height: 8),
            const ShieldMark(size: 96),
            const SizedBox(height: 18),
            Text(
              'NetSentinel',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Mobile client for WiFi monitoring alerts and chat',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 28),
            InputPanel(
              children: [
                NetTextField(
                  controller: nameController,
                  label: 'Device name',
                  icon: Icons.phone_android_rounded,
                ),
                const SizedBox(height: 14),
                NetTextField(
                  controller: hostController,
                  label: 'Server IP address',
                  icon: Icons.dns_rounded,
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    QuickHostChip(
                      label: 'Android emulator',
                      value: '10.0.2.2',
                      onSelected: _setHost,
                    ),
                    QuickHostChip(
                      label: 'Localhost',
                      value: '127.0.0.1',
                      onSelected: _setHost,
                    ),
                    QuickHostChip(
                      label: 'Genymotion',
                      value: '10.0.3.2',
                      onSelected: _setHost,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                NetTextField(
                  controller: portController,
                  label: 'Port',
                  icon: Icons.settings_ethernet_rounded,
                  keyboardType: TextInputType.number,
                ),
                if (widget.controller.errorMessage != null) ...[
                  const SizedBox(height: 14),
                  StatusBanner(
                    icon: Icons.error_outline_rounded,
                    color: AppColors.danger,
                    text: widget.controller.errorMessage!,
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: widget.controller.isConnecting ? null : _connect,
                    icon: widget.controller.isConnecting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.link_rounded),
                    label: Text(
                      widget.controller.isConnecting ? 'CONNECTING' : 'CONNECT',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const StatusBanner(
              icon: Icons.info_outline_rounded,
              color: AppColors.info,
              text:
                  'Use 10.0.2.2 on Android emulator. Use your PC LAN IP on a real phone.',
            ),
          ],
        ),
      ),
    );
  }

  void _setHost(String value) {
    hostController.text = value;
  }

  void _connect() {
    final parsedPort = int.tryParse(portController.text.trim());
    if (parsedPort == null || parsedPort <= 0 || parsedPort > 65535) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid port number')),
      );
      return;
    }

    widget.controller.connect(
      targetHost: hostController.text,
      targetPort: parsedPort,
      name: nameController.text,
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final NetSentinelController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardView(controller: widget.controller),
      ChatView(controller: widget.controller),
      AlertsView(controller: widget.controller),
      ProfileView(controller: widget.controller),
    ];

    return Scaffold(
      body: SafeArea(child: pages[selectedIndex]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) => setState(() {
          selectedIndex = index;
        }),
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primary.withValues(alpha: .22),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_none_rounded),
            selectedIcon: Icon(Icons.notifications_rounded),
            label: 'Alerts',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.controller});

  final NetSentinelController controller;

  @override
  Widget build(BuildContext context) {
    final latestAlerts = controller.alerts.take(3).toList();
    final latestMessages = controller.messages.take(4).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      children: [
        AppHeader(
          title: 'Dashboard',
          subtitle: 'Hello, ${controller.deviceName}',
          trailing: IconButton.filledTonal(
            tooltip: 'Send status',
            onPressed: controller.sendStatusUpdate,
            icon: const Icon(Icons.sync_rounded),
          ),
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.34,
          children: [
            MetricCard(
              label: 'Online Users',
              value: '${controller.onlineUsers.length}',
              icon: Icons.groups_rounded,
              color: AppColors.info,
            ),
            MetricCard(
              label: 'Messages',
              value: '${controller.messages.length}',
              icon: Icons.forum_rounded,
              color: AppColors.success,
            ),
            MetricCard(
              label: 'Alerts',
              value: '${controller.alerts.length}',
              icon: Icons.warning_rounded,
              color: AppColors.warning,
            ),
            MetricCard(
              label: 'Status',
              value: controller.statusText,
              icon: Icons.wifi_tethering_rounded,
              color: AppColors.primary,
            ),
          ],
        ),
        const SizedBox(height: 18),
        SectionHeader(
          title: 'Online Clients',
          action: '${controller.host}:${controller.port}',
        ),
        const SizedBox(height: 10),
        if (controller.onlineUsers.isEmpty)
          const EmptyPanel(text: 'No online clients received yet')
        else
          ...controller.onlineUsers.map((client) => ClientTile(client: client)),
        const SizedBox(height: 18),
        const SectionHeader(title: 'Recent Alerts'),
        const SizedBox(height: 10),
        if (latestAlerts.isEmpty)
          const EmptyPanel(text: 'No alerts yet')
        else
          ...latestAlerts.map((alert) => AlertTile(alert: alert)),
        const SizedBox(height: 18),
        const SectionHeader(title: 'Recent Activity'),
        const SizedBox(height: 10),
        if (latestMessages.isEmpty)
          const EmptyPanel(text: 'No messages yet')
        else
          ...latestMessages.map((message) => ActivityTile(message: message)),
      ],
    );
  }
}

class ChatView extends StatefulWidget {
  const ChatView({super.key, required this.controller});

  final NetSentinelController controller;

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final TextEditingController messageController = TextEditingController();

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
          child: AppHeader(
            title: 'Chat',
            subtitle: 'Server broadcast and client messages',
            trailing: IconButton.filledTonal(
              tooltip: 'Send status',
              onPressed: widget.controller.sendStatusUpdate,
              icon: const Icon(Icons.verified_rounded),
            ),
          ),
        ),
        Expanded(
          child: widget.controller.messages.isEmpty
              ? const Center(child: EmptyPanel(text: 'No chat messages yet'))
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                  itemCount: widget.controller.messages.length,
                  itemBuilder: (context, index) {
                    return ChatBubble(
                      message: widget.controller.messages[index],
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: messageController,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  tooltip: 'Send',
                  onPressed: _sendMessage,
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _sendMessage() {
    widget.controller.sendChat(messageController.text);
    messageController.clear();
  }
}

class AlertsView extends StatelessWidget {
  const AlertsView({super.key, required this.controller});

  final NetSentinelController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      children: [
        const AppHeader(
          title: 'Alerts',
          subtitle: 'Broadcast alerts from the Java server',
        ),
        const SizedBox(height: 18),
        if (controller.alerts.isEmpty)
          const EmptyPanel(text: 'No alerts received yet')
        else
          ...controller.alerts.map((alert) => AlertTile(alert: alert)),
      ],
    );
  }
}

class ProfileView extends StatelessWidget {
  const ProfileView({super.key, required this.controller});

  final NetSentinelController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      children: [
        const AppHeader(
          title: 'Profile',
          subtitle: 'Client connection details',
        ),
        const SizedBox(height: 18),
        InputPanel(
          children: [
            Center(
              child: CircleAvatar(
                radius: 38,
                backgroundColor: AppColors.primary,
                child: Text(
                  controller.deviceName.characters.first.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ProfileRow(label: 'Device', value: controller.deviceName),
            ProfileRow(
              label: 'Server',
              value: '${controller.host}:${controller.port}',
            ),
            ProfileRow(label: 'Status', value: controller.statusText),
            ProfileRow(
              label: 'Connected since',
              value: controller.connectedAt == null
                  ? '-'
                  : formatTime(controller.connectedAt!),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: controller.disconnect,
              icon: const Icon(Icons.power_settings_new_rounded),
              label: const Text('DISCONNECT'),
            ),
          ],
        ),
      ],
    );
  }
}

class InputPanel extends StatelessWidget {
  const InputPanel({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class NetTextField extends StatelessWidget {
  const NetTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: AppColors.field,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }
}

class QuickHostChip extends StatelessWidget {
  const QuickHostChip({
    super.key,
    required this.label,
    required this.value,
    required this.onSelected,
  });

  final String label;
  final String value;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: const Icon(Icons.router_rounded, size: 16),
      label: Text(label),
      onPressed: () => onSelected(value),
      backgroundColor: AppColors.field,
      side: const BorderSide(color: AppColors.border),
    );
  }
}

class ShieldMark extends StatelessWidget {
  const ShieldMark({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary, width: 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: .28),
              blurRadius: 28,
            ),
          ],
        ),
        child: const Icon(
          Icons.security_rounded,
          size: 52,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const ShieldMark(size: 46),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(label, style: const TextStyle(color: AppColors.muted)),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.action});

  final String title;
  final String? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (action != null)
          Text(action!, style: const TextStyle(color: AppColors.muted)),
      ],
    );
  }
}

class ClientTile extends StatelessWidget {
  const ClientTile({super.key, required this.client});

  final ClientDevice client;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: AppColors.field,
            child: Icon(Icons.phone_android_rounded, color: AppColors.info),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  client.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${client.ipAddress} • ${formatTime(client.lastSeen)}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const Icon(Icons.circle, size: 10, color: AppColors.success),
        ],
      ),
    );
  }
}

class ActivityTile extends StatelessWidget {
  const ActivityTile({super.key, required this.message});

  final NetworkMessage message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            message.type == MessageType.chat
                ? Icons.chat_rounded
                : Icons.settings_input_antenna_rounded,
            color: AppColors.info,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.sender,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message.content,
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
          Text(
            formatTime(message.time),
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class AlertTile extends StatelessWidget {
  const AlertTile({super.key, required this.alert});

  final NetworkAlert alert;

  @override
  Widget build(BuildContext context) {
    final color = switch (alert.severity) {
      AlertSeverity.danger => AppColors.danger,
      AlertSeverity.warning => AppColors.warning,
      AlertSeverity.success => AppColors.success,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  alert.body,
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
          Text(
            formatTime(alert.time),
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.message});

  final NetworkMessage message;

  @override
  Widget build(BuildContext context) {
    final alignRight = !message.incoming;
    final color = alignRight ? AppColors.primary : AppColors.surface;

    return Align(
      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .76,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
          border: alignRight ? null : Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: alignRight
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Text(
              message.sender,
              style: TextStyle(
                color: alignRight ? Colors.white : AppColors.info,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Text(message.content, style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 4),
            Text(
              formatTime(message.time),
              style: TextStyle(
                color: alignRight ? Colors.white70 : AppColors.muted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: .28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.muted),
      ),
    );
  }
}

class ProfileRow extends StatelessWidget {
  const ProfileRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: AppColors.muted)),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class NetworkMessage {
  const NetworkMessage({
    required this.sender,
    required this.content,
    required this.time,
    required this.incoming,
    required this.type,
  });

  final String sender;
  final String content;
  final DateTime time;
  final bool incoming;
  final MessageType type;
}

class NetworkAlert {
  const NetworkAlert({
    required this.title,
    required this.body,
    required this.time,
    required this.severity,
  });

  final String title;
  final String body;
  final DateTime time;
  final AlertSeverity severity;
}

class ClientDevice {
  const ClientDevice({
    required this.name,
    required this.ipAddress,
    required this.status,
    required this.lastSeen,
  });

  final String name;
  final String ipAddress;
  final String status;
  final DateTime lastSeen;
}

enum MessageType { chat, server }

enum AlertSeverity { success, warning, danger }

class AppColors {
  static const Color background = Color(0xFF070B12);
  static const Color surface = Color(0xFF101827);
  static const Color field = Color(0xFF182235);
  static const Color border = Color(0xFF263449);
  static const Color primary = Color(0xFF7C4DFF);
  static const Color info = Color(0xFF35C2FF);
  static const Color success = Color(0xFF28D17C);
  static const Color warning = Color(0xFFFFB84D);
  static const Color danger = Color(0xFFFF4E5F);
  static const Color muted = Color(0xFF94A3B8);
}

String formatTime(DateTime time) {
  final local = time.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
