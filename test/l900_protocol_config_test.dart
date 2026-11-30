import 'package:flutter_test/flutter_test.dart';
import 'package:aerofly_l900/core/models/drone_telemetry.dart';
import 'package:aerofly_l900/core/models/flight_settings.dart';
import 'package:aerofly_l900/core/protocol/drone_protocol_adapter.dart';
import 'package:aerofly_l900/core/protocol/l900_protocol_config.dart';
import 'package:aerofly_l900/core/protocol/l900_udp_adapter.dart';

void main() {
  group('L900ProtocolConfig & Pacote UDP', () {
    test('parseHex e toHex fazem ida e volta corretamente', () {
      final bytes = L900ProtocolConfig.parseHex('42 76 EF 00');
      expect(bytes, [0x42, 0x76, 0xEF, 0x00]);
      expect(L900ProtocolConfig.toHex(bytes), '42 76 EF 00');
    });

    test('monta pacote de 8 bytes com header 0x66, footer 0x99 e checksum XOR válido', () {
      final frame = L900UdpAdapter.buildControlPacket(
        stick: const StickInput(roll: 0.5, pitch: -0.5, throttle: 1.0, yaw: 0.0),
        settings: const FlightSettings(sportGain: 1.0),
        speedMode: FlightSpeedMode.sport,
        config: const L900ProtocolConfig(),
        flag: 0x01,
      );

      expect(frame.length, 8);
      expect(frame[0], 0x66);
      expect(frame[7], 0x99);
      expect(frame[5], 0x01);
      final expectedXor = (frame[1] ^ frame[2] ^ frame[3] ^ frame[4] ^ frame[5]) & 0xFF;
      expect(frame[6], expectedXor);
    });
  });
}
