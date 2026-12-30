import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/controller_speech_input.dart';

class WidgetsSpeechInputField extends StatelessWidget {
  const WidgetsSpeechInputField({
    super.key,
    required this.field,
    required this.label,
    required this.textController,
    required this.speechController,
    required this.onChanged,
    this.focusNode,
    this.minLines = 1,
    this.maxLines = 3,
    this.textInputAction,
    this.reserveReadAloudSpace = false,
    this.errorText,
  });

  final String field, label;
  final TextEditingController textController;
  final ControllerSpeechInput speechController;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;
  final int minLines, maxLines;
  final TextInputAction? textInputAction;
  final bool reserveReadAloudSpace;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListenableBuilder(
          listenable: speechController,
          builder: (_, _) => ValueListenableBuilder<TextEditingValue>(
            valueListenable: textController,
            builder: (_, value, _) {
              final button = speechController.canReadAloud(value.text)
                  ? IconButton(
                      icon: const Icon(Icons.volume_up),
                      tooltip: loc.speakUp,
                      onPressed: () =>
                          speechController.speakText(text: value.text),
                    )
                  : const SizedBox.shrink();
              return reserveReadAloudSpace
                  ? SizedBox(width: 48, child: button)
                  : button;
            },
          ),
        ),
        Expanded(
          child: TextFormField(
            controller: textController,
            focusNode: focusNode,
            decoration: InputDecoration(
              labelText: label,
              errorText: errorText,
              errorMaxLines: 3,
              isDense: true,
              contentPadding: Insets.all3,
            ),
            maxLines: maxLines,
            minLines: minLines,
            keyboardType: maxLines == 1
                ? TextInputType.text
                : TextInputType.multiline,
            textInputAction: textInputAction,
            onChanged: onChanged,
          ),
        ),
        if (speechController.canDictate)
          ListenableBuilder(
            listenable: speechController,
            builder: (_, _) {
              final active =
                  speechController.isListening &&
                  speechController.currentListeningKey == field;
              return IconButton(
                icon: Icon(
                  Icons.mic,
                  color: active ? Theme.of(context).colorScheme.error : null,
                ),
                tooltip: loc.speak,
                onPressed: () => speechController.toggleListening(
                  key: field,
                  onResult: (text) {
                    if (!context.mounted) return;
                    final updated = '${textController.text} $text';
                    textController.value = TextEditingValue(
                      text: updated,
                      selection: TextSelection.collapsed(
                        offset: updated.length,
                      ),
                    );
                    onChanged(updated);
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}
