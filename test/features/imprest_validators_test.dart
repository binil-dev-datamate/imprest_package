import 'package:flutter_test/flutter_test.dart';
import 'package:imprest_cash/core/errors/exceptions.dart';
import 'package:imprest_cash/features/imprest_policy/data/model/api/policy_requests.dart';
import 'package:imprest_cash/features/imprest_policy/data/model/validators/policy_validators.dart';
import 'package:imprest_cash/features/imprest_request/data/model/api/request_requests.dart';
import 'package:imprest_cash/features/imprest_request/data/model/validators/request_validators.dart';
import 'package:imprest_cash/features/imprest_recoup/data/model/validators/recoup_validators.dart';

void main() {
  final throwsValidation = throwsA(isA<ValidationException>());

  group('RequestValidators.create', () {
    test('accepts a complete request', () {
      RequestValidators.create(const CreateRequestReq(amount: 500, purpose: 'Courier', departmentCostCentreId: 3));
    });
    test('rejects zero amount, short purpose and missing department', () {
      expect(() => RequestValidators.create(const CreateRequestReq(amount: 0, purpose: 'Courier', departmentCostCentreId: 3)), throwsValidation);
      expect(() => RequestValidators.create(const CreateRequestReq(amount: 10, purpose: 'ab', departmentCostCentreId: 3)), throwsValidation);
      expect(() => RequestValidators.create(const CreateRequestReq(amount: 10, purpose: 'Courier', departmentCostCentreId: 0)), throwsValidation);
    });
  });

  group('PolicyValidators.update', () {
    test('per-expense limit cannot exceed the person limit', () {
      expect(() => PolicyValidators.update(const UpdatePolicyReq(perExpenseLimit: 6000, defaultPersonLimit: 5000)), throwsValidation);
    });
    test('alert percent and settlement days must be 1 to 90', () {
      expect(() => PolicyValidators.update(const UpdatePolicyReq(perExpenseLimit: 1000, defaultPersonLimit: 5000, lowBalanceAlertPercent: 0)), throwsValidation);
      expect(() => PolicyValidators.update(const UpdatePolicyReq(perExpenseLimit: 1000, defaultPersonLimit: 5000, settlementDueDays: 91)), throwsValidation);
      PolicyValidators.update(const UpdatePolicyReq(perExpenseLimit: 1000, defaultPersonLimit: 5000, lowBalanceAlertPercent: 20, settlementDueDays: 7));
    });
  });

  test('RecoupValidators.cancel needs a reason', () {
    expect(() => RecoupValidators.cancel('  '), throwsValidation);
    RecoupValidators.cancel('Posted twice');
  });
}
