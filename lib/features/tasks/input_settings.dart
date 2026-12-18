import 'package:svoido/features/tasks/smart_input.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const inputChannel = MethodChannel('app.svoido.android/input');
final inputOption = FutureProvider.family<bool, String>((ref, key) async {
  try {
    return await inputChannel.invokeMethod<bool>('read', key) ??
        (key != 'review');
  } on MissingPluginException {
    return key != 'review';
  }
});

final dismissedReview = FutureProvider.autoDispose((ref) async {
  try {
    return await inputChannel.invokeMethod<String>('dismissed');
  } on MissingPluginException {
    return null;
  }
});

final suggestedTimes = FutureProvider<List<int>>((ref) async {
  try {
    final stored = await inputChannel.invokeListMethod<int>('times');
    if (stored != null &&
        stored.length == 4 &&
        stored.every((n) => n >= 0 && n < 1440)) {
      return stored;
    }
  } on MissingPluginException {
    return defaultTimes;
  }
  return defaultTimes;
});
