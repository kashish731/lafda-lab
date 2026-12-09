import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../domain/companion/companion_models.dart';
import '../../domain/companion/companion_protocol.dart';

/// Listens for local Wi-Fi UDP room beacons advertised by nearby LAFDA LAB
/// hosts so guests can join with one tap instead of typing an IP address.
///
/// Fails silently if UDP broadcast is unavailable in the environment.
class LanRoomDiscovery {
  LanRoomDiscovery({this.port = CompanionProtocol.discoveryPort});

  final int port;
  RawDatagramSocket? _socket;
  Timer? _pruneTimer;
  final Map<String, DiscoveredRoom> _rooms = {};
  final StreamController<List<DiscoveredRoom>> _controller =
      StreamController<List<DiscoveredRoom>>.broadcast();
  bool _disposed = false;

  Stream<List<DiscoveredRoom>> get roomsStream => _controller.stream;
  List<DiscoveredRoom> get currentRooms => List.unmodifiable(_rooms.values);

  Future<void> start() async {
    if (_socket != null || _disposed) return;
    try {
      _socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        port,
        reuseAddress: true,
      );
      _socket!.listen((event) {
        if (event != RawSocketEvent.read || _disposed) return;
        final datagram = _socket?.receive();
        if (datagram == null) return;
        try {
          final decoded = jsonDecode(utf8.decode(datagram.data));
          if (decoded is Map<String, dynamic>) {
            final room = DiscoveredRoom.tryFromBeaconJson(
              decoded,
              datagram.address.address,
              DateTime.now(),
            );
            if (room != null) {
              _rooms[room.endpointKey] = room;
              _emit();
            }
          }
        } catch (_) {}
      });

      _pruneTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        final cutoff = DateTime.now().subtract(const Duration(seconds: 7));
        final before = _rooms.length;
        _rooms.removeWhere((_, room) => room.seenAt.isBefore(cutoff));
        if (_rooms.length != before) _emit();
      });
    } catch (_) {
      // Discovery is purely a convenience; manual join remains available.
    }
  }

  void _emit() {
    if (!_disposed) {
      _controller.add(currentRooms);
    }
  }

  Future<void> stop() async {
    _pruneTimer?.cancel();
    _pruneTimer = null;
    _socket?.close();
    _socket = null;
    _rooms.clear();
  }

  Future<void> dispose() async {
    _disposed = true;
    await stop();
    await _controller.close();
  }
}
