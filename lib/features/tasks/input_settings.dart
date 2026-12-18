import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const inputChannel = MethodChannel('app.svoido.android/input');
final inputOption = FutureProvider.family<bool, String>((ref, key) async {
  try {
    return await inputChannel.invokeMethod<bool>('read', key) ?? true;
  } on MissingPluginException {
    return true;
  }
});
