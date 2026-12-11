//
//  UIApplication+LinearNetworkActivityIndicator.swift
//  FTLinearActivityIndicator
//
//  Created by Ortwin Gentz on 03.01.18.
//  Copyright © 2018 FutureTap GmbH. All rights reserved.
//

import UIKit

@available(iOSApplicationExtension, unavailable)
extension UIApplication {
	@objc final public class func configureLinearNetworkActivityIndicatorIfNeeded() {
#if !targetEnvironment(macCatalyst) && (swift(<5.9) || !os(visionOS))
		if #available(iOS 18.0, *) {
			configureLinearNetworkActivityIndicator()
		}
		// detect notch (iPhone) or home indicator (iPad)
		let window: UIWindow?
		if #available(iOS 13.0, *) {
			window = shared.ftPreferredWindowScene?.windows.first ?? shared.delegate?.window ?? nil
		} else {
			window = shared.windows.first
		}
		if let window, window.safeAreaInsets.bottom > 0.0 {
			configureLinearNetworkActivityIndicator()
		}
#endif
	}

#if !targetEnvironment(macCatalyst) && (swift(<5.9) || !os(visionOS))
	class func configureLinearNetworkActivityIndicator() {
		DispatchQueue.once {
			swizzle(original: NSSelectorFromString("setNetworkActivityIndicatorVisible:"),
					swizzled:  #selector(setter: ftSwizzledNetworkActivityIndicatorVisible))
			swizzle(original: NSSelectorFromString("isNetworkActivityIndicatorVisible"),
					swizzled:  #selector(getter: ftSwizzledNetworkActivityIndicatorVisible))
		}
		UIViewController.configureLinearNetworkActivityIndicator()
	}

	private struct AssociatedKeys {
		static var indicatorWindowKey: UInt8 = 0
		static var indicatorVisibleKey: UInt8 = 0
		static var indicatorLayoutInProgressKey: UInt8 = 0
	}

	private var ftCurrentIndicatorVisible: Bool {
		objc_getAssociatedObject(self, &AssociatedKeys.indicatorVisibleKey) as? Bool ?? false
	}

	private var ftIsStatusBarHidden: Bool {
		if #available(iOS 13.0, *), let scene = ftPreferredWindowScene {
			// iPhone hides its status bar automatically in landscape, even when the app wants it visible.
			if UIDevice.current.userInterfaceIdiom == .phone,
			   scene.coordinateSpace.bounds.width > scene.coordinateSpace.bounds.height,
			   let mainWindow = scene.windows.first(where: { $0 != indicatorWindow && $0.isKeyWindow })
				?? scene.windows.first(where: { $0 != indicatorWindow && !$0.isHidden }) {
				return Self.statusBarHidden(from: mainWindow.rootViewController)
			}
			return scene.statusBarManager?.isStatusBarHidden ?? false
		}
		// Non-scene apps (UIScene API not adopted): read via KVC to avoid the
		// UIApplication.isStatusBarHidden deprecation warning while keeping correct behaviour.
		return value(forKey: "isStatusBarHidden") as? Bool ?? false
	}

	private func ftApplyTintColor(to indicator: FTLinearActivityIndicator) {
		if #available(iOS 13.0, *) {
			// Traverse the main window's VC hierarchy via childForStatusBarStyle instead of
			// statusBarManager.statusBarStyle, which can be polluted by the indicator window's
			// own rootViewController returning .default.
			let style = resolvedStatusBarStyle
			indicator.tintColor = switch style {
			case .lightContent: .white
			case .darkContent: .black
			default: indicatorWindow?.traitCollection.userInterfaceStyle == .dark ? .white : .black
			}
		} else {
			indicator.tintColor = statusBarStyle == .default ? UIColor.black : UIColor.white
		}
	}

	// notched iPhones differ in corner radius and right notch width
	// => lookup margin from right window edge, and width
	private static let indicatorLayouts: [ModelName: (CGFloat, CGFloat)] = [
		.iPhoneX1: (74, 44),
		.iPhoneX2: (74, 44),
		.iPhoneXs: (74, 44),
		.iPhoneXsMax1: (74, 44),
		.iPhoneXsMax2: (74, 44),
		.iPhoneXR: (70, 40),
		.iPhone11: (70, 40),
		.iPhone11Pro: (60, 34),
		.iPhone11ProMax: (74, 44),
		.iPhone12Mini: (60, 30),
		.iPhone12: (72, 34),
		.iPhone12Pro: (72, 34),
		.iPhone12ProMax: (80, 42),
		.iPhone13Mini: (60, 30),
		.iPhone13: (72, 34),
		.iPhone13Pro: (72, 34),
		.iPhone13ProMax: (80, 42),
		.iPhone14: (72, 34),
		.iPhone14Plus: (80, 42),
		.iPhone14Pro: (72, 34),
		.iPhone14ProMax: (80, 42),
		.iPhone15: (72, 34),
		.iPhone15Plus: (80, 42),
		.iPhone15Pro: (72, 34),
		.iPhone15ProMax: (80, 42),
		.iPhone16: (84, 36),
		.iPhone16Plus: (96, 42),
		.iPhone16Pro: (86, 38),
		.iPhone16ProMax: (96, 42),
		.iPhone16e: (84, 36),
		.iPhone17: (84, 36),
		.iPhone17Pro: (86, 38),
		.iPhone17ProMax: (96, 42),
		.iPhone18Pro: (86, 38),
		.iPhone18ProMax: (96, 42),
		.iPhone18ProMaxGlobal: (96, 42),
		.iPhoneAir: (86, 38),
		.iPhoneSE2: (177, 40),
		.iPhoneSE3: (177, 40),
		.iPhoneDuo: (177, 40),
	]

	@available(iOS 13.0, *)
	private var ftPreferredWindowScene: UIWindowScene? {
		let windowScenes = connectedScenes.compactMap { $0 as? UIWindowScene }
		return windowScenes.first { $0.activationState == .foregroundActive } ?? windowScenes.first
	}

	var indicatorWindow: UIWindow? {
		get {
			objc_getAssociatedObject(self, &AssociatedKeys.indicatorWindowKey) as? UIWindow
		}

		set {
			if let newValue {
				objc_setAssociatedObject(
					self,
					&AssociatedKeys.indicatorWindowKey,
					newValue as UIWindow?,
					.OBJC_ASSOCIATION_RETAIN_NONATOMIC
				)
			}
		}
	}


	@objc public var ftNetworkActivityIndicatorVisible: Bool {
		get { value(forKey: "networkActivityIndicatorVisible") as? Bool ?? false }
		set { setValue(newValue, forKey: "networkActivityIndicatorVisible") }
	}

	@objc private var ftSwizzledNetworkActivityIndicatorVisible: Bool {
		get {
			objc_getAssociatedObject(self, &AssociatedKeys.indicatorVisibleKey) as? Bool ?? false
		}
		set {
			self.ftSwizzledNetworkActivityIndicatorVisible = newValue // original implementation
			objc_setAssociatedObject(self, &AssociatedKeys.indicatorVisibleKey, newValue, objc_AssociationPolicy.OBJC_ASSOCIATION_ASSIGN)
			
			if newValue {
				if indicatorWindow == nil {
					// The window covers the whole scene so UIKit resizes it on rotation and folding; it never receives touches.
					// With the UIScene life cycle (iOS 13+), a window is only displayed if it is attached to a window scene.
					if #available(iOS 13.0, *), let windowScene = ftPreferredWindowScene {
						indicatorWindow = FTIndicatorWindow(windowScene: windowScene)
					} else {
						indicatorWindow = FTIndicatorWindow(frame: UIScreen.main.bounds)
					}
					indicatorWindow?.windowLevel = UIWindow.Level.statusBar + 1
					indicatorWindow?.isUserInteractionEnabled = false
					if #available(iOS 17.0, *) {
						indicatorWindow?.registerForTraitChanges([UITraitUserInterfaceStyle.self, UITraitHorizontalSizeClass.self, UITraitVerticalSizeClass.self], handler: { (newTC: UITraitEnvironment, previousTraitCollection: UITraitCollection) in
							self.ftUpdateNetworkActivityIndicatorAppearance()
						})
					}
					let indicator = FTLinearActivityIndicator(frame: .zero)
					indicator.isUserInteractionEnabled = false
					indicator.hidesWhenStopped = false
					// A window without a root view controller keeps the geometry of the orientation it was created in
					// and is rendered squashed after rotating or folding, so host the indicator in a clear root view controller.
					// FTIndicatorRootViewController forwards preferredStatusBarStyle to the main window's VC
					// hierarchy so showing this window never causes a status bar style flash.
					let rootViewController = FTIndicatorRootViewController()
					rootViewController.view.backgroundColor = .clear
					rootViewController.view.isUserInteractionEnabled = false
					rootViewController.view.addSubview(indicator)
					indicatorWindow?.rootViewController = rootViewController
					// The animation derives its distance from the bounds, so size the indicator before starting it.
					ftLayoutLinearNetworkActivityIndicator()
					indicator.startAnimating()
				}
			}
			guard let indicator = indicatorWindow?.rootViewController?.view.subviews.first as? FTLinearActivityIndicator else {return}
			ftLayoutLinearNetworkActivityIndicator()
			ftApplyTintColor(to: indicator)
			if newValue {
				indicatorWindow?.isHidden = self.ftIsStatusBarHidden
				indicator.isHidden = false
				indicator.alpha = 1
			} else {
				UIView.animate(withDuration: 0.5, animations: {
					indicator.alpha = 0
				}) { (finished) in
					if (finished) {
						indicator.isHidden = !self.ftCurrentIndicatorVisible  // might have changed in the meantime
						self.indicatorWindow?.isHidden = !self.ftCurrentIndicatorVisible || self.ftIsStatusBarHidden
					}
				}
			}
		}
	}

	func ftLayoutLinearNetworkActivityIndicator() {
		guard let window = indicatorWindow,
			  let indicator = window.rootViewController?.view.subviews.first as? FTLinearActivityIndicator else { return }
		// UIKit can synchronously trigger another trait or layout callback during layout.
		guard objc_getAssociatedObject(self, &AssociatedKeys.indicatorLayoutInProgressKey) as? Bool != true else { return }
		objc_setAssociatedObject(self, &AssociatedKeys.indicatorLayoutInProgressKey, true, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
		defer { objc_setAssociatedObject(self, &AssociatedKeys.indicatorLayoutInProgressKey, false, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
		// UIKit sizes scene windows on rotation and folding; lay out in the window's own coordinates.
		let bounds = window.bounds

		let modelName = UIDevice.current.ftModelName
		let config = modelName.flatMap { Self.indicatorLayouts[$0] } ?? (84, 36)
		let isSE = [.iPhoneSE2, .iPhoneSE3].contains(modelName)
		let isLandscape = bounds.width > bounds.height

		// In iPhone compatibility mode on an iPad, the idiom is .phone, so the app is treated like a phone.
		let isPad = UIDevice.current.userInterfaceIdiom == .pad

		var frame = isSE
			? CGRect(x: 172, y: 1.5, width: 31, height: 3)
			: CGRect(x: bounds.width - config.0, y: 7, width: config.1, height: 4.5)
		// iPads have no sensor housing: show the indicator on top of the Wi-Fi and battery icons
		// (percentage, battery icon and margin take up roughly 115 pt) in the 24 pt status bar.
		if isPad {
			frame = CGRect(x: bounds.width - 105, y: 3, width: 80, height: 3.5)
		}
		// In landscape, and on the Duo in all orientations, the sensor housing is centered horizontally.
		// In iPhone compatibility mode on an iPad, there is no sensor housing either: always center.
		let isPhoneCompatOnPad = !isPad && UIDevice.current.ftIsIPadHardware
		let isCentered = !isPad && (isLandscape || isPhoneCompatOnPad || modelName == .iPhoneDuo)
		if isCentered {
			frame.origin.x = ((bounds.width - frame.width) / 2).rounded()
		}
		// The outer display has a circular camera near its top-right corner.
		let screen = window.screen
		let screenBounds = screen.fixedCoordinateSpace.bounds
		let isDuoOuterDisplay = modelName == .iPhoneDuo && min(screenBounds.width, screenBounds.height) < 550
		var circularRotation: CGFloat = 0
		if isDuoOuterDisplay {
			let target = CGPoint(x: screenBounds.maxX - 48, y: screenBounds.minY + 47.5)
			let center = window.convert(target, from: screen.fixedCoordinateSpace)
			let top = window.convert(CGPoint(x: target.x, y: target.y - 1), from: screen.fixedCoordinateSpace)
			circularRotation = ((atan2(top.y - center.y, top.x - center.x) + .pi / 2) / (.pi / 2)).rounded() * (.pi / 2)
			let diameter: CGFloat = 66
			frame = CGRect(x: center.x - diameter / 2, y: center.y - diameter / 2, width: diameter, height: diameter)
		}
		indicator.frame = frame
		indicator.circularRotation = circularRotation
		indicator.circular = isDuoOuterDisplay
		// Keep the position correct if the window is resized before the next layout pass.
		indicator.autoresizingMask = isCentered ? [.flexibleLeftMargin, .flexibleRightMargin] : [.flexibleLeftMargin]
	}

	func ftUpdateNetworkActivityIndicatorAppearance() {
		self.indicatorWindow?.isHidden = !ftCurrentIndicatorVisible || self.ftIsStatusBarHidden
		guard let indicator = indicatorWindow?.rootViewController?.view.subviews.first as? FTLinearActivityIndicator else { return }
		ftLayoutLinearNetworkActivityIndicator()
		ftApplyTintColor(to: indicator)
	}

	@available(iOS 13.0, *)
	private var resolvedStatusBarStyle: UIStatusBarStyle {
		guard let scene = ftPreferredWindowScene else { return .default }
		let mainWindow = scene.windows.first { $0 != indicatorWindow && $0.isKeyWindow }
			?? scene.windows.first { $0 != indicatorWindow && !$0.isHidden }
		return Self.statusBarStyle(from: mainWindow?.rootViewController)
	}

	@available(iOS 13.0, *)
	static func statusBarStyle(from vc: UIViewController?) -> UIStatusBarStyle {
		guard let vc else { return .default }
		if let child = vc.childForStatusBarStyle {
			return statusBarStyle(from: child)
		}
		return vc.preferredStatusBarStyle
	}

	static func statusBarHidden(from vc: UIViewController?) -> Bool {
		guard let vc else { return false }
		if let child = vc.childForStatusBarHidden {
			return statusBarHidden(from: child)
		}
		return vc.prefersStatusBarHidden
	}
	#endif
}

#if !targetEnvironment(macCatalyst) && (swift(<5.9) || !os(visionOS))
@available(iOSApplicationExtension, unavailable)
extension UIViewController {
	@objc final public class func configureLinearNetworkActivityIndicator() {
		DispatchQueue.once {
			swizzle(original: #selector(setNeedsStatusBarAppearanceUpdate),
					swizzled: #selector(ftSetNeedsStatusBarAppearanceUpdate))
			swizzle(original: #selector(viewWillTransition(to:with:)),
					swizzled: #selector(ftViewWillTransition(to:with:)))
		}
	}

	@objc func ftSetNeedsStatusBarAppearanceUpdate() {
		self.ftSetNeedsStatusBarAppearanceUpdate()
		UIApplication.shared.ftUpdateNetworkActivityIndicatorAppearance()
	}

	// Rotation, folding and unfolding: reposition the indicator once the new geometry is in place.
	@objc func ftViewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
		self.ftViewWillTransition(to: size, with: coordinator)
		coordinator.animate(alongsideTransition: { _ in
			UIApplication.shared.ftLayoutLinearNetworkActivityIndicator()
		}, completion: { _ in
			UIApplication.shared.ftLayoutLinearNetworkActivityIndicator()
			// Re-evaluate visibility with final bounds: setNeedsStatusBarAppearanceUpdate may
			// have fired mid-rotation before the new bounds were in place.
			UIApplication.shared.ftUpdateNetworkActivityIndicatorAppearance()
		})
	}

}

@available(iOSApplicationExtension, unavailable)
private class FTIndicatorWindow: UIWindow {
	override func layoutSubviews() {
		super.layoutSubviews()
		UIApplication.shared.ftLayoutLinearNetworkActivityIndicator()
	}
}

// Forwards preferredStatusBarStyle to the main window's VC hierarchy so the indicator
// window never causes a status bar style flash when it is shown or hidden.
@available(iOSApplicationExtension, unavailable)
private class FTIndicatorRootViewController: UIViewController {
	@available(iOS 13.0, *)
	override var preferredStatusBarStyle: UIStatusBarStyle {
		let scene = view.window?.windowScene
			?? UIApplication.shared.connectedScenes
				.compactMap({ $0 as? UIWindowScene })
				.first(where: { $0.activationState == .foregroundActive })
		let mainWindow = scene?.windows.first { !($0 is FTIndicatorWindow) && $0.isKeyWindow }
			?? scene?.windows.first { !($0 is FTIndicatorWindow) && !$0.isHidden }
		return UIApplication.statusBarStyle(from: mainWindow?.rootViewController)
	}
	override var childForStatusBarStyle: UIViewController? { nil }
}

// https://stackoverflow.com/a/39983813/235297
extension DispatchQueue {
	private static var _onceTracker = [String]()

	public class func once(file: String = #file, function: String = #function, line: Int = #line, block:()->Void) {
		let token = file + ":" + function + ":" + String(line)
		once(token: token, block: block)
	}

	/**
	Executes a block of code, associated with a unique token, only once.  The code is thread safe and will
	only execute the code once even in the presence of multithreaded calls.

	- parameter token: A unique reverse DNS style name such as com.vectorform.<name> or a GUID
	- parameter block: Block to execute once
	*/
	public class func once(token: String, block:()->Void) {
		objc_sync_enter(self)
		defer { objc_sync_exit(self) }


		if _onceTracker.contains(token) {
			return
		}

		_onceTracker.append(token)
		block()
	}
}

@available(iOSApplicationExtension, unavailable)
extension NSObject {
	fileprivate class func swizzle(original: Selector, swizzled: Selector) {
		let originalMethod = class_getInstanceMethod(self as AnyClass, original)
		let swizzledMethod = class_getInstanceMethod(self as AnyClass, swizzled)
		method_exchangeImplementations(originalMethod!, swizzledMethod!)
	}
}
#endif
