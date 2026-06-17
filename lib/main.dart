import 'package:flutter/material.dart';

import 'models/packet.dart';
import 'network/chain_node_controller.dart';
import 'serial/in_memory_serial_link.dart';

const _nodeIds = [1, 2, 3, 4];
const _ink = Color(0xFF111827);
const _muted = Color(0xFF6B7280);
const _surface = Color(0xFFFFFFFF);
const _page = Color(0xFFF5F7FB);
const _line = Color(0xFFE5E7EB);
const _accent = Color(0xFF14B8A6);

void main() {
  runApp(const RelayDemoApp());
}

class RelayDemoApp extends StatelessWidget {
  const RelayDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2563EB),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: _page,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: _ink,
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: scheme.primary, width: 1.4),
          ),
        ),
      ),
      home: const MeshDemoPage(),
    );
  }
}

class MeshDemoPage extends StatefulWidget {
  const MeshDemoPage({super.key});

  @override
  State<MeshDemoPage> createState() => _MeshDemoPageState();
}

class _MeshDemoPageState extends State<MeshDemoPage> {
  final Map<int, ChainNodeController> nodes = {};
  final Map<int, List<String>> logs = {1: [], 2: [], 3: [], 4: []};
  final TextEditingController _messageController =
      TextEditingController(text: 'hello');

  int _sourceNode = 1;
  int _targetNode = 4;

  @override
  void initState() {
    super.initState();
    _buildChain();
  }

  void _buildChain() {
    final link12 = InMemoryLinkPair();
    final link23 = InMemoryLinkPair();
    final link34 = InMemoryLinkPair();

    nodes[1] = ChainNodeController(
      myId: 1,
      downstream: link12.endA,
      onMessageForMe: (p) => _handleMessageForNode(1, p),
    );

    nodes[2] = ChainNodeController(
      myId: 2,
      upstream: link12.endB,
      downstream: link23.endA,
      onMessageForMe: (p) => _handleMessageForNode(2, p),
      onForward: (p) => _logForward(2, p),
    );

    nodes[3] = ChainNodeController(
      myId: 3,
      upstream: link23.endB,
      downstream: link34.endA,
      onMessageForMe: (p) => _handleMessageForNode(3, p),
      onForward: (p) => _logForward(3, p),
    );

    nodes[4] = ChainNodeController(
      myId: 4,
      upstream: link34.endB,
      onMessageForMe: (p) => _handleMessageForNode(4, p),
    );

    for (final n in nodes.values) {
      n.start();
    }
  }

  void _handleMessageForNode(int nodeId, Packet packet) {
    _log(nodeId, 'Received: ${packet.payloadAsText} (from ${packet.src})');

    if (packet.type != Packet.typeData) return;

    final response = 'ack from node $nodeId';
    nodes[nodeId]!.sendTo(packet.src, response, type: Packet.typeAck);
    _log(nodeId, 'Replying to node ${packet.src}');
  }

  void _logForward(int nodeId, Packet packet) {
    _log(
      nodeId,
      'Forwarding "${packet.payloadAsText}" (${packet.src} -> ${packet.dst})',
    );
  }

  void _log(int nodeId, String message) {
    setState(() => logs[nodeId]!.add(message));
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sourceNode == _targetNode) return;

