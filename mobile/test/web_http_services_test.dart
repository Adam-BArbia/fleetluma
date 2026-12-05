import 'package:fleetluma/data/fleet_api.dart';
import 'package:fleetluma/ui/web_http_services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('service listing uses authenticated workspace scope', () async {
    final api = HttpFleetApi(
      baseUrl: 'https://fleetluma-api.vercel.app',
      tokenProvider: () async => 'test-token',
      workspaceIdProvider: () async => 'workspace-1',
    );
    final client = MockClient((request) async {
      expect(request.url.path, '/api/v1/services');
      expect(request.url.queryParameters['workspace_id'], 'workspace-1');
      expect(request.headers['Authorization'], 'Bearer test-token');
      return http.Response(
          '{"items":[{"id":"service-1",'
          '"name":"FleetLuma Demo","url":"https://demo.example.org/health",'
          '"enabled":true,"status":"HEALTHY",'
          '"checked_at":"2026-11-25T09:00:00Z",'
          '"latency_ms":19.5}]}',
          200);
    });
    final services = await fetchWebServices(api, client: client);
    expect(services.single.hostname, 'demo.example.org');
    expect(services.single.latencyMs, 19.5);
    expect(services.single.status, 'HEALTHY');
  });

  test('service checks preserve failure and unavailable latency', () async {
    final api = HttpFleetApi(
      baseUrl: 'https://fleetluma-api.vercel.app',
      tokenProvider: () async => 'test-token',
    );
    final client = MockClient((request) async {
      expect(request.url.path, '/api/v1/services/service-1/checks');
      expect(request.url.queryParameters['window'], '1h');
      return http.Response(
          '{"items":[{"checked_at":"2026-11-25T09:05:00Z",'
          '"status":"UNHEALTHY","http_code":null,"latency_ms":null,'
          '"failure_kind":"timeout"}]}',
          200);
    });
    final rows =
        await fetchWebServiceChecks(api, 'service-1', '1h', client: client);
    expect(rows.single.status, 'UNHEALTHY');
    expect(rows.single.latencyMs, isNull);
    expect(rows.single.failureKind, 'timeout');
  });

  test('service summary counts healthy uptime and unhealthy checks only', () {
    final checkedAt = DateTime.utc(2026, 11, 25, 9);
    final summary = summarizeServiceChecks([
      ServiceCheck(
        checkedAt: checkedAt,
        status: 'HEALTHY',
        httpCode: 200,
        latencyMs: 20,
        failureKind: 'none',
      ),
      ServiceCheck(
        checkedAt: checkedAt.add(const Duration(minutes: 1)),
        status: 'UNHEALTHY',
        httpCode: 503,
        latencyMs: 15,
        failureKind: 'http_error',
      ),
      ServiceCheck(
        checkedAt: checkedAt.add(const Duration(minutes: 2)),
        status: 'UNKNOWN',
        httpCode: null,
        latencyMs: null,
        failureKind: 'network_error',
      ),
    ]);

    expect(summary.measuredChecks, 2);
    expect(summary.failures, 1);
    expect(summary.failureStreak, 0);
    expect(summary.uptimePercent, 50);
    expect(summary.averageLatencyMs, 17.5);
    expect(summary.peakLatencyMs, 20);
    expect(summary.lastSuccessAt, checkedAt);
    expect(summarizeServiceChecks(const []).uptimePercent, isNull);

    final streak = summarizeServiceChecks([
      ServiceCheck(
        checkedAt: checkedAt,
        status: 'HEALTHY',
        httpCode: 200,
        latencyMs: 20,
        failureKind: 'none',
      ),
      ServiceCheck(
        checkedAt: checkedAt.add(const Duration(minutes: 1)),
        status: 'UNHEALTHY',
        httpCode: 503,
        latencyMs: 15,
        failureKind: 'http_error',
      ),
      ServiceCheck(
        checkedAt: checkedAt.add(const Duration(minutes: 2)),
        status: 'UNHEALTHY',
        httpCode: 503,
        latencyMs: 12,
        failureKind: 'http_error',
      ),
    ]);
    expect(streak.failureStreak, 2);
  });

  test('service check CSV exports selected window with safe fields', () {
    final checkedAt = DateTime.utc(2026, 11, 25, 9);
    final csv = makeServiceChecksCsv(
      serviceName: '=Demo, "service"',
      window: '15m',
      checks: [
        ServiceCheck(
          checkedAt: checkedAt,
          status: 'UNHEALTHY',
          httpCode: 503,
          latencyMs: 125.5,
          failureKind: 'http_error',
        ),
      ],
    );

    expect(
        csv,
        contains(
            'service_name,window,checked_at_utc,status,http_code,latency_ms,failure_kind'));
    expect(csv, contains("'=Demo, \"\"service\"\""));
    expect(
        csv,
        contains(
            '"2026-11-25T09:00:00.000Z","UNHEALTHY","503","125.50","http_error"'));
    expect(
      () => makeServiceChecksCsv(
          serviceName: 'demo', window: '7d', checks: const []),
      throwsArgumentError,
    );
  });

  test('fleet service counts distinguish stale and disabled checks', () {
    final now = DateTime.utc(2026, 11, 25, 9);
    MonitoredService service(String id, String status,
            {bool enabled = true, DateTime? checkedAt}) =>
        MonitoredService(
          id: id,
          name: id,
          hostname: 'example.org',
          status: status,
          enabled: enabled,
          checkedAt: checkedAt ?? now,
          latencyMs: null,
        );

    final summary = summarizeServiceStatuses([
      service('healthy', 'HEALTHY'),
      service('unhealthy', 'UNHEALTHY'),
      service('stale', 'HEALTHY',
          checkedAt: now.subtract(const Duration(minutes: 11))),
      service('disabled', 'HEALTHY', enabled: false),
    ], now: now);

    expect(summary.healthy, 1);
    expect(summary.unhealthy, 1);
    expect(summary.unknown, 1);
    expect(summary.disabled, 1);
  });

  test('workspace is required before fetching services', () async {
    var called = false;
    final api = HttpFleetApi(
      baseUrl: 'https://fleetluma-api.vercel.app',
      tokenProvider: () async => 'test-token',
      workspaceIdProvider: () async => null,
    );
    await expectLater(
      fetchWebServices(api, client: MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      })),
      throwsA(isA<FleetAccessDeniedException>()),
    );
    expect(called, isFalse);
  });

  test('unknown service and invalid window never reveal data', () async {
    final api = HttpFleetApi(
      baseUrl: 'https://fleetluma-api.vercel.app',
      tokenProvider: () async => 'test-token',
    );
    await expectLater(
      fetchWebServiceChecks(api, 'private-service', '1h',
          client: MockClient((_) async => http.Response('', 404))),
      throwsA(isA<FleetAccessDeniedException>()),
    );
    await expectLater(
      fetchWebServiceChecks(api, 'service-1', '7d'),
      throwsFormatException,
    );
  });
}
