import ContactsUI
import Flutter
import MessageUI
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate,
  CNContactPickerDelegate, MFMessageComposeViewControllerDelegate {
  private var inviteResult: FlutterResult?
  private var inviteMessage: String?

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ReferralContacts") else {
      return
    }
    FlutterMethodChannel(name: "bhabsa/referral_contacts", binaryMessenger: registrar.messenger())
      .setMethodCallHandler { [weak self] call, result in
        guard call.method == "invite" else {
          result(FlutterMethodNotImplemented)
          return
        }
        guard let self, let message = call.arguments as? String, !message.isEmpty else {
          result(FlutterError(code: "missing_message", message: "Referral message is unavailable.", details: nil))
          return
        }
        self.pickContact(message: message, result: result)
      }
  }

  private var activePresenter: UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    var presenter = scenes.first { $0.activationState == .foregroundActive }?
      .windows.first { $0.isKeyWindow }?.rootViewController
    while let presented = presenter?.presentedViewController {
      presenter = presented
    }
    return presenter
  }

  private func pickContact(message: String, result: @escaping FlutterResult) {
    guard inviteResult == nil, let presenter = activePresenter else {
      result(FlutterError(code: "picker_unavailable", message: "The contact picker is unavailable.", details: nil))
      return
    }
    guard MFMessageComposeViewController.canSendText() else {
      result(FlutterError(code: "sms_unavailable", message: "Text messaging is unavailable on this device.", details: nil))
      return
    }
    inviteResult = result
    inviteMessage = message

    let picker = CNContactPickerViewController()
    picker.delegate = self
    picker.displayedPropertyKeys = [CNContactPhoneNumbersKey]
    picker.predicateForEnablingContact = NSPredicate(format: "phoneNumbers.@count > 0")
    picker.predicateForSelectionOfProperty = NSPredicate(format: "key == %@", CNContactPhoneNumbersKey)
    presenter.present(picker, animated: true)
  }

  func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
    finishInvite()
  }

  func contactPicker(_ picker: CNContactPickerViewController, didSelect property: CNContactProperty) {
    guard let phone = property.value as? CNPhoneNumber,
          let presenting = picker.presentingViewController ?? activePresenter else {
      finishInvite(error: "Choose a contact with a phone number.")
      return
    }
    let compose = {
      let composer = MFMessageComposeViewController()
      composer.recipients = [phone.stringValue]
      composer.body = self.inviteMessage
      composer.messageComposeDelegate = self
      presenting.present(composer, animated: true)
    }
    if picker.presentingViewController != nil {
      picker.dismiss(animated: true, completion: compose)
    } else {
      compose()
    }
  }

  func messageComposeViewController(
    _ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult
  ) {
    controller.dismiss(animated: true) {
      self.finishInvite(error: result == .failed ? "The invitation could not be sent." : nil)
    }
  }

  private func finishInvite(error: String? = nil) {
    let result = inviteResult
    inviteResult = nil
    inviteMessage = nil
    if let error {
      result?(FlutterError(code: "invite_unavailable", message: error, details: nil))
    } else {
      result?(nil)
    }
  }
}
