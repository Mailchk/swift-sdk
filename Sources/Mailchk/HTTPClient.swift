import Foundation

// MARK: - HTTPClient

/// Internal HTTP client for making API requests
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
    
    /// Make a GET request
    func get<T: Codable>(
        path: String,
        responseType: T.Type
    ) async throws -> T {
        let request = try buildRequest(path: path, method: "GET")
        return try await performRequest(request, responseType: responseType)
    }
    
    /// Make a POST request
    func post<T: Codable, U: Codable>(
        path: String,
        body: T?,
        responseType: U.Type
    ) async throws -> U {
        var request = try buildRequest(path: path, method: "POST")
        
        if let body = body {
            let bodyData = try JSONEncoder().encode(body)
            request.httpBody = bodyData
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        
        return try await performRequest(request, responseType: responseType)
    }
    
    // MARK: - Private Methods
    
    /// Build URL request with common headers
    private func buildRequest(path: String, method: String) throws -> URLRequest {
        guard let url = URL(string: path, relativeTo: baseURL) else {
            throw MailchkError.configurationError(message: "Invalid URL path: \(path)")
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("mailchk-swift/1.0.0", forHTTPHeaderField: "User-Agent")
        
        return request
    }
    
    /// Perform the actual HTTP request
    private func performRequest<T: Codable>(
        _ request: URLRequest,
        responseType: T.Type
    ) async throws -> T {
        do {
            let (data, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw MailchkError.invalidResponse(message: "Invalid response type")
            }
            
            // Check for HTTP errors
            guard 200...299 ~= httpResponse.statusCode else {
                throw MailchkError.from(httpResponse: httpResponse, data: data)
            }
            
            // Decode response
            do {
                let decoder = JSONDecoder()
                return try decoder.decode(responseType, from: data)
            } catch {
                throw MailchkError.decodingError(underlying: error)
            }
            
        } catch let error as MailchkError {
            throw error
        } catch {
            // Handle network errors
            if let urlError = error as? URLError {
                throw MailchkError.networkError(underlying: urlError)
            } else {
                throw MailchkError.unknown(message: error.localizedDescription)
            }
        }
    }
}

// MARK: - Request/Response Types

/// Request body for single email validation
internal struct EmailValidationRequest: Codable {
    let email: String
}

/// Request body for bulk email validation
internal struct BulkEmailValidationRequest: Codable {
    let emails: [String]
}