import os
import re

filepath = "/home/devashish/Inurum Flutter Project/07-smart-sports-mobile-app/lib/role_specific/club/screens/users/tabs/club_branches_tab.dart"
with open(filepath, "r") as f:
    content = f.read()

# 1. Add import
if "import 'dart:convert';" not in content:
    content = content.replace("import 'package:flutter/material.dart';", "import 'dart:convert';\nimport 'package:flutter/material.dart';")

# 2. Add _parseSportsNames and _buildSubSection
additions = """
  List<String> _parseSportsNames(dynamic raw) {
    if (raw == null) return <String>[];
    if (raw is List) {
      return raw.map((e) => e?.toString() ?? '').where((s) => s.trim().isNotEmpty).toList();
    }
    final s = raw.toString().trim();
    if (s.isEmpty) return <String>[];
    if (s.startsWith('[')) {
      try {
        final decoded = jsonDecode(s);
        if (decoded is List) {
          return decoded.map((e) => e?.toString() ?? '').where((v) => v.trim().isNotEmpty).toList();
        }
      } catch (_) {}
    }
    return s.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  }

  Widget _buildSubSection(String title, Widget child) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: child,
        ),
        Positioned(
          top: 0,
          left: 24,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              title,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
"""

if "_parseSportsNames" not in content:
    content = content.replace("  TimeOfDay _parseTime(String? raw) {", additions + "\n  TimeOfDay _parseTime(String? raw) {")

# 3. Update _prefillData
prefill_search = """        branch['addressSameAsSignUp'] = addressSame;
        branch['contactSameAsSignUp'] = contactSame;"""
prefill_replace = """        branch['addressSameAsSignUp'] = addressSame;
        branch['contactSameAsSignUp'] = contactSame;
        branch['sports'] = _parseSportsNames(m['sports_names']);"""
if "branch['sports'] = _parseSportsNames(m['sports_names']);" not in content:
    content = content.replace(prefill_search, prefill_replace)

# 4. Replace _buildBranchCard body
pattern = re.compile(r"  Widget _buildBranchCard\(int index\) \{.*?  @override\n  Widget build\(BuildContext context\) \{", re.DOTALL)

build_branch_card = """  Widget _buildBranchCard(int index) {
    final branch = _branches[index];
    final addressSame = branch['addressSameAsSignUp'] as bool? ?? true;
    final contactSame = branch['contactSameAsSignUp'] as bool? ?? true;
    final sports = List<String>.from(branch['sports'] as List? ?? const []);

    return Container(
      margin: const EdgeInsets.only(bottom: 32),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Branch ${index + 1} Details'),
          
          _buildTextField(
            label: 'Club Name',
            controller: branch['clubNameController'] as TextEditingController,
          ),
          const SizedBox(height: 16),
          _buildTextField(
            label: 'Number Of Users',
            controller: branch['numberOfUsersController'] as TextEditingController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: 24),
          
          CheckboxListTile(
            value: addressSame,
            onChanged: null, // Read-only
            title: Text(
              'Address Is Same As Sign Up Address?',
              style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.grey.shade700),
            ),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            activeColor: Colors.black87,
          ),
          
          if (!addressSame) ...[
            const SizedBox(height: 16),
            _buildSubSection('Address', Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTextField(
                  label: 'Address 1',
                  controller: branch['addressLine1Controller'] as TextEditingController,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  label: 'Address 2',
                  controller: branch['addressLine2Controller'] as TextEditingController,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        label: 'Zip Code',
                        controller: branch['zipCodeController'] as TextEditingController,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField(
                        label: 'City',
                        controller: branch['cityController'] as TextEditingController,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        label: 'State',
                        controller: branch['stateController'] as TextEditingController,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField(
                        label: 'Country',
                        controller: branch['countryController'] as TextEditingController,
                      ),
                    ),
                  ],
                ),
              ],
            )),
          ],
          
          const SizedBox(height: 24),
          CheckboxListTile(
            value: contactSame,
            onChanged: null, // Read-only
            title: Text(
              'Contact Details Are Same As Sign Up Contact Details',
              style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500, color: Colors.grey.shade700),
            ),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            activeColor: Colors.black87,
          ),
          
          if (!contactSame) ...[
            const SizedBox(height: 16),
            _buildSubSection('Contact Details', Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        label: 'Office Number',
                        controller: branch['officeNumberController'] as TextEditingController,
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildTextField(
                        label: 'Mobile Number',
                        controller: branch['mobileNumberController'] as TextEditingController,
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  label: 'Company Website',
                  controller: branch['websiteController'] as TextEditingController,
                ),
              ],
            )),
          ],
          
          const SizedBox(height: 24),
          
          if (sports.isNotEmpty)
            _buildSubSection('Sports', Wrap(
              spacing: 8,
              runSpacing: 8,
              children: sports.map((sport) {
                return Chip(
                  label: Text(sport, style: GoogleFonts.poppins(fontSize: 12, color: Colors.white)),
                  backgroundColor: widget.role.color,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  side: BorderSide.none,
                );
              }).toList(),
            )),
          
          if (sports.isNotEmpty) const SizedBox(height: 24),

          _buildSubSection('Club Operational Details', Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate((branch['operationalDetails'] as List).length, (opIndex) {
              final op = (branch['operationalDetails'] as List)[opIndex] as Map<String, dynamic>;
              return Padding(
                padding: EdgeInsets.only(bottom: opIndex == (branch['operationalDetails'] as List).length - 1 ? 0 : 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Open Day', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade600)),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  op['openDays']?.toString() ?? 'Weekdays',
                                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                                ),
                                const Icon(Icons.arrow_drop_down, color: Colors.white),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Club Time', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade600)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    border: Border.all(color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(_formatTime(op['startTime'] as TimeOfDay), style: GoogleFonts.poppins(fontSize: 14)),
                                      const Icon(Icons.access_time, size: 16, color: Colors.grey),
                                    ],
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Icon(Icons.arrow_forward, size: 16, color: Colors.grey),
                              ),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    border: Border.all(color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(_formatTime(op['endTime'] as TimeOfDay), style: GoogleFonts.poppins(fontSize: 14)),
                                      const Icon(Icons.access_time, size: 16, color: Colors.grey),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {"""

content = pattern.sub(build_branch_card, content)

with open(filepath, "w") as f:
    f.write(content)
