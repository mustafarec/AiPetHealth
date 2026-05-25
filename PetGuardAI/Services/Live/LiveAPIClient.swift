import Foundation

actor LiveAPIClient: APIClientProtocol {
    private let baseURL: URL
    private let session: URLSession
    private var authToken: String?
    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()
    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.keyEncodingStrategy = .convertToSnakeCase
        return encoder
    }()

    init(baseURL: URL, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.session = session
    }

    func setAuthToken(_ token: String) async {
        authToken = token
    }

    func clearAuthToken() async {
        authToken = nil
    }

    func request<T: Decodable>(_ endpoint: String, method: HTTPMethod, body: Encodable?) async throws -> T {
        guard let url = URL(string: endpoint, relativeTo: baseURL) else {
            throw APIError.invalidURL
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = method.rawValue
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")

        if let token = authToken {
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        if let body = body, let bodyData = try? encoder.encode(AnyEncodable(body)) {
            urlRequest.httpBody = bodyData
        }

        do {
            let (responseData, response) = try await session.data(for: urlRequest)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.networkError(underlying: URLError(.badServerResponse))
            }

            if httpResponse.statusCode == 401 {
                throw APIError.unauthorized
            }

            if httpResponse.statusCode == 403 {
                throw APIError.forbidden
            }

            if httpResponse.statusCode >= 400 {
                if let errorBody = try? decoder.decode(APIErrorResponse.self, from: responseData),
                   let mappedError = APIError(from: errorBody) {
                    throw mappedError
                }
                throw APIError.serverError(statusCode: httpResponse.statusCode)
            }

            let dataToDecode = responseData.isEmpty ? Data("{}".utf8) : responseData
            return try decoder.decode(T.self, from: dataToDecode)
        } catch let error as APIError {
            throw error
        } catch let error as DecodingError {
            throw APIError.decodingError(underlying: error)
        } catch {
            throw APIError.networkError(underlying: error)
        }
    }

    func upload<T: Decodable>(_ endpoint: String, data: Data, mimeType: String, parameters: [String: String]?) async throws -> T {
        guard let url = URL(string: endpoint) ?? URL(string: endpoint, relativeTo: baseURL) else {
            throw APIError.invalidURL
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "PUT"
        urlRequest.setValue(mimeType, forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = data

        if let params = parameters {
            for (key, value) in params {
                urlRequest.setValue(value, forHTTPHeaderField: key)
            }
        }

        do {
            let (responseData, response) = try await session.data(for: urlRequest)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.networkError(underlying: URLError(.badServerResponse))
            }

            if httpResponse.statusCode == 401 {
                throw APIError.unauthorized
            }

            if httpResponse.statusCode == 403 {
                throw APIError.forbidden
            }

            if httpResponse.statusCode == 413 {
                throw APIError.uploadTooLarge
            }

            if httpResponse.statusCode == 415 {
                throw APIError.unsupportedMediaType
            }

            if httpResponse.statusCode >= 400 {
                if let errorBody = try? decoder.decode(APIErrorResponse.self, from: responseData),
                   let mappedError = APIError(from: errorBody) {
                    throw mappedError
                }
                throw APIError.serverError(statusCode: httpResponse.statusCode)
            }

            let dataToDecode = responseData.isEmpty ? Data("{}".utf8) : responseData
            return try decoder.decode(T.self, from: dataToDecode)
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.networkError(underlying: error)
        }
    }
}

private struct AnyEncodable: Encodable {
    private let _encode: (Encoder) throws -> Void

    init(_ wrapped: Encodable) {
        _encode = { encoder in
            try wrapped.encode(to: encoder)
        }
    }

    func encode(to encoder: Encoder) throws {
        try _encode(encoder)
    }
}
