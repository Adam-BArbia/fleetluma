import 'package:fleetluma/models/host_snapshot.dart';
import 'package:fleetluma/ui/web_fleet_overview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('resource warnings use thresholds and ignore stale or missing metrics',
      () {
    final warnings = findResourceWarnings([
      _host('demo', AgentStatus.connected, cpu: 80, ram: 85, disk: 90),
      _host('normal', AgentStatus.connected, cpu: 79.9, ram: 84.9, disk: 89.9),
      _host('stale', AgentStatus.stale, cpu: 100, ram: 100, disk: 100),
      _host('pending', AgentStatus.pending),
    ]);

    expect(warnings.map((warning) => warning.metric), ['CPU', 'RAM', 'Disk']);
    expect(warnings.map((warning) => warning.current), [80, 85, 90]);
    expect(warnings.every((warning) => warning.hostName == 'demo'), isTrue);
  });

  test('stale host list contains only agents not reporting', () {
    final hosts = [
      _host('connected', AgentStatus.connected),
      _host('stale', AgentStatus.stale),
      _host('pending', AgentStatus.pending),
    ];

    expect(findStaleHosts(hosts).map((host) => host.name), ['stale']);
  });
}

HostSnapshot _host(String name, AgentStatus status,
    {double cpu = 0, double ram = 0, double disk = 0}) {
  final now = DateTime.utc(2026, 12, 5);
  return HostSnapshot(
    id: name,
    name: name,
    os: 'windows',
    status: status,
    lastSeenAt: now,
    metrics: status == AgentStatus.pending
        ? null
        : HostMetrics(
            cpuPct: cpu,
            ramPct: ram,
            diskPct: disk,
            ramUsedBytes: 0,
            ramTotalBytes: 0,
            diskUsedBytes: 0,
            diskTotalBytes: 0,
            diskPath: 'C:',
            sampledAt: now,
            receivedAt: now,
          ),
  );
}
