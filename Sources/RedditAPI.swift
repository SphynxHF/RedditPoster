import Foundation
import Security

class RedditAPI: ObservableObject {
    @Published var isAuthenticated = false
    @Published var accessToken: String?
    @Published var username: String?
    
    private let clientId = "qZpQDPGqF-RcRMs9ZgqnPg"
    private let clientSecret = "LtVd6h1CdjnnUqajBnLi8AF59b4BuQ"
    private let redirectUri = "http://localhost:8080"
    private let userAgent = "macOS:RedditPoster:v2.0 (by /u/RedditPosterApp)"
    private let keychain = KeychainHelper()
    
    init() {
        loadSavedToken()
    }
    
    // MARK: - Authentication
    
    func getAuthURL() -> URL? {
        var components = URLComponents(string: "https://www.reddit.com/api/v1/authorize")
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "state", value: UUID().uuidString),
            URLQueryItem(name: "redirect_uri", value: redirectUri),
            URLQueryItem(name: "duration", value: "permanent"),
            URLQueryItem(name: "scope", value: "submit identity read")
        ]
        return components?.url
    }
    
    func exchangeCodeForToken(_ code: String) async throws {
        let url = URL(string: "https://www.reddit.com/api/v1/access_token")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        let credentials = "\(clientId):\(clientSecret)".data(using: .utf8)!.base64EncodedString()
        request.setValue("Basic \(credentials)", forHTTPHeaderField: "Authorization")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        
        let body = "grant_type=authorization_code&code=\(code)&redirect_uri=\(redirectUri)"
        request.httpBody = body.data(using: .utf8)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        // Debug: Print response details
        if let httpResponse = response as? HTTPURLResponse {
            print("Token Exchange Status: \(httpResponse.statusCode)")
        }
        
        if let responseString = String(data: data, encoding: .utf8) {
            print("Token Exchange Response: \(responseString)")
        }
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            if let responseString = String(data: data, encoding: .utf8) {
                throw RedditError.authenticationFailed("Authentication failed: \(responseString)")
            } else {
                throw RedditError.authenticationFailed("Invalid response from Reddit")
            }
        }
        
        let tokenResponse: TokenResponse
        do {
            tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)
        } catch {
            print("JSON Decode Error: \(error)")
            if let responseString = String(data: data, encoding: .utf8) {
                print("Failed to decode: \(responseString)")
            }
            throw RedditError.authenticationFailed("Failed to decode token response: \(error.localizedDescription)")
        }
        
        await MainActor.run {
            self.accessToken = tokenResponse.accessToken
            self.isAuthenticated = true
            self.saveToken(tokenResponse.accessToken)
            
            // Get username
            Task {
                try? await self.loadUserInfo()
            }
        }
    }
    
    private func loadUserInfo() async throws {
        guard let accessToken = accessToken else { return }
        
        let url = URL(string: "https://oauth.reddit.com/api/v1/me")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        // Debug user info response
        if let httpResponse = response as? HTTPURLResponse {
            print("User Info Status: \(httpResponse.statusCode)")
            
            // Handle authentication errors for user info
            if httpResponse.statusCode == 401 {
                print("🔑 User info: Authentication token expired, clearing saved token")
                await MainActor.run {
                    self.clearToken()
                }
                return // Don't throw error, just clear token
            }
        }
        
        do {
            let userInfo = try JSONDecoder().decode(UserInfo.self, from: data)
            await MainActor.run {
                self.username = userInfo.name
            }
        } catch {
            print("Failed to decode user info: \(error)")
            if let responseString = String(data: data, encoding: .utf8) {
                print("User Info Response: \(responseString.prefix(300))...") // Truncate long responses
            }
            // Don't throw error for user info - it's not critical
        }
    }
    
    // MARK: - Posting
    
    func submitPost(to subreddit: String, title: String, text: String) async throws -> SubmissionResponse {
        guard let accessToken = accessToken else {
            throw RedditError.notAuthenticated
        }
        
        let url = URL(string: "https://oauth.reddit.com/api/submit")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        
        let body = [
            "sr": subreddit,
            "kind": "self",
            "title": title,
            "text": text,
            "api_type": "json"
        ]
        .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }
        .joined(separator: "&")
        
        request.httpBody = body.data(using: .utf8)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        // Debug logging
        if let httpResponse = response as? HTTPURLResponse {
            print("Reddit API Status: \(httpResponse.statusCode)")
        }
        
        if let responseString = String(data: data, encoding: .utf8) {
            print("Reddit API Response: \(responseString.prefix(500))...") // Truncate long responses
        }
        
        // Check for authentication errors
        if let httpResponse = response as? HTTPURLResponse {
            if httpResponse.statusCode == 401 {
                print("🔑 Authentication token expired, clearing saved token")
                await MainActor.run {
                    self.clearToken()
                }
                throw RedditError.authenticationFailed("Your login session has expired. Please authenticate again.")
            } else if httpResponse.statusCode != 200 {
                throw RedditError.submissionFailed("HTTP \(httpResponse.statusCode): Reddit API request failed")
            }
        }
        
        let submissionResponse: SubmissionResponse
        do {
            submissionResponse = try JSONDecoder().decode(SubmissionResponse.self, from: data)
        } catch {
            print("❌ SUBMISSION DECODE ERROR ❌")
            print("Error: \(error)")
            print("Data length: \(data.count) bytes")
            
            if let responseString = String(data: data, encoding: .utf8) {
                print("Raw UTF-8 response: \(responseString)")
            } else {
                print("⚠️ Response is not valid UTF-8")
            }
            
            // Show first 200 bytes as hex for debugging
            let hexData = data.prefix(200).map { String(format: "%02x", $0) }.joined(separator: " ")
            print("First 200 bytes (hex): \(hexData)")
            
            // Try to parse as generic JSON to see structure
            do {
                let json = try JSONSerialization.jsonObject(with: data, options: [])
                print("✅ Valid JSON structure: \(json)")
            } catch {
                print("❌ Not valid JSON: \(error)")
            }
            
            throw RedditError.submissionFailed("Failed to decode response: \(error.localizedDescription)")
        }
        
        // Check for errors in the response
        if let errors = submissionResponse.json.errors, !errors.isEmpty {
            let errorMessage = errors.joined(separator: ", ")
            throw RedditError.submissionFailed(errorMessage)
        }
        
        return submissionResponse
    }
    
    func submitImagePost(to subreddit: String, title: String, imageURL: URL, text: String = "") async throws -> SubmissionResponse {
        guard let accessToken = accessToken else {
            throw RedditError.notAuthenticated
        }
        
        print("🖼️ Starting native Reddit image upload to r/\(subreddit)")
        
        // Step 1: Upload image to Reddit's media server
        let imageData = try Data(contentsOf: imageURL)
        let mediaId = try await uploadImageToReddit(imageData: imageData, filename: imageURL.lastPathComponent)
        
        // Step 2: Submit post with the uploaded media ID
        let submitURL = URL(string: "https://oauth.reddit.com/api/submit")!
        
        var request = URLRequest(url: submitURL)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        
        // Create image post with body text
        let body = [
            "sr": subreddit,
            "kind": "image",
            "title": title,
            "text": text,
            "media": "[{\"media_id\": \"\(mediaId)\"}]",
            "api_type": "json"
        ]
        .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }
        .joined(separator: "&")
        
        request.httpBody = body.data(using: .utf8)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        // Debug logging for image posts
        if let httpResponse = response as? HTTPURLResponse {
            print("🌍 Native Image Post API Status: \(httpResponse.statusCode)")
        }
        
        if let responseString = String(data: data, encoding: .utf8) {
            print("📝 Native Image Post API Response: \(responseString.prefix(500))...") 
        }
        
        // Check for authentication errors
        if let httpResponse = response as? HTTPURLResponse {
            if httpResponse.statusCode == 401 {
                print("🔑 Image post: Authentication token expired, clearing saved token")
                await MainActor.run {
                    self.clearToken()
                }
                throw RedditError.authenticationFailed("Your login session has expired. Please authenticate again.")
            } else if httpResponse.statusCode != 200 {
                throw RedditError.submissionFailed("HTTP \(httpResponse.statusCode): Reddit API request failed")
            }
        }
        
        let submissionResponse: SubmissionResponse
        do {
            submissionResponse = try JSONDecoder().decode(SubmissionResponse.self, from: data)
        } catch {
            print("❌ NATIVE IMAGE POST DECODE ERROR ❌")
            print("Error: \(error)")
            print("Data length: \(data.count) bytes")
            
            if let responseString = String(data: data, encoding: .utf8) {
                print("Raw UTF-8 response: \(responseString)")
            } else {
                print("⚠️ Response is not valid UTF-8")
            }
            
            // Try to parse as generic JSON to see structure
            do {
                let json = try JSONSerialization.jsonObject(with: data, options: [])
                print("✅ Valid JSON structure: \(json)")
            } catch {
                print("❌ Not valid JSON: \(error)")
            }
            
            throw RedditError.submissionFailed("Failed to decode image post response: \(error.localizedDescription)")
        }
        
        if let errors = submissionResponse.json.errors, !errors.isEmpty {
            let errorMessage = errors.joined(separator: ", ")
            throw RedditError.submissionFailed(errorMessage)
        }
        
        print("🎉 Native Reddit image post successful!")
        return submissionResponse
    }
    
    func submitLinkPost(to subreddit: String, title: String, url: String, text: String = "") async throws -> SubmissionResponse {
        guard let accessToken = accessToken else {
            throw RedditError.notAuthenticated
        }
        
        print("🔗 Submitting link post to r/\(subreddit): \(url)")
        
        let submitURL = URL(string: "https://oauth.reddit.com/api/submit")!
        
        var request = URLRequest(url: submitURL)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        
        let body = [
            "sr": subreddit,
            "kind": "link",
            "title": title,
            "url": url,
            "text": text,
            "api_type": "json"
        ]
        .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }
        .joined(separator: "&")
        
        request.httpBody = body.data(using: .utf8)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        // Debug logging
        if let httpResponse = response as? HTTPURLResponse {
            print("🌍 Link Post API Status: \(httpResponse.statusCode)")
        }
        
        if let responseString = String(data: data, encoding: .utf8) {
            print("📝 Link Post API Response: \(responseString.prefix(500))...") // Truncate long responses
        }
        
        // Check for authentication errors
        if let httpResponse = response as? HTTPURLResponse {
            if httpResponse.statusCode == 401 {
                print("🔑 Link post: Authentication token expired, clearing saved token")
                await MainActor.run {
                    self.clearToken()
                }
                throw RedditError.authenticationFailed("Your login session has expired. Please authenticate again.")
            } else if httpResponse.statusCode != 200 {
                throw RedditError.submissionFailed("HTTP \(httpResponse.statusCode): Reddit API request failed")
            }
        }
        
        let submissionResponse: SubmissionResponse
        do {
            submissionResponse = try JSONDecoder().decode(SubmissionResponse.self, from: data)
        } catch {
            print("❌ LINK POST DECODE ERROR ❌")
            print("Error: \(error)")
            print("Data length: \(data.count) bytes")
            
            if let responseString = String(data: data, encoding: .utf8) {
                print("Raw UTF-8 response: \(responseString)")
            } else {
                print("⚠️ Response is not valid UTF-8")
            }
            
            // Show first 200 bytes as hex for debugging
            let hexData = data.prefix(200).map { String(format: "%02x", $0) }.joined(separator: " ")
            print("First 200 bytes (hex): \(hexData)")
            
            // Try to parse as generic JSON to see structure
            do {
                let json = try JSONSerialization.jsonObject(with: data, options: [])
                print("✅ Valid JSON structure: \(json)")
            } catch {
                print("❌ Not valid JSON: \(error)")
            }
            
            throw RedditError.submissionFailed("Failed to decode response: \(error.localizedDescription)")
        }
        
        // Check for errors in the response
        if let errors = submissionResponse.json.errors, !errors.isEmpty {
            let errorMessage = errors.joined(separator: ", ")
            throw RedditError.submissionFailed(errorMessage)
        }
        
        return submissionResponse
    }
    
    private func uploadImageToReddit(imageData: Data, filename: String) async throws -> String {
        print("🖼️ Starting Reddit native image upload, size: \(imageData.count) bytes")
        
        guard let accessToken = accessToken else {
            throw RedditError.notAuthenticated
        }
        
        // Step 1: Request upload lease from Reddit
        let lease = try await getUploadLease(filename: filename, mimeType: getMimeType(for: filename))
        
        // Step 2: Upload the actual image data
        try await uploadImageData(imageData: imageData, to: lease.uploadUrl, fields: lease.fields)
        
        print("🎉 Reddit image upload successful! Media ID: \(lease.mediaId)")
        return lease.mediaId
    }
    
    private func getUploadLease(filename: String, mimeType: String) async throws -> UploadLease {
        guard let accessToken = accessToken else {
            throw RedditError.notAuthenticated
        }
        
        print("🔑 Requesting upload lease for \(filename)")
        
        let url = URL(string: "https://oauth.reddit.com/api/media/asset")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        
        let body = [
            "filepath": filename,
            "mimetype": mimeType
        ]
        .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")" }
        .joined(separator: "&")
        
        request.httpBody = body.data(using: .utf8)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        if let httpResponse = response as? HTTPURLResponse {
            print("🌍 Upload Lease API Status: \(httpResponse.statusCode)")
            
            if httpResponse.statusCode == 401 {
                await MainActor.run { self.clearToken() }
                throw RedditError.authenticationFailed("Authentication expired")
            }
            
            guard httpResponse.statusCode == 200 else {
                throw RedditError.imageUploadFailed("Failed to get upload lease: HTTP \(httpResponse.statusCode)")
            }
        }
        
        if let responseString = String(data: data, encoding: .utf8) {
            print("📝 Upload Lease Response: \(responseString.prefix(400))...")
        }
        
        do {
            let response = try JSONDecoder().decode(MediaAssetResponse.self, from: data)
            
            // Convert fields array to dictionary
            var fieldsDict: [String: String] = [:]
            for field in response.args.fields {
                fieldsDict[field.name] = field.value
            }
            
            // Extract media ID from the key field (usually in x-amz-meta-ext or similar)
            let mediaId = fieldsDict["key"] ?? UUID().uuidString
            
            print("✅ Upload lease obtained - Action: \(response.args.action)")
            print("🔑 Media ID: \(mediaId)")
            
            // Ensure upload URL has proper protocol
            let uploadUrl = response.args.action.hasPrefix("//") ? 
                "https:\(response.args.action)" : response.args.action
            
            return UploadLease(
                mediaId: mediaId,
                uploadUrl: uploadUrl,
                fields: fieldsDict
            )
        } catch {
            print("❌ Failed to decode upload lease: \(error)")
            throw RedditError.imageUploadFailed("Failed to get upload lease")
        }
    }
    
    private func uploadImageData(imageData: Data, to uploadUrl: String, fields: [String: String]) async throws {
        print("⏱️ Uploading image data to Reddit (\(imageData.count) bytes)")
        
        // For now, we'll use a simpler approach with multipart form upload
        // Reddit's websocket upload is complex, so let's try the standard approach
        guard let url = URL(string: uploadUrl) else {
            throw RedditError.imageUploadFailed("Invalid upload URL")
        }
        
        // Create multipart form data
        let boundary = UUID().uuidString
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        
        // Add fields
        for (key, value) in fields {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(value)\r\n".data(using: .utf8)!)
        }
        
        // Add image data
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"image.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        if let httpResponse = response as? HTTPURLResponse {
            print("🌍 Image Upload Status: \(httpResponse.statusCode)")
            
            if httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 {
                print("✅ Image data uploaded successfully")
            } else {
                throw RedditError.imageUploadFailed("Image upload failed with status \(httpResponse.statusCode)")
            }
        }
    }
    
    private func getMimeType(for filename: String) -> String {
        let ext = filename.lowercased().components(separatedBy: ".").last ?? ""
        switch ext {
        case "jpg", "jpeg": return "image/jpeg"
        case "png": return "image/png"
        case "gif": return "image/gif"
        case "webp": return "image/webp"
        default: return "image/jpeg"
        }
    }
    
    // MARK: - Token Management
    
    private func saveToken(_ token: String) {
        keychain.save(token, for: "reddit_access_token")
    }
    
    private func loadSavedToken() {
        if let savedToken = keychain.load(for: "reddit_access_token") {
            self.accessToken = savedToken
            self.isAuthenticated = true
            
            Task {
                try? await loadUserInfo()
            }
        }
    }
    
    func clearToken() {
        keychain.delete(for: "reddit_access_token")
        accessToken = nil
        isAuthenticated = false
        username = nil
    }
}

