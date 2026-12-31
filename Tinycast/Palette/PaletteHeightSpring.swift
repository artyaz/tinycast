import CoreGraphics
import Foundation

/// Closed-form damped harmonic oscillator for smooth, interruptible palette height transitions.
struct PaletteHeightSpring: Equatable, Sendable {
    let target: CGFloat
    private let startTime: TimeInterval
    private let initialOffset: Double
    private let initialVelocity: Double
    private let omega: Double
    private let dampingRatio: Double

    /// Stops once position and velocity are visually indistinguishable from rest.
    private static let positionEpsilon: Double = 0.25
    private static let velocityEpsilon: Double = 1.0

    struct Sample: Equatable, Sendable {
        let value: CGFloat
        let velocity: CGFloat
        let isSettled: Bool
    }

    init(
        from start: CGFloat, to target: CGFloat, velocity: CGFloat = 0, at startTime: TimeInterval,
        response: TimeInterval, dampingFraction: Double
    ) {
        self.target = target
        self.startTime = startTime
        initialOffset = Double(start - target)
        initialVelocity = Double(velocity)
        omega = response > 0 ? (2 * .pi) / response : 0
        dampingRatio = max(0, dampingFraction)
    }

    func sample(at time: TimeInterval) -> Sample {
        let dt = max(0, time - startTime)
        guard omega > 0 else {
            return Sample(value: target, velocity: 0, isSettled: true)
        }
        let (offset, velocity) = evaluate(at: dt)
        if abs(offset) <= Self.positionEpsilon && abs(velocity) <= Self.velocityEpsilon {
            return Sample(value: target, velocity: 0, isSettled: true)
        }
        return Sample(
            value: target + CGFloat(offset),
            velocity: CGFloat(velocity),
            isSettled: false)
    }

    /// Starts a new spring from the exact current position and velocity, so reversals never jump.
    func retargeted(
        to newTarget: CGFloat, at time: TimeInterval,
        response: TimeInterval, dampingFraction: Double
    ) -> Self {
        let current = sample(at: time)
        return Self(
            from: current.value, to: newTarget, velocity: current.velocity, at: time,
            response: response, dampingFraction: dampingFraction)
    }

    private func evaluate(at dt: TimeInterval) -> (offset: Double, velocity: Double) {
        let x0 = initialOffset
        let v0 = initialVelocity
        if dampingRatio < 1 - 1e-6 {
            let decay = exp(-dampingRatio * omega * dt)
            let omegaD = omega * sqrt(1 - dampingRatio * dampingRatio)
            let cosine = cos(omegaD * dt)
            let sine = sin(omegaD * dt)
            let b = (v0 + dampingRatio * omega * x0) / omegaD
            let offset = decay * (x0 * cosine + b * sine)
            let velocity =
                decay
                * ((-dampingRatio * omega * x0 + b * omegaD) * cosine
                    + (-dampingRatio * omega * b - x0 * omegaD) * sine)
            return (offset, velocity)
        }
        if dampingRatio <= 1 + 1e-6 {
            let decay = exp(-omega * dt)
            let b = v0 + omega * x0
            let offset = decay * (x0 + b * dt)
            let velocity = decay * (b - omega * (x0 + b * dt))
            return (offset, velocity)
        }
        let root = omega * sqrt(dampingRatio * dampingRatio - 1)
        let r1 = -dampingRatio * omega + root
        let r2 = -dampingRatio * omega - root
        let c1 = (v0 - r2 * x0) / (r1 - r2)
        let c2 = x0 - c1
        let e1 = exp(r1 * dt)
        let e2 = exp(r2 * dt)
        return (c1 * e1 + c2 * e2, c1 * r1 * e1 + c2 * r2 * e2)
    }
}
