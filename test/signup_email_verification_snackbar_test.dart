import 'package:flutter_test/flutter_test.dart';
import 'package:smart_sports/core/utils/validators.dart';

bool areOtherCompulsoryFieldsFilledTest({
  required String firstName,
  required String lastName,
  required String email,
  required String pass,
  required String confirm,
  required String address,
  required String city,
  required String state,
  required String zipCode,
  required String country,
  required String mobilePhone,
  required String mobilePhoneCode,
  required String officePhone,
  required String officePhoneCode,
  required String companyWebsite,
  required List<String> selectedSports,
}) {
  final isOfficePhoneValid =
      officePhone.trim().isEmpty ||
      (officePhoneCode.trim().isNotEmpty &&
          Validators.phone(
                officePhone,
                countryCode: officePhoneCode,
                field: 'Office number',
              ) ==
              null);

  final isMobilePhoneValid =
      mobilePhone.trim().isNotEmpty &&
      mobilePhoneCode.trim().isNotEmpty &&
      Validators.requiredPhone(
            mobilePhone,
            field: 'Mobile number',
            countryCode: mobilePhoneCode,
          ) ==
          null;

  final isWebsiteValid =
      companyWebsite.trim().isEmpty ||
      Validators.url(companyWebsite.trim()) == null;

  return firstName.trim().isNotEmpty &&
      Validators.required(firstName.trim(), field: 'First name') == null &&
      lastName.trim().isNotEmpty &&
      Validators.required(lastName.trim(), field: 'Last name') == null &&
      email.trim().isNotEmpty &&
      Validators.email(email.trim()) == null &&
      pass.isNotEmpty &&
      Validators.password(pass) == null &&
      confirm.isNotEmpty &&
      Validators.confirmPassword(confirm, pass) == null &&
      address.trim().isNotEmpty &&
      Validators.addressLine(address.trim()) == null &&
      city.trim().isNotEmpty &&
      state.trim().isNotEmpty &&
      zipCode.trim().isNotEmpty &&
      Validators.zipCode(zipCode.trim()) == null &&
      country.trim().isNotEmpty &&
      selectedSports.isNotEmpty &&
      isMobilePhoneValid &&
      isOfficePhoneValid &&
      isWebsiteValid;
}

void main() {
  group('Sign Up validation tests', () {
    test('When all compulsory fields filled except email verification -> returns true', () {
      final result = areOtherCompulsoryFieldsFilledTest(
        firstName: 'Pankaj',
        lastName: 'Shende',
        email: 'testingsmartproducts+user@gmail.com',
        pass: 'Secret@123',
        confirm: 'Secret@123',
        address: '123 Main Road',
        city: 'Pune',
        state: 'Maharashtra',
        zipCode: '411001',
        country: 'India',
        mobilePhone: '9876543210',
        mobilePhoneCode: '101_+91',
        officePhone: '',
        officePhoneCode: '',
        companyWebsite: '',
        selectedSports: ['Cricket'],
      );

      expect(result, isTrue);
    });

    test('When any compulsory field is missing -> returns false', () {
      // Missing first name
      expect(
        areOtherCompulsoryFieldsFilledTest(
          firstName: '',
          lastName: 'Shende',
          email: 'testingsmartproducts+user@gmail.com',
          pass: 'Secret@123',
          confirm: 'Secret@123',
          address: '123 Main Road',
          city: 'Pune',
          state: 'Maharashtra',
          zipCode: '411001',
          country: 'India',
          mobilePhone: '9876543210',
          mobilePhoneCode: '101_+91',
          officePhone: '',
          officePhoneCode: '',
          companyWebsite: '',
          selectedSports: ['Cricket'],
        ),
        isFalse,
      );

      // Missing sports
      expect(
        areOtherCompulsoryFieldsFilledTest(
          firstName: 'Pankaj',
          lastName: 'Shende',
          email: 'testingsmartproducts+user@gmail.com',
          pass: 'Secret@123',
          confirm: 'Secret@123',
          address: '123 Main Road',
          city: 'Pune',
          state: 'Maharashtra',
          zipCode: '411001',
          country: 'India',
          mobilePhone: '9876543210',
          mobilePhoneCode: '101_+91',
          officePhone: '',
          officePhoneCode: '',
          companyWebsite: '',
          selectedSports: [],
        ),
        isFalse,
      );

      // Passwords do not match
      expect(
        areOtherCompulsoryFieldsFilledTest(
          firstName: 'Pankaj',
          lastName: 'Shende',
          email: 'testingsmartproducts+user@gmail.com',
          pass: 'Secret@123',
          confirm: 'Different@123',
          address: '123 Main Road',
          city: 'Pune',
          state: 'Maharashtra',
          zipCode: '411001',
          country: 'India',
          mobilePhone: '9876543210',
          mobilePhoneCode: '101_+91',
          officePhone: '',
          officePhoneCode: '',
          companyWebsite: '',
          selectedSports: ['Cricket'],
        ),
        isFalse,
      );
    });
  });
}
