import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/config/imprest_data_mode.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';
import 'package:imprest_cash/core/router/app_router.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_access/presentation/view_model/imprest_access_cubit.dart';
import 'package:imprest_cash/features/imprest_attention/presentation/view/components/attention_panel.dart';
import 'package:imprest_cash/features/imprest_attention/presentation/view_model/imprest_attention_cubit.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view/components/pool_balance_tiles.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view_model/imprest_pool_cubit.dart';
import 'package:imprest_cash/features/imprest_request/data/model/request_list_mode.dart';
import 'package:imprest_cash/mock/mock_control_panel.dart';
import 'package:imprest_cash/session/host_session.dart';
import 'package:imprest_cash/session/host_session_bridge.dart';
import 'package:imprest_cash/shared/components/dynamic_menu.dart';
import 'package:imprest_cash/shared/widgets/app_empty_state.dart';
import 'package:imprest_cash/shared/widgets/appbar.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Imprest home, laid out like the Accounting dashboard: the pool balance
/// and "needs your attention" on the left, the menu on the right.
///
/// Menu items are shown from the user's permissions (IMP-00); the server
/// checks every call again. Esc asks the Accounting host to close the addon
/// (PLUGIN_REQUEST_CLOSE), because this route cannot pop itself.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<ImprestAccessCubit>()),
        BlocProvider(create: (_) => getIt<ImprestPoolCubit>()),
        BlocProvider(create: (_) => getIt<ImprestAttentionCubit>()),
      ],
      child: const _HomeBody(),
    );
  }
}

class _HomeBody extends StatefulWidget {
  const _HomeBody();

  @override
  State<_HomeBody> createState() => _HomeBodyState();
}

