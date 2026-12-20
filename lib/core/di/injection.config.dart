// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:dio/dio.dart' as _i361;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;

import '../../features/imprest_access/data/repositories/imprest_access_repository_impl.dart'
    as _i728;
import '../../features/imprest_access/domain/repositories/imprest_access_repository.dart'
    as _i527;
import '../../features/imprest_access/domain/usecases/imprest_access_usecases.dart'
    as _i134;
import '../../features/imprest_access/presentation/view_model/imprest_access_cubit.dart'
    as _i380;
import '../../features/imprest_attention/data/repositories/imprest_attention_repository_impl.dart'
    as _i13;
import '../../features/imprest_attention/domain/repositories/imprest_attention_repository.dart'
    as _i621;
import '../../features/imprest_attention/domain/usecases/imprest_attention_usecases.dart'
    as _i844;
import '../../features/imprest_attention/presentation/view_model/imprest_attention_cubit.dart'
    as _i906;
import '../../features/imprest_bill/data/repositories/imprest_bill_repository_impl.dart'
    as _i377;
import '../../features/imprest_bill/domain/repositories/imprest_bill_repository.dart'
    as _i197;
import '../../features/imprest_bill/domain/usecases/imprest_bill_usecases.dart'
    as _i579;
import '../../features/imprest_bill/presentation/view_model/imprest_bill_cubit.dart'
    as _i434;
import '../../features/imprest_lookup/data/repositories/imprest_lookup_repository_impl.dart'
    as _i681;
import '../../features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart'
    as _i970;
import '../../features/imprest_lookup/domain/usecases/imprest_lookup_usecases.dart'
    as _i299;
import '../../features/imprest_policy/data/repositories/imprest_policy_repository_impl.dart'
    as _i295;
import '../../features/imprest_policy/domain/repositories/imprest_policy_repository.dart'
    as _i122;
import '../../features/imprest_policy/domain/usecases/imprest_policy_usecases.dart'
    as _i420;
import '../../features/imprest_policy/presentation/view_model/imprest_policy_cubit.dart'
    as _i381;
import '../../features/imprest_pool/data/repositories/imprest_pool_repository_impl.dart'
    as _i798;
import '../../features/imprest_pool/domain/repositories/imprest_pool_repository.dart'
    as _i633;
import '../../features/imprest_pool/domain/usecases/imprest_pool_usecases.dart'
    as _i175;
import '../../features/imprest_pool/presentation/view_model/imprest_pool_cubit.dart'
    as _i648;
import '../../features/imprest_recoup/data/repositories/imprest_recoup_repository_impl.dart'
    as _i147;
import '../../features/imprest_recoup/domain/repositories/imprest_recoup_repository.dart'
    as _i658;
import '../../features/imprest_recoup/domain/usecases/imprest_recoup_usecases.dart'
    as _i467;
import '../../features/imprest_recoup/presentation/view_model/imprest_recoup_cubit.dart'
    as _i999;
import '../../features/imprest_report/data/repositories/imprest_report_repository_impl.dart'
    as _i355;
import '../../features/imprest_report/domain/repositories/imprest_report_repository.dart'
    as _i705;
import '../../features/imprest_report/domain/usecases/imprest_report_usecases.dart'
    as _i476;
import '../../features/imprest_report/presentation/view_model/imprest_report_cubit.dart'
    as _i292;
import '../../features/imprest_request/data/repositories/imprest_request_repository_impl.dart'
    as _i558;
import '../../features/imprest_request/domain/repositories/imprest_request_repository.dart'
    as _i857;
import '../../features/imprest_request/domain/usecases/imprest_request_usecases.dart'
    as _i480;
import '../../features/imprest_request/presentation/view_model/imprest_request_cubit.dart'
    as _i589;
import '../../features/imprest_voucher/data/repositories/imprest_voucher_repository_impl.dart'
    as _i889;
import '../../features/imprest_voucher/domain/repositories/imprest_voucher_repository.dart'
    as _i618;
import '../../features/imprest_voucher/domain/usecases/imprest_voucher_usecases.dart'
    as _i893;
import '../../features/imprest_voucher/presentation/view_model/imprest_voucher_cubit.dart'
    as _i981;
import '../../session/host_session.dart' as _i403;
import '../network/imprest_api_client.dart' as _i813;
import '../report_export/export_report.dart' as _i443;
import '../report_export/report_exporter_impl.dart' as _i602;
import 'injection.dart' as _i464;

