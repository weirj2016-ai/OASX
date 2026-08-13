part of overview;

class OverviewController extends GetxController with LogMixin {
  String name;
  final scriptService = Get.find<ScriptService>();
  late final scriptModel = scriptService.findScriptModel(name)!;

  OverviewController({required this.name});

  final quickSchedulingTasks = <String>{}.obs;

  @override
  void onInit() {
    super.onInit();
  }

  @override
  Future<void> onClose() async {
    // close log
    super.onClose();
  }

  Future<void> toggleScript() async {
    if (scriptModel.state.value != ScriptState.running) {
      scriptService.startScript(name);
      clearLog();
    } else {
      scriptService.stopScript(name);
    }
  }

  bool canQuickSchedule(String taskName) {
    final runningTaskName = scriptModel.runningTask.value.taskName;
    final isRunning = scriptModel.state.value == ScriptState.running;
    return !quickSchedulingTasks.contains(taskName) &&
        (!isRunning || runningTaskName != taskName);
  }

  Future<void> quickSchedule(String taskName, {required bool runNow}) async {
    if (!canQuickSchedule(taskName)) return;
    quickSchedulingTasks.add(taskName);
    try {
      final success = runNow
          ? await ApiClient().putScriptArg(
              name,
              taskName,
              'scheduler',
              'next_run',
              'datetime',
              _formatDateTime(DateTime.now().subtract(const Duration(days: 1))),
            )
          : await ApiClient().syncScriptTaskNextRun(name, taskName);
      if (success && runNow) {
        await scriptService.refreshSchedule(name);
      }
      Get.snackbar(
        success
            ? I18n.quick_schedule_success.tr
            : I18n.quick_schedule_failed.tr,
        taskName.tr,
        duration: const Duration(seconds: 2),
      );
    } finally {
      quickSchedulingTasks.remove(taskName);
    }
  }

  String _formatDateTime(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)} '
        '${two(value.hour)}:${two(value.minute)}:${two(value.second)}';
  }
}
