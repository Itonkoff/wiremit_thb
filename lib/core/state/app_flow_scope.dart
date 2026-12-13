import 'package:flutter/widgets.dart';
import 'package:wm_core/wm_core.dart';
import 'app_flow_controller.dart';

class AppFlowScope extends InheritedNotifier<AppFlowController> {
  const AppFlowScope({
    super.key,
    required AppFlowController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppFlowController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppFlowScope>();
    assert(scope != null, 'No scope found');
    return scope!.notifier!;
  }
}

extension AppFlowContext on BuildContext {
  AppFlowController get flowController => AppFlowScope.of(this);
  AppFlowState get flowState => AppFlowScope.of(this).value;
}
