import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/exceptions/api_exception.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

/// A city search field styled to match [ProfileFormField] — used exclusively
/// on profile screens. For the sign-up form, use [CitySearchField] instead.
///
/// Differences from [CitySearchField]:
/// - Visible grey.shade300 border (matches Address / State / Pincode fields)
/// - grey.shade50 fill color
/// - Blue focused border (Colors.blue.shade400)
/// - borderRadius 12 (matching ProfileFormField)
/// - No dropdown arrow icon suffix
class ProfileCitySearchField extends StatefulWidget {
  final String? label;
  final bool isRequired;
  final TextEditingController cityController;
  final TextEditingController stateController;
  final TextEditingController countryController;
  final bool enabled;
  final bool isCardStyle;
  final String? Function(String?)? validator;
  final TextInputAction textInputAction;

  const ProfileCitySearchField({
    super.key,
    this.label = 'City',
    this.isRequired = false,
    required this.cityController,
    required this.stateController,
    required this.countryController,
    this.enabled = true,
    this.isCardStyle = false,
    this.validator,
    this.textInputAction = TextInputAction.next,
  });

  @override
  State<ProfileCitySearchField> createState() => _ProfileCitySearchFieldState();
}

class _ProfileCitySearchFieldState extends State<ProfileCitySearchField> {
  final AuthRepository _authRepository = AuthRepository();
  bool _isLoading = false;

  Future<List<City>> _getCitySuggestions(String query) async {
    final trimmed = query.trim();
    if (!widget.enabled) return [];
    if (trimmed.length < 2) return [];

    try {
      final response = await _authRepository.searchCities(trimmed);
      return response.data;
    } catch (e) {
      debugPrint('Error fetching cities: $e');
      return [];
    }
  }

  Future<void> _onCitySelected(City city) async {
    if (!widget.enabled) return;
    widget.cityController.text = city.name;

    try {
      setState(() => _isLoading = true);
      final details = await _authRepository.getCityDetails(city.id);

      if (mounted) {
        setState(() {
          widget.stateController.text = details.data.stateName;
          widget.countryController.text = details.data.countryName;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching city details: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to fetch city details: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final typeAheadField = TypeAheadField<City>(
      direction: VerticalDirection.up,
      controller: widget.cityController,
      builder: (context, controller, focusNode) {
        return TextFormField(
          controller: controller,
          focusNode: focusNode,
          enabled: widget.enabled,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z\s\-']"))],
          onChanged: (val) {
            setState(() {});
          },
          textInputAction: widget.textInputAction,
          style: widget.isCardStyle
              ? const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.profileCardText,
                )
              : TextStyle(
                  fontSize: 15,
                  color: widget.enabled ? Colors.black87 : Colors.grey.shade600,
                ),
          validator: widget.validator,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: InputDecoration(
            isDense: widget.isCardStyle,
            hintText: widget.isCardStyle ? 'Enter City' : 'City',
            hintStyle: TextStyle(
              color: AppTheme.profileCardHintText,
              fontSize: widget.isCardStyle ? 13 : 14,
              fontWeight: widget.isCardStyle ? FontWeight.normal : FontWeight.w400,
            ),
            filled: !widget.isCardStyle,
            fillColor: widget.isCardStyle
                ? Colors.transparent
                : (widget.enabled ? Colors.grey.shade50 : Colors.grey.shade100),
            border: widget.isCardStyle
                ? InputBorder.none
                : OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
            enabledBorder: widget.isCardStyle
                ? InputBorder.none
                : OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
            focusedBorder: widget.isCardStyle
                ? InputBorder.none
                : OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade400, width: 1.5),
                  ),
            disabledBorder: widget.isCardStyle
                ? InputBorder.none
                : OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
            errorBorder: widget.isCardStyle
                ? InputBorder.none
                : OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.red, width: 1.5),
                  ),
            focusedErrorBorder: widget.isCardStyle
                ? InputBorder.none
                : OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.red, width: 1.5),
                  ),
            errorStyle: widget.isCardStyle
                ? const TextStyle(fontSize: 0, height: 0)
                : const TextStyle(
                    color: Colors.red,
                    fontSize: 10,
                    height: 1.0,
                  ),
            contentPadding: widget.isCardStyle
                ? EdgeInsets.zero
                : const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            suffixIcon: _isLoading
                ? Padding(
                    padding: EdgeInsets.all(widget.isCardStyle ? 4.0 : 13.0),
                    child: SizedBox(
                      width: widget.isCardStyle ? 12 : 14,
                      height: widget.isCardStyle ? 12 : 14,
                      child: const CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: AppTheme.roleChipActiveStart,
                      ),
                    ),
                  )
                : null,
          ),
        );
      },
      decorationBuilder: (context, child) {
        return Material(
          type: MaterialType.card,
          elevation: 4,
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
          child: child,
        );
      },
      suggestionsCallback: _getCitySuggestions,
      itemBuilder: (context, City city) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1)),
          ),
          child: Text(
            city.name,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.roleChipActiveStart,
            ),
          ),
        );
      },
      onSelected: _onCitySelected,
      hideOnEmpty: widget.cityController.text.trim().isEmpty,
      hideOnLoading: widget.cityController.text.trim().isEmpty,
      loadingBuilder: (context) => const Padding(
        padding: EdgeInsets.all(16.0),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.0,
              color: AppTheme.roleChipActiveStart,
            ),
          ),
        ),
      ),
      emptyBuilder: (context) => const Padding(
        padding: EdgeInsets.all(16.0),
        child: Text(
          'No cities found',
          style: TextStyle(fontFamily: 'Poppins', fontSize: 12, color: Colors.grey),
        ),
      ),
      errorBuilder: (context, error) {
        String displayError = error.toString();
        if (error is ApiException) {
          displayError = error.message;
        } else if (error is NetworkException) {
          displayError = error.message;
        } else if (displayError.startsWith('Exception: ')) {
          displayError = displayError.substring('Exception: '.length);
        }
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            displayError,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: Colors.red,
            ),
          ),
        );
      },
    );

    if (!widget.isCardStyle && widget.label != null && widget.label!.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          RichText(
            text: TextSpan(
              text: widget.label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1F2937),
              ),
              children: [
                if (widget.isRequired)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(color: Colors.red),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          typeAheadField,
        ],
      );
    }

    return typeAheadField;
  }
}
