#if !targetEnvironment(macCatalyst)
import CoreTelephony
#endif

final class CellularPlugin: Plugin, CellularCalls {
    func about() async throws -> CellularEvent {
        #if targetEnvironment(macCatalyst)
        let generation = ""
        #else
        let generation: String = switch CTTelephonyNetworkInfo().serviceCurrentRadioAccessTechnology?.values.first {
        case nil: ""
        case CTRadioAccessTechnologyNR, CTRadioAccessTechnologyNRNSA: "5G"
        case CTRadioAccessTechnologyLTE: "4G"
        case CTRadioAccessTechnologyGPRS, CTRadioAccessTechnologyEdge, CTRadioAccessTechnologyCDMA1x: "2G"
        default: "3G"
        }
        #endif
        return .about(CellularAbout(generation: generation, carrier: ""))
    }
}
