import Foundation

struct RetryStrategy: Sendable {
    let maxAttempts: Int
    let baseDelay: TimeInterval
    let maxDelay: TimeInterval
    let jitter: Double

    init(
        maxAttempts: Int = 4,
        baseDelay: TimeInterval = 1.0,
        maxDelay: TimeInterval = 30.0,
        jitter: Double = 0.25
    ) {
        self.maxAttempts = maxAttempts
        self.baseDelay = baseDelay
        self.maxDelay = maxDelay
        self.jitter = jitter
    }

    func delay(forAttempt attempt: Int) -> TimeInterval {
        let exponentialDelay = baseDelay * pow(2.0, Double(attempt - 1))
        let cappedDelay = min(exponentialDelay, maxDelay)
        let jitterAmount = cappedDelay * jitter * Double.random(in: -1.0...1.0)
        return max(0, cappedDelay + jitterAmount)
    }

    func shouldRetry(httpStatusCode: Int?, attempt: Int) -> Bool {
        guard attempt < maxAttempts else { return false }
        guard let status = httpStatusCode else { return true }
        if status == 429 { return true }
        if status >= 500 { return true }
        return false
    }

    func shouldRetryUpload(httpStatusCode: Int?) -> Bool {
        guard let status = httpStatusCode else { return true }
        if status == 413 || status == 415 || status == 403 { return false }
        if status == 429 { return true }
        if status >= 500 { return true }
        return false
    }

    static let standard = RetryStrategy(
        maxAttempts: 4,
        baseDelay: 0.5,
        maxDelay: 5.0,
        jitter: 0.25
    )

    static let upload = RetryStrategy(
        maxAttempts: 3,
        baseDelay: 1.0,
        maxDelay: 5.0,
        jitter: 0.25
    )

    static let polling = RetryStrategy(
        maxAttempts: 40,
        baseDelay: 2.0,
        maxDelay: 30.0,
        jitter: 0.15
    )
}

struct PollingConfig {
    let initialDelay: TimeInterval
    let maxDelay: TimeInterval
    let backoffMultiplier: Double
    let maxPollingDuration: TimeInterval

    init(
        initialDelay: TimeInterval = 3.0,
        maxDelay: TimeInterval = 30.0,
        backoffMultiplier: Double = 1.5,
        maxPollingDuration: TimeInterval = 120.0
    ) {
        self.initialDelay = initialDelay
        self.maxDelay = maxDelay
        self.backoffMultiplier = backoffMultiplier
        self.maxPollingDuration = maxPollingDuration
    }

    func delay(forAttempt attempt: Int) -> TimeInterval {
        min(initialDelay * pow(backoffMultiplier, Double(attempt - 1)), maxDelay)
    }
}

actor RetryExecutor {
    func execute<T: Sendable>(
        strategy: RetryStrategy = .standard,
        isUpload: Bool = false,
        operation: @Sendable () async throws -> T
    ) async throws -> T {
        var lastError: Error?

        for attempt in 1...strategy.maxAttempts {
            do {
                return try await operation()
            } catch {
                lastError = error

                let retry: Bool
                if isUpload, let apiError = error as? APIError {
                    switch apiError {
                    case .uploadTooLarge, .unsupportedMediaType, .forbidden:
                        retry = false
                    case .rateLimited:
                        retry = true
                    case .serverError, .networkError, .serviceUnavailable:
                        retry = true
                    default:
                        retry = false
                    }
                } else {
                    retry = strategy.shouldRetry(httpStatusCode: nil, attempt: attempt)
                }

                guard retry, attempt < strategy.maxAttempts else { throw error }

                let waitTime = strategy.delay(forAttempt: attempt)
                try await Task.sleep(nanoseconds: UInt64(waitTime * 1_000_000_000))
            }
        }

        throw lastError ?? APIError.serverError(statusCode: 0)
    }

    func execute<T: Sendable>(
        strategy: RetryStrategy = .standard,
        operation: @Sendable () async throws -> T,
        shouldRetry: (@Sendable (Error) -> Bool)? = nil
    ) async throws -> T {
        var lastError: Error?

        for attempt in 1...strategy.maxAttempts {
            do {
                return try await operation()
            } catch {
                lastError = error

                let retry = shouldRetry?(error) ?? strategy.shouldRetry(httpStatusCode: nil, attempt: attempt)
                guard retry, attempt < strategy.maxAttempts else { throw error }

                let waitTime = strategy.delay(forAttempt: attempt)
                try await Task.sleep(nanoseconds: UInt64(waitTime * 1_000_000_000))
            }
        }

        throw lastError ?? APIError.serverError(statusCode: 0)
    }
}