    _log(_sourceNode, 'Sending "$text" -> $_targetNode');
    nodes[_sourceNode]!.sendTo(_targetNode, text);
  }

  void _reset() {
    for (final n in nodes.values) {
      n.dispose();
    }
    nodes.clear();

    setState(() {
      logs.forEach((_, l) => l.clear());
    });
    _buildChain();
  }

  @override
  void dispose() {
    _messageController.dispose();
    for (final n in nodes.values) {
      n.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _sourceNode != _targetNode;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            children: [
              _Header(onReset: _reset),
              const SizedBox(height: 14),
              _ControlPanel(
                sourceNode: _sourceNode,
                targetNode: _targetNode,
                messageController: _messageController,
                canSend: canSend,
                onSourceChanged: (value) {
                  if (value != null) setState(() => _sourceNode = value);
                },
                onTargetChanged: (value) {
                  if (value != null) setState(() => _targetNode = value);
                },
                onSend: _sendMessage,
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Row(
                  children: _nodeIds
                      .map(
                        (id) => Expanded(
                          child: _NodePanel(id: id, log: logs[id]!),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onReset;

  const _Header({required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _ink,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.hub, color: Colors.white),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MESH_COMM',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                  color: _ink,
                ),
              ),
              SizedBox(height: 2),
              Text(
                '4-node relay console with direct-neighbor routing',
                style: TextStyle(fontSize: 12.5, color: _muted),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Reset logs',
          onPressed: onReset,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }
}

class _ControlPanel extends StatelessWidget {
  final int sourceNode;
  final int targetNode;
  final TextEditingController messageController;
  final bool canSend;
  final ValueChanged<int?> onSourceChanged;
  final ValueChanged<int?> onTargetChanged;
  final VoidCallback onSend;

  const _ControlPanel({
    required this.sourceNode,
    required this.targetNode,
    required this.messageController,
    required this.canSend,
    required this.onSourceChanged,
    required this.onTargetChanged,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _surface,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _NodeDropdown(
            label: 'From',
            value: sourceNode,
            onChanged: onSourceChanged,
          ),
          _RouteBadge(sourceNode: sourceNode, targetNode: targetNode),
          _NodeDropdown(
            label: 'To',
            value: targetNode,
            onChanged: onTargetChanged,
          ),
          SizedBox(
            width: 260,
            child: TextField(
              controller: messageController,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Message',
                prefixIcon: Icon(Icons.message_outlined),
              ),
              onSubmitted: (_) => onSend(),
            ),
          ),
          FilledButton.icon(
            onPressed: canSend ? onSend : null,
            icon: const Icon(Icons.send),
            label: Text('Send $sourceNode -> $targetNode'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(150, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteBadge extends StatelessWidget {
  final int sourceNode;
  final int targetNode;

  const _RouteBadge({required this.sourceNode, required this.targetNode});

  @override
  Widget build(BuildContext context) {
    final hops = (targetNode - sourceNode).abs();

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.route, size: 18, color: Color(0xFF475569)),
          const SizedBox(width: 7),
          Text(
            '$hops hop${hops == 1 ? '' : 's'}',
            style: const TextStyle(
              color: Color(0xFF334155),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _NodeDropdown extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int?> onChanged;

  const _NodeDropdown({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130,
      child: DropdownButtonFormField<int>(
        value: value,
        decoration: InputDecoration(
          isDense: true,
          labelText: label,
        ),
        items: _nodeIds
            .map(
              (id) => DropdownMenuItem(
                value: id,
                child: Text('Node $id'),
              ),
            )
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}

class _NodePanel extends StatelessWidget {
  final int id;
  final List<String> log;

  const _NodePanel({required this.id, required this.log});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: _surface,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 14,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            decoration: const BoxDecoration(
              color: _ink,
              borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _accent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$id',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Node $id',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _LogCountBadge(count: log.length),
              ],
            ),
          ),
          Expanded(
            child: log.isEmpty
                ? const Center(
                    child: Text(
                      'Waiting',
                      style: TextStyle(color: Color(0xFF9CA3AF)),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(10),
                    itemCount: log.length,
                    itemBuilder: (context, index) {
                      return _LogEntry(message: log[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _LogCountBadge extends StatelessWidget {
  final int count;

  const _LogCountBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 28),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0x1FFFFFFF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _LogEntry extends StatelessWidget {
  final String message;

  const _LogEntry({required this.message});

  @override
  Widget build(BuildContext context) {
    final style = _LogEntryStyle.fromMessage(message);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: style.background,
        border: Border(left: BorderSide(color: style.color, width: 3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(style.icon, color: style.color, size: 16),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.25,
                color: Color(0xFF374151),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogEntryStyle {
  final IconData icon;
  final Color color;
  final Color background;

  const _LogEntryStyle({
    required this.icon,
    required this.color,
    required this.background,
  });

  factory _LogEntryStyle.fromMessage(String message) {
    if (message.startsWith('Sending')) {
      return const _LogEntryStyle(
        icon: Icons.north_east,
        color: Color(0xFF2563EB),
        background: Color(0xFFEFF6FF),
      );
    }
    if (message.startsWith('Received')) {
      return const _LogEntryStyle(
        icon: Icons.call_received,
        color: Color(0xFF059669),
        background: Color(0xFFECFDF5),
      );
    }
    if (message.startsWith('Replying')) {
      return const _LogEntryStyle(
        icon: Icons.reply,
        color: Color(0xFF7C3AED),
        background: Color(0xFFF5F3FF),
      );
    }
    return const _LogEntryStyle(
      icon: Icons.sync_alt,
      color: Color(0xFFEA580C),
      background: Color(0xFFFFF7ED),
    );
  }
}
