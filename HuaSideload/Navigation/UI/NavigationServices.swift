struct NavigationServices {
    let locations: LocationSource
    let parser: DestinationParsing
    let providers: MapProviderResolving
    let planner: RoutePlanning
    let composer: AlertComposing
}
