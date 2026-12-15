import re

with open('lib/role_specific/for_all/users/widgets/tabs/shared_profile_tab.dart', 'r') as f:
    content = f.read()

# Add _hasPrefilled to state
content = content.replace('bool _isChangingPassword = false;', 'bool _isChangingPassword = false;\n  bool _hasPrefilled = false;')

# Update build method to remove Scaffold and use the provider
new_build = '''  @override
  Widget build(BuildContext context) {
    final theme = RoleSidebarThemes.of(widget.role);
    final accentColor = theme.background.colors.last;
    final backgroundTheme = theme.background as LinearGradient;

    if (widget.userId != null) {
      final profileAsync = ref.watch(commonUserProfileProvider(widget.userId!));
      return profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
        data: (profile) {
          if (!_hasPrefilled) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _prefillData(profile);
                setState(() {
                  _hasPrefilled = true;
                });
              }
            });
          }
          return _buildForm(backgroundTheme, accentColor);
        },
      );
    }

    return _buildForm(backgroundTheme, accentColor);
  }

  Widget _buildForm(LinearGradient backgroundTheme, Color accentColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top action bar for Edit/Save toggling if it's an existing user
            if (widget.userId != null)
              BookingStepBar(
                role: widget.role,
                isNextActive: true,
                showCancel: _isEditMode,
                showPrevious: false,
                showNextIcon: false,
                isLeftAligned: true,
                nextText: _isSubmitting ? 'SAVING...' : (_isEditMode ? 'Save Profile' : 'Edit Profile'),
                cancelText: 'Cancel',
                onCancel: () {
                  setState(() {
                    _isEditMode = false;
                    _isChangingPassword = false;
                    _hasPrefilled = false; // Trigger reload of original data
                  });
                },
                onPrevious: () {},
                onNext: () {
                  if (_isEditMode) {
                    _submitForm(accentColor);
                  } else {
                    setState(() => _isEditMode = true);
                  }
                },
              ),
            if (widget.userId != null) const SizedBox(height: 24),

            _buildTopSection(backgroundTheme, accentColor),
            const SizedBox(height: 24),

            _buildAddressSection(),
            const SizedBox(height: 24),

            BookingStepBar(
              role: widget.role,
              isNextActive: true,
              showCancel: false,
              showPrevious: false,
              showNextIcon: false,
              isLeftAligned: true,
              nextText: 'Company Details',
              onPrevious: () {},
              onNext: () {},
            ),
            const SizedBox(height: 8),

            _buildCompanySection(),
            const SizedBox(height: 48),

            // We hide the bottom SAVE button if we are using the BookingStepBar at top,
            // EXCEPT when adding a new user (userId == null).
            if (widget.userId == null)
              Center(
                child: Container(
                  width: 250,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: _isSubmitting
                        ? LinearGradient(colors: [Colors.grey, Colors.grey])
                        : backgroundTheme,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      if (!_isSubmitting)
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: _isSubmitting ? null : () => _submitForm(accentColor),
                      child: Center(
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : Text(
                                'SAVE USER',
                                style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
'''

# We need to replace the old build method with this.
# Let's find the start of the build method and the end of it.
match = re.search(r'  @override\n  Widget build\(BuildContext context\) \{.*?\n  \}\n\n  Widget _buildTopSection', content, re.DOTALL)
if match:
    content = content.replace(match.group(0), new_build + '\n  Widget _buildTopSection')

with open('lib/role_specific/for_all/users/widgets/tabs/shared_profile_tab.dart', 'w') as f:
    f.write(content)

