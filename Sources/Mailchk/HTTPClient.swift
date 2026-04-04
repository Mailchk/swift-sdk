import Foundation

// MARK: - HTTPClient

/// Internal HTTP client for making Mailchk API requests.
internal final class HTTPClient {

    // MARK: - Properties

    private let session: URLSession
    private let baseURL: URL
    private let apiKey: String

    // MARK: - Initialization

    init(baseURL: URL, apiKey: String, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.session = session
    }

    // MARK: - HTTP Methods

    /// Make a GET request, appending the given query parameters to the URL.
    func get<T: Decodable>(
        path: String,
        queryItems: [URLQueryItem] = [],
        responseType: T.Type
    ) async throws -> T {
        guard var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
            throw ConfigurationException(message: "Invalid URL path: \(path)")
        }
        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }
        guard let url = components.url else {
            throw ConfigurationException(message: "Failed to build URL for path: \(path)")
        }
        let request = buildRequest(url: url, method: "GET")
        return try await performRequest(request, responseType: responseType)
    }

    /// Make a POST request with a JSON-encoded body.
    func post<Body: Encodable, Response: Decodable>(
        path: String,
        body: Body,
        responseType: Response.Type
    ) async throws -> Response {
        guard let url = URL(string: path, relativeTo: baseURL)?.absoluteURL else {
            throw ConfigurationException(message: "Invalid URL path: \(path)")
        }
        var request = buildRequest(url: url, method: "POST")
        request.httpBody = try JSONEncoder().encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return try await performRequest(request, responseType: responseType)
    }

    // MARK: - Private Helpers

    private func buildRequest(url: URL, method: String) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(apiKey, forHTTPHeaderField: "X-API-Key")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("mailchk-swift/1.0.0", forHTTPHeaderField: "User-Agent")
        return request
    }

    private func performRequest<T: Decodable>(
        _ request: URLRequest,
        responseType: T.Type
    ) async throws -> T {
        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw MailchkException(message: "Invalid response: expected HTTPURLResponse")
            }

            guard 200...299 ~= httpResponse.statusCode else {
                throw makeMailchkError(from: httpResponse, data: data)
            }

            do {
                return try JSONDecoder().decode(responseType, from: data)
            } catch {
                throw MailchkException(message: "Failed to parse response: \(error.localizedDescription)")
            }

        } catch let error as MailchkException {
            throw error
        } catch let urlError as URLError {
            throw NetworkException(underlying: urlError)
        } catch {
            throw NetworkException(underlying: error)
        }
    }
}

// MARK: - Internal Request Types

/// Request body for single email validation.
internal struct EmailValidationRequest: Encodable {
    let emails: [String]
}
