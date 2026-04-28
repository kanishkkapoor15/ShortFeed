import SwiftUI
import UIKit

/// Transparent overlay that emits both single-tap and double-tap events with the
/// tap location. SwiftUI's location-aware onTapGesture is iOS 17+, and we deploy
/// on iOS 16, so we bridge through UIKit. The single tap recognizer is configured
/// to require the double-tap recognizer to fail, so a real double tap doesn't
/// also fire a single tap.
struct TapCatcher: UIViewRepresentable {
    let onSingle: () -> Void
    let onDouble: (CGPoint) -> Void

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = true

        let single = UITapGestureRecognizer(
            target: context.coordinator, action: #selector(Coordinator.handleSingle(_:)))
        single.numberOfTapsRequired = 1

        let double = UITapGestureRecognizer(
            target: context.coordinator, action: #selector(Coordinator.handleDouble(_:)))
        double.numberOfTapsRequired = 2

        single.require(toFail: double)

        view.addGestureRecognizer(single)
        view.addGestureRecognizer(double)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onSingle = onSingle
        context.coordinator.onDouble = onDouble
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onSingle: onSingle, onDouble: onDouble)
    }

    final class Coordinator: NSObject {
        var onSingle: () -> Void
        var onDouble: (CGPoint) -> Void

        init(onSingle: @escaping () -> Void, onDouble: @escaping (CGPoint) -> Void) {
            self.onSingle = onSingle
            self.onDouble = onDouble
        }

        @objc func handleSingle(_ g: UITapGestureRecognizer) { onSingle() }
        @objc func handleDouble(_ g: UITapGestureRecognizer) {
            let loc = g.location(in: g.view)
            onDouble(loc)
        }
    }
}
