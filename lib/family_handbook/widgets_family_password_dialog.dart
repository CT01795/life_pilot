import 'package:flutter/material.dart';

class FamilyPasswordDialog extends StatefulWidget {
  const FamilyPasswordDialog({
    super.key,
    required this.title,
    required this.create,
    required this.allowEmpty,
    this.onHelp,
    this.guidance,
  });
  final String title;
  final bool create, allowEmpty;
  final VoidCallback? onHelp;
  final String? guidance;

  @override
  State<FamilyPasswordDialog> createState() => _FamilyPasswordDialogState();
}

class _FamilyPasswordDialogState extends State<FamilyPasswordDialog> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _showPassword = false;
  bool _showConfirmation = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) Navigator.pop(context, _password.text);
  }

  Widget _visibilityToggle({
    required bool visible,
    required String label,
    required VoidCallback onPressed,
  }) => IconButton(
    tooltip: visible ? '隱藏$label' : '顯示$label',
    onPressed: onPressed,
    icon: Icon(
      visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
    ),
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    scrollable: true,
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.create && widget.guidance != null) Text(widget.guidance!),
          TextFormField(
            controller: _password,
            autofocus: true,
            obscureText: !_showPassword,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            decoration: InputDecoration(
              labelText: '文件密碼',
              suffixIcon: _visibilityToggle(
                visible: _showPassword,
                label: '文件密碼',
                onPressed: () => setState(() => _showPassword = !_showPassword),
              ),
            ),
            onFieldSubmitted: widget.create ? null : (_) => _submit(),
            validator: (value) {
              final length = value?.runes.length ?? 0;
              if (length == 0) return widget.allowEmpty ? null : '請輸入文件密碼';
              if (length > 256 ||
                  (widget.create && (length < 12 || value!.trim().isEmpty))) {
                return '請使用 12 至 256 字元';
              }
              return null;
            },
          ),
          if (widget.create)
            TextFormField(
              controller: _confirm,
              obscureText: !_showConfirmation,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              decoration: InputDecoration(
                labelText: '再次輸入文件密碼',
                suffixIcon: _visibilityToggle(
                  visible: _showConfirmation,
                  label: '確認密碼',
                  onPressed: () =>
                      setState(() => _showConfirmation = !_showConfirmation),
                ),
              ),
              validator: (value) => value == _password.text ? null : '兩次輸入不同',
              onFieldSubmitted: (_) => _submit(),
            ),
        ],
      ),
    ),
    actions: [
      if (widget.onHelp != null)
        TextButton(onPressed: widget.onHelp, child: const Text('忘記文件密碼？')),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
      FilledButton(onPressed: _submit, child: const Text('確認')),
    ],
  );
}
