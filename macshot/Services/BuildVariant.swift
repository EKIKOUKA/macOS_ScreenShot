enum BuildVariant {
    #if OFFLINE
    static let isOffline = true
    #else
    static let isOffline = false
    #endif

    static let displayName = "macshot"
}