// MARK: - Keychain Helper

class KeychainHelper {
    private let service = "RedditPoster"
    
    func save(_ value: String, for key: String) {
        let data = value.data(using: .utf8)!
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]
        
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }
    
    func load(for key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        
        if status == errSecSuccess, let data = item as? Data {
            return String(data: data, encoding: .utf8)
        }
        
        return nil
    }
    
    func delete(for key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - Data Models

struct TokenResponse: Codable {
    let accessToken: String
    let tokenType: String
    let expiresIn: Int
    let scope: String
    
    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case tokenType = "token_type"
        case expiresIn = "expires_in"
        case scope
    }
}

struct UserInfo: Codable {
    let name: String
    let id: String
}

struct SubmissionResponse: Codable {
    let json: SubmissionData
}

struct SubmissionData: Codable {
    let errors: [String]?
    let data: SubmissionInfo?
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // Try to decode errors array, fallback to empty array
        if let errorsArray = try? container.decode([String].self, forKey: .errors) {
            self.errors = errorsArray
        } else {
            self.errors = []
        }
        
        // Try to decode data, it might be null
        self.data = try? container.decode(SubmissionInfo.self, forKey: .data)
    }
    
    enum CodingKeys: String, CodingKey {
        case errors, data
    }
}

struct SubmissionInfo: Codable {
    let url: String?
    let id: String?
    let name: String?
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        self.url = try? container.decode(String.self, forKey: .url)
        self.id = try? container.decode(String.self, forKey: .id)
        self.name = try? container.decode(String.self, forKey: .name)
    }
    
    enum CodingKeys: String, CodingKey {
        case url, id, name
    }
}


struct UploadLease {
    let mediaId: String
    let uploadUrl: String
    let fields: [String: String]
}

struct MediaAssetResponse: Codable {
    let args: UploadArgs
}

struct UploadArgs: Codable {
    let action: String
    let fields: [UploadField]
}

struct UploadField: Codable {
    let name: String
    let value: String
}

enum RedditError: Error, LocalizedError {
    case notAuthenticated
    case authenticationFailed(String)
    case submissionFailed(String)
    case imageUploadFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Not authenticated with Reddit"
        case .authenticationFailed(let message):
            return "Authentication failed: \(message)"
        case .submissionFailed(let message):
            return "Submission failed: \(message)"
        case .imageUploadFailed(let message):
            return "Image upload failed: \(message)"
        }
    }
}