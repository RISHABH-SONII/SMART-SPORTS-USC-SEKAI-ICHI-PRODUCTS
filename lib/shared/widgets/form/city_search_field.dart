import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class CitySearchField extends StatefulWidget {
  final TextEditingController cityController;
  final TextEditingController stateController;
  final TextEditingController countryController;
  final bool enabled;
  final String? label;
  final bool isRequired;
  final String? Function(String?)? validator;
  final bool showDropdownIcon;
  final Color? borderColor;
  final TextInputAction textInputAction;

  const CitySearchField({
    super.key,
    required this.cityController,
    required this.stateController,
    required this.countryController,
    this.enabled = true,
    this.label,
    this.isRequired = false,
    this.validator,
    this.showDropdownIcon = true,
    this.borderColor,
    this.textInputAction = TextInputAction.next,
  });

  @override
  State<CitySearchField> createState() => _CitySearchFieldState();
}

class _CitySearchFieldState extends State<CitySearchField> {
  final AuthRepository _authRepository = AuthRepository();
  bool _isLoading = false;
  final GlobalKey<FormFieldState<String>> _fieldKey =
      GlobalKey<FormFieldState<String>>();

  @override
  void initState() {
    super.initState();
    widget.cityController.addListener(_handleCityControllerChanged);
  }

  @override
  void didUpdateWidget(CitySearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cityController != widget.cityController) {
      oldWidget.cityController.removeListener(_handleCityControllerChanged);
      widget.cityController.addListener(_handleCityControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.cityController.removeListener(_handleCityControllerChanged);
    super.dispose();
  }

  void _handleCityControllerChanged() {
    void update() {
      final fieldState = _fieldKey.currentState;
      if (fieldState != null &&
          fieldState.value != widget.cityController.text) {
        fieldState.didChange(widget.cityController.text);
      }
    }

    if (WidgetsBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) update();
      });
    } else {
      update();
    }
  }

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
    _fieldKey.currentState?.didChange(city.name);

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
    return FormField<String>(
      key: _fieldKey,
      initialValue: widget.cityController.text,
      validator: (v) => widget.validator?.call(widget.cityController.text),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (fieldState) {
        if (fieldState.value != widget.cityController.text) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && fieldState.value != widget.cityController.text) {
              fieldState.didChange(widget.cityController.text);
            }
          });
        }

        final validationError =
            widget.validator?.call(widget.cityController.text);
        final hasError = fieldState.hasError && validationError != null;
        final errorText =
            hasError ? (fieldState.errorText ?? validationError) : null;

        final field = TypeAheadField<City>(
          direction: VerticalDirection.up,
          controller: widget.cityController,
          builder: (context, controller, focusNode) {
            return TextField(
              controller: controller,
              focusNode: focusNode,
              enabled: widget.enabled,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z\s\-']")),
              ],
              onChanged: (val) {
                fieldState.didChange(val);
                setState(() {});
              },
              textInputAction: widget.textInputAction,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'City',
                hintStyle: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                ),
                errorStyle: const TextStyle(height: 0, fontSize: 0),
                filled: true,
                fillColor: widget.enabled
                    ? Colors.white.withValues(alpha: 0.5)
                    : Colors.grey.shade100.withValues(alpha: 0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: hasError
                        ? Colors.red
                        : (widget.borderColor ?? AppTheme.white),
                    width: hasError ? 1.5 : 1,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: hasError
                        ? Colors.red
                        : (widget.borderColor ?? AppTheme.white),
                    width: hasError ? 1.5 : 1,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: hasError
                        ? Colors.red
                        : (widget.borderColor ?? AppTheme.white),
                    width: hasError ? 1.5 : 1.5,
                  ),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: widget.borderColor ?? Colors.grey.shade200,
                  ),
                ),
                contentPadding: const EdgeInsets.only(
                  left: 0,
                  right: 10,
                  top: 12,
                  bottom: 12,
                ),
                prefixIcon: const SizedBox(width: 12),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 12,
                  maxWidth: 12,
                ),
                suffixIconConstraints: const BoxConstraints(
                  minWidth: 24,
                  minHeight: 18,
                  maxHeight: 24,
                ),
                suffixIcon: _isLoading
                    ? const Padding(
                        padding: EdgeInsets.only(right: 6.0),
                        child: SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            color: AppTheme.roleChipActiveStart,
                          ),
                        ),
                      )
                    : (widget.showDropdownIcon
                          ? const Padding(
                              padding: EdgeInsets.only(right: 2.0),
                              child: Icon(
                                Icons.arrow_drop_down,
                                color: Colors.black,
                                size: 18,
                              ),
                            )
                          : null),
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
          itemBuilder: (context, city) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.black12, width: 0.5),
                ),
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
          hideOnEmpty: true,
          hideOnLoading: true,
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
              'No city found',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
          ),
          suggestionsCallback: _getCitySuggestions,
        );

        final fieldWidget = Padding(
          padding: const EdgeInsets.only(top: 16),
          child: field,
        );

        Widget mainWidget;
        if (widget.label == null || widget.label!.isEmpty) {
          mainWidget = fieldWidget;
        } else {
          mainWidget = Stack(
            clipBehavior: Clip.none,
            children: [
              fieldWidget,
              Positioned(
                top: 0,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppTheme.collapseArrowGradient,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: RichText(
                    text: TextSpan(
                      text: widget.label!,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.onboardingActiveNavy,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.2,
                      ),
                      children: [
                        if (widget.isRequired)
                          const TextSpan(
                            text: ' *',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            mainWidget,
            if (hasError && errorText != null && errorText.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 2),
                child: Text(
                  errorText,
                  style: TextStyle(color: Colors.red.shade700, fontSize: 8),
                ),
              ),
          ],
        );
      },
    );
  }
}
