//
//  FTLinearActivityIndicator.swift
//  FTLinearActivityIndicator
//
//  Created by Ortwin Gentz on 03.01.18.
//  Copyright © 2018 FutureTap GmbH. All rights reserved.
//

import UIKit

@objc public class FTLinearActivityIndicator: UIView {

	@objc public var hidesWhenStopped = true
	
	let duration = 1.5
	let leftGradientLayer = CAGradientLayer()
	let rightGradientLayer = CAGradientLayer()
	let leftAnimation = CABasicAnimation(keyPath: "position.x")
	let rightAnimation = CABasicAnimation(keyPath: "position.x")
	let circularContainer = CALayer()
	let circularMask = CAShapeLayer()
	let circularGradientLayer = CAGradientLayer()
	let reverseCircularGradientLayer = CAGradientLayer()
	let circularHead = CALayer()
	let reverseCircularHead = CALayer()
	var circular = false {
		didSet {
			if oldValue != circular, animating { startAnimating() }
		}
	}
	var circularRotation: CGFloat = 0 {
		didSet {
			if oldValue != circularRotation, circular, animating { startAnimating() }
		}
	}
	var animating = false

	override public func layoutSubviews() {
		super.layoutSubviews()
		
		clipsToBounds = true
		layer.cornerRadius = circular ? 0 : bounds.size.height * 0.5

		if (hidesWhenStopped) {
			isHidden = !animating
		}
		layer.addSublayer(leftGradientLayer)
		layer.addSublayer(rightGradientLayer)
		layer.addSublayer(circularContainer)
		circularContainer.addSublayer(circularGradientLayer)
		circularContainer.addSublayer(reverseCircularGradientLayer)
		circularGradientLayer.addSublayer(circularHead)
		reverseCircularGradientLayer.addSublayer(reverseCircularHead)
	}
	
	@objc public func startAnimating() {
		animating = true

		let color = tintColor.withAlphaComponent(0.7)
		let clear = tintColor.withAlphaComponent(0) // different from UIColor.clear for tintColor == .white in gradient!

		leftGradientLayer.isHidden = circular
		rightGradientLayer.isHidden = circular
		circularContainer.isHidden = !circular
		leftGradientLayer.removeAllAnimations()
		rightGradientLayer.removeAllAnimations()
		circularGradientLayer.removeAllAnimations()
		reverseCircularGradientLayer.removeAllAnimations()
		if circular {
			circularContainer.frame = bounds
			for (gradient, locations) in [
				(circularGradientLayer, [0, 0.3, 0.5, 0.5001, 1]),
				(reverseCircularGradientLayer, [0, 0.4999, 0.5, 0.7, 1])
			] {
				gradient.frame = bounds
				gradient.type = .conic
				gradient.colors = [clear.cgColor, clear.cgColor, color.cgColor, clear.cgColor, clear.cgColor]
				gradient.locations = locations.map { NSNumber(value: $0) }
				gradient.startPoint = CGPoint(x: 0.5, y: 0.5)
				gradient.endPoint = CGPoint(x: 0.5, y: 1)
			}
			for head in [circularHead, reverseCircularHead] {
				head.frame = CGRect(x: bounds.midX - 2.25, y: 0.75, width: 4.5, height: 4.5)
				head.cornerRadius = 2.25
				head.backgroundColor = color.cgColor
			}
			circularMask.frame = bounds
			circularMask.path = UIBezierPath(arcCenter: CGPoint(x: bounds.midX, y: bounds.midY), radius: bounds.width / 2 - 3, startAngle: 3 * .pi / 2 + circularRotation, endAngle: 2 * .pi + circularRotation, clockwise: true).cgPath
			circularMask.fillColor = UIColor.clear.cgColor
			circularMask.strokeColor = UIColor.black.cgColor
			circularMask.lineWidth = 4.5
			circularMask.lineCap = .round
			circularContainer.mask = circularMask
			let arcSweepDuration = duration * 1.25 * 5 / 6
			for (gradient, direction, offset) in [
				(circularGradientLayer, 1.0, 0.0),
				(reverseCircularGradientLayer, -1.0, arcSweepDuration / 2)
			] {
				let sweep = CABasicAnimation(keyPath: "transform.rotation.z")
				sweep.fromValue = Double(circularRotation) + Double.pi / 4 - direction * 5 * Double.pi / 12
				sweep.toValue = Double(circularRotation) + Double.pi / 4 + direction * 5 * Double.pi / 12
				sweep.duration = arcSweepDuration
				sweep.timeOffset = offset
				sweep.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
				sweep.repeatCount = .infinity
				sweep.isRemovedOnCompletion = false
				gradient.add(sweep, forKey: "sweep")
			}
			setNeedsLayout()
			layoutIfNeeded()
			return
		}

		leftGradientLayer.colors = [clear.cgColor, color.cgColor]
		leftGradientLayer.startPoint = CGPoint(x: 0.5, y: 0)
		leftGradientLayer.endPoint = CGPoint(x: 1, y: 0)
		leftGradientLayer.anchorPoint = CGPoint(x: 0, y: 0)
		leftGradientLayer.frame = CGRect(x: 0, y: 0, width: bounds.size.width, height: bounds.size.height)
		leftGradientLayer.cornerRadius = bounds.size.height * 0.5
		leftGradientLayer.masksToBounds = true

		leftAnimation.fromValue = -self.bounds.size.width
		leftAnimation.toValue = self.bounds.size.width
		leftAnimation.duration = duration
		leftAnimation.timingFunction = CAMediaTimingFunction(name: CAMediaTimingFunctionName.easeInEaseOut)
		leftAnimation.repeatCount = Float.infinity
		leftAnimation.isRemovedOnCompletion = false // continue running after app was in background
		leftGradientLayer.add(leftAnimation, forKey: "leftAnimation")

		rightGradientLayer.colors = [clear.cgColor, color.cgColor]
		rightGradientLayer.startPoint = CGPoint(x: 0.5, y: 0)
		rightGradientLayer.endPoint = CGPoint(x: 0, y: 0)
		rightGradientLayer.anchorPoint = CGPoint(x: 0, y: 0)
		rightGradientLayer.frame = CGRect(x: bounds.size.width, y: 0, width: bounds.size.width, height: bounds.size.height)
		rightGradientLayer.cornerRadius = bounds.size.height * 0.5
		rightGradientLayer.masksToBounds = true

		rightAnimation.fromValue = self.bounds.size.width
		rightAnimation.toValue = -self.bounds.size.width
		rightAnimation.duration = duration
		rightAnimation.timingFunction = CAMediaTimingFunction(name: CAMediaTimingFunctionName.easeInEaseOut)
		rightAnimation.timeOffset = 0.5 * duration
		rightAnimation.repeatCount = Float.infinity
		rightAnimation.isRemovedOnCompletion = false
		rightGradientLayer.add(rightAnimation, forKey: "rightAnimation")

		setNeedsLayout()
		layoutIfNeeded()
	}
	
	@objc public func stopAnimating() {
		animating = false
		leftGradientLayer.removeAllAnimations()
		rightGradientLayer.removeAllAnimations()
		circularGradientLayer.removeAllAnimations()
		reverseCircularGradientLayer.removeAllAnimations()
		setNeedsLayout()
		layoutIfNeeded()
	}
	
	@objc public var isAnimating: Bool {
		get {
			return animating
		}
	}
	
	override public func tintColorDidChange() {
		super.tintColorDidChange()
		if isAnimating {
			startAnimating()
		} else {
			startAnimating()
			stopAnimating()
		}
	}
}
