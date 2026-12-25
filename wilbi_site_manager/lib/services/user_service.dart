import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wilbi_site_manager/models/new_user.dart';
import 'package:wilbi_site_manager/models/user_profile.dart';

class UserService {
  final SupabaseClient supabase = Supabase.instance.client;

  Future<void> createUser(NewUser user) async {
    await supabase.functions.invoke(
      'provision-user',
      body: {
        'email': user.email,
        'full_name': user.fullName,
        'role': user.role,
      },
    );
  }

  Future<List<UserProfile>> getProfiles() async {
    final rows = await supabase
        .from('profiles')
        .select('id, full_name, role, is_active, must_change_password')
        .order('full_name');

    return rows.map((row) => UserProfile.fromMap(row)).toList();
  }

  Future<void> setProfileActive(UserProfile profile, bool isActive) async {
    await supabase.rpc(
      'admin_update_profile',
      params: {
        'p_profile_id': profile.id,
        'p_full_name': profile.fullName,
        'p_role': profile.role,
        'p_is_active': isActive,
      },
    );
  }
}
