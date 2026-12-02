import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/app_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_page.dart';
import '../auth/auth_notifier.dart';

class AccountManagementScreen extends ConsumerStatefulWidget {
  const AccountManagementScreen({super.key});

  @override
  ConsumerState<AccountManagementScreen> createState() =>
      _AccountManagementScreenState();
}

class _AccountManagementScreenState
    extends ConsumerState<AccountManagementScreen> {
  static const _fields = ['Academic', 'Personal', 'Career'];
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  String _selectedField = _fields.first;
  String _selectedRole = 'counselor';
  bool _isCreating = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _createAccount({required bool isAdmin}) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isCreating = true);
    final createsCounselor =
        isAdmin ? _selectedRole == 'counselor' : false;
    final selectedField = _selectedField;
    final endpoint = createsCounselor
        ? '/api/auth/accounts/counselors'
        : '/api/auth/accounts/staff';
    final body = <String, dynamic>{
      'username': _usernameController.text.trim(),
      'password': _passwordController.text,
      if (createsCounselor) 'counselingField': _selectedField,
    };

    try {
      await ref.read(apiClientProvider).post(endpoint, body: body);
      if (!mounted) return;
      _formKey.currentState!.reset();
      _usernameController.clear();
      _passwordController.clear();
      setState(() {
        _selectedField = _fields.first;
        _isCreating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            createsCounselor
                ? 'Counselor account created and assigned to $selectedField.'
                : 'Intake staff account created.',
          ),
        ),
      );
    } on AppFailure catch (error) {
      if (!mounted) return;
      setState(() => _isCreating = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _isCreating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create account: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = ref.watch(authNotifierProvider).role == 'admin';
    final roleName = isAdmin
        ? (_selectedRole == 'counselor' ? 'counselor' : 'intake staff')
        : 'intake staff';
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account management'),
        actions: [
          IconButton(
            onPressed: () => ref.read(authNotifierProvider.notifier).logout(),
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: PageContainer(
            maxWidth: 720,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.large),
                    gradient: LinearGradient(
                      colors: [colors.success.softBackground, colors.canvas],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.admin_panel_settings_outlined,
                        size: 34,
                        color: AppTheme.seedColor,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Manage your team',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        isAdmin
                            ? 'Create counselor or intake staff accounts for the counseling center.'
                            : 'Create intake staff accounts for the counseling center.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'New $roleName account',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 22),
                          TextFormField(
                            controller: _usernameController,
                            decoration: const InputDecoration(
                              labelText: 'Username',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            textInputAction: TextInputAction.next,
                            validator: (value) {
                              if (value == null || value.trim().length < 3) {
                                return 'Enter at least 3 characters';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          TextFormField(
                            controller: _passwordController,
                            decoration: const InputDecoration(
                              labelText: 'Temporary password',
                              helperText: 'At least 8 characters',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            obscureText: true,
                            textInputAction: TextInputAction.done,
                            validator: (value) {
                              if (value == null || value.length < 8) {
                                return 'Password must be at least 8 characters';
                              }
                              return null;
                            },
                          ),
                          if (isAdmin) ...[
                            const SizedBox(height: AppSpacing.lg),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedRole,
                              decoration: const InputDecoration(
                                labelText: 'Account type',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'counselor',
                                  child: Text('Counselor'),
                                ),
                                DropdownMenuItem(
                                  value: 'intake_staff',
                                  child: Text('Intake staff'),
                                ),
                              ],
                              onChanged: (role) {
                                if (role != null) {
                                  setState(() => _selectedRole = role);
                                }
                              },
                            ),
                          ],
                          if (isAdmin && _selectedRole == 'counselor') ...[
                            const SizedBox(height: AppSpacing.lg),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedField,
                              decoration: const InputDecoration(
                                labelText: 'Counseling field',
                                prefixIcon: Icon(Icons.category_outlined),
                              ),
                              items: _fields
                                  .map(
                                    (field) => DropdownMenuItem(
                                      value: field,
                                      child: Text(field),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (field) {
                                if (field != null) {
                                  setState(() => _selectedField = field);
                                }
                              },
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xl),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _isCreating
                                  ? null
                                  : () => _createAccount(isAdmin: isAdmin),
                              icon: _isCreating
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.person_add_alt_1),
                              label: Text('Create $roleName account'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
