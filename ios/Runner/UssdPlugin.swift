import Flutter
import UIKit

/// Plugin iOS pour lancer les codes USSD
/// IMPORTANT: iOS a des limitations strictes sur USSD
/// - On ne peut PAS lancer directement les codes USSD
/// - On peut seulement ouvrir l'app Telephone avec tel: URL
/// - Les codes avec # doivent etre encodes en %23
public class UssdPlugin: NSObject, FlutterPlugin {

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "com.payguinee/ussd",
            binaryMessenger: registrar.messenger()
        )
        let instance = UssdPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "launchUssd":
            guard let args = call.arguments as? [String: Any],
                  let ussdCode = args["ussdCode"] as? String else {
                result(FlutterError(
                    code: "INVALID_ARGS",
                    message: "Code USSD requis",
                    details: nil
                ))
                return
            }
            launchUssd(ussdCode: ussdCode, result: result)

        case "isSupported":
            // iOS supporte tel: mais avec limitations
            result(true)

        case "getSimCards":
            // iOS ne permet pas d'acceder aux infos SIM
            // On retourne une liste vide
            result([])

        case "launchUssdOnSim":
            guard let args = call.arguments as? [String: Any],
                  let ussdCode = args["ussdCode"] as? String else {
                result(FlutterError(
                    code: "INVALID_ARGS",
                    message: "Code USSD requis",
                    details: nil
                ))
                return
            }
            // Sur iOS, on ignore le parametre SIM (pas de dual-SIM gere)
            launchUssd(ussdCode: ussdCode, result: result)

        case "getPlatformLimitations":
            // Informer Flutter des limitations iOS
            result([
                "canLaunchUssdDirectly": false,
                "canSelectSim": false,
                "canReadSimInfo": false,
                "ussdRequiresUserAction": true,
                "description": "iOS ne permet pas de lancer automatiquement les codes USSD. L'utilisateur devra appuyer sur 'Appeler' dans l'app Telephone."
            ])

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func launchUssd(ussdCode: String, result: @escaping FlutterResult) {
        // Encoder le code USSD pour URL
        // Remplacer # par %23 car iOS ne gere pas bien #
        var encodedCode = ussdCode

        // Nettoyer le code
        encodedCode = encodedCode.replacingOccurrences(of: " ", with: "")

        // Encoder # en %23
        encodedCode = encodedCode.replacingOccurrences(of: "#", with: "%23")

        // Encoder * en %2A (optionnel mais recommande)
        // Note: certains operateurs peuvent avoir des problemes si * est encode
        // On garde * non encode pour compatibilite

        // Construire l'URL tel:
        let telUrl = "tel:\(encodedCode)"

        guard let url = URL(string: telUrl) else {
            result([
                "success": false,
                "error": "URL_INVALID",
                "message": "Impossible de creer l'URL pour le code USSD"
            ])
            return
        }

        // Verifier si on peut ouvrir l'URL
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url, options: [:]) { success in
                if success {
                    result([
                        "success": true,
                        "method": "tel_url",
                        "message": "App Telephone ouverte. Appuyez sur 'Appeler' pour executer le code USSD.",
                        "requiresUserAction": true
                    ])
                } else {
                    result([
                        "success": false,
                        "error": "OPEN_FAILED",
                        "message": "Impossible d'ouvrir l'app Telephone"
                    ])
                }
            }
        } else {
            // Appareil sans capacite d'appel (iPad WiFi only, simulateur)
            result([
                "success": false,
                "error": "NOT_SUPPORTED",
                "message": "Cet appareil ne peut pas passer d'appels telephoniques"
            ])
        }
    }
}

/// Extension pour copier le code USSD dans le presse-papiers
/// Utile si l'utilisateur veut composer manuellement
extension UssdPlugin {
    private func copyToClipboard(ussdCode: String) {
        UIPasteboard.general.string = ussdCode
    }
}
