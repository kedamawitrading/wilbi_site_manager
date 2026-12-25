import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/site.dart';
import 'package:wilbi_site_manager/models/user_profile.dart';
import 'package:wilbi_site_manager/services/site_service.dart';
import 'package:wilbi_site_manager/services/user_service.dart';

class UserManagementDialog extends StatefulWidget {
  final UserProfile currentProfile;
  final UserService userService;
  final SiteService siteService;

  const UserManagementDialog({
    super.key,
    required this.currentProfile,
    required this.userService,
    required this.siteService,
  });

  @override
  State<UserManagementDialog> createState() => _UserManagementDialogState();
}

class _UserManagementDialogState extends State<UserManagementDialog> {
  List<UserProfile> profiles = [];
  bool isLoading = true;
  String? errorMessage;
  String? savingProfileId;

  @override
  void initState() {
    super.initState();
    loadProfiles();
  }

  Future<void> loadProfiles() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await widget.userService.getProfiles();
      if (!mounted) return;

      setState(() {
        profiles = result;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Could not load user accounts.';
        isLoading = false;
      });
    }
  }

  Future<void> updateStatus(UserProfile profile, bool isActive) async {
    setState(() => savingProfileId = profile.id);

    try {
      if (!isActive) {
        if (profile.role == 'site_manager') {
          final List<Site> assignedSites;
          try {
            assignedSites = (await widget.siteService.getSites(
              includeAdminMetadata: true,
            ))
                .where(
                  (site) =>
                      site.siteManagerId == profile.id &&
                      site.status != 'completed',
                )
                .toList();
          } catch (_) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Could not verify assigned sites. The account was not deactivated.',
                  ),
                ),
              );
            }
            return;
          }

          if (!mounted) return;
          if (assignedSites.isNotEmpty) {
            await showDialog<void>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                scrollable: true,
                title: const Text('Cannot Deactivate Site Manager'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${profile.fullName} is assigned to '
                      '${assignedSites.length} unfinished site(s). Complete or '
                      'reassign these sites before deactivating this account.',
                    ),
                    const SizedBox(height: 12),
                    ...assignedSites.map((site) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text('- ${site.name}'),
                        )),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
            return;
          }
        }

        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Deactivate Account?'),
            content: Text(
              'Deactivate ${profile.fullName}? They will no longer be able '
              'to sign in until the account is activated again.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Deactivate'),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
      }

      await widget.userService.setProfileActive(profile, isActive);
      if (!mounted) return;

      setState(() {
        profiles = profiles
            .map(
              (item) => item.id == profile.id
                  ? UserProfile(
                      id: item.id,
                      fullName: item.fullName,
                      role: item.role,
                      isActive: isActive,
                      mustChangePassword: item.mustChangePassword,
                    )
                  : item,
            )
            .toList();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isActive ? 'User account activated.' : 'User account deactivated.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update this user account.')),
      );
    } finally {
      if (mounted) setState(() => savingProfileId = null);
    }
  }

  String roleLabel(String role) {
    switch (role) {
      case 'admin':
        return 'Admin';
      case 'site_manager':
        return 'Site Manager';
      case 'client':
        return 'Client Representative';
      default:
        return role;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Manage User Accounts'),
      content: SizedBox(
        width: 480,
        child: isLoading
            ? const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator()),
              )
            : errorMessage != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(errorMessage!),
                  TextButton(onPressed: loadProfiles, child: const Text('Retry')),
                ],
              )
            : profiles.isEmpty
            ? const Text('No user accounts found.')
            : ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: profiles.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final profile = profiles[index];
                    final isCurrentUser = profile.id == widget.currentProfile.id;
                    final isSaving = savingProfileId == profile.id;

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(profile.fullName),
                      subtitle: Text(
                        '${roleLabel(profile.role)} | '
                        '${profile.isActive ? 'Active' : 'Deactivated'}'
                        '${isCurrentUser ? ' | You' : ''}',
                      ),
                      trailing: isSaving
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Switch(
                              value: profile.isActive,
                              onChanged: isCurrentUser || savingProfileId != null
                                  ? null
                                  : (value) => updateStatus(profile, value),
                            ),
                    );
                  },
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