class _HomeBodyState extends State<_HomeBody> {
  final HostSessionStore _session = getIt<HostSessionStore>();

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleEscape);
    _session.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleEscape);
    _session.removeListener(_reload);
    super.dispose();
  }

  bool _handleEscape(KeyEvent event) {
    if (event is! KeyDownEvent || event.physicalKey != PhysicalKeyboardKey.escape) return false;
    // Only when this route is on top (not while another screen is open).
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return false;
    requestHostClose();
    return true;
  }

  /// Reloads permissions; the pool and attention follow once they arrive.
  void _reload() {
    if (_session.session == null || !mounted) return;
    context.read<ImprestAccessCubit>().load();
  }

  /// Silent: the loading bar shows only on the first load; afterwards the
  /// figures stay on screen and are replaced when fresh ones arrive.
  void _refreshPanels() {
    if (!mounted) return;
    if (ImprestPermissionManager.canReadPool) context.read<ImprestPoolCubit>().loadPool(silent: true);
    context.read<ImprestAttentionCubit>().load(silent: true);
  }

  Future<void> _open(String path) async {
    await context.push(path);
    _refreshPanels();
  }

  List<MenuSection> _menuData(bool poolExists) {
    MenuItem item(String shortcut, String label, String path) =>
        MenuItem(shortcut: shortcut, label: label, onTap: () => _open(path));
    MenuItem list(String shortcut, RequestListMode mode, [String? label]) =>
        item(shortcut, label ?? mode.title, ImprestRoutes.requestList(mode));

    final sections = [
      MenuSection(title: 'Pool', items: [
        if (ImprestPermissionManager.canReadPool) item('O', 'Overview', ImprestRoutes.pool),
        if (ImprestPermissionManager.canReadPool) item('G', 'Pool Changes', ImprestRoutes.poolChanges),
        if (ImprestPermissionManager.canReadPolicy) item('Y', 'Spending Policy', ImprestRoutes.poolPolicy),
        if (ImprestPermissionManager.canCreatePool && !poolExists) item('U', 'Set up pool', ImprestRoutes.poolSetup),
      ]),
      MenuSection(title: 'Requests', items: [
        if (ImprestPermissionManager.canCreateRequest) item('A', 'Ask for cash', ImprestRoutes.requestNew),
        if (ImprestPermissionManager.canCreateRequest) list('M', RequestListMode.mine),
        if (RequestListMode.all.isAllowed) list('L', RequestListMode.all),
      ]),
      MenuSection(title: 'Approvals', items: [
        if (RequestListMode.cashToIssue.isAllowed) list('I', RequestListMode.cashToIssue),
        if (RequestListMode.billsToVerify.isAllowed) list('B', RequestListMode.billsToVerify),
        if (RequestListMode.coveringNotes.isAllowed) list('N', RequestListMode.coveringNotes),
        if (RequestListMode.duesToCollect.isAllowed) list('D', RequestListMode.duesToCollect),
        if (ImprestPermissionManager.canApprovePoolChange) item('H', 'Approve pool changes', ImprestRoutes.poolChanges),
      ]),
      MenuSection(title: 'Refill', items: [
        if (ImprestPermissionManager.canReadRecoups) item('R', 'Refills', ImprestRoutes.recoups),
        if (ImprestPermissionManager.canCreateRecoup) item('F', 'New refill', ImprestRoutes.recoupNew),
      ]),
      MenuSection(title: 'Reports', items: [
        if (ImprestPermissionManager.canReadReports) item('S', 'Pool Statement', ImprestRoutes.statement),
        if (ImprestPermissionManager.canReadReports) item('E', 'Request Register', ImprestRoutes.register),
        if (ImprestPermissionManager.canReadReports) item('C', 'Controls', ImprestRoutes.controls),
        if (ImprestPermissionManager.canReadReports) item('T', 'Audit Trail', ImprestRoutes.audit),
      ]),
    ];
    return sections.where((s) => s.items.isNotEmpty).toList();
  }

  Widget _leftPanel() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ImprestPermissionManager.canReadPool)
            withSemanticsId(
              ImprestIds.homeBalance,
              BlocBuilder<ImprestPoolCubit, ImprestPoolState>(
                buildWhen: (_, s) => s is PoolLoadStates,
                builder: (context, state) => switch (state) {
                  PoolLoaded(:final pool) => PoolBalanceTiles(pool: pool, onOpen: _open),
                  PoolNotSetUp(:final message) =>
                    _PanelNote(ImprestPermissionManager.canCreatePool ? '$message Use "Set up pool" in the menu.' : message),
                  PoolLoadFailure(:final failure) => _PanelNote(failure.message),
                  _ => const LinearProgressIndicator(),
                },
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          AttentionPanel(onReturn: _refreshPanels),
        ],
      ),
    );
  }

  Widget _body(ImprestAccessState access) {
    return switch (access) {
      AccessInitial() || AccessLoading() => const Center(child: CircularProgressIndicator()),
      AccessFailure(:final failure) => AppEmptyState(
          icon: Icons.error_outline,
          title: 'Could not load your Imprest access',
          body: failure.message,
          action: TextButton(onPressed: _reload, child: const Text('Try again')),
        ),
      AccessReady() when !ImprestPermissionManager.hasAnyImprestPermission => const AppEmptyState(
          icon: Icons.lock_outline,
          title: 'You do not have access to Imprest',
          body: 'Ask your administrator to grant Imprest permissions.',
        ),
      // Stretch so the left panel starts at the top (a Row centres by default).
      AccessReady() => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 8, child: _leftPanel()),
            Expanded(
              flex: 4,
              child: withSemanticsId(
                ImprestIds.homeMenu,
                BlocBuilder<ImprestPoolCubit, ImprestPoolState>(
                  buildWhen: (_, s) => s is PoolLoaded || s is PoolNotSetUp,
                  builder: (context, pool) => DynamicMenu(
                    title: 'Main Menu',
                    showAppBar: false,
                    backgroundColor: Colors.white,
                    menuData: _menuData(pool is! PoolNotSetUp),
                    onMenuItemSelected: (_) {},
                  ),
                ),
              ),
            ),
          ],
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _session,
      builder: (context, _) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppCustomAppbar(title: 'Imprest Cash', sessionLabel: _session.sessionLabel),
        body: Column(
          children: [
            if (imprestUseMockApi) MockControlPanel(onChanged: _reload),
            Expanded(
              child: _session.session == null
                  ? const Center(
                      child:
                          Text('Waiting for the Accounting session…', style: TextStyle(color: AppColors.textGreyColor)),
                    )
                  : BlocListener<ImprestAccessCubit, ImprestAccessState>(
                      listener: (_, state) {
                        if (state is AccessReady) _refreshPanels();
                      },
                      child: BlocBuilder<ImprestAccessCubit, ImprestAccessState>(builder: (_, s) => _body(s)),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A 13 px grey note in a light bordered box, for "no pool yet" or a load error.
class _PanelNote extends StatelessWidget {
  const _PanelNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderColorGrey),
      ),
      child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textGreyColor)),
    );
  }
}
