import 'package:flutter/widgets.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/controller_speech_input.dart';

/// Adapts the owning editor's existing text controllers and draft mutations.
class EventPlaceLinkDraft {
  EventPlaceLinkDraft({
    required this._controllerFor,
    required this.speech,
    required this._updateField,
    String? subEventId,
  }) : _suffix = subEventId == null ? '' : '_sub_$subEventId';

  final TextEditingController Function({required String key}) _controllerFor;
  final void Function(String, String, bool) _updateField;
  final ControllerSpeechInput speech;
  final String _suffix;

  String keyFor(String field) => '$field$_suffix';

  TextEditingController controllerFor(String field) =>
      _controllerFor(key: keyFor(field));

  void change(String field, String value) =>
      _updateField(keyFor(field), value, false);

  void clearAddress() {
    // The country stays as the event's existing/default region.
    change(EventFields.city, '');
    change(EventFields.location, '');
  }

  void clearLink() => change(EventFields.masterUrl, '');
}
