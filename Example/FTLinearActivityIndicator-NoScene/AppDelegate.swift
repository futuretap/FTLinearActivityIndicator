//
//  AppDelegate.swift
//  FTLinearActivityIndicator (without UIScene)
//
//  Created by Ortwin Gentz on 03.01.18.
//  Copyright © 2018 FutureTap GmbH. All rights reserved.
//

import UIKit
import FTLinearActivityIndicator

// Legacy app life cycle without scenes: the window is owned by the app delegate.
@available(iOSApplicationExtension, unavailable)
@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        UIApplication.configureLinearNetworkActivityIndicatorIfNeeded()
        return true
    }

}
