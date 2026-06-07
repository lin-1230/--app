import Foundation

/// Exponential backoff retry policy for API calls
struct RetryPolicy {
    let maxAttempts: Int
    let baseDelay: TimeInterval
    let maxDelay: TimeInterval
    let multiplier: Double

    static let `default` = RetryPolicy(
        maxAttempts: 3,
        baseDelay: 1.0,
        maxDelay: 30.0,
        multiplier: 2.0
    )

    static let aggressive = RetryPolicy(
        maxAttempts: 5,
        baseDelay: 0.5,
        maxDelay: 15.0,
        multiplier: 2.0
    )

    func delayForAttempt(_ attempt: Int) -> TimeInterval {
        let delay = baseDelay * pow(multiplier, Double(attempt - 1))
        return min(delay, maxDelay) + TimeInterval.random(in: 0...0.5)
    }
}

/// Executes an async operation with retry logic
func withRetry<T: Sendable>(
    policy: RetryPolicy = .default,
    operation: @Sendable @escaping () async throws -> T,
    onRetry: (@Sendable (Error, Int) -> Void)? = nil
) async throws -> T {
    var lastError: Error?

    for attempt in 1...policy.maxAttempts {
        do {
            return try await operation()
        } catch let error as APIError {
            lastError = error
            if !error.isRetryable || attempt == policy.maxAttempts {
                throw error
            }
            onRetry?(error, attempt)
            let delay = policy.delayForAttempt(attempt)
            try await Task.sleep(for: .seconds(delay))
        } catch {
            lastError = error
            if attempt == policy.maxAttempts {
                throw error
            }
            onRetry?(error, attempt)
            let delay = policy.delayForAttempt(attempt)
            try await Task.sleep(for: .seconds(delay))
        }
    }

    throw lastError ?? APIError.unknown(nil)
}
