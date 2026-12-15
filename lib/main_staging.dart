import 'core/config/app_config.dart';
import 'main.dart' as entrypoint;

void main() {
  AppConfig.setEnvironment(Environment.staging);
  print("called main from staging");
  entrypoint.main();
}