extension GetItInjectableX on _i174.GetIt {
// initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(
      this,
      environment,
      environmentFilter,
    );
    final imprestNetworkModule = _$ImprestNetworkModule();
    gh.lazySingleton<_i443.ReportExporter>(() => _i602.ReportExporterImpl());
    gh.lazySingleton<_i361.Dio>(
        () => imprestNetworkModule.dio(gh<_i403.HostSessionStore>()));
    gh.lazySingleton<_i813.ImprestApiClient>(
        () => imprestNetworkModule.apiClient(gh<_i361.Dio>()));
    gh.lazySingleton<_i197.ImprestBillRepository>(
        () => _i377.ImprestBillRepositoryImpl(gh<_i813.ImprestApiClient>()));
    gh.factory<_i579.ImprestBillUsecases>(
        () => _i579.ImprestBillUsecases(gh<_i197.ImprestBillRepository>()));
    gh.lazySingleton<_i618.ImprestVoucherRepository>(
        () => _i889.ImprestVoucherRepositoryImpl(gh<_i813.ImprestApiClient>()));
    gh.lazySingleton<_i122.ImprestPolicyRepository>(
        () => _i295.ImprestPolicyRepositoryImpl(gh<_i813.ImprestApiClient>()));
    gh.lazySingleton<_i705.ImprestReportRepository>(
        () => _i355.ImprestReportRepositoryImpl(gh<_i813.ImprestApiClient>()));
    gh.lazySingleton<_i527.ImprestAccessRepository>(
        () => _i728.ImprestAccessRepositoryImpl(gh<_i813.ImprestApiClient>()));
    gh.lazySingleton<_i658.ImprestRecoupRepository>(
        () => _i147.ImprestRecoupRepositoryImpl(gh<_i813.ImprestApiClient>()));
    gh.lazySingleton<_i857.ImprestRequestRepository>(
        () => _i558.ImprestRequestRepositoryImpl(gh<_i813.ImprestApiClient>()));
    gh.lazySingleton<_i970.ImprestLookupRepository>(
        () => _i681.ImprestLookupRepositoryImpl(
              gh<_i813.ImprestApiClient>(),
              gh<_i403.HostSessionStore>(),
            ));
    gh.lazySingleton<_i621.ImprestAttentionRepository>(() =>
        _i13.ImprestAttentionRepositoryImpl(gh<_i813.ImprestApiClient>()));
    gh.lazySingleton<_i633.ImprestPoolRepository>(
        () => _i798.ImprestPoolRepositoryImpl(gh<_i813.ImprestApiClient>()));
    gh.factory<_i893.ImprestVoucherUsecases>(() =>
        _i893.ImprestVoucherUsecases(gh<_i618.ImprestVoucherRepository>()));
    gh.factory<_i420.ImprestPolicyUsecases>(
        () => _i420.ImprestPolicyUsecases(gh<_i122.ImprestPolicyRepository>()));
    gh.factory<_i299.ImprestLookupUsecases>(
        () => _i299.ImprestLookupUsecases(gh<_i970.ImprestLookupRepository>()));
    gh.factory<_i467.ImprestRecoupUsecases>(
        () => _i467.ImprestRecoupUsecases(gh<_i658.ImprestRecoupRepository>()));
    gh.factory<_i134.ImprestAccessUsecases>(
        () => _i134.ImprestAccessUsecases(gh<_i527.ImprestAccessRepository>()));
    gh.factory<_i480.ImprestRequestUsecases>(() =>
        _i480.ImprestRequestUsecases(gh<_i857.ImprestRequestRepository>()));
    gh.factory<_i476.ImprestReportUsecases>(() => _i476.ImprestReportUsecases(
          gh<_i705.ImprestReportRepository>(),
          gh<_i621.ImprestAttentionRepository>(),
          gh<_i443.ReportExporter>(),
        ));
    gh.factory<_i844.ImprestAttentionUsecases>(() =>
        _i844.ImprestAttentionUsecases(gh<_i621.ImprestAttentionRepository>()));
    gh.factory<_i175.ImprestPoolUsecases>(
        () => _i175.ImprestPoolUsecases(gh<_i633.ImprestPoolRepository>()));
    gh.factory<_i981.ImprestVoucherCubit>(
        () => _i981.ImprestVoucherCubit(gh<_i893.ImprestVoucherUsecases>()));
    gh.factory<_i381.ImprestPolicyCubit>(() => _i381.ImprestPolicyCubit(
          gh<_i420.ImprestPolicyUsecases>(),
          gh<_i175.ImprestPoolUsecases>(),
          gh<_i299.ImprestLookupUsecases>(),
        ));
    gh.factory<_i906.ImprestAttentionCubit>(() =>
        _i906.ImprestAttentionCubit(gh<_i844.ImprestAttentionUsecases>()));
    gh.factory<_i434.ImprestBillCubit>(() => _i434.ImprestBillCubit(
          gh<_i579.ImprestBillUsecases>(),
          gh<_i175.ImprestPoolUsecases>(),
          gh<_i299.ImprestLookupUsecases>(),
        ));
    gh.factory<_i380.ImprestAccessCubit>(
        () => _i380.ImprestAccessCubit(gh<_i134.ImprestAccessUsecases>()));
    gh.factory<_i999.ImprestRecoupCubit>(() => _i999.ImprestRecoupCubit(
          gh<_i467.ImprestRecoupUsecases>(),
          gh<_i175.ImprestPoolUsecases>(),
          gh<_i480.ImprestRequestUsecases>(),
          gh<_i299.ImprestLookupUsecases>(),
        ));
    gh.factory<_i648.ImprestPoolCubit>(() => _i648.ImprestPoolCubit(
          gh<_i175.ImprestPoolUsecases>(),
          gh<_i299.ImprestLookupUsecases>(),
        ));
    gh.factory<_i589.ImprestRequestCubit>(() => _i589.ImprestRequestCubit(
          gh<_i480.ImprestRequestUsecases>(),
          gh<_i299.ImprestLookupUsecases>(),
        ));
    gh.factory<_i292.ImprestReportCubit>(() => _i292.ImprestReportCubit(
          gh<_i476.ImprestReportUsecases>(),
          gh<_i175.ImprestPoolUsecases>(),
          gh<_i299.ImprestLookupUsecases>(),
        ));
    return this;
  }
}

class _$ImprestNetworkModule extends _i464.ImprestNetworkModule {}
