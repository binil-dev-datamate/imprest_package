/// Where Imprest data comes from.
///
/// The app calls the real ApplicationGateway by default. TEMP MOCK: build
/// with `--dart-define=IMPREST_USE_MOCK=true` to answer every call from the
/// in-memory mock server in `lib/mock/` (demos and tests). Remove the mock
/// and this flag once user testing on the live backend is done.
const bool kImprestUseMockApi = bool.fromEnvironment('IMPREST_USE_MOCK');

/// Base URL of ApplicationGateway. Defaults to the local development
/// gateway, the same address Accounting's Windows build uses.
const String kImprestGatewayBaseUrl =
    String.fromEnvironment('IMPREST_GATEWAY_URL', defaultValue: 'http://localhost:5258');

/// TEMP MOCK: runtime copy of [kImprestUseMockApi]; tests set it to true
/// before calling `configureDependencies`.
bool imprestUseMockApi = kImprestUseMockApi;
