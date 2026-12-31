import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:life_pilot/event/event_http_requester.dart';
import 'package:life_pilot/event/model_tourism_open_events.dart';
import 'package:life_pilot/event/public_event_refresh.dart';
import 'package:life_pilot/event/service_event_public.dart';
import 'package:life_pilot/utils/repository_cloud_gateway.dart';

class _Gateway extends RepositoryCloudGateway {
  final calls = <String>[];

  @override
  Future<dynamic> rpc(
    String function, {
    Map<String, dynamic> params = const {},
  }) async {
    if (function == 'get_approved_missing_public_event_sources') {
      final urls = params['p_urls'] as List;
      expect(
        urls.where((url) => url == TourismOpenEvents.feedUrl),
        hasLength(1),
      );
      expect(urls.where((url) => '$url'.contains('sNo=0001019')), isEmpty);
      calls.add('approved sources');
      return <String>[];
    }
    expect(function, 'life_pilot_public_event_refresh');
    final action = params['p_action'] as String;
    calls.add(action);
    if (action == 'start') return {'acquired': true, 'token': 'synthetic'};
    expect(action, 'abort');
    expect(params['p_token'], 'synthetic');
    return null;
  }
}

void main() {
  test(
    'empty approval never contacts providers or marks refresh complete',
    () async {
      final gateway = _Gateway();
      final http = EventHttpRequester(
        client: MockClient((_) async {
          fail('Unapproved provider was contacted');
        }),
      );
      addTearDown(http.close);
      final service = ServiceEventPublic(
        cloudGateway: gateway,
        httpRequester: http,
      );
      addTearDown(service.close);
      late PublicEventRefreshSummary summary;
      expect(
        await service.fetchAndSaveAllEvents(
          onSummary: (value) => summary = value,
        ),
        PublicEventRefreshExecution.noEligibleSources,
      );
      expect(gateway.calls, ['start', 'approved sources', 'abort']);
      expect(summary.attempted, 0);
    },
  );
}
