import Foundation

@objc(HuaSideloadPrivateFeatures)
final class NavigationFeatureProvider: NSObject, WatchFeatureProvider {
    @MainActor
    func makeFeatures() -> [WatchFeature] {
        let calculator = GeoCalculator()
        let client = URLSessionHTTPClient()
        let keys = KeychainAPIKeyStore(backend: KeychainBackend())
        let usage = MonthlyUsageCounter(defaults: .standard)
        let composer = AlertComposer()
        let locations = CoreLocationSource()
        let watch = makeWatchSink()
        let providers = makeProviders(client: client, keys: keys, usage: usage)
        let builder = RouteBuilder(calculator: calculator, resolver: TurnResolver(calculator: calculator))
        let planner = RoutePlanner(providers: providers, builder: builder)
        let tools = GuidanceTools(
            tracker: RouteTracker(calculator: calculator),
            engine: DistanceGuidanceEngine(),
            composer: composer,
            signal: SignalMonitor(),
            offRoute: OffRouteDetector()
        )
        let session = NavigationSession(
            locations: locations,
            rerouter: Rerouter(planner: planner, backoff: RerouteBackoff()),
            watch: watch,
            tools: tools,
            timer: RepeatingTimer()
        )
        let services = NavigationServices(
            locations: locations,
            parser: DestinationLinkParser(client: client),
            providers: providers,
            planner: planner,
            composer: composer
        )
        let settings = NavigationSettings(defaults: .standard, keys: keys, usage: usage)
        let model = NavigationViewModel(session: session, settings: settings, services: services)
        return [NavigationFeature(model: model, session: session, watch: watch)]
    }

    private func makeWatchSink() -> WatchAlertSink {
        let tools = AlertTools(limiter: AlertTextLimiter(), rate: AlertRateLimiter(), queue: AlertQueue(), health: BandHealthGuard())
        return WatchAlertSink(tools: tools)
    }

    private func makeProviders(client: HTTPClient, keys: APIKeyStoring, usage: UsageCounting) -> MapProviderResolving {
        let decoder = PolylineDecoder()
        let assembler = StepAssembler(decoder: decoder)
        let vietmap = VietmapProvider(client: client, keys: keys, decoder: decoder)
        let google = GoogleProvider(
            client: client,
            keys: keys,
            decoder: decoder,
            assembler: assembler,
            usage: usage
        )
        let goong = GoongProvider(client: client, keys: keys, decoder: decoder, assembler: assembler)
        return MapProviderRegistry(fallback: vietmap, others: [google, goong])
    }
}
