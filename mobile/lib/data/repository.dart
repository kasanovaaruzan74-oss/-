import 'api_repository.dart';
import 'contract.dart';
import 'demo_repository.dart';

export 'api_repository.dart';
export 'contract.dart';
export 'demo_repository.dart';
export 'models.dart';

DeanFlowRepository createDeanFlowRepository() {
  const configuration = String.fromEnvironment('DEANFLOW_API_URL');
  final url = configuration.trim();
  if (url.isEmpty) return DemoDeanFlowRepository();

  final parsed = Uri.tryParse(url);
  final baseUrl = parsed != null && url.startsWith('/') && !url.startsWith('//')
      ? Uri.base.resolveUri(parsed)
      : parsed;
  return ApiDeanFlowRepository(baseUrl: baseUrl ?? Uri());
}
