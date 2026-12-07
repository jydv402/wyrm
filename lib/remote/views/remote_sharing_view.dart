import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wyrm/data/remote/remote_sharing_client.dart';
import 'package:wyrm/features/sharing/sharing_entry.dart';
import 'package:wyrm/features/sharing/sharing_mime.dart';
import 'package:wyrm/features/sharing/widgets/sharing_breadcrumb_bar.dart';
import 'package:wyrm/features/sharing/widgets/sharing_delete_dialog.dart';
import 'package:wyrm/features/sharing/widgets/sharing_file_tile.dart';
import 'package:wyrm/features/sharing/widgets/sharing_move_dialog.dart';
import 'package:wyrm/features/sharing/widgets/sharing_text_prompt_dialog.dart';
import 'package:wyrm/remote/remote_connection.dart';
import 'package:wyrm/remote/remote_file_picker.dart';
import 'package:wyrm/remote/remote_sharing.dart';
import 'package:wyrm/theme/theme.dart';
import 'package:wyrm/widgets/dusk_glass_button.dart';
import 'package:wyrm/widgets/dusk_glass_panel.dart';

/// Remote "Sharing" tab: unlock the desk's file sharing and browse, download,
/// upload, rename, move or delete files over the LAN.
class RemoteSharingView extends ConsumerStatefulWidget {
  /// Creates a [RemoteSharingView].
  const RemoteSharingView({super.key});

  @override
  ConsumerState<RemoteSharingView> createState() => _RemoteSharingViewState();
}

class _RemoteSharingViewState extends ConsumerState<RemoteSharingView> {
  final TextEditingController _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metadata = ref.watch(
      remoteConnectionProvider.select((state) => state.sharing),
    );
    final sharing = ref.watch(remoteSharingProvider);

