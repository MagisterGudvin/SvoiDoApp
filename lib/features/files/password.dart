import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';

class BackupPassword extends StatefulWidget {
  const BackupPassword({required this.create, super.key});
  final bool create;
  @override
  State<BackupPassword> createState() => _PasswordState();
}

class _PasswordState extends State<BackupPassword> {
  final password = TextEditingController(), repeat = TextEditingController();

  @override
  void dispose() {
    password.dispose();
    repeat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words;
    final valid =
        password.text.runes.length >= 12 &&
        password.text.length <= 512 &&
        (!widget.create || password.text == repeat.text);
    return SvoiDoDesign.dialog(
      title: Text(widget.create ? s.protectedBackup : s.unlockBackup),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.backupWarning),
            for (final controller in [password, if (widget.create) repeat])
              TextField(
                controller: controller,
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                enableIMEPersonalizedLearning: false,
                decoration: InputDecoration(
                  labelText: controller == password
                      ? s.backupPassword
                      : s.confirmBackupPassword,
                ),
                onChanged: (_) => setState(() {}),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: valid ? () => Navigator.pop(context, password.text) : null,
          child: Text(widget.create ? s.save : s.unlockBackup),
        ),
      ],
    );
  }
}
