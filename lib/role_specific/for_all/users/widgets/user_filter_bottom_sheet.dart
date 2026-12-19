import 'package:flutter/material.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_query_params.dart';

class UserFilterBottomSheet extends StatefulWidget {
  final CommonUserQueryParams currentParams;
  final Function(CommonUserQueryParams) onApply;

  const UserFilterBottomSheet({
    super.key,
    required this.currentParams,
    required this.onApply,
  });

  @override
  State<UserFilterBottomSheet> createState() => _UserFilterBottomSheetState();
}

class _UserFilterBottomSheetState extends State<UserFilterBottomSheet> {
  late TextEditingController _usernameController;
  late TextEditingController _companyController;
  late TextEditingController _departmentController;
  late TextEditingController _designationController;
  late TextEditingController _roleController;
  late TextEditingController _mobileController;
  late TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.currentParams.username);
    _companyController = TextEditingController(text: widget.currentParams.companyName);
    _departmentController = TextEditingController(text: widget.currentParams.department);
    _designationController = TextEditingController(text: widget.currentParams.designation);
    _roleController = TextEditingController(text: widget.currentParams.rolename);
    _mobileController = TextEditingController(text: widget.currentParams.mobileNo);
    _emailController = TextEditingController(text: widget.currentParams.email);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _companyController.dispose();
    _departmentController.dispose();
    _designationController.dispose();
    _roleController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _clearAll() {
    _usernameController.clear();
    _companyController.clear();
    _departmentController.clear();
    _designationController.clear();
    _roleController.clear();
    _mobileController.clear();
    _emailController.clear();
  }

  void _apply() {
    final updatedParams = widget.currentParams.copyWith(
      username: _usernameController.text,
      companyName: _companyController.text,
      department: _departmentController.text,
      designation: _designationController.text,
      rolename: _roleController.text,
      mobileNo: _mobileController.text,
      email: _emailController.text,
      page: 1, // Reset page on new filter
    );
    widget.onApply(updatedParams);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Filters',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: _clearAll,
                  child: const Text('Clear All', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
            const Divider(),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildTextField('User Name', _usernameController),
                    _buildTextField('Company Name', _companyController),
                    _buildTextField('Department', _departmentController),
                    _buildTextField('Designation', _designationController),
                    _buildTextField('Role', _roleController),
                    _buildTextField('Mobile', _mobileController, isPhone: true),
                    _buildTextField('Email', _emailController, isEmail: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _apply,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Theme.of(context).primaryColor,
              ),
              child: const Text(
                'Apply Filters',
                style: TextStyle(fontSize: 16, color: Colors.white),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool isEmail = false, bool isPhone = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: isEmail
            ? TextInputType.emailAddress
            : (isPhone ? TextInputType.phone : TextInputType.text),
        decoration: InputDecoration(
          labelText: label,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}
