import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:svoido/features/tasks/input_settings.dart';
import 'package:svoido/features/tasks/task.dart';

const allTab = 'view/all';
const systemTabs = [allTab, 'view/day', 'view/important', 'view/planned'];

class TabPreferences {
  bool counts = true, icons = false;
  String last = allTab;
  String? start;
  final hidden = <String>{}, pinned = <String>{};
  final order = <String>[];

  TabPreferences();
  TabPreferences.fromJson(Map<String, dynamic> json) {
    counts = json['counts'] != false;
    icons = json['icons'] == true;
    last = json['last'] as String? ?? allTab;
    start = json['start'] as String?;
    hidden.addAll((json['hidden'] as List).cast<String>());
    pinned.addAll((json['pinned'] as List).cast<String>());
    order.addAll((json['order'] as List).cast<String>());
    hidden.remove(allTab);
  }
  Map<String, dynamic> toJson() => {
    'counts': counts,
    'icons': icons,
    'last': last,
    'start': start,
    'hidden': hidden.toList(),
    'pinned': pinned.toList(),
    'order': order,
  };
  List<String> arrange(
    Iterable<String> personal, {
    bool includeHidden = false,
  }) {
    final available = {...personal, ...systemTabs}..remove(allTab);
    if (!includeHidden) available.removeAll(hidden);
    final sorted = {...order.where(available.contains), ...available};
    return [
      allTab,
      ...sorted.where(pinned.contains),
      ...sorted.where((id) => !pinned.contains(id)),
    ];
  }
}

final tabsProvider = NotifierProvider<TabStore, TabPreferences?>(TabStore.new);

class TabStore extends Notifier<TabPreferences?> {
  @override
  TabPreferences? build() {
    _load();
    return null;
  }

  bool loaded = false;
  final pending = <String, dynamic>{};

  Future<void> _load() async {
    // The fallback is interactive, but must never overwrite unread settings.
    final fallback = Timer(const Duration(milliseconds: 500), () {
      if (ref.mounted && state == null) state = TabPreferences();
    });
    TabPreferences prefs;
    try {
      final raw = await inputChannel.invokeMethod<String>('readTabs');
      prefs = raw == null
          ? TabPreferences()
          : TabPreferences.fromJson(jsonDecode(raw));
    } on MissingPluginException {
      prefs = TabPreferences();
    } on Exception {
      fallback.cancel();
      if (ref.mounted) state = TabPreferences();
      return;
    } on TypeError {
      fallback.cancel();
      if (ref.mounted) state = TabPreferences();
      return;
    }
    fallback.cancel();
    if (!ref.mounted) return;
    if (pending.isNotEmpty) {
      prefs = TabPreferences.fromJson({...prefs.toJson(), ...pending});
    }
    loaded = true;
    state = prefs;
    if (pending.isNotEmpty) {
      pending.clear();
      await _write(prefs);
    }
  }

  Future<void> edit(void Function(TabPreferences) change) async {
    final next = TabPreferences.fromJson(state!.toJson());
    change(next);
    final before = state!.toJson();
    state = next;
    if (!loaded) {
      next.toJson().forEach((key, value) {
        if (jsonEncode(value) != jsonEncode(before[key])) pending[key] = value;
      });
      return;
    }
    await _write(next);
  }

  Future<void> _write(TabPreferences next) async {
    try {
      await inputChannel.invokeMethod<void>('writeTabs', jsonEncode(next));
    } on MissingPluginException {
      // Previews keep preferences in memory.
    } on PlatformException {
      // Keep navigation usable if device preferences are unavailable.
    }
  }
}

TaskScope tabScope(String id) => systemTabs.contains(id)
    ? TaskScope.values.byName(id.substring(5))
    : TaskScope.list;
