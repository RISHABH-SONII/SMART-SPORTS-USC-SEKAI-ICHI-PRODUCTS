import 'core/config/app_config.dart';
import 'main.dart' as entrypoint;

void main() {
  AppConfig.setEnvironment(Environment.prod);
  entrypoint.main();
}
