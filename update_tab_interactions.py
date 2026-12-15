import re

with open('lib/role_specific/for_all/users/widgets/tabs/shared_profile_tab.dart', 'r') as f:
    content = f.read()

# Make TextFields read-only in view mode
content = content.replace(
    '      readOnly: readOnly,\n      validator: validator,',
    '      readOnly: readOnly || !_isEditMode,\n      validator: validator,'
)

# Disable dropdowns in view mode
content = content.replace(
    '          onChanged: onChanged,',
    '          onChanged: _isEditMode ? onChanged : null,'
)

# Disable image picker tap in view mode
content = content.replace(
    '        GestureDetector(\n          onTap: _showImagePickerOptions,',
    '        GestureDetector(\n          onTap: _isEditMode ? _showImagePickerOptions : null,'
)
content = content.replace(
    '                onTap: _showImagePickerOptions,',
    '                onTap: _isEditMode ? _showImagePickerOptions : null,'
)

# Hide image picker "ADD PHOTO" / "CHANGE PHOTO" button in view mode entirely
content = content.replace(
    '        Transform.translate(',
    '        if (_isEditMode) Transform.translate('
)

# Ensure _isEditMode is respected in _buildTopSection logic
# Remove `if (_isEditMode && !_isChangingPassword)` to be more robust
# Wait, if not _isEditMode, we shouldn't show passwords at all, or just show them as `********`
content = content.replace(
    '        if (_isEditMode && !_isChangingPassword)',
    '        if (!_isEditMode || (_isEditMode && !_isChangingPassword))'
)

# In BookingStepBar we need to allow tapping it... wait BookingStepBar handles it.

with open('lib/role_specific/for_all/users/widgets/tabs/shared_profile_tab.dart', 'w') as f:
    f.write(content)

