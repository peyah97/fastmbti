import Foundation

struct AIReportInput: Encodable {
    var past: String
    var present: String
    var others: String?
    var jobTitle: String?
    var ageRange: String?
    var lifeStatus: String?
    var interests: String?
    var jobSatisfaction: Int?
    var consideringJobChange: String?
    var locale: String
    var clientVersion: String
    var transactionId: String?
}

struct AIReport: Decodable {
    var reportId: String?
    var title: String
    var migrationNarrative: String
    var currentTendencies: String
    var jobFitAnalysis: String
    var perspectiveGap: String?
    var strengths: [String]
    var growthEdges: [String]
    var advice: [String]
    var disclaimer: String
    var generatedAt: String?
    var cached: Bool?
}

enum AIReportError: Error, Equatable {
    case unauthorized
    case busy
    case network
    case failed
}

/// Client for POST /v1/report/generate (§11.5: 30s timeout, one retry for
/// transient failures, never retry 401/429 — those surface immediately).
@MainActor
enum AIReportService {
    private static let endpoint = "https://fastmbti-ai-report.xiaopp970201.workers.dev/v1/report/generate"

    static func generate(input: AIReportInput) async -> Result<AIReport, AIReportError> {
        var attempt = 0
        while true {
            attempt += 1
            let result = await perform(input)
            switch result {
            case .success:
                return result
            case .failure(let error):
                let retryable: Bool
                switch error {
                case .network, .failed:
                    retryable = attempt < 2
                case .unauthorized, .busy:
                    retryable = false
                }
                if !retryable { return result }
            }
        }
    }

    private static func perform(_ input: AIReportInput) async -> Result<AIReport, AIReportError> {
        guard let url = URL(string: endpoint) else { return .failure(.failed) }
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        #if DEBUG
        // UI-test only: launch arg -uiTestAIReportDevKey <key> matches the
        // Worker's AI_REPORT_DEV_KEY secret. Release builds never send it.
        let launchArgs = ProcessInfo.processInfo.arguments
        if let idx = launchArgs.firstIndex(of: "-uiTestAIReportDevKey"), idx + 1 < launchArgs.count {
            request.setValue(launchArgs[idx + 1], forHTTPHeaderField: "x-ai-report-dev-key")
        }
        #endif
        guard let body = try? JSONEncoder().encode(input) else { return .failure(.failed) }
        request.httpBody = body

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            return .failure(.network)
        }
        guard let http = response as? HTTPURLResponse else { return .failure(.failed) }
        switch http.statusCode {
        case 200:
            if let report = try? JSONDecoder().decode(AIReport.self, from: data) {
                return .success(report)
            }
            return .failure(.failed)
        case 401:
            return .failure(.unauthorized)
        case 429, 503:
            return .failure(.busy)
        case 400:
            return .failure(.failed)
        default:
            return .failure(.failed)
        }
    }
}