    if (!metadata.hasPermission) {
      return const _SharingNotice(
        icon: Icons.folder_off_rounded,
        title: 'Sharing is unavailable',
        message:
            'All Files Access is not granted on the tablet. Open Sharing there '
            'and allow file access first.',
      );
    }
    if (!metadata.hasPassword) {
      return const _SharingNotice(
        icon: Icons.lock_outline_rounded,
        title: 'Set a sharing password',
        message:
            'Open the Sharing card on the tablet and set a password. The '
            'remote cannot enable sharing on its own.',
      );
    }
    if (!sharing.isUnlocked) {
      return _unlockPanel(sharing);
    }
    return _browser(sharing);
  }

  Widget _unlockPanel(RemoteSharingState sharing) {
    final busy = sharing.isLoading;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: DuskGlassPanel(
            tone: AppColors.cobalt,
            borderRadius: 24,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                const Icon(
                  Icons.lock_rounded,
                  size: 34,
                  color: AppColors.cobaltAccent,
                ),
                const Text(
                  'Unlock shared files',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Text(
                  'Enter the password shown on the tablet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
                TextField(
                  controller: _password,
                  obscureText: _obscure,
                  enabled: !busy,
                  textInputAction: TextInputAction.go,
                  onSubmitted: (_) => _unlock(),
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Sharing password',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: _obscure ? 'Show password' : 'Hide password',
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_rounded,
                      ),
                    ),
                  ),
                ),
                if (sharing.error != null)
                  Text(
                    sharing.error!,
                    style: const TextStyle(
                      color: AppColors.accentRed,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                FilledButton.icon(
                  onPressed: busy ? null : _unlock,
                  icon: busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.lock_open_rounded),
                  label: Text(busy ? 'Unlocking…' : 'Unlock'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _browser(RemoteSharingState sharing) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: DuskGlassPanel(
            tone: AppColors.cobalt,
            borderRadius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                SharingBreadcrumbBar(
                  currentRelativePath: sharing.currentPath,
                  onNavigate: (path) => ref
                      .read(remoteSharingProvider.notifier)
                      .openDirectory(path),
                  onNavigateUp: () =>
                      ref.read(remoteSharingProvider.notifier).goUp(),
                ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        sharing.entries.isEmpty
                            ? 'No files here'
                            : '${sharing.entries.length} entries • '
                                  '${SharingMime.formatByteSize(sharing.totalBytes)}',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                    if (sharing.isLoading)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DuskGlassButton(
                      onPressed: _upload,
                      height: 32,
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 10,
                      ),
                      icon: const Icon(
                        Icons.upload_file_rounded,
                        size: 15,
                        color: AppColors.cobaltAccent,
                      ),
                      label: const Text(
                        'Upload',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    DuskGlassButton(
                      onPressed: _createFolder,
                      height: 32,
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 10,
                      ),
                      icon: const Icon(
                        Icons.create_new_folder_rounded,
                        size: 15,
                        color: AppColors.cobaltAccent,
                      ),
                      label: const Text(
                        'Folder',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    DuskGlassButton(
                      onPressed: () =>
                          ref.read(remoteSharingProvider.notifier).refresh(),
                      height: 32,
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 10,
                      ),
                      icon: const Icon(
                        Icons.refresh_rounded,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    _sortMenu(sharing),
                    DuskGlassButton(
                      onPressed: () =>
                          ref.read(remoteSharingProvider.notifier).lock(),
                      height: 32,
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 10,
                      ),
                      icon: const Icon(
                        Icons.lock_rounded,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (sharing.error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 10,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: AppColors.accentRed.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.accentRed.withValues(alpha: 0.40),
                ),
              ),
              child: Text(
                sharing.error!,
                style: const TextStyle(
                  color: AppColors.accentRed,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        Expanded(
          child: sharing.entries.isEmpty
              ? _EmptyFolder(isLoading: sharing.isLoading)
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: sharing.entries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final entry = sharing.entries[index];
                    return SharingFileTile(
                      key: ValueKey<String>(entry.relativePath),
                      entry: entry,
                      actions: const {
                        SharingEntryAction.open,
                        SharingEntryAction.shareQr,
                        SharingEntryAction.rename,
                        SharingEntryAction.move,
                        SharingEntryAction.delete,
                      },
                      onTap: () => _open(entry),
                      onAction: (action) => _handleAction(action, entry),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _sortMenu(RemoteSharingState sharing) {
    return PopupMenuButton<String>(
      tooltip: 'Sort',
      color: AppColors.surfaceElevated,
      onSelected: (field) =>
          ref.read(remoteSharingProvider.notifier).setSort(field),
      itemBuilder: (context) => [
        for (final (field, label) in const [
          ('name', 'Name'),
          ('modified', 'Modified'),
          ('size', 'Size'),
        ])
          PopupMenuItem(
            value: field,
            child: Row(
              spacing: 6,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(color: AppColors.textPrimary),
                  ),
                ),
                if (sharing.sortBy == field)
                  Icon(
                    sharing.sortAscending
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 15,
                    color: AppColors.cobaltAccent,
                  ),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 10,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: AppColors.well,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line),
        ),
        child: const Icon(
          Icons.sort_rounded,
          size: 15,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  Future<void> _unlock() async {
    final unlocked = await ref
        .read(remoteSharingProvider.notifier)
        .authenticate(_password.text);
    if (unlocked && mounted) _password.clear();
  }

  void _open(SharedFileEntry entry) {
    if (entry.isDirectory) {
      ref
          .read(remoteSharingProvider.notifier)
          .openDirectory(entry.relativePath);
    } else {
      _download(entry);
    }
  }

  Future<void> _download(SharedFileEntry entry) async {
    final token = ref.read(remoteSharingProvider).token;
    final endpoint = ref.read(remoteConnectionProvider).endpoint;
    if (token.isEmpty || endpoint == null) return;
    final uri = RemoteSharingClient.downloadUri(
      endpoint,
      entry.relativePath,
      token: token,
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      _showMessage('Could not open ${entry.name}.');
    }
  }

  Future<void> _handleAction(
    SharingEntryAction action,
    SharedFileEntry entry,
  ) async {
    final notifier = ref.read(remoteSharingProvider.notifier);
    switch (action) {
      case SharingEntryAction.open:
        _open(entry);
      case SharingEntryAction.shareQr:
        await _copyLink(entry);
      case SharingEntryAction.rename:
        final newName = await SharingTextPromptDialog.show(
          context,
          title: 'Rename Entry',
          hintText: 'New name',
          confirmLabel: 'Rename',
          initialValue: entry.name,
        );
        if (newName == null || newName == entry.name) return;
        await notifier.rename(entry.relativePath, newName);
      case SharingEntryAction.move:
        final target = await SharingMoveDialog.show(
          context,
          sourceRelativePath: entry.relativePath,
          currentRelativePath: ref.read(remoteSharingProvider).currentPath,
          entries: ref.read(remoteSharingProvider).entries,
        );
        if (target == null) return;
        await notifier.move(entry.relativePath, target);
      case SharingEntryAction.delete:
        final confirmed = await SharingDeleteDialog.show(
          context,
          entryName: entry.name,
          isDirectory: entry.isDirectory,
        );
        if (!confirmed) return;
        await notifier.delete(entry.relativePath);
    }
  }

  Future<void> _copyLink(SharedFileEntry entry) async {
    final token = ref.read(remoteSharingProvider).token;
    final endpoint = ref.read(remoteConnectionProvider).endpoint;
    if (token.isEmpty || endpoint == null) return;
    final uri = RemoteSharingClient.downloadUri(
      endpoint,
      entry.relativePath,
      token: token,
    );
    await Clipboard.setData(ClipboardData(text: uri.toString()));
    if (mounted) _showMessage('Download link copied.');
  }

  Future<void> _createFolder() async {
    final name = await SharingTextPromptDialog.show(
      context,
      title: 'New Folder',
      hintText: 'Folder name',
      confirmLabel: 'Create',
    );
    if (name == null) return;
    await ref.read(remoteSharingProvider.notifier).createFolder(name);
  }

  Future<void> _upload() async {
    try {
      final files = await pickFilesForUpload();
      if (files.isEmpty) return;
      await ref.read(remoteSharingProvider.notifier).uploadFiles(files);
    } catch (_) {
      if (mounted) _showMessage('Could not read the selected files.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }
}

class _SharingNotice extends StatelessWidget {
  const _SharingNotice({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            Icon(icon, size: 36, color: AppColors.textMuted),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyFolder extends StatelessWidget {
  const _EmptyFolder({required this.isLoading});

  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: AppColors.cobaltAccent,
          ),
        ),
      );
    }
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(Icons.folder_open_rounded, size: 30, color: AppColors.textMuted),
          Text(
            'This folder is empty',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
